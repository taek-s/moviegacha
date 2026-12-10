import { encodeParams, isCacheableOmdb, rateLimitKey, resolveRoute, type RouteOk } from './router.ts';

export interface Env {
  /** TMDB v4 Read Access Token (wrangler secret) */
  TMDB_TOKEN: string;
  /** OMDb API key (wrangler secret) */
  OMDB_KEY: string;
  /** Workers Rate Limiting 바인딩. wrangler.jsonc의 ratelimits */
  RATE_LIMITER?: RateLimit;
}

/** 앱 식별 헤더. 진짜 인증이 아니라 단순 스크래핑을 거르는 용도입니다. */
const APP_HEADER = 'x-app';
const APP_HEADER_VALUE = 'moviegacha';

export default {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    if (request.method !== 'GET') {
      return json({ error: 'method not allowed' }, 405, { Allow: 'GET' });
    }
    const url = new URL(request.url);
    if (url.pathname === '/health') {
      return json({ ok: true }, 200);
    }
    if (request.headers.get(APP_HEADER) !== APP_HEADER_VALUE) {
      return json({ error: 'forbidden' }, 403);
    }
    if (env.RATE_LIMITER) {
      const key = rateLimitKey(request.headers.get('cf-connecting-ip'));
      const { success } = await env.RATE_LIMITER.limit({ key });
      if (!success) {
        return json({ error: 'rate limited' }, 429, { 'Retry-After': '60' });
      }
    }
    const route = resolveRoute(url.pathname, url.searchParams);
    if (!route.ok) {
      return json({ error: route.message }, route.status);
    }
    return proxy(route, url, env, ctx);
  },
} satisfies ExportedHandler<Env>;

async function proxy(route: RouteOk, url: URL, env: Env, ctx: ExecutionContext): Promise<Response> {
  const query = encodeParams(route.params);
  const cacheKey = new Request(url.origin + '/__cache/' + route.upstream + route.path + '?' + query);
  const cache = caches.default;
  const hit = await cache.match(cacheKey);
  if (hit) {
    const res = new Response(hit.body, hit);
    res.headers.set('X-Cache', 'HIT');
    return res;
  }

  let upstream: Response;
  try {
    upstream = await fetchUpstream(route, query, env);
  } catch {
    return json({ error: 'upstream unreachable' }, 502);
  }

  const text = await upstream.text();
  let cacheable = upstream.status === 200;
  if (cacheable && route.upstream === 'omdb') {
    try {
      cacheable = isCacheableOmdb(JSON.parse(text));
    } catch {
      cacheable = false;
    }
  }

  const headers = new Headers({
    'Content-Type': upstream.headers.get('content-type') ?? 'application/json; charset=utf-8',
    'Cache-Control': cacheable ? 'public, max-age=' + route.ttl : 'no-store',
    'X-Cache': 'MISS',
  });
  const response = new Response(text, { status: upstream.status, headers });
  if (cacheable) {
    ctx.waitUntil(cache.put(cacheKey, response.clone()));
  }
  return response;
}

function fetchUpstream(route: RouteOk, query: string, env: Env): Promise<Response> {
  if (route.upstream === 'tmdb') {
    return fetch('https://api.themoviedb.org' + route.path + (query ? '?' + query : ''), {
      headers: { Authorization: 'Bearer ' + env.TMDB_TOKEN, Accept: 'application/json' },
    });
  }
  const params = new URLSearchParams(route.params);
  params.set('apikey', env.OMDB_KEY);
  return fetch('https://www.omdbapi.com/?' + params.toString(), {
    headers: { Accept: 'application/json' },
  });
}

function json(body: unknown, status: number, extra: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...extra },
  });
}
