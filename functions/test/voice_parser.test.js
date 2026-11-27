'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  sanitizeVoiceItemsPayload,
  callGeminiVoiceParser,
} = require('../voice_parser');

test('sanitizeVoiceItemsPayload ограничивает поля, отбрасывает пустые элементы и ставит store', () => {
  const items = sanitizeVoiceItemsPayload(
    [
      {
        name: '  Молоко  ',
        quantity: 0,
        unit: 'пач',
        estimatedPrice: 85.5,
        store: 'Kroger',
        note: '3.2%',
      },
      {
        name: '',
        quantity: 2,
        store: 'walmart',
      },
      {
        name: 'Хлеб',
        quantity: 10000,
        estimatedPrice: -10,
        store: 'other',
      },
    ],
    'молоко и хлеб',
  );

  assert.equal(items.length, 2);
  assert.deepEqual(items[0], {
    name: 'Молоко',
    quantity: 1,
    unit: 'пач',
    estimatedPrice: 85.5,
    store: 'kroger',
    note: '3.2%',
    rawTranscript: 'молоко и хлеб',
    confidence: 0.99,
    isAiParsed: true,
  });
  assert.equal(items[1].quantity, 9999);
  assert.equal(items[1].estimatedPrice, null);
  assert.equal(items[1].store, 'other');
});

test('callGeminiVoiceParser передаёт ключ только в заголовке x-goog-api-key и парсит массив', async () => {
  let capturedUrl = '';
  let capturedHeaders = null;

  const result = await callGeminiVoiceParser({
    apiKey: 'gemini-secret-xyz',
    model: 'gemini-2.5-flash-lite',
    transcript: 'две пачки молока за 85 рублей в волмарт',
    locale: 'ru',
    fetchFn: async (url, init) => {
      capturedUrl = url;
      capturedHeaders = init.headers;
      return {
        ok: true,
        status: 200,
        json: async () => ({
          candidates: [
            {
              content: {
                parts: [
                  {
                    text: JSON.stringify([
                      {
                        name: 'Молоко',
                        quantity: 2,
                        unit: 'пач',
                        estimatedPrice: 85,
                        store: 'walmart',
                        note: null,
                      },
                    ]),
                  },
                ],
              },
            },
          ],
        }),
      };
    },
  });

  assert.equal(capturedUrl.includes('key='), false);
  assert.equal(capturedHeaders['x-goog-api-key'], 'gemini-secret-xyz');
  assert.equal(result.items.length, 1);
  assert.equal(result.items[0].name, 'Молоко');
  assert.equal(result.items[0].quantity, 2);
  assert.equal(result.items[0].isAiParsed, true);
});
