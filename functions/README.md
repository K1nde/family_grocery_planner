# Cloud Functions

Серверная отправка/проверка кодов подтверждения email и AI-разбор рецептов.
Ключи Brevo и Gemini живут только здесь (Firebase Secret Manager), в приложение они не попадают.

| Функция | Что делает |
|---|---|
| `requestEmailCode({email, locale})` | Проверяет, что email свободен (Firebase Auth), применяет лимиты, генерирует код, хранит **хэш**, отправляет письмо через Brevo. Код клиенту не возвращается. |
| `verifyEmailCode({email, code, password?, displayName?})` | Сверяет код (срок 10 мин, 5 попыток), удаляет запись и при наличии `password` сразу создаёт на сервере пользователя с `emailVerified: true` и профиль в Firestore. |
| `parseRecipe({url?, text?, locale?})` | Для авторизованных пользователей загружает публичную страницу (с защитой от SSRF) или берёт текст рецепта и через Gemini API возвращает название, иконку и структурированный список продуктов. Без `GEMINI_API_KEY` клиент автоматически использует встроенный локальный парсер. |
| `lookupStoreBarcode({provider, barcode})` | Для авторизованных пользователей запрашивает товар по числовому штрихкоду в официальном Kroger Products API (`provider: "kroger"`) или Walmart API (`provider: "walmart"`), используя секреты из Secret Manager. |
| `parseVoiceItems({transcript, locale?})` | Для авторизованных пользователей разбирает диктовку/список товаров через Gemini API на сервере и возвращает структурированный массив товаров. |

Лимиты: пауза 60 с между отправками, 5 отправок/час на email, 20/час на IP; для `parseRecipe` — 30 разборов/час, для `parseVoiceItems` — 60/час, для `lookupStoreBarcode` — 120/час на пользователя.
Ошибки возвращаются как `HttpsError` с `details.reason`.

## Настройка и деплой

Нужен тариф Firebase **Blaze** и установленный `firebase-tools`.

```bash
cd functions && npm install && cd ..
cp functions/.env.example functions/.env            # впишите SENDER_EMAIL
firebase functions:secrets:set BREVO_API_KEY        # ключ Brevo
firebase functions:secrets:set GEMINI_API_KEY       # (опционально) ключ Gemini API из Google AI Studio
firebase functions:secrets:set KROGER_CLIENT_ID     # (опционально) Kroger OAuth2 Client ID
firebase functions:secrets:set KROGER_CLIENT_SECRET # (опционально) Kroger OAuth2 Client Secret
firebase functions:secrets:set WALMART_API_KEY      # (опционально) Walmart Affiliate API Key
firebase deploy --only functions,firestore:rules
```

При необходимости можно переопределить модель в `functions/.env` через `GEMINI_MODEL=gemini-2.5-flash-lite`.

Локально: `firebase emulators:start --only functions,firestore,auth`
(в эмуляторе секреты берутся из `functions/.secret.local` со строками `BREVO_API_KEY=...`, `GEMINI_API_KEY=...`, `KROGER_CLIENT_ID=...`, `KROGER_CLIENT_SECRET=...`, `WALMART_API_KEY=...`).

> ⚠️ Никогда не передавайте секретные API-ключи (`KROGER_CLIENT_SECRET`, `WALMART_API_KEY`, `GEMINI_API_KEY`) в клиентскую сборку через `--dart-define`. Если прежние ключи Kroger/Walmart ранее попадали в сборки APK/IPA, отзовите и перевыпустите их в порталах разработчика, затем сохраните новые значения через `firebase functions:secrets:set`.

Тесты логики: `cd functions && npm test`.

## Ограничения

* `verifyEmailCode` создаёт аккаунт через Admin SDK (`emailVerified: true`) на сервере. Для полной защиты базы от регистрации в обход проверки кода (напрямую через клиентский API Firebase Auth) добавьте проверку `request.auth.token.email_verified == true` в `firestore.rules` или используйте Identity Platform blocking function `beforeCreate`.
* Для защиты от ботов подключён Firebase App Check: параметр `ENFORCE_APP_CHECK` в `functions/.env` управляет режимом проверки на сервере (`false` — режим мониторинга с логированием, `true` — жёсткий отказ `app-check-failed`). Подробная инструкция по поэтапному включению для Firestore и функций — в `../docs/FIREBASE_APP_CHECK.md`.
