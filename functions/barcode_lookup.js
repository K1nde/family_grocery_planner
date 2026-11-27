'use strict';

const MAX_BARCODE_LOOKUPS_PER_HOUR = 120;
const KROGER_PROD_BASE_URL = 'https://api.kroger.com/v1';
const KROGER_CERT_BASE_URL = 'https://api-ce.kroger.com/v1';
const WALMART_API_BASE_URL =
  'https://developer.api.walmart.com/api-proxy/service/affil/product/v2/items';

const defaultKrogerTokenCache = {
  accessToken: null,
  expiresAtMs: 0,
  baseUrl: KROGER_PROD_BASE_URL,
};

/**
 * Нормализует и проверяет штрихкод: принимает только цифры (4–32 символа)
 * после удаления пробелов и дефисов.
 */
function normalizeBarcode(raw) {
  if (typeof raw !== 'string') return null;
  const cleaned = raw.replace(/[\s-]+/g, '').trim();
  if (!/^\d{4,32}$/.test(cleaned)) {
    return null;
  }
  return cleaned;
}

function sanitizeHttpUrl(rawUrl) {
  if (typeof rawUrl !== 'string') return null;
  const trimmed = rawUrl.trim();
  if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
    return null;
  }
  return trimmed.startsWith('http://')
    ? `https://${trimmed.slice(7)}`
    : trimmed;
}

function extractKrogerImage(product) {
  const images = product?.images;
  if (!Array.isArray(images)) return null;
  for (const img of images) {
    const sizes = img?.sizes;
    if (!Array.isArray(sizes)) continue;
    for (const sz of sizes) {
      const url = sanitizeHttpUrl(sz?.url);
      if (url) return url;
    }
  }
  return null;
}

async function getKrogerAccessToken({
  clientId,
  clientSecret,
  fetchFn = fetch,
  tokenCache = defaultKrogerTokenCache,
  nowFn = Date.now,
}) {
  if (!clientId || !clientSecret) return null;

  if (tokenCache.accessToken && nowFn() < tokenCache.expiresAtMs) {
    return { accessToken: tokenCache.accessToken, baseUrl: tokenCache.baseUrl };
  }

  const basicAuth = Buffer.from(`${clientId}:${clientSecret}`, 'utf8').toString('base64');
  const firstBase =
    tokenCache.baseUrl === KROGER_CERT_BASE_URL
      ? KROGER_CERT_BASE_URL
      : KROGER_PROD_BASE_URL;
  const secondBase =
    firstBase === KROGER_PROD_BASE_URL
      ? KROGER_CERT_BASE_URL
      : KROGER_PROD_BASE_URL;

  for (const baseUrl of [firstBase, secondBase]) {
    try {
      const response = await fetchFn(`${baseUrl}/connect/oauth2/token`, {
        method: 'POST',
        signal: AbortSignal.timeout(4000),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          Authorization: `Basic ${basicAuth}`,
        },
        body: 'grant_type=client_credentials&scope=product.compact',
      });
      if (!response.ok) continue;

      const data = await response.json();
      if (typeof data?.access_token === 'string' && data.access_token) {
        const expiresIn = Number.isFinite(Number(data.expires_in))
          ? Number(data.expires_in)
          : 1800;
        const safeTtlSec = Math.max(expiresIn - 60, 10);
        tokenCache.accessToken = data.access_token;
        tokenCache.expiresAtMs = nowFn() + safeTtlSec * 1000;
        tokenCache.baseUrl = baseUrl;
        return { accessToken: tokenCache.accessToken, baseUrl };
      }
    } catch (_) {
      // Пробуем резервный endpoint (prod / cert).
    }
  }

  return null;
}

/**
 * Ищет товар в Kroger Products API с серверными OAuth2-ключами.
 */
