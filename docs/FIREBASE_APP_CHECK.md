# Firebase App Check — настройка и поэтапное включение

Документ описывает регистрацию провайдеров аттестации и безопасный переход от режима мониторинга к жёсткому enforcement для **Cloud Firestore** и **Cloud Functions** без блокировки легитимных пользователей.

## 1. Регистрация приложений в Firebase Console (`Build → App Check → Apps`)

### iOS (`com.example.familyGroceryPlanner`, `1:58227914220:ios:cf0513222787ced689bcc9`)
1. В **Apple Developer Portal → Identifiers → `com.example.familyGroceryPlanner`** убедитесь, что включён capability **App Attest** (Release-сборка проекта уже подключает `ios/Runner/Runner.entitlements` с `com.apple.developer.devicecheck.appattest-environment = production`).
2. В Firebase Console подключите **App Attest** (рекомендуется; используется по умолчанию с автоматическим fallback на DeviceCheck на старых/неподдерживаемых устройствах) и **DeviceCheck**:
   - Загрузите приватный ключ `.p8` из Apple Developer Portal, укажите **Key ID** и **Team ID** (`DF3YHJX86A`).

### Android (`com.K1nde.family_grocery_planner`, `1:58227914220:android:ab29a29a3fa5f23e89bcc9`)
1. Добавьте SHA-256 отпечатки подписи приложения (Play App Signing, upload key и debug keystore) в настройки Android-приложения в Firebase.
2. Свяжите проект с **Google Play Console** (Play Integrity API) и выберите провайдер **Play Integrity** в **App Check → Apps**.

### Локальная debug-разработка
- В debug-сборке клиент автоматически использует `AppleDebugProvider` / `AndroidDebugProvider` / `WebDebugProvider`.
- При запуске на симуляторе/эмуляторе или устройстве скопируйте выведенный в консоль debug-токен и добавьте его в **App Check → Apps → ⋮ → Manage debug tokens** (либо передайте фиксированный токен через `--dart-define=FIREBASE_APP_CHECK_DEBUG_TOKEN=<uuid>`).

### Web (при публикации веб-версии)
- Создайте ключ **reCAPTCHA v3**, зарегистрируйте его в App Check для Web-приложения (`1:58227914220:web:ddae35a8d0cf819889bcc9`) и собирайте Web с `--dart-define=FIREBASE_APP_CHECK_WEB_RECAPTCHA_KEY=<site-key>`.

---

## 2. Этап 1 — Режим мониторинга (текущая конфигурация)

1. Выпустите сборку приложения с `firebase_app_check` (инициализация выполняется автоматически в `lib/main.dart`).
2. Задеплойте Cloud Functions с текущим значением `ENFORCE_APP_CHECK=false` в `functions/.env`:
   ```bash
   firebase deploy --only functions
   ```
3. **Cloud Firestore**: оставьте статус **Unenforced** в **Firebase Console → Build → App Check → APIs → Cloud Firestore** и отслеживайте распределение запросов (`Verified`, `Unverified`, `Outdated client`).
4. **Cloud Functions**: отслеживайте вызовы без валидного токена в Cloud Logging:
   - `jsonPayload.event="app_check_verification"`
   - `labels."firebase-log-type"="callable-request-verification"`

---

## 3. Этап 2 — Жёсткий enforcement

Переключайтесь на жёсткое отклонение запросов только после того, как пользователи обновятся и доля верифицированных запросов стабильно составит ~95–100%:

1. В `functions/.env` установите:
   ```dotenv
   ENFORCE_APP_CHECK=true
   ```
   и передеплойте функции:
   ```bash
   firebase deploy --only functions
   ```
2. В **Firebase Console → Build → App Check → APIs** нажмите **Enforce** для **Cloud Firestore** (и при необходимости для **Authentication**).
