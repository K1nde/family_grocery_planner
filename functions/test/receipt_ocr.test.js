'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  MAX_RECEIPT_IMAGE_BASE64_CHARS,
  sanitizeReceiptPayload,
  callGeminiReceiptOcr,
} = require('../receipt_ocr');

test('sanitizeReceiptPayload нормализует позиции, вычисляет unitPrice и обрезает невалидные значения', () => {
  const result = sanitizeReceiptPayload({
    storeName: '  Walmart Supercenter  ',
    currency: 'usd',
    total: 12.487,
    items: [
      {
        name: '  Whole Milk  ',
        quantity: 2,
        totalPrice: 7.5,
        note: 'Organic',
      },
      {
        name: '',
        quantity: 1,
        unitPrice: 3.0,
      },
      {
        name: 'Eggs',
        quantity: 0,
        unitPrice: -5,
        totalPrice: 'not-a-number',
      },
    ],
  });

  assert.equal(result.storeName, 'Walmart Supercenter');
  assert.equal(result.currency, 'USD');
  assert.equal(result.total, 12.49);
  assert.equal(result.items.length, 2);
  assert.deepEqual(result.items[0], {
    name: 'Whole Milk',
    quantity: 2,
    unitPrice: 3.75,
    totalPrice: 7.5,
    note: 'Organic',
  });
  assert.deepEqual(result.items[1], {
    name: 'Eggs',
    quantity: 1,
    unitPrice: null,
    totalPrice: null,
    note: null,
  });
});

test('callGeminiReceiptOcr валидирует payload и передаёт ключ через заголовок x-goog-api-key', async () => {
  await assert.rejects(
    () =>
      callGeminiReceiptOcr({
        apiKey: 'secret',
        imageBase64: 'abc',
        mimeType: 'application/pdf',
      }),
    /Unsupported MIME type/,
  );

  await assert.rejects(
    () =>
      callGeminiReceiptOcr({
        apiKey: 'secret',
        imageBase64: 'a'.repeat(MAX_RECEIPT_IMAGE_BASE64_CHARS + 1),
        mimeType: 'image/jpeg',
      }),
    /Invalid receipt image payload/,
  );

  let capturedUrl = '';
  let capturedHeaders = null;
  let capturedBody = null;

  const parsed = await callGeminiReceiptOcr({
    apiKey: 'gemini-ocr-secret',
    model: 'gemini-2.5-flash-lite',
    imageBase64: 'ZmFrZS1pbWFnZQ==',
    mimeType: 'image/png',
    locale: 'ru',
    fetchFn: async (url, init) => {
      capturedUrl = url;
      capturedHeaders = init.headers;
      capturedBody = JSON.parse(init.body);
      return {
        ok: true,
        status: 200,
        json: async () => ({
          candidates: [
            {
              content: {
                parts: [
                  {
                    text: JSON.stringify({
                      storeName: 'Лента',
                      currency: 'RUB',
                      total: 320,
                      items: [
                        {
                          name: 'Молоко 3.2%',
                          quantity: 2,
                          unitPrice: 110,
                          totalPrice: 220,
                        },
                        {
                          name: 'Хлеб',
                          quantity: 1,
                          totalPrice: 100,
                        },
                      ],
                    }),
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
  assert.equal(capturedHeaders['x-goog-api-key'], 'gemini-ocr-secret');
  assert.equal(
    capturedBody.contents[0].parts[1].inline_data.mime_type,
    'image/png',
  );
  assert.equal(parsed.storeName, 'Лента');
  assert.equal(parsed.items.length, 2);
  assert.equal(parsed.items[1].unitPrice, 100);
});