async function lookupKrogerProduct({
  barcode,
  clientId,
  clientSecret,
  fetchFn = fetch,
  tokenCache = defaultKrogerTokenCache,
  nowFn = Date.now,
}) {
  const cleanCode = normalizeBarcode(barcode);
  const cId = typeof clientId === 'string' ? clientId.trim() : '';
  const cSecret = typeof clientSecret === 'string' ? clientSecret.trim() : '';
  if (!cleanCode || !cId || !cSecret) return null;

  const tokenInfo = await getKrogerAccessToken({
    clientId: cId,
    clientSecret: cSecret,
    fetchFn,
    tokenCache,
    nowFn,
  });
  if (!tokenInfo) return null;

  try {
    const url = `${tokenInfo.baseUrl}/products?filter.term=${encodeURIComponent(cleanCode)}&filter.limit=1`;
    const response = await fetchFn(url, {
      method: 'GET',
      signal: AbortSignal.timeout(5000),
      headers: {
        Accept: 'application/json',
        Authorization: `Bearer ${tokenInfo.accessToken}`,
      },
    });
    if (!response.ok) return null;

    const decoded = await response.json();
    const dataList = decoded?.data;
    if (!Array.isArray(dataList) || dataList.length === 0) return null;

    const product = dataList[0];
    const name = typeof product?.description === 'string'
      ? product.description.trim()
      : '';
    if (!name) return null;

    const brand = typeof product?.brand === 'string' && product.brand.trim()
      ? product.brand.trim()
      : null;
    const category = Array.isArray(product?.categories) && product.categories.length > 0
      ? product.categories.map((entry) => String(entry)).join(', ')
      : null;

    let quantity = null;
    let regularPrice = null;
    let promoPrice = null;
    if (Array.isArray(product?.items) && product.items.length > 0) {
      const firstItem = product.items[0];
      if (typeof firstItem?.size === 'string' && firstItem.size.trim()) {
        quantity = firstItem.size.trim();
      }
      const priceObj = firstItem?.price;
      if (priceObj && typeof priceObj === 'object') {
        const reg = Number(priceObj.regular);
        const promo = Number(priceObj.promo);
        if (Number.isFinite(reg) && reg >= 0) regularPrice = reg;
        if (Number.isFinite(promo) && promo >= 0) promoPrice = promo;
      }
    }

    return {
      barcode: cleanCode,
      name,
      brand,
      quantity,
      suggestedStore: 'kroger',
      estimatedPrice: promoPrice ?? regularPrice,
      imageUrl: extractKrogerImage(product),
      category,
      source: 'Kroger API',
    };
  } catch (_) {
    return null;
  }
}

/**
 * Ищет товар в официальном Walmart API по серверному ключу WM_CONSUMER.ID.
 */
async function lookupWalmartProduct({
  barcode,
  apiKey,
  fetchFn = fetch,
}) {
  const cleanCode = normalizeBarcode(barcode);
  const key = typeof apiKey === 'string' ? apiKey.trim() : '';
  if (!cleanCode || !key) return null;

  try {
    const url = `${WALMART_API_BASE_URL}?upc=${encodeURIComponent(cleanCode)}`;
    const response = await fetchFn(url, {
      method: 'GET',
      signal: AbortSignal.timeout(5000),
      headers: {
        'WM_SEC.KEY_VERSION': '1',
        'WM_CONSUMER.ID': key,
        Accept: 'application/json',
      },
    });
    if (!response.ok) return null;

    const decoded = await response.json();
    const items = decoded?.items;
    if (!Array.isArray(items) || items.length === 0) return null;

    const item = items[0];
    const rawName = item?.name ?? item?.title;
    const name = typeof rawName === 'string' ? rawName.trim() : '';
    if (!name) return null;

    const rawPrice = item?.salePrice ?? item?.price;
    const parsedPrice = Number(rawPrice);
    const estimatedPrice =
      rawPrice !== null &&
      rawPrice !== undefined &&
      Number.isFinite(parsedPrice) &&
      parsedPrice >= 0
        ? parsedPrice
        : null;

    const brand = typeof item?.brandName === 'string' && item.brandName.trim()
      ? item.brandName.trim()
      : null;
    const imageUrl =
      sanitizeHttpUrl(item?.largeImage) ||
      sanitizeHttpUrl(item?.mediumImage) ||
      sanitizeHttpUrl(item?.thumbnailImage);
    const category = typeof item?.categoryNode === 'string' && item.categoryNode.trim()
      ? item.categoryNode.trim()
      : null;

    return {
      barcode: cleanCode,
      name,
      brand,
      quantity: null,
      suggestedStore: 'walmart',
      estimatedPrice,
      imageUrl,
      category,
      source: 'Walmart API',
    };
  } catch (_) {
    return null;
  }
}

module.exports = {
  MAX_BARCODE_LOOKUPS_PER_HOUR,
  KROGER_PROD_BASE_URL,
  KROGER_CERT_BASE_URL,
  WALMART_API_BASE_URL,
  normalizeBarcode,
  lookupKrogerProduct,
  lookupWalmartProduct,
};
