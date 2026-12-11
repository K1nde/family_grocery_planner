'use strict';

const dns = require('node:dns').promises;
const http = require('node:http');
const https = require('node:https');
const net = require('node:net');
const { Readable } = require('node:stream');

const MAX_RECIPE_PARSES_PER_HOUR = 30;
const MAX_INPUT_CHARS = 12000;
const MAX_HTML_BYTES = 1_500_000;
const MAX_LIST_TITLE_LENGTH = 24;
const BLOCKED_HTTP_STATUSES = new Set([402, 403, 429]);

const ALLOWED_LIST_ICONS = [
  'meat',
  'bread',
  'cake',
  'bbq',
  'drinks',
  'coffee',
  'eco',
  'cart',
];

/** Проверяет, относится ли IPv4/IPv6-адрес к приватным или зарезервированным сетям. */
function isPrivateIp(rawIp) {
  if (typeof rawIp !== 'string') return true;
  let ip = rawIp.trim().toLowerCase().replace(/^\[|\]$/g, '');
  const zoneIdx = ip.indexOf('%');
  if (zoneIdx !== -1) ip = ip.slice(0, zoneIdx);
  if (!ip) return true;

  // IPv4-mapped IPv6 (например, ::ffff:127.0.0.1 или ::ffff:7f00:1)
  if (ip.startsWith('::ffff:')) {
    const mapped = ip.slice(7);
    if (net.isIPv4(mapped)) {
      return isPrivateIp(mapped);
    }
    const hexPair = mapped.match(/^([0-9a-f]{1,4}):([0-9a-f]{1,4})$/);
    if (hexPair) {
      const hi = parseInt(hexPair[1], 16);
      const lo = parseInt(hexPair[2], 16);
      const ipv4 = `${(hi >> 8) & 255}.${hi & 255}.${(lo >> 8) & 255}.${lo & 255}`;
      return isPrivateIp(ipv4);
    }
    return true;
  }

  if (net.isIPv4(ip)) {
    const [a, b] = ip.split('.').map(Number);
    if (a === 0 || a === 10 || a === 127) return true;
    if (a === 100 && b >= 64 && b <= 127) return true; // CGNAT
    if (a === 169 && b === 254) return true; // Link-local / cloud metadata
    if (a === 172 && b >= 16 && b <= 31) return true;
    if (a === 192 && b === 168) return true;
    if (a >= 224) return true; // Multicast / reserved
    return false;
  }

  if (net.isIPv6(ip)) {
    if (ip === '::' || ip === '::1') return true;
    if (ip.startsWith('fc') || ip.startsWith('fd')) return true; // ULA
    if (ip.startsWith('fe8') || ip.startsWith('fe9') || ip.startsWith('fea') || ip.startsWith('feb')) {
      return true; // Link-local fe80::/10
    }
    if (ip.startsWith('ff')) return true; // Multicast
    return false;
  }

  return true;
}

/**
 * Возвращает Node DNS `lookup`-функцию, закреплённую за уже проверенными IP,
 * исключая повторное разрешение DNS (TOCTOU DNS rebinding).
 */
function createPinnedLookup(pinnedAddresses) {
  const normalized = (Array.isArray(pinnedAddresses) ? pinnedAddresses : [pinnedAddresses])
    .filter((entry) => entry && entry.address)
    .map((entry) => ({
      address: String(entry.address),
      family: entry.family === 6 || net.isIPv6(String(entry.address)) ? 6 : 4,
    }));

  if (normalized.length === 0) {
    throw new Error('At least one pinned IP address is required');
  }

  return function pinnedLookup(_hostname, options, callback) {
    let opts = options;
    let cb = callback;
    if (typeof opts === 'function') {
      cb = opts;
      opts = {};
    }
    if (opts && opts.all) {
      cb(null, normalized.map((entry) => ({ ...entry })));
      return;
    }
    const primary = normalized[0];
    cb(null, primary.address, primary.family);
  };
}

/**
 * Проверяет URL на безопасность от SSRF перед серверным запросом
 * и возвращает валидированные IP-адреса для DNS pinning.
 */
