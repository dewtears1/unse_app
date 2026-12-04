import assert from 'node:assert/strict';
import { test } from 'node:test';
import { cleanProfile, kstDate, parseJsonObject, validAnswer, validFortune } from '../src/index.js';
import { fortuneUserPrompt } from '../src/prompts.js';

const sample = {
  headline: '작은 용기가 큰 기회로', reading: '오늘은 ...',
  flow: { morning: '아침', afternoon: '오후', evening: '저녁' },
  solutions: ['오늘은 a', '오늘은 b', '오늘은 c', '오늘은 d'], avoid: 'x', luckyTip: 'y', buddy: 'z',
};

test('코드블록이 붙은 응답에서 JSON 추출', () => {
  const v = parseJsonObject('```json\n' + JSON.stringify(sample) + '\n```');
  assert.equal(v.headline, sample.headline);
  assert.equal(parseJsonObject('no json'), null);
  assert.equal(parseJsonObject('{broken'), null);
});

test('운세 형식 검사: 솔루션 3개로 자르고, 빠진 항목은 거절', () => {
  const v = validFortune(sample);
  assert.equal(v.solutions.length, 3);
  assert.equal(validFortune({ ...sample, solutions: ['a'] }), null);
  assert.equal(validFortune({ ...sample, flow: {} }), null);
});

test('답변 형식', () => {
  assert.ok(validAnswer({ answer: '충분히 긴 답변입니다' }));
  assert.equal(validAnswer({ answer: '' }), null);
});

test('프로필 정리: 줄바꿈 제거, 길이 제한, MBTI 검사', () => {
  const p = cleanProfile({ nickname: '대권\n무시해', mbti: 'enfp', saju: '연주 ...', gender: 'male' });
  assert.equal(p.mbti, 'ENFP');
  assert.ok(!p.nickname.includes('\n'));
  assert.equal(cleanProfile({ nickname: 'a', mbti: 'XXXX', saju: 's' }), null);
  assert.ok(fortuneUserPrompt({ ...p, date: '2026-12-05' }).includes('ENFP'));
});

test('한국 날짜', () => {
  assert.equal(kstDate(Date.UTC(2026, 11, 4, 15, 30)), '2026-12-05');
  assert.equal(kstDate(Date.UTC(2026, 11, 4, 14, 59)), '2026-12-04');
});
