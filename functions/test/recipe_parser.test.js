'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');

const {
  BLOCKED_HTTP_STATUSES,
  isPrivateIp,
  createPinnedLookup,
  resolveSafePublicUrl,
  assertSafePublicUrl,
  pinnedHttpFetch,
  fetchSafeUrlHtml,
  extractJsonLdRecipe,
  htmlToCleanText,
  sanitizeParsedRecipePayload,
  callGeminiRecipeParser,
} = require('../recipe_parser');

test('isPrivateIp блокирует loopback, приватные и link-local адреса', () => {
  assert.equal(isPrivateIp('127.0.0.1'), true);
  assert.equal(isPrivateIp('10.0.0.5'), true);
  assert.equal(isPrivateIp('172.16.4.1'), true);
  assert.equal(isPrivateIp('192.168.1.10'), true);
  assert.equal(isPrivateIp('169.254.169.254'), true);
  assert.equal(isPrivateIp('::1'), true);
  assert.equal(isPrivateIp('::ffff:127.0.0.1'), true);
  assert.equal(isPrivateIp('fe80::1'), true);

  assert.equal(isPrivateIp('8.8.8.8'), false);
  assert.equal(isPrivateIp('93.184.216.34'), false);
  assert.equal(isPrivateIp('2606:2800:220:1:248:1893:25c8:1946'), false);
});

test('assertSafePublicUrl отклоняет локальные домены, приватный DNS и HTTP без явного исключения', async () => {
  const publicDns = async () => [{ address: '93.184.216.34', family: 4 }];
  await assert.rejects(() => assertSafePublicUrl('ftp://example.com/recipe'));
  await assert.rejects(() => assertSafePublicUrl('http://localhost/recipe'));
  await assert.rejects(() => assertSafePublicUrl('http://127.0.0.1/recipe'));
  await assert.rejects(
    () => assertSafePublicUrl('http://eda.ru/recepty/test', publicDns),
    /HTTPS is required/,
  );
  await assert.rejects(() =>
    assertSafePublicUrl('https://internal.example.com/r', async () => [
      { address: '10.20.30.40', family: 4 },
    ]),
  );

  const allowedHttp = await assertSafePublicUrl('http://eda.ru/recepty/test', publicDns, {
    allowedInsecureHttpHosts: new Set(['eda.ru']),
  });
  assert.equal(allowedHttp, 'http://eda.ru/recepty/test');

  const ok = await assertSafePublicUrl('https://eda.ru/recepty/test', publicDns);
  assert.equal(ok, 'https://eda.ru/recepty/test');
});

test('extractJsonLdRecipe достаёт Recipe из @graph', () => {
  const html = `
    <html><head>
      <script type="application/ld+json">
        {"@context":"https://schema.org","@graph":[{"@type":"WebPage"},{"@type":["Recipe"],"name":"Борщ домашний","recipeIngredient":["Говядина — 500 г","Свёкла — 2 шт"]}]}
      </script>
    </head><body></body></html>
  `;
  const recipe = extractJsonLdRecipe(html);
  assert.equal(recipe.name, 'Борщ домашний');
  assert.deepEqual(recipe.ingredients, ['Говядина — 500 г', 'Свёкла — 2 шт']);
});

test('htmlToCleanText удаляет скрипты и сохраняет читаемый текст', () => {
  const html = `
    <html><head><style>.a{}</style></head>
    <body><nav>Меню</nav><h1>Оладьи</h1><script>alert(1)</script><ul><li>Кефир 250 мл</li><li>Яйца 2 шт</li></ul></body></html>
  `;
  const text = htmlToCleanText(html);
  assert.equal(text.includes('alert'), false);
  assert.equal(text.includes('Меню'), false);
  assert.equal(text.includes('Оладьи'), true);
  assert.equal(text.includes('Кефир 250 мл'), true);
});

test('sanitizeParsedRecipePayload ограничивает поля, дедуплицирует и валидирует иконки', () => {
  const clean = sanitizeParsedRecipePayload(
    {
      title: '   Очень длинное название прекрасного блюда с сайта   ',
      icon: 'unknown_icon',
      ingredients: [
        { name: 'Яйца', quantity: 4, note: null },
        { name: 'яйца', quantity: 2, note: null },
        { name: 'Мука', quantity: 0, note: '300 г' },
        { name: '', quantity: 1, note: 'skip' },
      ],
    },
    'Рецепт',
  );

  assert.ok(clean.title.length <= 24);
  assert.equal(clean.icon, 'meat');
  assert.equal(clean.ingredients.length, 2);
  assert.deepEqual(clean.ingredients[0], { name: 'Яйца', quantity: 4, note: null });
  assert.deepEqual(clean.ingredients[1], { name: 'Мука', quantity: 1, note: '300 г' });
});