async function resolveSafePublicUrl(
  rawUrl,
  dnsLookupFn = dns.lookup,
  { allowedInsecureHttpHosts = new Set() } = {},
) {
  if (typeof rawUrl !== 'string') {
    throw new Error('Invalid URL');
  }
  const trimmed = rawUrl.trim();
  if (!trimmed || trimmed.length > 2048) {
    throw new Error('Invalid URL length');
  }

  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error('Malformed URL');
  }

  if (parsed.username || parsed.password) {
    throw new Error('Credentials in URL are not allowed');
  }

  const host = parsed.hostname.toLowerCase();
  const cleanHost = host.replace(/^\[|\]$/g, '');
  if (!cleanHost || cleanHost === 'localhost' || cleanHost.endsWith('.local') || cleanHost.endsWith('.internal')) {
    throw new Error('Private or local host is not allowed');
  }

  if (parsed.protocol !== 'https:') {
    if (parsed.protocol === 'http:') {
      const allowedHosts = allowedInsecureHttpHosts instanceof Set
        ? allowedInsecureHttpHosts
        : new Set(Array.from(allowedInsecureHttpHosts || []).map((h) => String(h).trim().toLowerCase()));
      if (!allowedHosts.has(cleanHost)) {
        throw new Error('HTTPS is required');
      }
    } else {
      throw new Error('Unsupported URL scheme');
    }
  }

  const ipFamily = net.isIP(cleanHost);
  if (ipFamily) {
    if (isPrivateIp(cleanHost)) {
      throw new Error('Private IP host is not allowed');
    }
    return {
      url: parsed.toString(),
      hostname: cleanHost,
      addresses: [{ address: cleanHost, family: ipFamily }],
    };
  }

  const records = await dnsLookupFn(cleanHost, { all: true });
  const list = Array.isArray(records) ? records : [records];
  if (list.length === 0) {
    throw new Error('DNS lookup returned no addresses');
  }
  const validatedAddresses = [];
  for (const entry of list) {
    if (!entry?.address || isPrivateIp(entry.address)) {
      throw new Error('Host resolves to private IP address');
    }
    const family = entry.family === 6 || net.isIPv6(entry.address) ? 6 : 4;
    validatedAddresses.push({ address: entry.address, family });
  }

  return {
    url: parsed.toString(),
    hostname: cleanHost,
    addresses: validatedAddresses,
  };
}

/** Обратно совместимая обёртка над [resolveSafePublicUrl], возвращающая строку URL. */
async function assertSafePublicUrl(
  rawUrl,
  dnsLookupFn = dns.lookup,
  { allowedInsecureHttpHosts = new Set() } = {},
) {
  const resolved = await resolveSafePublicUrl(rawUrl, dnsLookupFn, {
    allowedInsecureHttpHosts,
  });
  return resolved.url;
}

