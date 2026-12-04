// 실제 SQLite(D1과 같은 엔진)와 가짜 AI 응답으로 요청 흐름 전체를 시험합니다.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { beforeEach, test } from 'node:test';
import worker from '../src/index.js';

function d1() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  return {
    prepare(sql) {
      const st = db.prepare(sql);
      let args = [];
      const api = {
        bind: (...a) => ((args = a), api),
        first: async () => st.get(...args) ?? null,
        run: async () => st.run(...args),
      };
      return api;
    },
  };
}

const goodFortune = {
  headline: '작은 용기가 큰 기회로', reading: '오늘은 표현력이 빛나는 날이에요.',
  flow: { morning: '아침', afternoon: '오후', evening: '저녁' },
  solutions: ['오늘은 a해보세요', '오늘은 b해보세요', '오늘은 c해보세요'],
  avoid: '무리한 약속', luckyTip: '초록 소품', buddy: '대권님 화이팅!',
};
let calls, nextReplies;
globalThis.fetch = async (url, init) => {
  calls.push(JSON.parse(init.body));
  const r = nextReplies.shift() ?? { status: 200, text: JSON.stringify(goodFortune) };
  return new Response(JSON.stringify({ content: [{ type: 'text', text: r.text ?? '' }] }), { status: r.status });
};

let env;
beforeEach(() => {
  calls = [];
  nextReplies = [];
  env = { DB: d1(), ANTHROPIC_API_KEY: 'test', APP_KEY: 'k', ASK_LIMIT: '3', DAILY_AI_CAP: '100' };
});

const profile = { nickname: '대권', gender: 'male', saju: '연주 ...', mbti: 'INTJ', bloodType: 'A', zodiac: '염소자리',
  summary: '신뢰를 쌓는 날', tenGod: '편관', mood: 'care', scores: '종합3', characterName: '서휘', characterTitle: '책사 도령', characterTone: '든든한 카리스마' };
const req = (path, body, key = 'k') =>
  new Request('https://x' + path, { method: 'POST', headers: { 'x-app-key': key }, body: JSON.stringify(body) });
const dev = 'device_1234567890abcd';

test('운세: 처음엔 AI 호출, 같은 날 두 번째는 저장된 결과', async () => {
  let r = await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  assert.equal(r.status, 200);
  let j = await r.json();
  assert.equal(j.cached, false);
  assert.equal(j.fortune.solutions.length, 3);
  r = await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  j = await r.json();
  assert.equal(j.cached, true);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].model, 'claude-haiku-5-5');
});

test('AI가 형식을 틀리면 한 번 더 시도하고, 계속 틀리면 502', async () => {
  nextReplies = [{ status: 200, text: '형식 틀림' }];
  let r = await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  assert.equal(r.status, 200);
  assert.equal(calls.length, 2);
  nextReplies = [{ status: 200, text: 'x' }, { status: 200, text: 'y' }];
  r = await worker.fetch(req('/v1/fortune', { deviceId: 'other_device_123456789', profile }), env);
  assert.equal(r.status, 502);
});

test('AI 서버가 바쁘면(529) 재시도', async () => {
  nextReplies = [{ status: 529 }];
  const r = await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  assert.equal(r.status, 200);
});

test('고민 상담: 하루 3번까지, 4번째는 429', async () => {
  for (let i = 0; i < 3; i++) {
    nextReplies = [{ status: 200, text: JSON.stringify({ answer: `답변입니다 ${i}번째` }) }];
    const r = await worker.fetch(req('/v1/ask', { deviceId: dev, profile, question: '고백해도 될까요?' }), env);
    assert.equal(r.status, 200);
    assert.equal((await r.json()).remaining, 2 - i);
  }
  const r = await worker.fetch(req('/v1/ask', { deviceId: dev, profile, question: '또 질문' }), env);
  assert.equal(r.status, 429);
});

test('실패한 상담은 횟수에서 빼지 않음', async () => {
  nextReplies = [{ status: 200, text: 'x' }, { status: 200, text: 'y' }];
  let r = await worker.fetch(req('/v1/ask', { deviceId: dev, profile, question: '질문' }), env);
  assert.equal(r.status, 502);
  nextReplies = [{ status: 200, text: JSON.stringify({ answer: '정상 답변입니다' }) }];
  r = await worker.fetch(req('/v1/ask', { deviceId: dev, profile, question: '질문' }), env);
  assert.equal((await r.json()).remaining, 2);
});

test('하루 전체 상한을 넘으면 503', async () => {
  env.DAILY_AI_CAP = '1';
  await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  const r = await worker.fetch(req('/v1/fortune', { deviceId: 'another_device_12345678', profile }), env);
  assert.equal(r.status, 503);
});

test('잘못된 요청은 막음', async () => {
  assert.equal((await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }, 'wrong'), env)).status, 401);
  assert.equal((await worker.fetch(req('/v1/fortune', { deviceId: 'short', profile }), env)).status, 400);
  assert.equal((await worker.fetch(req('/v1/fortune', { deviceId: dev, profile: { mbti: 'X' } }), env)).status, 400);
  assert.equal((await worker.fetch(req('/v1/ask', { deviceId: dev, profile, question: '' }), env)).status, 400);
  env.PREMIUM_MODE = 'play';
  assert.equal((await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env)).status, 402);
});

test('키가 틀리면 재시도 없이 ai_auth', async () => {
  globalThis.fetch = async () => new Response('{}', { status: 401 });
  const r = await worker.fetch(req('/v1/fortune', { deviceId: dev, profile }), env);
  assert.equal(r.status, 502);
  assert.equal((await r.json()).error, 'ai_auth');
});

test('정리: 7일 지난 운세·상담 기록과 90일 지난 통계만 삭제', async () => {
  const { cleanup } = await import('../src/index.js');
  const day = 86400000;
  const now = Date.parse('2026-12-20T03:00:00Z');
  const k = (d) => new Date(now + 9 * 3600000 - d * day).toISOString().slice(0, 10);
  for (const d of [0, 6, 7, 30]) {
    await env.DB.prepare('INSERT INTO fortunes (device_id, date, body, created_at) VALUES (?, ?, ?, ?)').bind(dev, k(d), '{}', 0).run();
    await env.DB.prepare("INSERT INTO usage (device_id, date, kind, count) VALUES (?, ?, 'ask', 1)").bind(dev, k(d)).run();
  }
  for (const d of [0, 89, 90, 200]) {
    await env.DB.prepare('INSERT INTO daily_total (date, count) VALUES (?, 1)').bind(k(d)).run();
  }
  for (const d of [-10, 29, 31]) {
    await env.DB.prepare('INSERT INTO subscriptions (device_id, purchase_token, product_id, expires_at, updated_at) VALUES (?, ?, ?, ?, ?)')
      .bind('dev_' + d + '_xxxxxxxxxxxx', 't', 'p', now - d * day, now).run();
  }
  const r = await cleanup(env, now);
  assert.deepEqual([r.fortunes, r.usage, r.daily_total, r.subscriptions], [2, 2, 2, 1]);
  const left = await env.DB.prepare('SELECT COUNT(*) AS n FROM fortunes').bind().first();
  assert.equal(left.n, 2);
});
