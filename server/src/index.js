// K-pop idol 운세 프리미엄 서버 (Cloudflare Workers)
//
// POST /v1/fortune  오늘의 AI 심층 운세 (기기·날짜별 1번 생성 후 저장)
// POST /v1/ask      고민 상담 (기기당 하루 ASK_LIMIT번)
// GET  /health      상태 확인
// 매일 03:00(KST) 정리: AI 운세·상담 기록 7일, 하루 호출 통계 90일, 끝난 구독 정보 30일 보관 후 삭제
//
// 비밀값(ANTHROPIC_API_KEY)은 서버에만 있고 앱에는 없습니다.
// 실패하면 앱은 자기 자체 운세를 보여주므로, 서버는 오류를 숨기지 않고 코드로 알려줍니다.

import { ASK_SYSTEM, FORTUNE_SYSTEM, askUserPrompt, fortuneUserPrompt } from './prompts.js';

const JSON_HEADERS = { 'content-type': 'application/json; charset=utf-8' };

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    try {
      if (request.method === 'GET' && url.pathname === '/health') {
        return json({ ok: true, model: model(env), mode: env.PREMIUM_MODE || 'open' });
      }
      if (request.method !== 'POST') return error(404, 'not_found');

      if (env.APP_KEY && request.headers.get('x-app-key') !== env.APP_KEY) return error(401, 'bad_app_key');
      const body = await readBody(request);
      if (!body) return error(400, 'bad_json');
      const deviceId = String(body.deviceId || '');
      if (!/^[A-Za-z0-9_-]{16,64}$/.test(deviceId)) return error(400, 'bad_device');
      if (!(await isPremium(env, deviceId, body))) return error(402, 'not_premium');
      const p = cleanProfile(body.profile);
      if (!p) return error(400, 'bad_profile');

      if (url.pathname === '/v1/fortune') return await handleFortune(env, deviceId, p);
      if (url.pathname === '/v1/ask') return await handleAsk(env, deviceId, p, body.question);
      return error(404, 'not_found');
    } catch (e) {
      console.error('unhandled', e && e.stack ? e.stack : e);
      return error(500, 'server_error');
    }
  },

  async scheduled(event, env, ctx) {
    ctx.waitUntil(cleanup(env).then((r) => console.log('cleanup', JSON.stringify(r))));
  },
};

export const KEEP_DAYS = 7; // AI 운세·상담 횟수 (주간 리포트에 필요한 만큼)
export const KEEP_STATS_DAYS = 90; // 하루 전체 호출 수 통계
export const KEEP_SUB_DAYS = 30; // 구독이 끝난 뒤 구독 확인 정보 (환불·문의 대응)

/** 보관 기간이 지난 기록을 지웁니다. 날짜는 KST 'YYYY-MM-DD' 문자열이라 문자열 비교로 충분해요. */
export async function cleanup(env, now = Date.now()) {
  const cut = kstDate(now - KEEP_DAYS * 86400000);
  const statsCut = kstDate(now - KEEP_STATS_DAYS * 86400000);
  const f = await env.DB.prepare('DELETE FROM fortunes WHERE date <= ?').bind(cut).run();
  const u = await env.DB.prepare('DELETE FROM usage WHERE date <= ?').bind(cut).run();
  const d = await env.DB.prepare('DELETE FROM daily_total WHERE date <= ?').bind(statsCut).run();
  const s = await env.DB.prepare('DELETE FROM subscriptions WHERE expires_at < ?')
    .bind(now - KEEP_SUB_DAYS * 86400000).run();
  const n = (r) => r?.meta?.changes ?? r?.changes ?? 0;
  return { before: cut, fortunes: n(f), usage: n(u), daily_total: n(d), subscriptions: n(s) };
}

// ───────────────────── 핸들러 ─────────────────────