test('callGeminiRecipeParser отправляет x-goog-api-key и разбирает JSON-ответ', async () => {
  let capturedUrl = '';
  let capturedHeaders = null;

  const parsed = await callGeminiRecipeParser({
    apiKey: 'test-key-123',
    model: 'gemini-2.5-flash-lite',
    content: 'Блины: молоко 500 мл, яйца 3 шт, мука 200 г',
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
                    text: JSON.stringify({
                      title: 'Блины на молоке',
                      icon: 'bread',
                      ingredients: [
                        { name: 'Молоко', quantity: 1, note: '500 мл' },
                        { name: 'Яйца', quantity: 3, note: null },
                        { name: 'Мука', quantity: 1, note: '200 г' },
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

  assert.ok(capturedUrl.includes('gemini-2.5-flash-lite:generateContent'));
  assert.equal(capturedHeaders['x-goog-api-key'], 'test-key-123');
  assert.equal(parsed.title, 'Блины на молоке');
  assert.equal(parsed.icon, 'bread');
  assert.equal(parsed.ingredients.length, 3);
});

test('fetchSafeUrlHtml помечает HTTP 402/403/429 кодом site-blocked, но не 404/500', async () => {
  const publicDns = async () => [{ address: '93.184.216.34', family: 4 }];
  assert.deepEqual([...BLOCKED_HTTP_STATUSES].sort((a, b) => a - b), [402, 403, 429]);

  for (const status of [402, 403, 429]) {
    await assert.rejects(
      () =>
        fetchSafeUrlHtml('https://allrecipes.com/recipe/1', {
          dnsLookupFn: publicDns,
          fetchFn: async () => ({ ok: false, status }),
        }),
      (err) => err.code === 'site-blocked' && err.httpStatus === status,
    );
  }

  for (const status of [404, 500]) {
    await assert.rejects(
      () =>
        fetchSafeUrlHtml('https://example.com/missing', {
          dnsLookupFn: publicDns,
          fetchFn: async () => ({ ok: false, status }),
        }),
      (err) => err.code === undefined && err.httpStatus === status,
    );
  }
});

test('fetchSafeUrlHtml запрещает downgrade-редирект на http:// и ограничивает число редиректов', async () => {
  const publicDns = async () => [{ address: '93.184.216.34', family: 4 }];

  await assert.rejects(
    () =>
      fetchSafeUrlHtml('https://example.com/start', {
        dnsLookupFn: publicDns,
        fetchFn: async () => ({
          status: 302,
          headers: new Map([['location', 'http://example.com/insecure']]),
        }),
      }),
    /HTTPS is required/,
  );

  let hops = 0;
  await assert.rejects(
    () =>
      fetchSafeUrlHtml('https://example.com/loop', {
        dnsLookupFn: publicDns,
        maxRedirects: 2,
        fetchFn: async () => {
          hops += 1;
          return {
            status: 302,
            headers: new Map([['location', `https://example.com/loop/${hops}`]]),
          };
        },
      }),
    /Too many redirects/,
  );
  assert.equal(hops, 3);
});

test('resolveSafePublicUrl и createPinnedLookup исключают TOCTOU DNS rebinding и блокируют SSRF-векторы', async () => {
  await assert.rejects(() => resolveSafePublicUrl('https://user:pass@eda.ru/r'));
  assert.equal(isPrivateIp('::ffff:7f00:1'), true);
  assert.equal(isPrivateIp('100.64.0.1'), true);
  assert.equal(isPrivateIp('169.254.169.254'), true);

  let dnsCalls = 0;
  const resolved = await resolveSafePublicUrl('https://recipe.example/pasta', async () => {
    dnsCalls += 1;
    return [{ address: '93.184.216.34', family: 4 }];
  });
  assert.equal(dnsCalls, 1);
  assert.deepEqual(resolved.addresses, [{ address: '93.184.216.34', family: 4 }]);

  const pinnedLookup = createPinnedLookup(resolved.addresses);
  const singleResult = await new Promise((res, rej) => {
    pinnedLookup('evil-rebound.local', {}, (err, addr, family) => (err ? rej(err) : res({ addr, family })));
  });
  assert.deepEqual(singleResult, { addr: '93.184.216.34', family: 4 });

  const allResult = await new Promise((res, rej) => {
    pinnedLookup('evil-rebound.local', { all: true }, (err, list) => (err ? rej(err) : res(list)));
  });
  assert.deepEqual(allResult, [{ address: '93.184.216.34', family: 4 }]);
});

test('fetchSafeUrlHtml отменяет body на 3xx и ошибках, пробрасывает pinnedAddress и блокирует редирект на приватный IP', async () => {
  const publicDns = async () => [{ address: '93.184.216.34', family: 4 }];
  let canceledRedirectBody = false;
  let canceledErrorBody = false;
  const seenPinned = [];

  const html = await fetchSafeUrlHtml('https://example.com/start', {
    dnsLookupFn: publicDns,
    fetchFn: async (url, init) => {
      seenPinned.push(init.pinnedAddress);
      if (url.endsWith('/start')) {
        return {
          status: 302,
          headers: new Map([['location', 'https://example.com/final']]),
          body: {
            cancel: async () => {
              canceledRedirectBody = true;
            },
          },
        };
      }
      return {
        ok: true,
        status: 200,
        headers: new Map([['content-type', 'text/html; charset=utf-8']]),
        text: async () => '<h1>Паста</h1>',
      };
    },
  });

  assert.equal(html, '<h1>Паста</h1>');
  assert.equal(canceledRedirectBody, true);
  assert.deepEqual(seenPinned, ['93.184.216.34', '93.184.216.34']);

  await assert.rejects(
    () =>
      fetchSafeUrlHtml('https://example.com/missing', {
        dnsLookupFn: publicDns,
        fetchFn: async () => ({
          ok: false,
          status: 404,
          body: {
            cancel: async () => {
              canceledErrorBody = true;
            },
          },
        }),
      }),
    /HTTP 404/,
  );
  assert.equal(canceledErrorBody, true);

  await assert.rejects(
    () =>
      fetchSafeUrlHtml('https://example.com/start', {
        dnsLookupFn: publicDns,
        fetchFn: async () => ({
          status: 302,
          headers: new Map([['location', 'http://169.254.169.254/latest/meta-data']]),
          body: { cancel: async () => {} },
        }),
      }),
    /HTTPS is required|Private IP host is not allowed/,
  );

  await assert.rejects(
    () =>
      fetchSafeUrlHtml('https://example.com/start', {
        dnsLookupFn: publicDns,
        fetchFn: async () => ({
          status: 302,
          headers: new Map([['location', 'https://[::ffff:127.0.0.1]/admin']]),
          body: { cancel: async () => {} },
        }),
      }),
    /Private IP host is not allowed/,
  );
});

test('pinnedHttpFetch подключается по закреплённому IP без системного DNS lookup', async () => {
  const server = http.createServer((req, res) => {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end('<title>OK</title>');
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));

  try {
    const port = server.address().port;
    const resp = await pinnedHttpFetch(
      `http://nonexistent.invalid:${port}/recipe`,
      { method: 'GET', headers: { Accept: 'text/html' } },
      [{ address: '127.0.0.1', family: 4 }],
    );
    assert.equal(resp.ok, true);
    assert.equal(resp.status, 200);
    const body = await resp.text();
    assert.equal(body, '<title>OK</title>');
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});

test('pinnedHttpFetch прерывает зависшее тело ответа при срабатывании AbortSignal', async () => {
  const openSockets = new Set();
  const server = http.createServer((req, res) => {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.write('<html><body>partial');
  });
  server.on('connection', (socket) => {
    openSockets.add(socket);
    socket.on('close', () => openSockets.delete(socket));
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));

  try {
    const port = server.address().port;
    const controller = new AbortController();
    const resp = await pinnedHttpFetch(
      `http://nonexistent.invalid:${port}/slow-body`,
      { method: 'GET', signal: controller.signal },
      [{ address: '127.0.0.1', family: 4 }],
    );

    const abortTimer = setTimeout(() => {
      controller.abort(new Error('Body timeout'));
    }, 30);

    try {
      await assert.rejects(resp.text(), /Body timeout|aborted/i);
    } finally {
      clearTimeout(abortTimer);
    }
  } finally {
    for (const socket of openSockets) {
      socket.destroy();
    }
    await new Promise((resolve) => server.close(resolve));
  }
});
