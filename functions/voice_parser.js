'use strict';

const MAX_VOICE_PARSES_PER_HOUR = 60;
const MAX_VOICE_TRANSCRIPT_CHARS = 600;
const MAX_VOICE_ITEMS = 20;

const ALLOWED_STORES = new Set(['walmart', 'kroger', 'other']);

function normalizeStore(rawStore) {
  const lower = typeof rawStore === 'string' ? rawStore.trim().toLowerCase() : '';
  if (ALLOWED_STORES.has(lower)) return lower;
  if (lower.includes('kroger') || lower.includes('крогер')) return 'kroger';
  if (lower.includes('other') || lower.includes('друг')) return 'other';
  return 'walmart';
}

/**
 * Санитизирует и ограничивает массив товаров, распознанных Gemini из голосовой фразы.
 */
function sanitizeVoiceItemsPayload(rawPayload, rawTranscript) {
  const rawList = Array.isArray(rawPayload)
    ? rawPayload
    : rawPayload && typeof rawPayload === 'object'
      ? [rawPayload]
      : [];

  const transcript = String(rawTranscript || '').trim().slice(0, MAX_VOICE_TRANSCRIPT_CHARS);
  const sanitized = [];

  for (const entry of rawList) {
    if (sanitized.length >= MAX_VOICE_ITEMS) break;
    if (!entry || typeof entry !== 'object') continue;

    const rawName = typeof entry.name === 'string' ? entry.name.trim() : '';
    if (!rawName) continue;
    const name = rawName.slice(0, 60).trim();
    if (!name) continue;

    const rawQty = Number.parseInt(String(entry.quantity ?? 1), 10);
    const quantity = Number.isFinite(rawQty) ? Math.min(Math.max(rawQty, 1), 9999) : 1;

    const rawUnit = typeof entry.unit === 'string' ? entry.unit.trim() : '';
    const unit = rawUnit ? rawUnit.slice(0, 16).trim() : null;

    const rawPrice = entry.estimatedPrice ?? entry.price;
    const numPrice = Number(rawPrice);
    const estimatedPrice =
      rawPrice !== null &&
      rawPrice !== undefined &&
      rawPrice !== '' &&
      Number.isFinite(numPrice) &&
      numPrice > 0 &&
      numPrice <= 1_000_000
        ? Math.round(numPrice * 100) / 100
        : null;

    const rawNote = typeof entry.note === 'string' ? entry.note.trim() : '';
    const note = rawNote ? rawNote.slice(0, 80).trim() : null;

    sanitized.push({
      name,
      quantity,
      unit,
      estimatedPrice,
      store: normalizeStore(entry.store),
      note,
      rawTranscript: transcript,
      confidence: 0.99,
      isAiParsed: true,
    });
  }

  return sanitized;
}

/**
 * Разбирает голосовую/текстовую фразу с товарами через Gemini REST API.
 * Ключ передаётся только в заголовке `x-goog-api-key` на сервере.
 */
async function callGeminiVoiceParser({
  apiKey,
  model = 'gemini-2.5-flash-lite',
  transcript,
  locale = 'ru',
  fetchFn = fetch,
}) {
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY not configured');
  }

  const cleanTranscript = String(transcript || '')
    .trim()
    .slice(0, MAX_VOICE_TRANSCRIPT_CHARS);
  if (!cleanTranscript) {
    throw new Error('Empty transcript');
  }

  const langHint = locale === 'ru' ? 'Russian or English (keep input language)' : 'English or Russian (keep input language)';
  const prompt = [
    'You are an expert grocery shopping list parser.',
    `Extract structured grocery items from this voice transcript (${langHint}):`,
    cleanTranscript,
    'Rules:',
    '- A user may dictate one or multiple items separated by commas, conjunctions, or spoken continuously.',
    '- Put clean capitalized product name in nominative case in `name` (max 60 chars).',
    '- `quantity`: integer >= 1 (default 1).',
    '- `unit`: concise unit string (e.g. шт, кг, л, пач, pack, kg, oz) or null.',
    '- `estimatedPrice`: positive number if spoken, else null.',
    '- `store`: "walmart", "kroger", or "other" (default "walmart").',
    '- `note`: short attribute like fat %, brand, fresh, organic, or null.',
  ].join('\n');

  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const response = await fetchFn(url, {
    method: 'POST',
    signal: AbortSignal.timeout(10000),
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
          type: 'ARRAY',
          items: {
            type: 'OBJECT',
            properties: {
              name: { type: 'STRING' },
              quantity: { type: 'INTEGER' },
              unit: { type: 'STRING', nullable: true },
              estimatedPrice: { type: 'NUMBER', nullable: true },
              store: { type: 'STRING', enum: ['walmart', 'kroger', 'other'] },
              note: { type: 'STRING', nullable: true },
            },
            required: ['name', 'quantity', 'store'],
          },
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
  const items = sanitizeVoiceItemsPayload(decoded, cleanTranscript);
  if (items.length === 0) {
    throw new Error('No voice items extracted');
  }

  return { items };
}

module.exports = {
  MAX_VOICE_PARSES_PER_HOUR,
  MAX_VOICE_TRANSCRIPT_CHARS,
  MAX_VOICE_ITEMS,
  sanitizeVoiceItemsPayload,
  callGeminiVoiceParser,
};