async function handleFortune(env, deviceId, p) {
  const date = kstDate();
  const cached = await env.DB.prepare('SELECT body FROM fortunes WHERE device_id = ? AND date = ?')
    .bind(deviceId, date).first();
  if (cached) return json({ date, cached: true, fortune: JSON.parse(cached.body) });

  if (!(await takeGlobalBudget(env, date))) return error(503, 'daily_budget_reached');
  const result = await callClaude(env, FORTUNE_SYSTEM, fortuneUserPrompt({ ...p, date }), 1800, validFortune);
  if (!result.ok) return error(502, result.code);

  await env.DB.prepare('INSERT OR REPLACE INTO fortunes (device_id, date, body, created_at) VALUES (?, ?, ?, ?)')
    .bind(deviceId, date, JSON.stringify(result.value), Date.now()).run();
  return json({ date, cached: false, fortune: result.value });
}

async function handleAsk(env, deviceId, p, rawQuestion) {
  const question = clip(rawQuestion, 300).trim();
  if (question.length < 2) return error(400, 'empty_question');
  const date = kstDate();
  const limit = Number(env.ASK_LIMIT || 3);

  const used = await env.DB.prepare('SELECT count FROM usage WHERE device_id = ? AND date = ? AND kind = ?')
    .bind(deviceId, date, 'ask').first();
  if ((used?.count || 0) >= limit) return error(429, 'ask_limit', { limit, remaining: 0 });
  if (!(await takeGlobalBudget(env, date))) return error(503, 'daily_budget_reached');

  const result = await callClaude(env, ASK_SYSTEM, askUserPrompt(p, question), 700, validAnswer);
  if (!result.ok) return error(502, result.code);

  // 답을 받은 경우에만 횟수를 셉니다 (실패는 사용자 횟수에서 빼지 않음)
  await env.DB.prepare(
    `INSERT INTO usage (device_id, date, kind, count) VALUES (?, ?, 'ask', 1)
     ON CONFLICT(device_id, date, kind) DO UPDATE SET count = count + 1`,
  ).bind(deviceId, date).run();
  const remaining = Math.max(0, limit - (used?.count || 0) - 1);
  return json({ date, answer: result.value.answer, remaining, limit });
}

// ───────────────────── 구독 확인 ─────────────────────

async function isPremium(env, deviceId, body) {
  // open: 내부 테스트용 (앱 키만 맞으면 허용). play: 구글 플레이 구독 확인 (결제 연동 단계에서 추가)
  const mode = env.PREMIUM_MODE || 'open';
  if (mode === 'open') return true;
  if (mode === 'play') {
    const row = await env.DB.prepare('SELECT expires_at FROM subscriptions WHERE device_id = ?').bind(deviceId).first();
    return !!row && row.expires_at > Date.now();
  }
  return false;
}

/** 하루 전체 AI 호출 상한 — 키가 새거나 버그가 나도 비용이 이 이상 나가지 않게 */
async function takeGlobalBudget(env, date) {
  const cap = Number(env.DAILY_AI_CAP || 3000);
  const row = await env.DB.prepare(
    `INSERT INTO daily_total (date, count) VALUES (?, 1)
     ON CONFLICT(date) DO UPDATE SET count = count + 1 RETURNING count`,
  ).bind(date).first();
  return (row?.count || 0) <= cap;
}

// ───────────────────── Claude ─────────────────────

function model(env) {
  return env.MODEL || 'claude-haiku-5-5';
}

