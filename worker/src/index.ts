import { encodeParams, isCacheableOmdb, rateLimitKey, resolveRoute, type RouteOk } from './router.ts';
import {
  MAX_REQUEST_BYTES,
  QUOTA_FLAG_TTL,
  SYSTEM_PROMPT,
  TRANSLATE_MODEL,
  TRANSLATE_TTL,
  cacheKeyFor,
  chunkText,
  extractOutput,
  failureReason,
  isUsableTranslation,
  needsTranslation,
  parseTranslateBody,
  type FailureReason,
} from './translate.ts';

export interface Env {
  /** TMDB v4 Read Access Token (wrangler secret) */
  TMDB_TOKEN: string;
  /** OMDb API key (wrangler secret) */
  OMDB_KEY: string;
  /** Workers Rate Limiting 바인딩. wrangler.jsonc의 ratelimits */
  RATE_LIMITER?: RateLimit;
  /** 번역 전용(더 촘촘한) 요청 제한 */
  TRANSLATE_LIMITER?: RateLimit;
  /** Workers AI 바인딩 */
  AI?: Ai;
}

/** 앱 식별 헤더. 진짜 인증이 아니라 단순 스크래핑을 거르는 용도입니다. */
const APP_HEADER = 'x-app';
const APP_HEADER_VALUE = 'moviegacha';

export default {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === '/translate') {
      return handleTranslate(request, url, env, ctx);
    }
    if (request.method !== 'GET') {
      return json({ error: 'method not allowed' }, 405, { Allow: 'GET' });
    }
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

/** 번역 한 번의 상한(조각 수). MAX_TEXT_CHARS / CHUNK_CHARS 이상이면 됩니다. */
const MAX_CHUNKS = 6;

async function handleTranslate(request: Request, url: URL, env: Env, ctx: ExecutionContext): Promise<Response> {
  if (request.method !== 'POST') {
    return json({ error: 'method not allowed' }, 405, { Allow: 'POST' });
  }
  if (request.headers.get(APP_HEADER) !== APP_HEADER_VALUE) {
    return json({ error: 'forbidden' }, 403);
  }
  const key = rateLimitKey(request.headers.get('cf-connecting-ip'));
  for (const limiter of [env.RATE_LIMITER, env.TRANSLATE_LIMITER]) {
    if (limiter) {
      const { success } = await limiter.limit({ key });
      if (!success) {
        return json({ error: 'rate limited' }, 429, { 'Retry-After': '60' });
      }
    }
  }
  const length = Number(request.headers.get('content-length') ?? '0');
  if (length > MAX_REQUEST_BYTES) {
    return json({ error: 'body too large' }, 413);
  }
  let raw: unknown;
  try {
    const body = await request.text();
    if (body.length > MAX_REQUEST_BYTES) {
      return json({ error: 'body too large' }, 413);
    }
    raw = JSON.parse(body);
  } catch {
    return json({ error: 'bad json' }, 400);
  }
  const parsed = parseTranslateBody(raw);
  if (!parsed.ok) {
    return json({ error: parsed.message }, parsed.status);
  }
  if (!needsTranslation(parsed.text)) {
    return json({ text: parsed.text, skipped: true, cached: true, model: null }, 200, { 'Cache-Control': 'no-store' });
  }
  const chunks = chunkText(parsed.text);
  if (chunks.length > MAX_CHUNKS) {
    return json({ error: 'text too long' }, 413);
  }
  try {
    const results = await Promise.all(chunks.map((chunk) => translateChunk(chunk, parsed.target, url, env, ctx)));
    const cached = results.every((r) => r.cached);
    return json(
      { text: results.map((r) => r.text).join('\n\n'), cached, model: TRANSLATE_MODEL, chunks: chunks.length },
      200,
      { 'X-Cache': cached ? 'HIT' : 'MISS' },
    );
  } catch (error) {
    const reason: FailureReason = error instanceof TranslateFailure ? error.reason : 'error';
    return json({ error: 'translate_unavailable', reason }, 503, { 'Retry-After': reason === 'quota' ? '300' : '30' });
  }
}

class TranslateFailure extends Error {
  constructor(readonly reason: FailureReason) {
    super(reason);
  }
}

async function translateChunk(
  chunk: string,
  target: 'ko',
  url: URL,
  env: Env,
  ctx: ExecutionContext,
): Promise<{ text: string; cached: boolean }> {
  const cache = caches.default;
  const cacheKey = new Request(url.origin + '/__cache/translate/' + (await cacheKeyFor(chunk, target)));
  const hit = await cache.match(cacheKey);
  if (hit) {
    return { text: await hit.text(), cached: true };
  }
  if (!env.AI) {
    throw new TranslateFailure('error');
  }
  const quotaKey = new Request(url.origin + '/__cache/translate-quota');
  if (await cache.match(quotaKey)) {
    throw new TranslateFailure('quota');
  }
  let output: string;
  try {
    const result = await (env.AI as unknown as {
      run(model: string, input: Record<string, unknown>): Promise<unknown>;
    }).run(TRANSLATE_MODEL, {
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        { role: 'user', content: chunk },
      ],
      max_tokens: 1500,
      temperature: 0.2,
      // 추론(thinking)을 끄지 않으면 토큰과 Neuron을 훨씬 많이 쓰고 본문이 비는 경우가 있습니다.
      chat_template_kwargs: { enable_thinking: false },
    });
    output = extractOutput(result);
  } catch (error) {
    const reason = failureReason(error);
    if (reason === 'quota') {
      ctx.waitUntil(
        cache.put(quotaKey, new Response('1', { headers: { 'Cache-Control': 'public, max-age=' + QUOTA_FLAG_TTL } })),
      );
    }
    throw new TranslateFailure(reason);
  }
  if (!isUsableTranslation(chunk, output)) {
    throw new TranslateFailure('error');
  }
  ctx.waitUntil(
    cache.put(
      cacheKey,
      new Response(output, {
        headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=' + TRANSLATE_TTL },
      }),
    ),
  );
  return { text: output, cached: false };
}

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