function decodeHtmlBuffer(bytes, contentType = '') {
  const ctLower = String(contentType || '').toLowerCase();
  const head = Buffer.from(bytes.slice(0, 2048)).toString('latin1').toLowerCase();
  const isCp1251 =
    ctLower.includes('windows-1251') ||
    ctLower.includes('cp1251') ||
    /charset\s*=\s*["']?(?:windows-1251|cp1251)\b/.test(head);

  const decoder = new TextDecoder(isCp1251 ? 'windows-1251' : 'utf-8', {
    fatal: false,
  });
  return decoder.decode(bytes);
}

/**
 * Выполняет HTTP/HTTPS-запрос с жёстко закреплённым IP из [pinnedAddresses],
 * сохраняя TLS SNI и проверку сертификата по исходному hostname.
 */
function pinnedHttpFetch(
  targetUrl,
  init = {},
  pinnedAddresses = [],
  { httpModule = http, httpsModule = https } = {},
) {
  const parsed = new URL(targetUrl);
  const isHttps = parsed.protocol === 'https:';
  const transport = isHttps ? httpsModule : httpModule;
  const cleanHost = parsed.hostname.replace(/^\[|\]$/g, '');
  const lookup = createPinnedLookup(pinnedAddresses);

  return new Promise((resolve, reject) => {
    const signal = init.signal;
    if (signal?.aborted) {
      reject(signal.reason || new Error('Aborted'));
      return;
    }

    const requestOptions = {
      protocol: parsed.protocol,
      hostname: cleanHost,
      port: parsed.port || (isHttps ? 443 : 80),
      path: `${parsed.pathname}${parsed.search}`,
      method: init.method || 'GET',
      headers: init.headers || {},
      lookup,
      ...(isHttps && !net.isIP(cleanHost) ? { servername: cleanHost } : {}),
    };

    let activeRes = null;
    let settled = false;

    const onAbort = () => {
      const reason = signal?.reason || new Error('Request aborted');
      req.destroy(reason);
      if (activeRes && !activeRes.destroyed) {
        activeRes.destroy(reason);
      }
      if (!settled) {
        settled = true;
        reject(reason);
      }
    };

    const cleanupAbortListener = () => {
      if (signal && typeof signal.removeEventListener === 'function') {
        signal.removeEventListener('abort', onAbort);
      }
    };

    const req = transport.request(requestOptions, (res) => {
      if (signal?.aborted) {
        const reason = signal.reason || new Error('Request aborted');
        res.destroy(reason);
        cleanupAbortListener();
        if (!settled) {
          settled = true;
          reject(reason);
        }
        return;
      }

      activeRes = res;
      res.once('end', cleanupAbortListener);
      res.once('close', cleanupAbortListener);
      res.once('error', cleanupAbortListener);

      const status = res.statusCode || 0;
      const headers = new Headers();
      for (const [key, val] of Object.entries(res.headers || {})) {
        if (Array.isArray(val)) {
          for (const item of val) {
            headers.append(key, String(item));
          }
        } else if (val !== undefined) {
          headers.set(key, String(val));
        }
      }
      const webBody = Readable.toWeb(res);
      settled = true;
      resolve({
        ok: status >= 200 && status < 300,
        status,
        headers,
        body: webBody,
        async text() {
          const chunks = [];
          for await (const chunk of res) {
            chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
          }
          return Buffer.concat(chunks).toString('utf8');
        },
      });
    });

    if (signal && typeof signal.addEventListener === 'function') {
      signal.addEventListener('abort', onAbort, { once: true });
    }

    req.on('error', (err) => {
      cleanupAbortListener();
      if (!settled) {
        settled = true;
        reject(err);
      }
    });

    req.end();
  });
}

/** Загружает HTML публичной страницы с ручной проверкой всех редиректов от SSRF и DNS pinning. */
async function fetchSafeUrlHtml(
  rawUrl,
  {
    fetchFn,
    dnsLookupFn = dns.lookup,
    maxRedirects = 3,
    allowedInsecureHttpHosts = new Set(),
  } = {},
) {
  const urlPolicy = { allowedInsecureHttpHosts };
  let resolved = await resolveSafePublicUrl(rawUrl, dnsLookupFn, urlPolicy);

  for (let hop = 0; hop <= maxRedirects; hop += 1) {
    const requestInit = {
      method: 'GET',
      redirect: 'manual',
      signal: AbortSignal.timeout(10000),
      headers: {
        'User-Agent':
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1',
        Accept: 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
      },
    };
    const resp = typeof fetchFn === 'function'
      ? await fetchFn(resolved.url, {
          ...requestInit,
          pinnedAddress: resolved.addresses[0]?.address,
          pinnedAddresses: resolved.addresses,
        })
      : await pinnedHttpFetch(resolved.url, requestInit, resolved.addresses);

    if (resp.status >= 300 && resp.status < 400) {
      await resp.body?.cancel?.().catch(() => {});
      const location = resp.headers?.get?.('location');
      if (!location || hop === maxRedirects) {
        throw new Error('Too many redirects');
      }
      const nextUrl = new URL(location, resolved.url).toString();
      resolved = await resolveSafePublicUrl(nextUrl, dnsLookupFn, urlPolicy);
      continue;
    }

    if (!resp.ok) {
      await resp.body?.cancel?.().catch(() => {});
      const err = new Error(`HTTP ${resp.status}`);
      err.httpStatus = resp.status;
      if (BLOCKED_HTTP_STATUSES.has(resp.status)) {
        err.code = 'site-blocked';
      }
      throw err;
    }

    let rawBytes;
    if (resp.body && typeof resp.body.getReader === 'function') {
      const reader = resp.body.getReader();
      const chunks = [];
      let total = 0;
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        if (value) {
          const remaining = MAX_HTML_BYTES - total;
          if (remaining <= 0) {
            await reader.cancel().catch(() => {});
            break;
          }
          const slice = value.byteLength > remaining ? value.subarray(0, remaining) : value;
          chunks.push(Buffer.from(slice));
          total += slice.byteLength;
          if (total >= MAX_HTML_BYTES) {
            await reader.cancel().catch(() => {});
            break;
          }
        }
      }
      rawBytes = Buffer.concat(chunks);
    } else {
      const text = await resp.text();
      rawBytes = Buffer.from(text, 'utf8').subarray(0, MAX_HTML_BYTES);
    }

    const contentType = resp.headers?.get?.('content-type') || '';
    return decodeHtmlBuffer(rawBytes, contentType);
  }

  throw new Error('Failed to fetch URL');
}

