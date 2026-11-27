'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  normalizeBarcode,
  lookupKrogerProduct,
  lookupWalmartProduct,
} = require('../barcode_lookup');

test('normalizeBarcode принимает только числовые коды и отклоняет названия товаров', () => {
  assert.equal(normalizeBarcode('011110-41700 4'), '011110417004');
  assert.equal(normalizeBarcode('078742370033'), '078742370033');
  assert.equal(normalizeBarcode('123'), null);
  assert.equal(normalizeBarcode('Organic Milk'), null);
  assert.equal(normalizeBarcode(''), null);
  assert.equal(normalizeBarcode(null), null);
});

test('lookupKrogerProduct запрашивает OAuth2-токен, кеширует его и разбирает товар', async () => {
  let tokenCalls = 0;
  let productCalls = 0;
  const cache = { accessToken: null, expiresAtMs: 0, baseUrl: '' };

  const fakeFetch = async (url, init) => {
    if (String(url).includes('/connect/oauth2/token')) {
      tokenCalls += 1;
      assert.equal(init.method, 'POST');
      assert.ok(String(init.headers.Authorization).startsWith('Basic '));
      return {
        ok: true,
        status: 200,
        json: async () => ({ access_token: 'mock_kroger_token', expires_in: 1800 }),
      };
    }
    if (String(url).includes('/products?filter.term=')) {
      productCalls += 1;
      assert.equal(init.headers.Authorization, 'Bearer mock_kroger_token');
      return {
        ok: true,
        status: 200,
        json: async () => ({
          data: [
            {
              description: 'Simple Truth Organic Whole Milk',
              brand: 'Simple Truth',
              categories: ['Dairy', 'Milk'],
              items: [
                {
                  size: '1 gal',
                  price: { regular: 4.99, promo: 3.99 },
                },
              ],
              images: [
                {
                  sizes: [{ size: 'large', url: 'http://kroger.com/milk_large.jpg' }],
                },
              ],
            },
          ],
        }),
      };
    }
    return { ok: false, status: 404 };
  };

  const product1 = await lookupKrogerProduct({
    barcode: '011110417004',
    clientId: 'id-1',
    clientSecret: 'secret-1',
    fetchFn: fakeFetch,
    tokenCache: cache,
    nowFn: () => 1_000_000,
  });

  assert.deepEqual(product1, {
    barcode: '011110417004',
    name: 'Simple Truth Organic Whole Milk',
    brand: 'Simple Truth',
    quantity: '1 gal',
    suggestedStore: 'kroger',
    estimatedPrice: 3.99,
    imageUrl: 'https://kroger.com/milk_large.jpg',
    category: 'Dairy, Milk',
    source: 'Kroger API',
  });

  const product2 = await lookupKrogerProduct({
    barcode: '011110417004',
    clientId: 'id-1',
    clientSecret: 'secret-1',
    fetchFn: fakeFetch,
    tokenCache: cache,
    nowFn: () => 1_001_000,
  });

  assert.equal(product2.name, 'Simple Truth Organic Whole Milk');
  assert.equal(tokenCalls, 1);
  assert.equal(productCalls, 2);

  const emptySecretsResult = await lookupKrogerProduct({
    barcode: '011110417004',
    clientId: '',
    clientSecret: '',
    fetchFn: fakeFetch,
    tokenCache: cache,
  });
  assert.equal(emptySecretsResult, null);
});

test('lookupWalmartProduct отправляет WM_CONSUMER.ID и парсит ответ Walmart API', async () => {
  const fakeFetch = async (url, init) => {
    assert.ok(String(url).includes('upc=078742351864'));
    assert.equal(init.headers['WM_CONSUMER.ID'], 'wm-secret-key');
    return {
      ok: true,
      status: 200,
      json: async () => ({
        items: [
          {
            name: 'Great Value Whole Vitamin D Milk, Gallon',
            salePrice: 3.86,
            brandName: 'Great Value',
            largeImage: 'https://walmart.com/milk.jpg',
            categoryNode: 'Food/Dairy',
          },
        ],
      }),
    };
  };

  const product = await lookupWalmartProduct({
    barcode: '078742351864',
    apiKey: 'wm-secret-key',
    fetchFn: fakeFetch,
  });

  assert.deepEqual(product, {
    barcode: '078742351864',
    name: 'Great Value Whole Vitamin D Milk, Gallon',
    brand: 'Great Value',
    quantity: null,
    suggestedStore: 'walmart',
    estimatedPrice: 3.86,
    imageUrl: 'https://walmart.com/milk.jpg',
    category: 'Food/Dairy',
    source: 'Walmart API',
  });

  const noKey = await lookupWalmartProduct({
    barcode: '078742351864',
    apiKey: '',
    fetchFn: fakeFetch,
  });
  assert.equal(noKey, null);
});
