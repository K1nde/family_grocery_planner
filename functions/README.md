# Cloud Functions

Серверная отправка и проверка кодов подтверждения email.
Ключи Brevo живут только здесь (Firebase Secret Manager), в приложение они не попадают.

| Функция | Что делает |
|---|---|
| `requestEmailCode({email, locale})` | Проверяет, что email свободен (Firebase Auth), применяет лимиты, генерирует код, хранит **хэш**, отправляет письмо через Brevo. Код клиенту не возвращается. |
| `verifyEmailCode({email, code})` | Сверяет код (срок 10 мин, 5 попыток), при успехе удаляет запись. |

Лимиты: пауза 60 с между отправками, 5 отправок/час на email, 20/час на IP.
Ошибки возвращаются как `HttpsError` с `details.reason`.

## Настройка и деплой

Нужен тариф Firebase **Blaze** и установленный `firebase-tools`.

```bash
cd functions && npm install && cd ..
cp functions/.env.example functions/.env      # впишите SENDER_EMAIL
firebase functions:secrets:set BREVO_API_KEY  # вставьте ключ Brevo
firebase deploy --only functions,firestore:rules
```

Локально: `firebase emulators:start --only functions,firestore,auth`
(в эмуляторе секрет берётся из `functions/.secret.local` с строкой `BREVO_API_KEY=...`).

Тесты логики: `cd functions && npm test`.

## Ограничения

* Клиент по-прежнему создаёт аккаунт через `createUserWithEmailAndPassword`, поэтому
  Firebase Auth сам по себе не запретит регистрацию в обход проверки кода. Жёсткое
  принуждение даёт Identity Platform blocking function `beforeCreate`
  (требует апгрейда Auth до Identity Platform) либо вход через Apple/Google.
* Для защиты от ботов подключите Firebase App Check и раскомментируйте `enforceAppCheck`.
