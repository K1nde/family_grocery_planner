'use strict';

const MAX_RECEIPT_SCANS_PER_HOUR = 30;
const MAX_RECEIPT_IMAGE_BASE64_CHARS = 5_600_000;
const MAX_RECEIPT_ITEMS = 60;
const ALLOWED_RECEIPT_MIME_TYPES = new Set([
  'image/jpeg',
  'image/png',
  'image/webp',
]);

/**
 * Normalizes and caps raw receipt OCR JSON returned by Gemini.
 */
function sanitizeReceiptPayload(rawPayload) {
  const payload =
    rawPayload && typeof rawPayload === 'object' ? rawPayload : {};
  const rawItems = Array.isArray(payload.items) ? payload.items : [];
  const items = [];

  for (const entry of rawItems) {
    if (items.length >= MAX_RECEIPT_ITEMS) break;
    if (!entry || typeof entry !== 'object') continue;

    const rawName = typeof entry.name === 'string' ? entry.name.trim() : '';
    if (!rawName) continue;
    const name = rawName.slice(0, 64).trim();
    if (!name) continue;

    const rawQty = Number.parseInt(String(entry.quantity ?? 1), 10);
    const quantity = Number.isFinite(rawQty)
      ? Math.min(Math.max(rawQty, 1), 999)
      : 1;

    const parseMoney = (val) => {
      if (val === null || val === undefined || val === '') return null;
      const n = Number(val);
      if (!Number.isFinite(n) || n <= 0 || n > 1_000_000) return null;
      return Math.round(n * 100) / 100;
    };

    let unitPrice = parseMoney(entry.unitPrice);
    const totalPrice = parseMoney(entry.totalPrice ?? entry.price);
    if (unitPrice === null && totalPrice !== null) {
      unitPrice = Math.round((totalPrice / quantity) * 100) / 100;
    }

    const rawNote = typeof entry.note === 'string' ? entry.note.trim() : '';
    const note = rawNote ? rawNote.slice(0, 80).trim() : null;

    items.push({
      name,
      quantity,
      unitPrice,
      totalPrice: totalPrice ?? (unitPrice !== null ? Math.round(unitPrice * quantity * 100) / 100 : null),
      note,
    });
  }

  const rawStore =
    typeof payload.storeName === 'string' ? payload.storeName.trim() : '';
  const rawCurrency =
    typeof payload.currency === 'string'
      ? payload.currency.trim().toUpperCase()
      : '';
  const totalRaw = Number(payload.total);
  const total =
    payload.total !== null &&
    payload.total !== undefined &&
    payload.total !== '' &&
    Number.isFinite(totalRaw) &&
    totalRaw > 0 &&
    totalRaw <= 10_000_000
      ? Math.round(totalRaw * 100) / 100
      : null;

  return {
    storeName: rawStore ? rawStore.slice(0, 60) : null,
    currency: /^[A-Z]{3}$/.test(rawCurrency) ? rawCurrency : null,
    total,
    items,
  };
}

/**
 * Recognizes store receipt items and prices via Gemini Vision REST API.
 */
async function callGeminiReceiptOcr({
  apiKey,
  model = 'gemini-2.5-flash-lite',
  imageBase64,
  mimeType = 'image/jpeg',
  locale = 'ru',
  fetchFn = fetch,
}) {
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY not configured');
  }

  const cleanBase64 = String(imageBase64 || '').trim();
  if (!cleanBase64 || cleanBase64.length > MAX_RECEIPT_IMAGE_BASE64_CHARS) {
    throw new Error('Invalid receipt image payload');
  }
  if (!ALLOWED_RECEIPT_MIME_TYPES.has(mimeType)) {
    throw new Error(`Unsupported MIME type: ${mimeType}`);
  }

  const langHint =
    locale === 'ru'
      ? 'Keep product names readable in Russian or English as printed on receipt, cleaning abbreviations'
      : 'Keep product names readable in the receipt language, expanding truncated store codes';

  const prompt = [
    'You are an accurate grocery receipt OCR parser.',
    `Extract purchased line items, quantities, prices, store name, currency, and grand total (${langHint}).`,
    'Rules:',
    '- Ignore tax summaries, discounts total lines, loyalty numbers, and payment card lines unless they belong to a single item.',
    '- Normalize each product `name` cleanly (max 64 chars).',
    '- `quantity`: integer >= 1 (default 1).',
    '- `unitPrice`: per-unit price if printed or computable, else null.',
    '- `totalPrice`: line item total price, else null.',
    '- `storeName`: store brand name if visible, else null.',
    '- `currency`: 3-letter ISO currency code (e.g. USD, EUR, RUB) if clear, else null.',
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
          parts: [
            { text: prompt },
            {
              inline_data: {
                mime_type: mimeType,
                data: cleanBase64,
              },
            },
          ],
        },
      ],
      generationConfig: {
        temperature: 0.1,
        responseMimeType: 'application/json',
        responseSchema: {
          type: 'OBJECT',
          properties: {
            storeName: { type: 'STRING', nullable: true },
            currency: { type: 'STRING', nullable: true },
            total: { type: 'NUMBER', nullable: true },
            items: {
              type: 'ARRAY',
              items: {
                type: 'OBJECT',
                properties: {
                  name: { type: 'STRING' },
                  quantity: { type: 'INTEGER' },
                  unitPrice: { type: 'NUMBER', nullable: true },
                  totalPrice: { type: 'NUMBER', nullable: true },
                  note: { type: 'STRING', nullable: true },
                },
                required: ['name', 'quantity'],
              },
            },
          },
          required: ['items'],
        },
      },
    }),
  });

  if (!response.ok) {
    throw new Error(`Gemini HTTP ${response.status}`);
  }

  const data = await response.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) {
    throw new Error('Gemini returned empty receipt response');
  }

  return sanitizeReceiptPayload(JSON.parse(text));
}

module.exports = {
  MAX_RECEIPT_SCANS_PER_HOUR,
  MAX_RECEIPT_IMAGE_BASE64_CHARS,
  MAX_RECEIPT_ITEMS,
  ALLOWED_RECEIPT_MIME_TYPES,
  sanitizeReceiptPayload,
  callGeminiReceiptOcr,
};