function findRecipeNode(node) {
  if (!node || typeof node !== 'object') return null;
  if (Array.isArray(node)) {
    for (const item of node) {
      const found = findRecipeNode(item);
      if (found) return found;
    }
    return null;
  }

  const typeField = node['@type'];
  const isRecipe = Array.isArray(typeField)
    ? typeField.some((t) => String(t).toLowerCase().endsWith('recipe'))
    : String(typeField || '').toLowerCase().endsWith('recipe');

  if (isRecipe && (node.recipeIngredient || node.ingredients)) {
    return node;
  }

  if (node['@graph']) {
    const found = findRecipeNode(node['@graph']);
    if (found) return found;
  }

  for (const val of Object.values(node)) {
    if (val && typeof val === 'object') {
      const found = findRecipeNode(val);
      if (found) return found;
    }
  }
  return null;
}

/** Извлекает структурированный блок Schema.org Recipe JSON-LD из HTML, если он есть. */
function extractJsonLdRecipe(html) {
  if (typeof html !== 'string' || !html) return null;
  const scriptRe =
    /<script[^>]*type\s*=\s*["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi;
  let match;
  while ((match = scriptRe.exec(html)) !== null) {
    const raw = (match[1] || '').trim();
    if (!raw) continue;
    try {
      const decoded = JSON.parse(raw);
      const recipe = findRecipeNode(decoded);
      if (!recipe) continue;
      const list = recipe.recipeIngredient || recipe.ingredients;
      if (!Array.isArray(list) || list.length === 0) continue;
      return {
        name: typeof recipe.name === 'string' ? recipe.name.trim() : '',
        ingredients: list
          .map((item) =>
            typeof item === 'string'
              ? item.trim()
              : typeof item?.name === 'string'
                ? item.name.trim()
                : '',
          )
          .filter(Boolean),
      };
    } catch {
      // ignore malformed ld+json block
    }
  }
  return null;
}

/** Очищает HTML до компактного текста рецепта для передачи в LLM. */
function htmlToCleanText(html) {
  if (typeof html !== 'string' || !html) return '';
  const cleaned = html
    .replace(/<(script|style|noscript|nav|header|footer|aside)\b[^>]*>[\s\S]*?<\/\1>/gi, '\n')
    .replace(/<br\s*\/?>/gi, '\n')
    .replace(/<\/(?:li|p|tr|div|h[1-6]|dt|dd|section|article)>/gi, '\n')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&mdash;/gi, '—')
    .replace(/&ndash;/gi, '–')
    .replace(/[ \t]+/g, ' ')
    .replace(/\n{2,}/g, '\n')
    .trim();
  return cleaned.slice(0, 10000);
}

/** Санитизирует JSON от Gemini AI под строгий контракт клиента и лимиты Firestore. */
function sanitizeParsedRecipePayload(raw, fallbackTitle = 'Recipe') {
  if (!raw || typeof raw !== 'object') {
    throw new Error('Malformed AI recipe response');
  }

  let title = String(raw.title || '')
    .replace(/\s+/g, ' ')
    .trim();
  if (!title) {
    title = fallbackTitle;
  }
  if (title.length > MAX_LIST_TITLE_LENGTH) {
    const slice = title.slice(0, MAX_LIST_TITLE_LENGTH).trim();
    const spaceIdx = slice.lastIndexOf(' ');
    title = spaceIdx >= 10 ? slice.slice(0, spaceIdx).trim() : slice;
  }

  const rawIcon = String(raw.icon || '').trim();
  const icon = ALLOWED_LIST_ICONS.includes(rawIcon) ? rawIcon : 'meat';

  const rawIngredients = Array.isArray(raw.ingredients) ? raw.ingredients : [];
  const ingredients = [];
  const seen = new Set();

  for (const item of rawIngredients) {
    if (ingredients.length >= 80) break;
    if (!item || typeof item !== 'object') continue;
    const name = String(item.name || '')
      .replace(/\s+/g, ' ')
      .trim()
      .slice(0, 200);
    if (name.length < 2) continue;

    const norm = name.toLowerCase().replace(/ё/g, 'е');
    if (seen.has(norm)) continue;
    seen.add(norm);

    const numQty = Number(item.quantity);
    const quantity = Number.isFinite(numQty)
      ? Math.min(999, Math.max(1, Math.round(numQty)))
      : 1;

    const rawNote =
      typeof item.note === 'string'
        ? item.note.replace(/\s+/g, ' ').trim().slice(0, 500)
        : '';

    ingredients.push({
      name,
      quantity,
      note: rawNote || null,
    });
  }

  if (ingredients.length === 0) {
    throw new Error('No ingredients extracted');
  }

  return { title, icon, ingredients };
}

