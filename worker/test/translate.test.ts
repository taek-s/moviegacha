import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  CHUNK_CHARS,
  MAX_TEXT_CHARS,
  TRANSLATE_MODEL,
  cacheKeyFor,
  chunkText,
  extractOutput,
  failureReason,
  isUsableTranslation,
  needsTranslation,
  parseTranslateBody,
} from '../src/translate.ts';

test('요청 본문 검사', () => {
  assert.deepEqual(parseTranslateBody({ text: ' Hello ', target: 'ko' }), { ok: true, text: 'Hello', target: 'ko' });
  assert.equal(parseTranslateBody({ text: 'Hi' }).ok, true);
  const empty = parseTranslateBody({ text: '   ' });
  assert.equal(!empty.ok && empty.status, 400);
  assert.equal(parseTranslateBody({ text: 'Hi', target: 'ja' }).ok, false);
  assert.equal(parseTranslateBody({ text: 5 }).ok, false);
  assert.equal(parseTranslateBody(null).ok, false);
  const long = parseTranslateBody({ text: 'a'.repeat(MAX_TEXT_CHARS + 1) });
  assert.equal(!long.ok && long.status, 413);
});

test('영어만 번역 대상', () => {
  assert.equal(needsTranslation('A thief who steals corporate secrets.'), true);
  assert.equal(needsTranslation('여운이 오래 남는 영화입니다.'), false);
  assert.equal(needsTranslation('1999 2019 !!!'), false);
  assert.equal(needsTranslation('기생충 (Parasite) 은 정말 좋은 영화'), false);
});

test('긴 글은 문단과 문장 기준으로 나눔', () => {
  const sentence = 'This is a fairly long sentence about a movie that goes on. ';
  const text = (sentence.repeat(10) + '\n\n').repeat(4).trim();
  const chunks = chunkText(text);
  assert.ok(chunks.length > 1);
  for (const c of chunks) assert.ok(c.length <= CHUNK_CHARS, 'chunk too long: ' + c.length);
  assert.equal(chunks.join(' ').replace(/\s+/g, ' '), text.replace(/\s+/g, ' '));
  assert.deepEqual(chunkText('Short.'), ['Short.']);
  const noBreaks = 'x'.repeat(CHUNK_CHARS * 2 + 5);
  assert.deepEqual(chunkText(noBreaks).map((c) => c.length), [CHUNK_CHARS, CHUNK_CHARS, 5]);
});

test('캐시 키는 모델, 대상 언어, 텍스트에 따라 달라지고 같으면 같다', async () => {
  const a = await cacheKeyFor('Hello world');
  assert.match(a, /^[0-9a-f]{64}$/);
  assert.equal(a, await cacheKeyFor('Hello world', 'ko', TRANSLATE_MODEL));
  assert.notEqual(a, await cacheKeyFor('Hello world!'));
  assert.notEqual(a, await cacheKeyFor('Hello world', 'ko', '@cf/other/model'));
});

test('모델 응답 해석과 번역 검증', () => {
  assert.equal(extractOutput({ choices: [{ message: { content: ' 안녕 ' } }] }), '안녕');
  assert.equal(extractOutput({ response: '안녕' }), '안녕');
  assert.equal(extractOutput(null), '');
  assert.equal(isUsableTranslation('A thief who steals secrets.', '비밀을 훔치는 도둑.'), true);
  assert.equal(isUsableTranslation('A thief who steals secrets.', ''), false);
  assert.equal(isUsableTranslation('A thief who steals secrets.', 'A thief who steals secrets.'), false);
  assert.equal(isUsableTranslation('Hi', '한'.repeat(500)), false);
});

test('한도 초과와 일반 오류를 구분', () => {
  assert.equal(failureReason(new Error('4006: you have used up your daily free allocation of 10,000 neurons')), 'quota');
  assert.equal(failureReason(new Error('AiError: Too many requests')), 'quota');
  assert.equal(failureReason(new Error('boom')), 'error');
});
