# Cloud Functions

Серверная отправка и проверка кодов подтверждения email.
Ключи Brevo живут только здесь (Firebase Secret Manager), в приложение они не попадают.

| Функция | Что делает |
|---|---|
| `requestEmailCode({email, locale})` | Проверяет, что email свободен (Firebase Auth), применяет лимиты, генерирует код, хранит **хэш**, отправляет письмо через Brevo. Код клиенту не возвращается. |
| `verifyEmailCode({email, code, password?, displayName?})` | Сверяет код (срок 10 мин, 5 попыток), удаляет запись и при наличии `password` сразу создаёт на сервере пользователя с `emailVerified: true` и профиль в Firestore. |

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

* `verifyEmailCode` создаёт аккаунт через Admin SDK (`emailVerified: true`) на сервере. Для полной защиты базы от регистрации в обход проверки кода (напрямую через клиентский API Firebase Auth) добавьте проверку `request.auth.token.email_verified == true` в `firestore.rules` или используйте Identity Platform blocking function `beforeCreate`.
* Для защиты от ботов подключите Firebase App Check и раскомментируйте `enforceAppCheck`.
