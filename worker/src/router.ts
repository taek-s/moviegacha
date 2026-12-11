// 무비가챠 API 프록시의 요청 검사와 라우팅 규칙. Workers 런타임에 의존하지 않아 node:test로 검사합니다.

export type Upstream = 'tmdb' | 'omdb';

export interface RouteOk {
  ok: true;
  upstream: Upstream;
  /** 업스트림 경로 (TMDB는 /3/..., OMDb는 /) */
  path: string;
  /** 정렬된 쿼리. 키 관련 파라미터는 들어가지 않습니다. */
  params: [string, string][];
  /** 엣지 캐시 TTL(초) */
  ttl: number;
}

export interface RouteError {
  ok: false;
  status: number;
  message: string;
}

export type Route = RouteOk | RouteError;

const HOUR = 60 * 60;
const DAY = 24 * HOUR;

/** 앱이 쓰는 TMDB v3 경로만 허용합니다. */
const TMDB_ROUTES: { pattern: RegExp; ttl: number }[] = [
  { pattern: /^\/3\/discover\/movie$/, ttl: HOUR },
  { pattern: /^\/3\/genre\/movie\/list$/, ttl: 7 * DAY },
  { pattern: /^\/3\/movie\/\d{1,9}$/, ttl: DAY },
  { pattern: /^\/3\/movie\/\d{1,9}\/reviews$/, ttl: DAY },
  { pattern: /^\/3\/movie\/\d{1,9}\/credits$/, ttl: DAY },
  { pattern: /^\/3\/movie\/\d{1,9}\/external_ids$/, ttl: 7 * DAY },
  { pattern: /^\/3\/movie\/\d{1,9}\/watch\/providers$/, ttl: 6 * HOUR },
  { pattern: /^\/3\/search\/person$/, ttl: DAY },
  // 필터의 "내 OTT" 목록. watch_region=KR로 부릅니다.
  { pattern: /^\/3\/watch\/providers\/movie$/, ttl: DAY },
];

/** 클라이언트가 보내도 버리는 인증 관련 파라미터 */
const STRIPPED_PARAMS = new Set(['api_key', 'apikey', 'session_id', 'guest_session_id', 'access_token', 'token']);

const APPEND_ALLOWED = new Set(['credits', 'reviews', 'external_ids', 'watch/providers']);

const PARAM_NAME = /^[a-z0-9_.]{1,40}$/;
const MAX_PARAMS = 30;
const MAX_VALUE = 300;

export const OMDB_TTL = 7 * DAY;
export const WATCH_PROVIDERS_TTL = 6 * HOUR;

export function resolveRoute(pathname: string, search: URLSearchParams): Route {
  if (pathname.startsWith('/tmdb/')) {
    return resolveTmdb(pathname.slice('/tmdb'.length), search);
  }
  if (pathname === '/omdb' || pathname === '/omdb/') {
    return resolveOmdb(search);
  }
  return { ok: false, status: 404, message: 'not found' };
}

function resolveTmdb(path: string, search: URLSearchParams): Route {
  const route = TMDB_ROUTES.find((r) => r.pattern.test(path));
  if (!route) {
    return { ok: false, status: 404, message: 'path not allowed' };
  }
  const params: [string, string][] = [];
  let ttl = route.ttl;
  for (const [rawName, value] of search) {
    const name = rawName.toLowerCase();
    if (STRIPPED_PARAMS.has(name)) {
      continue;
    }
    if (!PARAM_NAME.test(name) || value.length > MAX_VALUE) {
      return { ok: false, status: 400, message: 'bad query' };
    }
    if (name === 'append_to_response') {
      const parts = value.split(',').map((p) => p.trim()).filter((p) => p.length > 0);
      if (parts.some((p) => !APPEND_ALLOWED.has(p))) {
        return { ok: false, status: 400, message: 'append_to_response not allowed' };
      }
      if (parts.includes('watch/providers')) {
        ttl = Math.min(ttl, WATCH_PROVIDERS_TTL);
      }
      params.push([name, parts.join(',')]);
      continue;
    }
    params.push([name, value]);
  }
  if (params.length > MAX_PARAMS) {
    return { ok: false, status: 400, message: 'too many params' };
  }
  return { ok: true, upstream: 'tmdb', path, params: sortParams(params), ttl };
}

function resolveOmdb(search: URLSearchParams): Route {
  const id = (search.get('i') ?? '').trim();
  if (!/^tt\d{7,10}$/.test(id)) {
    return { ok: false, status: 400, message: 'i must be an IMDb id' };
  }
  // i 외의 파라미터(apikey 포함)는 모두 버립니다.
  return { ok: true, upstream: 'omdb', path: '/', params: [['i', id]], ttl: OMDB_TTL };
}

function sortParams(params: [string, string][]): [string, string][] {
  return [...params].sort((a, b) => (a[0] === b[0] ? cmp(a[1], b[1]) : cmp(a[0], b[0])));
}

function cmp(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0;
}

export function encodeParams(params: [string, string][]): string {
  return params.map(([k, v]) => encodeURIComponent(k) + '=' + encodeURIComponent(v)).join('&');
}

/**
 * 요청 횟수 제한 키. IPv6는 한 기기가 /64 대역 안에서 주소를 바꾸는 경우가 많아 앞 4블록만 씁니다.
 */
export function rateLimitKey(ip: string | null): string {
  const value = (ip ?? '').trim();
  if (value.includes(':')) {
    const blocks = value.split(':').slice(0, 4).map((b) => b.toLowerCase());
    return 'ip6:' + blocks.join(':');
  }
  return 'ip4:' + (value || 'unknown');
}

/** OMDb 응답이 캐시해도 되는 정상 결과인지 */
export function isCacheableOmdb(body: unknown): boolean {
  return typeof body === 'object' && body !== null && (body as { Response?: unknown }).Response === 'True';
}