/** Вызывает Gemini REST API со строгой JSON-схемой разбора рецепта. */
async function callGeminiRecipeParser({
  apiKey,
  model = 'gemini-2.5-flash-lite',
  content,
  locale = 'en',
  fetchFn = fetch,
}) {
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY not configured');
  }

  const cleanContent = String(content || '').trim().slice(0, 10000);
  if (!cleanContent) {
    throw new Error('Empty recipe content');
  }

  const fallbackTitle = locale === 'ru' ? 'Рецепт' : 'Recipe';
  const prompt = [
    'You are an assistant for a family grocery shopping app.',
    'Extract all ingredients needed to buy for the recipe below.',
    'Rules:',
    '- Return a concise dish title (at most 24 characters) in the language of the recipe.',
    `- Choose the best matching list icon from: ${ALLOWED_LIST_ICONS.join(', ')}.`,
    '- Put clean standardized grocery product names in nominative case in `name` (e.g. "Куриное филе", "Помидоры", "Flour"), capitalized cleanly.',
    '- For countable items (eggs, onions, cloves, cans, packs, pieces), put the integer count in `quantity` and omit redundant "pcs"/"шт" from `note`.',
    '- For weight/volume/taste amounts (grams, kg, ml, liters, cups, tbsp, tsp, "по вкусу"/"to taste"), set `quantity` to 1 and put the concise measurement in `note` (e.g. "500 г", "2 tbsp").',
    '- Ignore cooking instructions, oven temperatures, timings, and section titles unless an item is actually needed for cooking.',
    '- Deduplicate identical ingredients.',
    '',
    'Recipe input:',
    cleanContent,
  ].join('\n');

  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const response = await fetchFn(url, {
    method: 'POST',
    signal: AbortSignal.timeout(15000),
    headers: {
      'Content-Type': 'application/json',
      'x-goog-api-key': apiKey,
    },
    body: JSON.stringify({
      contents: [
        {
          parts: [{ text: prompt }],
        },
      ],
      generationConfig: {
        temperature: 0.1,
        responseMimeType: 'application/json',
        responseSchema: {
          type: 'OBJECT',
          properties: {
            title: { type: 'STRING' },
            icon: { type: 'STRING', enum: ALLOWED_LIST_ICONS },
            ingredients: {
              type: 'ARRAY',
              items: {
                type: 'OBJECT',
                properties: {
                  name: { type: 'STRING' },
                  quantity: { type: 'INTEGER' },
                  note: { type: 'STRING', nullable: true },
                },
                required: ['name', 'quantity'],
              },
            },
          },
          required: ['title', 'icon', 'ingredients'],
        },
      },
    }),
  });

  if (!response.ok) {
    throw new Error(`Gemini HTTP ${response.status}`);
  }

  const data = await response.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (typeof text !== 'string' || !text.trim()) {
    throw new Error('Empty Gemini response text');
  }

  const decoded = JSON.parse(text);
  return sanitizeParsedRecipePayload(decoded, fallbackTitle);
}

module.exports = {
  MAX_RECIPE_PARSES_PER_HOUR,
  MAX_INPUT_CHARS,
  MAX_HTML_BYTES,
  BLOCKED_HTTP_STATUSES,
  ALLOWED_LIST_ICONS,
  isPrivateIp,
  createPinnedLookup,
  resolveSafePublicUrl,
  assertSafePublicUrl,
  pinnedHttpFetch,
  decodeHtmlBuffer,
  fetchSafeUrlHtml,
  extractJsonLdRecipe,
  htmlToCleanText,
  sanitizeParsedRecipePayload,
  callGeminiRecipeParser,
};
