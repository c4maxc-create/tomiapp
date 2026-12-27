import {ApiError} from './security.mjs';

const giphyRawId = /^[A-Za-z0-9_-]{4,64}$/;
const giphyStickerPattern = /^giphy:[A-Za-z0-9_-]{4,64}$/;

export function isGiphyStickerId(value) {
  return typeof value === 'string' && giphyStickerPattern.test(value);
}

export function giphyFromEnvironment(env = process.env) {
  const key = (env.TOMI_GIPHY_API_KEY || env.GIPHY_API_KEY || '').trim();
  return key ? createGiphyClient({apiKey: key}) : null;
}

function safeGiphyUrl(raw, fallbackId) {
  if (typeof raw === 'string' && raw.length <= 512) {
    try {
      const parsed = new URL(raw);
      if (parsed.protocol === 'https:' && (parsed.hostname === 'giphy.com' || parsed.hostname.endsWith('.giphy.com'))) {
        return parsed.toString();
      }
    } catch {}
  }
  return `https://media.giphy.com/media/${fallbackId}/200w.gif`;
}

export function createGiphyClient({apiKey = null, fetcher = fetch, cacheTtlMs = 60000, timeoutMs = 5000} = {}) {
  const key = typeof apiKey === 'string' ? apiKey.trim() : '';
  const cache = new Map();
  const configured = Boolean(key);

  async function search({q = '', limit = 24, offset = 0} = {}) {
    if (typeof q !== 'string') throw new ApiError(400, 'VALIDATION', 'عبارة البحث غير صحيحة.');
    const query = q.trim();
    if ([...query].length > 80) throw new ApiError(400, 'VALIDATION', 'عبارة البحث طويلة جدًا.');
    if (!Number.isSafeInteger(limit) || limit < 1 || limit > 30) throw new ApiError(400, 'VALIDATION', 'عدد النتائج غير صحيح.');
    if (!Number.isSafeInteger(offset) || offset < 0 || offset > 200) throw new ApiError(400, 'VALIDATION', 'إزاحة الصفحة غير صحيحة.');
    if (!configured) return {configured: false, provider: 'giphy', items: []};

    const cacheKey = `${query.toLowerCase()}|${limit}|${offset}`;
    const hit = cache.get(cacheKey);
    if (hit && hit.expiresAt > Date.now()) return hit.data;

    const endpoint = new URL(query ? 'https://api.giphy.com/v1/gifs/search' : 'https://api.giphy.com/v1/gifs/trending');
    endpoint.searchParams.set('api_key', key);
    if (query) endpoint.searchParams.set('q', query);
    endpoint.searchParams.set('limit', String(limit));
    endpoint.searchParams.set('offset', String(offset));
    endpoint.searchParams.set('rating', 'pg-13');
    endpoint.searchParams.set('lang', 'ar');

    const abort = new AbortController();
    const timer = setTimeout(() => abort.abort(), timeoutMs);
    let response;
    try {
      response = await fetcher(endpoint.toString(), {
        method: 'GET',
        headers: {accept: 'application/json'},
        signal: abort.signal,
        redirect: 'error',
      });
    } catch {
      throw new ApiError(503, 'GIF_UNAVAILABLE', 'تعذّر الاتصال بخدمة GIPHY حاليًا؛ جرّب بعد قليل.');
    } finally {
      clearTimeout(timer);
    }
    if (!response?.ok) {
      throw new ApiError(503, 'GIF_UNAVAILABLE', 'تعذّر تحميل صور GIF من GIPHY حاليًا.');
    }
    let payload;
    try {
      payload = await response.json();
    } catch {
      throw new ApiError(503, 'GIF_UNAVAILABLE', 'رد خدمة GIPHY غير صالح.');
    }
    const rawItems = Array.isArray(payload?.data) ? payload.data : [];
    const items = [];
    for (const row of rawItems) {
      if (!row || typeof row.id !== 'string' || !giphyRawId.test(row.id)) continue;
      const images = row.images && typeof row.images === 'object' ? row.images : {};
      const preview = images.fixed_width_small || images.fixed_width || images.downsized_medium || images.original || {};
      const full = images.fixed_width || images.downsized || images.original || preview;
      items.push({
        id: `giphy:${row.id}`,
        giphyId: row.id,
        title: typeof row.title === 'string' ? row.title.trim().slice(0, 120) : '',
        previewUrl: safeGiphyUrl(preview.url, row.id),
        url: safeGiphyUrl(full.url, row.id),
        width: Number(preview.width) > 0 ? Number(preview.width) : 200,
        height: Number(preview.height) > 0 ? Number(preview.height) : 200,
      });
    }
    const result = {configured: true, provider: 'giphy', items};
    if (cache.size >= 100) cache.delete(cache.keys().next().value);
    cache.set(cacheKey, {expiresAt: Date.now() + cacheTtlMs, data: result});
    return result;
  }

  return {configured, search};
}