async function callClaude(env, system, user, maxTokens, validate) {
  if (!env.ANTHROPIC_API_KEY) return { ok: false, code: 'no_api_key' };
  for (let attempt = 0; attempt < 2; attempt++) {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 25000);
    let res;
    try {
      res = await fetch('https://api.anthropic.com/v1/messages', {
        method: 'POST',
        signal: ctrl.signal,
        headers: {
          'x-api-key': env.ANTHROPIC_API_KEY,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: model(env),
          max_tokens: maxTokens,
          system: [{ type: 'text', text: system, cache_control: { type: 'ephemeral' } }],
          messages: [{ role: 'user', content: user }],
        }),
      });
    } catch (e) {
      console.error('claude fetch failed', String(e));
      continue;
    } finally {
      clearTimeout(timer);
    }
    if (res.status === 401 || res.status === 403) return { ok: false, code: 'ai_auth' };
    if (res.status === 429 || res.status >= 500) {
      console.error('claude busy', res.status);
      continue;
    }
    if (!res.ok) {
      console.error('claude error', res.status, await res.text());
      return { ok: false, code: 'ai_error' };
    }
    const data = await res.json();
    const text = (data.content || []).filter((b) => b.type === 'text').map((b) => b.text).join('');
    const parsed = parseJsonObject(text);
    const value = parsed && validate(parsed);
    if (value) return { ok: true, value };
    console.error('claude bad format', text.slice(0, 300));
  }
  return { ok: false, code: 'ai_unavailable' };
}

export function parseJsonObject(text) {
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    const v = JSON.parse(text.slice(start, end + 1));
    return v && typeof v === 'object' && !Array.isArray(v) ? v : null;
  } catch {
    return null;
  }
}

export function validFortune(v) {
  const s = (x, n) => (typeof x === 'string' && x.trim() ? clip(x.trim(), n) : null);
  const flow = v.flow || {};
  const out = {
    headline: s(v.headline, 80),
    reading: s(v.reading, 800),
    flow: { morning: s(flow.morning, 200), afternoon: s(flow.afternoon, 200), evening: s(flow.evening, 200) },
    solutions: Array.isArray(v.solutions) ? v.solutions.map((x) => s(x, 240)).filter(Boolean).slice(0, 3) : [],
    avoid: s(v.avoid, 200),
    luckyTip: s(v.luckyTip, 200),
    buddy: s(v.buddy, 240),
  };
  if (!out.headline || !out.reading || out.solutions.length < 3) return null;
  if (!out.flow.morning || !out.flow.afternoon || !out.flow.evening) return null;
  return out;
}

export function validAnswer(v) {
  return typeof v.answer === 'string' && v.answer.trim().length > 5 ? { answer: clip(v.answer.trim(), 1200) } : null;
}

// ───────────────────── 입력 정리 ─────────────────────

export function cleanProfile(p) {
  if (!p || typeof p !== 'object') return null;
  const f = (k, n = 120) => clip(p[k] == null ? '' : String(p[k]), n).replace(/[\r\n]+/g, ' ').trim();
  const out = {
    nickname: f('nickname', 20),
    gender: p.gender === 'male' ? 'male' : 'female',
    saju: f('saju'),
    dayMaster: f('dayMaster', 20),
    mbti: f('mbti', 4).toUpperCase(),
    bloodType: f('bloodType', 2),
    zodiac: f('zodiac', 20),
    todayGanji: f('todayGanji', 60),
    tenGod: f('tenGod', 10),
    summary: f('summary', 120),
    scores: f('scores', 120),
    mood: f('mood', 10),
    luckyColor: f('luckyColor', 10),
    characterName: f('characterName', 10),
    characterTitle: f('characterTitle', 20),
    characterTone: f('characterTone', 80),
  };
  if (!out.nickname || !/^[EI][NS][TF][JP]$/.test(out.mbti) || !out.saju) return null;
  return out;
}

export function clip(s, n) {
  s = String(s ?? '');
  return s.length > n ? s.slice(0, n) : s;
}

export function kstDate(now = Date.now()) {
  return new Date(now + 9 * 3600 * 1000).toISOString().slice(0, 10);
}

async function readBody(request) {
  const text = await request.text();
  if (text.length > 8000) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), { status, headers: JSON_HEADERS });
}

function error(status, code, extra = {}) {
  return json({ error: code, ...extra }, status);
}
