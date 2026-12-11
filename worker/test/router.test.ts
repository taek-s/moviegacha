import { test } from 'node:test';
import assert from 'node:assert/strict';
import { encodeParams, isCacheableOmdb, rateLimitKey, resolveRoute } from '../src/router.ts';

const q = (s: string) => new URLSearchParams(s);

test('허용된 TMDB 경로만 통과', () => {
  assert.equal(resolveRoute('/tmdb/3/discover/movie', q('page=2')).ok, true);
  assert.equal(resolveRoute('/tmdb/3/movie/496243', q('language=ko-KR')).ok, true);
  assert.equal(resolveRoute('/tmdb/3/search/person', q('query=봉준호')).ok, true);
  const denied = resolveRoute('/tmdb/3/account', q(''));
  assert.equal(denied.ok, false);
  assert.equal(!denied.ok && denied.status, 404);
  assert.equal(resolveRoute('/tmdb/3/movie/../account', q('')).ok, false);
  assert.equal(resolveRoute('/tmdb/4/list/1', q('')).ok, false);
});

test('클라이언트가 보낸 키 파라미터는 버리고 정렬', () => {
  const r = resolveRoute('/tmdb/3/discover/movie', q('page=1&api_key=x&API_KEY=y&language=ko-KR'));
  assert.ok(r.ok);
  assert.equal(r.ok && encodeParams(r.params), 'language=ko-KR&page=1');
});

test('append_to_response 허용 목록과 TTL', () => {
  const r = resolveRoute('/tmdb/3/movie/1', q('append_to_response=credits,reviews,external_ids,watch/providers'));
  assert.ok(r.ok);
  assert.equal(r.ok && r.ttl, 6 * 3600);
  assert.equal(resolveRoute('/tmdb/3/movie/1', q('append_to_response=account_states')).ok, false);
});

test('OMDb는 IMDb ID만 받는다', () => {
  const r = resolveRoute('/omdb', q('i=tt6751668&apikey=abc&plot=full'));
  assert.ok(r.ok);
  assert.deepEqual(r.ok && r.params, [['i', 'tt6751668']]);
  assert.equal(resolveRoute('/omdb', q('t=Parasite')).ok, false);
  assert.equal(resolveRoute('/omdb', q('i=tt1')).ok, false);
});

test('OMDb 정상 응답만 캐시', () => {
  assert.equal(isCacheableOmdb({ Response: 'True' }), true);
  assert.equal(isCacheableOmdb({ Response: 'False', Error: 'Request limit reached!' }), false);
});

test('요청 제한 키는 IPv4 주소 또는 IPv6 /64', () => {
  assert.equal(rateLimitKey('203.0.113.7'), 'ip4:203.0.113.7');
  assert.equal(rateLimitKey('2001:DB8:1:2:aaaa::1'), 'ip6:2001:db8:1:2');
  assert.equal(rateLimitKey(null), 'ip4:unknown');
});

test('OTT 목록과 OTT 필터 discover 허용', () => {
  const list = resolveRoute('/tmdb/3/watch/providers/movie', q('watch_region=KR&language=ko-KR'));
  assert.ok(list.ok);
  assert.equal(list.ok && list.ttl, 24 * 3600);
  const discover = resolveRoute(
    '/tmdb/3/discover/movie',
    q('watch_region=KR&with_watch_providers=8|337|1883&with_watch_monetization_types=flatrate&with_runtime.gte=60&with_runtime.lte=120'),
  );
  assert.ok(discover.ok);
  assert.equal(
    discover.ok && encodeParams(discover.params),
    'watch_region=KR&with_runtime.gte=60&with_runtime.lte=120&with_watch_monetization_types=flatrate&with_watch_providers=8%7C337%7C1883',
  );
  // 비슷한 다른 경로는 계속 막습니다.
  assert.equal(resolveRoute('/tmdb/3/watch/providers/tv', q('')).ok, false);
  assert.equal(resolveRoute('/tmdb/3/watch/providers/regions', q('')).ok, false);
  assert.equal(resolveRoute('/tmdb/3/movie/1/videos', q('')).ok, false);
});
