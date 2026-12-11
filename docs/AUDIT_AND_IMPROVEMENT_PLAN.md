# Аудит и план улучшений Family Grocery Planner (Sambag)

> **Дата аудита:** 2026-12-06  
> **База проверки:** фактическое состояние рабочей копии репозитория на диске (включая незакоммиченные изменения: ~62 690 строк в `lib/`, `functions/`, `firestore.rules`, `storage.rules`, нативные конфиги Android/iOS, ассеты и 75 файлов автотестов).  
> **Визуальная оценка UI:** живые скриншоты экранов не предоставлены; в репозитории присутствуют 10 компонентных golden-PNG (`test/goldens/goldens/`) только для светлой темы. Визуальные выводы сделаны на основе темы (`AppThemeColors`, `AppColors`, `AppTextStyles`), вёрстки, расчёта контрастности WCAG 2.1 и ассетов.  
> **Инструментальная проверка:** запуск `flutter analyze` / `flutter test` заблокирован правами на запись в кэш SDK (`/opt/homebrew/share/flutter/bin/cache/`), поэтому все находки верифицированы напрямую по исходному коду и конфигурациям.

---

## Содержание

1. [Executive Summary (Резюме)](#1-executive-summary-резюме)
2. [Раздел 1 — Корректность кода, архитектура, надёжность и безопасность](#2-раздел-1--корректность-кода-архитектура-надёжность-и-безопасность)
3. [Раздел 2 — Производительность (Flutter Performance)](#3-раздел-2--производительность-flutter-performance)
4. [Раздел 3 — UX (Пользовательский опыт и доступность)](#4-раздел-3--ux-пользовательский-опыт-и-доступность)
5. [Раздел 4 — UI (Визуальный интерфейс и дизайн-система)](#5-раздел-4--ui-визуальный-интерфейс-и-дизайн-система)
6. [Раздел 5 — Функционал и продуктовое развитие](#6-раздел-5--функционал-и-продуктовое-развитие)
7. [План действий (Roadmap улучшений)](#7-план-действий-roadmap-улучшений)

---

## 1. Executive Summary (Резюме)

### Оценка текущего состояния по 5 направлениям

| Направление | Оценка | Краткий вердикт |
|---|---:|---|
| **1. Код, архитектура и безопасность** | **7.2 / 10** | Выдающаяся база безопасности (`firestore.rules` 998 строк, DNS-pinning SSRF-защита в Cloud Functions, R8 + release signing guard на Android, 75 тестов). Однако есть **5 P0-проблем**: битая iOS release-конфигурация (`com.example`, неподключённые entitlements, нет APNs/PhotoLibrary), порча `totalCost` списка в Firestore при поиске, два гарантированных runtime-краша (`ref.read` после `dispose` и `Dismissible`), неатомарный `joinFamily` и потеря production-крашей в release-сборках. |
| **2. Производительность (Performance)** | **7.0 / 10** | Сильная дисциплина декодирования изображений (`cacheWidth`/`ResizeImage`), `Isolate.run` для парсера рецептов, lazy-табы и 2-стадийная мемоизация списков. Главные узкие места: двойной full-screen `Opacity` (`saveLayer`) при смене вкладок, `MediaQuery.of(context)` вокруг всего `CustomScrollView` (пересборка списка на каждый кадр клавиатуры), отсутствие debounce в поиске, `setState` на 60–120fps в `Swipeable*`, неограниченные Firestore-стримы на 1k–10k товарах и ~4.3 MB лишнего веса ассетов/шрифтов. |
| **3. UX и доступность (a11y)** | **6.8 / 10** | Отличная онбординг-механика (4 интерактивных стартовых товара), `SmartActionDock`, Undo-тост с обратным отсчётом и защита несохранённых форм. Критично: нет удаления аккаунта и заглушка Apple Sign-In (блокеры App Store/Play), потеря данных при `Add more` + голосовой ввод нескольких товаров, баг свайпа в архиве (рисует «Архив», а удаляет навсегда), перекрытие нижней панели 3-кнопочной навигацией Android, и P0-барьеры a11y (свайп-действия недоступны TalkBack/VoiceOver, сломана клавиатурная активация `AppButton`). |
| **4. UI и дизайн-система** | **7.4 / 10** | Цельная Notion-эстетика (`AppThemeColors` из 76 токенов, 13 отдельных `_dark.png` маскотов, 16 адаптированных аватаров, встроенный `Inter` с tabular figures, 620/620 ключей EN/RU). Проблемы: утечка светлых цветов из `AppTextStyles` и сырые цвета тегов в Dark Mode, «белое свечение» тени под нижней панелью в Dark Mode, нарушения контрастности WCAG AA (<3:1 на активных чипах/пастелях), двойной учёт клавиатуры на Auth/FamilySetup и риски `RenderFlex overflow` при 2.0×/RU. |
| **5. Функционал и продуктовое зрелость** | **7.5 / 10** | Богатый набор фич: мультисписки, 5-уровневый поиск штрихкодов, офлайн+AI голос и рецепты, статистика с леджером транзакций, офлайн-очередь фото, пуши. Пробелы: заглушка Pro при вшитом бейдже `PRO` у всех пользователей, баг мультивалютности (`item.currency` игнорируется при подсчётах), локальные пути фото магазинов в Firestore, невозможность ротации утёкшего `inviteCode` и отсутствие диплинков в конкретный список из пушей. |

### ТОП-5 главных сильных сторон приложения

1. **Production-уровень серверной и БД-безопасности:** 998 строк строгих `firestore.rules` с `email_verified`, проверкой членства строго по `/families/{familyId}`, `hasOnly` и иммутабельностью полей; DNS-pinning и защита от SSRF в `functions/recipe_parser.js`; изоляция всех API-ключей в Secret Manager (`functions/index.js`); `ScreenPrivacyGuard` (`FLAG_SECURE` + iOS blur overlay).
2. **Настоящая офлайн-архитектура:** явный LRU-кэш Firestore 50 MB (`lib/core/firebase/firestore_config.dart`), персистентная очередь отложенной загрузки фото (`lib/features/items/services/pending_item_image_queue.dart`), многоуровневый кэш штрихкодов, локальные офлайн-парсеры голоса и рецептов (`Isolate.run`), баннер статуса синхронизации.
3. **Высокая инженерная дисциплина медиа и тестов:** повсеместные `cacheWidth`/`memCacheWidth`/`ResizeImage` (`lib/ui/components/media/app_cached_image.dart`, `lib/core/media/product_image_cache.dart`), сжатие фото перед загрузкой (≤512 KB), 75 файлов тестов (включая emulator-тесты правил Firestore/Storage, golden-тесты 2.0× и a11y-тесты), ноль `TODO`/`FIXME`, полное соблюдение запрета на хардкод штрихкодов.
4. **Зрелая Notion-дизайн-система с продуманным Dark Mode:** 76 семантических токенов в `lib/ui/theme/app_theme.dart`, отдельные `_dark.png` для всех 13 маскотов, адаптированные палитры аватаров, кастомная физика скролла `lib/ui/theme/app_scroll_physics.dart`, 100% паритет 620 ключей в `app_en.arb` и `app_ru.arb`.
5. **Умная продуктовая механика повседневных покупок:** `SmartActionDock`, 4 интерактивных стартовых товара для обучения жестам, леджер `transactions` (история трат не теряется при редактировании/удалении), 2-стадийный конвейер фильтрации/группировки с профилированием `Timeline.timeSync`.

### ТОП-5 наиболее критичных проблем (исправить в первую очередь)

1. **Блокеры релиза в App Store и Google Play (`P0`):**
   - На iOS оставлен `com.example.familyGroceryPlanner`, `Runner.entitlements` не подключён в `project.pbxproj` (App Attest не работает), отсутствуют `aps-environment` (пуши на iOS не будут работать) и `NSPhotoLibraryUsageDescription` (`ios/Runner.xcodeproj/project.pbxproj:393`, `ios/Runner/Info.plist:53-102`).
   - Отсутствует удаление аккаунта (нарушение App Store 5.1.1(v) и Google Play Data Deletion) и активна кнопка-заглушка «Sign in with Apple» при рабочем Google Sign-In (нарушение App Store 4.8).
2. **Порча данных в Firestore при поиске/фильтрации (`P0`):** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:248-318` на каждый символ поиска перезаписывает `lists/{listId}.totalCost` отфильтрованной суммой для всей семьи.
3. **Гарантированные runtime-краши в ключевых сценариях (`P0`):**
   - `StateError: Cannot use "ref" after the widget was disposed` при выходе из списка в течение 4.5с после удаления товара (`lib/ui/screens/shopping_list/single_shopping_list_screen.dart:413`).
   - `FlutterError: A dismissed Dismissible widget is still part of the tree` при свайпе вверх по in-app уведомлению (`lib/ui/components/feedback/in_app_notification_overlay.dart:76-85`).
4. **Неатомарное вступление/смена семьи (`P0`):** `functions/family_invite.js:78-83` добавляет `uid` в новую семью без выхода из старой и без обновления `users/{uid}.familyId` в той же транзакции — при сбое пользователь застревает в двух семьях или получает `permission-denied`.
5. **Критичные просадки FPS и барьеры масштабирования/a11y (`P0`):** двойной full-screen `Opacity` (`saveLayer`) на переключении вкладок (`lib/ui/screens/shopping_list/shopping_list_screen.dart:438`), `MediaQuery.of(context)` вокруг `CustomScrollView` (`lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1224`), нулевой debounce поиска, неограниченные Firestore-стримы и полная недоступность свайп-действий для TalkBack/VoiceOver.

---

## 2. Раздел 1 — Корректность кода, архитектура, надёжность и безопасность

### Текущее состояние и сильные стороны (AS-IS)
- **Безопасность Firestore/Storage и Cloud Functions:** в `firestore.rules` нет доверия к `users/{uid}.familyId` (членство проверяется строго по `/families/{familyId}`), прописаны `hasOnly`, лимиты длин и диапазонов, owner-only доступ к `fcm_tokens`. В `functions/recipe_parser.js:27-342` реализован `createPinnedLookup` против DNS-rebinding SSRF; в `functions/helpers.js:58-72` OTP-коды хэшируются с солью и сравниваются через `crypto.timingSafeEqual`.
- **Android release hardening:** `android/app/build.gradle.kts:90-125` запрещает релизную сборку с debug-ключом, включает `isMinifyEnabled = true`, `isShrinkResources = true`, `SYMBOL_TABLE`; `android/app/src/main/AndroidManifest.xml:15-20` отключает `allowBackup` и `usesCleartextTraffic`.
- **Изоляция сессий и ретраи:** `lib/features/auth/controllers/auth_controller.dart:187-210` очищает локальные кэши и FCM-токен при выходе; `lib/core/network/http_retry.dart` реализует bounded exponential backoff с jitter и поддержкой `Retry-After`.
- **Чистота правил линтера и тесты:** в `analysis_options.yaml:33-42` включены `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `avoid_void_async`; централизованный `lib/core/logging/app_logger.dart` (0 `print()`, 1 `debugPrint`); 67 Dart-тестов + 8 JS-тестов Cloud Functions/Rules.

### Выявленные проблемы и конкретные исправления (TO-BE)

#### 1.1. [P0 | M] Битая iOS release-конфигурация (`com.example`, неподключённый `Runner.entitlements`, нет APNs и `NSPhotoLibraryUsageDescription`)
- **Где:** `ios/Runner.xcodeproj/project.pbxproj:393, 581, 605`, `ios/Runner/GoogleService-Info.plist:15-16`, `ios/Runner/Runner.entitlements:1-8`, `ios/Runner/Info.plist:53-58, 99-102`.
- **Что не так:**
  1. `PRODUCT_BUNDLE_IDENTIFIER` всё ещё `com.example.familyGroceryPlanner` (строки 393, 581, 605).
  2. В `project.pbxproj` отсутствует `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`, поэтому App Attest из `Runner.entitlements` вообще не попадает в сборку.
  3. В `Runner.entitlements` нет `aps-environment` (при объявленном `UIBackgroundModes: remote-notification`).
  4. В `Info.plist` нет `NSPhotoLibraryUsageDescription`, хотя `ImagePicker(source: ImageSource.gallery)` используется в 3 экранах; а `NSCamera/NSMicrophone/NSSpeechRecognitionUsageDescription` написаны только на русском.
- **Почему проблема:** гарантированный отказ App Store Review и неработающие App Check + FCM push на реальных iOS-устройствах.
- **Как исправить:** сменить Bundle ID (например, `com.k1nde.familyGroceryPlanner` / `com.sambag.app`), перевыпустить `GoogleService-Info.plist`, прописать `CODE_SIGN_ENTITLEMENTS` в Xcode, добавить `aps-environment` (`development`/`production`) и `NSPhotoLibraryUsageDescription`, локализовать описания через `ios/Runner/{en,ru}.lproj/InfoPlist.strings`.

#### 1.2. [P0 | S] Поиск/фильтрация в списке перезаписывает общий `lists/{listId}.totalCost` в Firestore отфильтрованной суммой
- **Где:** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:248-318, 1170-1173` (`_scheduleSummarySyncIfNeeded`), `lib/ui/screens/shopping_list/providers/shopping_list_providers.dart:352, 500-508, 615`.
- **Что не так:** `computeShoppingListViewState` считает `pendingTotal` и `purchasedTotal` только по `visibleItems` (после поиска и фильтров), а `allActiveItems` каждый раз оборачивается в новый `List.unmodifiable(...)` (строка 615). В `build()` проверка `!identical(_lastSummaryCheckedItems, viewState.allActiveItems)` срабатывает при каждом вводе буквы в поиск и отправляет `viewState.totalListPrice` (уже отфильтрованную сумму!) в `syncListSummary` в Firestore.
- **Почему проблема:** ввод слова в поиск портит `totalCost` карточки списка в БД для всех членов семьи и генерирует лишние записи в Firestore на каждый символ.
- **Как исправить:** считать `unfilteredTotalCost` по `allActiveItems` отдельно от `visibleItems` и не запускать sync при активном фильтре/поиске:
```dart
// lib/ui/screens/shopping_list/providers/shopping_list_providers.dart (в computeShoppingListViewState)
final unfilteredTotalCost = allActiveItems.fold<double>(
  0.0,
  (sum, item) => sum + item.estimatedTotal,
);

// lib/ui/screens/shopping_list/single_shopping_list_screen.dart (_scheduleSummarySyncIfNeeded)
if (viewState.isFiltered || viewState.hasSearchQuery) return;
// передавать viewState.unfilteredTotalCost вместо viewState.totalListPrice
```

#### 1.3. [P0 | S] Краш `StateError: Cannot use "ref" after the widget was disposed` при выходе из списка в окно Undo
- **Где:** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:345-353` (`dispose`), `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:392-429` (`_deleteItemWithUndo`, строка 413).
- **Что не так:** `repo` и `activityRepo` захватываются до создания замыкания, но `ref.read(pendingItemImageQueueProvider)` вызывается внутри `async`-замыкания на строке 413 после `await repo.deleteItem(...)`. Если пользователь удалил товар и нажал «Назад» в течение 4.5с, `dispose()` вызывает `unawaited(commit())`, и `ref.read(...)` падает на уже уничтоженном `ConsumerState`.
- **Как исправить:** захватить провайдер синхронно до создания замыкания:
```dart
final repo = ref.read(itemsRepositoryProvider);
final activityRepo = ref.read(familyActivityRepositoryProvider);
final pendingImageQueue = ref.read(pendingItemImageQueueProvider);
// внутри замыкания использовать pendingImageQueue вместо ref.read(...)
```

#### 1.4. [P0 | S] Runtime-краш `Dismissible` при смахивании баннера `InAppNotificationOverlay`
- **Где:** `lib/ui/components/feedback/in_app_notification_overlay.dart:76-85, 274-278`.
- **Что не так:** `Dismissible.onDismissed` вызывает `_dismissNotification()`, который запускает 320ms `_animController.reverse()` перед `setState(() => _currentNotification = null)`. Виджет остаётся в дереве на следующем кадре, и Flutter бросает `FlutterError: A dismissed Dismissible widget is still part of the tree`.
- **Как исправить:** в `onDismissed` удалять уведомление синхронно:
```dart
onDismissed: (_) {
  _autoDismissTimer?.cancel();
  if (mounted) {
    setState(() => _currentNotification = null);
  }
},
```

#### 1.5. [P0 | M] Неатомарное вступление/смена семьи (split-brain и блокировка пользователя)
- **Где:** `functions/family_invite.js:25-85` (`joinFamilyTransaction`), `lib/features/family/presentation/providers/family_setup_providers.dart:108-120, 216-275`.
- **Что не так:** серверная функция `joinFamilyByInvite` добавляет `uid` в `families/{newFamilyId}.memberIds`, но **не** выходит из предыдущей семьи и **не** обновляет `users/{uid}.familyId`. Это делается на клиенте отдельными запросами (причём ошибка `leaveFamily` проглатывается на строках 231–237). Если связь оборвётся между шагами, пользователь оказывается либо в двух семьях сразу, либо вообще заблокирован с `permission-denied`, а повторный ввод кода вернёт `already-member`. Аналогично `createFamily` обновляет `users/{uid}.familyId` отдельным запросом после batch-создания семьи.
- **Как исправить:** в `joinFamilyTransaction` (Admin SDK) в одной транзакции читать `users/{uid}`, корректно убирать `uid` из старой семьи (с передачей `ownerId` при необходимости), добавлять в новую и писать `users/{uid}.familyId = newFamilyId`. В `createFamily` включить обновление `users/{uid}` в тот же `WriteBatch`.

#### 1.6. [P1 | S] «Чёрная дыра» для production-крашей (отсутствует Crashlytics/Sentry)
- **Где:** `lib/core/errors/global_error_handler.dart:9-35`, `lib/core/logging/app_logger.dart:21`.
- **Что не так:** в release-сборках (`kDebugMode == false`) `AppLogger._enabled == false`. При этом `PlatformDispatcher.instance.onError` перехватывает все необработанные исключения, отдаёт их в выключенный `AppLogger.error` и возвращает `true`.
- **Почему проблема:** все production-краши полностью исчезают без телеметрии и не попадают в отчёты сбоев.
- **Как исправить:** подключить `firebase_crashlytics` (или Sentry) и передавать `FlutterError.onError` -> `FirebaseCrashlytics.instance.recordFlutterFatalError` и `PlatformDispatcher.instance.onError` -> `FirebaseCrashlytics.instance.recordError(error, stack, fatal: true)`.

#### 1.7. [P1 | S] Обход таймаута при медленном теле ответа (Slowloris DoS) в `pinnedHttpFetch`
- **Где:** `functions/recipe_parser.js:246-289` (строка 247).
- **Что не так:** `cleanupAbortListener()` вызывается сразу при получении HTTP-заголовков ответа (`res`), до чтения тела. Поэтому `AbortSignal.timeout(10000)` не может прервать зависший поток данных в `fetchSafeUrlHtml`.
- **Как исправить:** снимать `abort`-слушатель только на событиях `res.on('end')` / `res.on('close')` / `res.on('error')` и в `onAbort` вызывать `res?.destroy(reason)` вместе с `req.destroy(reason)`.

#### 1.8. [P1 | M] Уязвимость перебора email до rate-limit в `requestEmailCode` и риск осиротевшего Auth-аккаунта в `verifyEmailCode`
- **Где:** `functions/index.js:163-223, 293-359`, `lib/features/auth/controllers/auth_controller.dart:108-123`.
- **Что не так:**
  1. `admin.auth().getUserByEmail(email)` (строка 168) runs **до** транзакции IP/email rate-limit (строка 190) — неавторизованный злоумышленник может бесконечно проверять, зарегистрирован ли email. Также `ip = request.rawRequest?.ip || 'unknown'` смешивает все запросы без IP в один бакет.
  2. В `verifyEmailCode` код удаляется в транзакции (строка 304) до `createUser` (328) и `users/{uid}.set` (349); сбой записи профиля оставляет Auth-пользователя без документа в Firestore с уже сгоревшим кодом. На клиенте при сбое `authService.signIn` после `userCreated: true` `_pendingRegistration` не сбрасывается.
- **Как исправить:** перенести проверку IP rate-limit **выше** `getUserByEmail`; при сбое `users/{uid}.set` откатывать или явно логировать и полагаться на идемпотентный `ensureUserProfile`; в `AuthController` очищать `_pendingRegistration` сразу при `result.userCreated == true`.

#### 1.9. [P1 | S] Нарушение принципа доверия в `storage.rules`, невозможность ротации `inviteCode` и редактирование чужих `activities`
- **Где:** `storage.rules:31-45`, `firestore.rules:878, 973-976`.
- **Что не так:**
  1. `storage.rules:isSameFamilyUser` разрешает чтение аватара другого пользователя по сравнению `users/{caller}.familyId == users/{target}.familyId`, не проверяя `/families/{familyId}.memberIds` (в отличие от `firestore.rules`).
  2. В `firestore.rules:878` поле `inviteCode` сделано навсегда иммутабельным — владелец семьи не может отозвать/перегенерировать утёкший инвайт-код после исключения участника.
  3. В `firestore.rules:973-976` любой участник семьи может редактировать или удалять чужие записи `activities` (нет проверки `resource.data.authorId == request.auth.uid`).
- **Как исправить:** проверять `isFamilyDocMember(callerDoc.data.familyId)` в `storage.rules`; реализовать Cloud Function `rotateFamilyInviteCode` (owner-only, атомарно меняет `families/{id}.inviteCode` и `family_invites/{code}`); ограничить `update`/`delete` в `activities` автором или владельцем семьи.

#### 1.10. [P1 | M] Обращения к disposed `ChangeNotifier` / `TextEditingController` / `WidgetRef` после `await`
- **Где:**
  - `lib/ui/screens/settings/controllers/settings_controller.dart:40, 102, 196, 209, 299-341` (нет `_isDisposed` и `dispose()`, но есть `notifyListeners()` после `await`).
  - `lib/ui/screens/item_form/controllers/item_form_controller.dart:1014-1064, 1088` (`onBarcodeScanned` не проверяет `_isDisposed` после `await barcodeService.lookupOnline`, нет generation-счётчика от гонки сканов; строка 1088: `formKey.currentState!.validate()`).
  - `lib/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart:83-162` (`ref.read` вызывается после `await` и **до** проверки `if (mounted)` на строках 103–105 и 143–145; нет `mounted` в postFrameCallback на 155–161; нет защиты от двойного `_saveEditedListName`).
  - `lib/ui/screens/shopping_list/shopping_lists_overview_screen.dart:118` (`ref.read(currencyProvider)` после двух `await` без `if (!mounted) return`).
  - `lib/features/stores/providers/stores_provider.dart:30-41, 217-381` и `lib/features/tags/providers/tags_provider.dart:91-233` (запись в `state` после `await` без `if (!ref.mounted) return`).
- **Как исправить:** добавить `_isDisposed` в `SettingsController`, проверки `_isDisposed`/`mounted`/`ref.mounted` после каждого `await`, generation-токен в `onBarcodeScanned` и `formKey.currentState?.validate() ?? false`.

#### 1.11. [P1 | M] Зависание на `/splash` при ошибке профиля на холодном старте и пробелы `GoRouter`
- **Где:** `lib/core/router/app_router.dart:71-132, 246-257`, `lib/ui/screens/splash/splash_screen.dart:1-14`, `lib/core/notifications/push_notification_service.dart:232-238`.
- **Что не так:**
  1. Если на холодном старте (маршрут `/splash`) `authStateProvider` вернёт ошибку (сбой сети без кэша / App Check / неподтверждённый legacy-аккаунт), ветка `transientProfileError` возвращает `null` (строка 131), и пользователь навсегда зависает на голом спиннере `SplashScreen` без кнопки Retry и выхода.
  2. У `GoRouter` нет `errorBuilder` — неизвестный диплинк `sambag://...` или битый `route` в пуше покажут нелокализованный стандартный экран ошибки GoRouter.
  3. `/invite` ожидает `state.extra is Family` (строка 252); при `extra == null` молча рендерит `ShoppingListScreen` по адресу `/invite`.
- **Как исправить:** в `SplashScreen` отображать `ErrorState` с Retry и «Выйти» при `authStateProvider.hasError`; добавить локализованный `errorBuilder` в `GoRouter` и allowlist маршрутов в `PushNotificationService._handleRemoteMessageTap`; в `/invite` брать семью из `currentFamilyProvider` при отсутствии `extra`.

#### 1.12. [P1 | M] Осиротевшие подколлекции Firestore, файлы Firebase Storage и локальные пути фото магазинов
- **Где:** `lib/features/family/data/family_repository.dart:262-266`, `lib/features/items/data/shopping_lists_repository.dart:423-432`, `lib/features/items/data/items_repository.dart:411`, `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:971-990`, `lib/ui/screens/settings/store_form_screen.dart:111-213, 372`, `lib/features/stores/services/stores_service.dart:107-113, 466`, `lib/ui/screens/settings/controllers/settings_controller.dart:311-366`.
- **Что не так:**
  1. При выходе последнего участника `transaction.delete(familyRef)` удаляет только документ семьи — все 5 подколлекций (`lists`, `items`, `transactions`, `activities`, `barcode_cache`) и файлы Storage остаются навсегда.
  2. Замена/удаление фото товара или аватара не удаляет старый объект из Firebase Storage; при удалении списка `deleteItemsByListId` глотает ошибки в `catch (_) {}`.
  3. Кастомные фото магазинов сохраняются в `families/{id}.customStores` как временный локальный путь (`image.path`), недоступный другим членам семьи и стираемый ОС, а `newCustomImagePath ?? store.customImagePath` в `renameCustomStore` не позволяет удалить фото.
- **Как исправить:** добавить серверный триггер `onDocumentDeleted('families/{familyId}')` с `firestore.recursiveDelete` + очисткой Storage-префикса; удалять старые URL при замене фото/аватара; загружать иконки магазинов в Firebase Storage (`families/{familyId}/store_icons/...`) и добавить явный флаг `clearCustomImage`.

#### 1.13. [P1 | S] Гонки в `PendingItemImageQueue`, баги батчей в репозиториях и риск блокировки `signOut()`
- **Где:** `lib/features/items/services/pending_item_image_queue.dart:135-348`, `lib/features/items/data/shopping_lists_repository.dart:258-362`, `lib/features/items/data/items_repository.dart:136-140, 263-286`, `lib/features/auth/controllers/auth_controller.dart:187-210`, `lib/features/auth/providers/pending_invite_provider.dart:37-42`.
- **Что не так:**
  1. `PendingItemImageQueue` не сериализует циклы `_loadEntries -> mutate -> _saveEntries` в `SharedPreferences`, а если `enqueue()` приходит во время `_isFlushing == true`, повторный `flush()` не планируется.
  2. `restoreListDoneSnapshot` (Undo) вызывает `batch.update(itemsCol.doc(entry.key), ...)` без проверки `docsById.containsKey(entry.key)` — если другой член семьи удалил хотя бы один товар, весь Undo падает с `not-found`.
  3. В `deleteItem` fallback-ветка `collectionGroup('items')` гарантированно отклоняется `firestore.rules` (и молча глотается); в `addItemsBatch` пишутся клиентские `Timestamp.fromDate(...)` вместо `FieldValue.serverTimestamp()`.
  4. В `AuthController.signOut()` сбой `PendingInviteNotifier.clear()` или любого локального кэша (без `try/catch`) прерывает выполнение до `authService.signOut()`.
- **Как исправить:** добавить async-мьютекс и флаг `_flushPending` в `PendingItemImageQueue`; пропускать отсутствующие `entry.key` в `restoreListDoneSnapshot`; убрать мёртвый `collectionGroup`-fallback; изолировать очистку кэшей в `signOut()` и вызывать `authService.signOut()` в `finally`.

#### 1.14. [P2–P3 | S–L] Архитектурные перекосы, God-классы, 51 пустой `catch (_) {}`, перезапуск камеры и гигиена
- **Монолиты и нарушение слоёв (`P2 | L`):** `single_shopping_list_screen.dart` (1 695 строк), `item_form_controller.dart` (1 245 строк), `notion_edit_list_dialog.dart` (1 018 строк), `local_recipe_parser.dart` (1 939 строк), `settings_controller.dart` (561 строка — смешивает `BuildContext`/`showAppConfirmDialog` с Firestore и принимает `dynamic currentUserProfile`). Пять data-сервисов (`barcode_catalog_service`, `kroger_product_service`, `walmart_product_service`, `open_food_facts_service`, `voice_item_parser`) импортируют `ui/components/fields/store_selector.dart` вместо `features/items/models/store_type.dart`.
- **Камера не перезапускается при повторном входе в Scan (`P2 | S`):** в `lib/ui/screens/item_form/controllers/item_form_controller.dart:562-570` выход из `ItemInputMode.scan` вызывает `cameraController!.stop()`, но повторный вход делает только `cameraController ??= ...` без вызова `cameraController!.start()`.
- **Молчаливое проглатывание ошибок (`P2 | M`):** в `lib/` насчитан **51** пустой блок `catch (_) {}`, включая пользовательские действия `confirmRemoveMember`, `confirmLeaveFamily`, `updateMonthlyBudget` (без `await`/`try`), смену иконки списка (плюс ошибочный ключ `addItemFailed` вместо `updateListFailed` в `shopping_list_sliver_app_bar.dart:117`); в `functions/notifications.js:226` необработанное исключение `sendEachForMulticast` обрывает отправку для других локалей и очистку протухших токенов.
- **Гонки провайдеров и модели (`P2 | S`):** в `lib/core/localization/locale_provider.dart:20-44` и `lib/core/theme/theme_mode_provider.dart:19-39` асинхронная загрузка из `SharedPreferences` может перетереть выбор пользователя (нет generation-guard); в `lib/models/firestore_date.dart:18` `parseFirestoreDate(null)` возвращает `DateTime.now()`, ломая детерминизм `==` / `.distinct(listEquals)` на оптимистичных снапшотах; у `FamilyEvent` нет `==`/`hashCode`; в `lib/models/family.dart:108-116` небезопасные `List<String>.from` и `as Timestamp?`.
- **Мёртвый код и тесты (`P3 | S–M`):** неиспользуемые `lib/ui/components/dialogs/clear_purchased_dialog.dart`, `showInviteDialog` (`lib/ui/screens/settings/widgets/settings_dialogs.dart:13-201`), `lib/features/family/presentation/screens/create_family_screen.dart` и маршруты `/create-family`, `/join-family`; захардкоженная версия `'1.0.0'` (`lib/ui/screens/settings/widgets/settings_section_cards.dart:538`); `MainActivity.kt` лежит в папке `com/example/family_grocery_planner/` при `package com.K1nde.family_grocery_planner`; отсутствуют `integration_test/` и handler-level тесты `functions/index.js`.

---

## 3. Раздел 2 — Производительность (Flutter Performance)

### Текущее состояние и сильные стороны (AS-IS)
- **Образцовая работа с изображениями:** во всех `Image.asset`, `Image.file` и `CachedNetworkImage` передаются `cacheWidth`/`cacheHeight`/`memCacheWidth`/`maxWidthDiskCache` (`lib/ui/components/media/app_cached_image.dart:53-82`, `lib/ui/components/illustrations/mascot_illustration.dart:112-125`); ограничен дисковый кэш (300 объектов, `lib/core/media/product_image_cache.dart:21-91`); фото сжимаются при выборе (320×320 q78 для товаров, 512×512 q80 для аватаров).
- **Изоляция тяжёлого парсинга рецептов:** `lib/features/recipes/services/local_recipe_parser.dart:79-120, 545` переносит разбор HTML и текста в `Isolate.run`.
- **Оптимизации дерева и стримов:** ленивое монтирование вкладок (`NotionCrossFadeIndexedStack(lazy: true)`), `.distinct(listEquals)` на стримах репозиториев, 2-стадийная мемоизация `shoppingListSyncedItemsProvider` -> `shoppingListViewStateProvider`, `RepaintBoundary` + LRU-кэш на QR-коде (`lib/ui/components/qr/notion_qr_code_view.dart:44, 202-221`), виртуализация дней с >8 покупками в `NotionPurchaseHistory`, кэшированные `static final AppTheme.light/dark`.

### Выявленные проблемы и конкретные исправления (TO-BE)

#### 2.1. [P0 | S] Двойной full-screen `saveLayer()` при переключении вкладок в `NotionCrossFadeIndexedStack`
- **Где:** `lib/ui/screens/shopping_list/shopping_list_screen.dart:407-450` (`_NotionCrossFadeIndexedStackState.build`, строка 438).
- **Что не так:** внутри `AnimatedBuilder` каждый экран-вкладка обёрнут в `Opacity(opacity: ..., child: widget.children[i])`. Во время 140ms перехода у двух вкладок одновременно `0 < opacity < 1`, что вызывает `Canvas.saveLayer()` на **два полноэкранных дерева** на каждом кадре + пересобирает весь `Stack`.
- **Почему проблема:** резкий пик времени растеризации (GPU jank) при каждом переключении нижней навигации.
- **Как исправить:** заменить `AnimatedBuilder` + `Opacity` на `FadeTransition` (`RenderAnimatedOpacity` использует композитный `OpacityEngineLayer` без пересборки детей) + `RepaintBoundary`:
```dart
RepaintBoundary(
  child: FadeTransition(
    opacity: isCurrent
        ? _fadeIn
        : (isPrevious ? _fadeOut : kAlwaysDismissedAnimation),
    child: widget.children[i],
  ),
)
```

#### 2.2. [P0 | S] `MediaQuery.of(context)` оборачивает весь `CustomScrollView` в `SingleShoppingListScreen`
- **Где:** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1222-1231, 1377`.
- **Что не так:** `MediaQuery.of(context)` вызван прямо над `CustomScrollView` только чтобы добавить `+ 72.0` к `padding.bottom`. Это подписывает весь список на изменения `viewInsets`, который меняется 60–120 раз в секунду при открытии/закрытии клавиатуры.
- **Почему проблема:** на каждом кадре анимации клавиатуры перестраивается весь `CustomScrollView`, фильтр-бар и все видимые `SwipeableShoppingItemTile`.
- **Как исправить:** удалить обёртку `MediaQuery.of(context)` и заменить нижний отступ на `MediaQuery.paddingOf(context).bottom` в завершающем `SliverToBoxAdapter` (а на строке 1377 — на `MediaQuery.viewPaddingOf(context).bottom`).

#### 2.3. [P0 | S] Отсутствует debounce в поиске по списку покупок
- **Где:** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1329`.
- **Что не так:** `TextField(onChanged: filterNotifier.setSearchQuery)` синхронно запускает `computeShoppingListViewState` + полную пересборку `CustomScrollView` + Myers-diff (`SliverImplicitlyAnimatedList`) на **каждый нажатый символ** (и дополнительно из-за бага 1.2 отправляет запись в Firestore).
- **Как исправить:** добавить `Timer? _searchDebounceTimer` на 150–180ms (с мгновенной очисткой при пустой строке и `cancel()` в `dispose()`).

#### 2.4. [P0 | L] Неограниченные стримы Firestore и клиентские O(N)-пересчёты при 1 000–10 000 товарах
- **Где:** `lib/features/items/providers/items_providers.dart:55-76`, `lib/ui/screens/statistics/providers/statistics_providers.dart:370-390`, `lib/features/items/providers/item_suggestions_provider.dart:99`, `lib/features/items/data/items_repository.dart:465`.
- **Что не так:** `familyAllItemsStreamProvider`, `itemsByListStreamProvider`, `shoppingListsStreamProvider` и `familyTransactionsStreamProvider` (для `allTime`) подписываются на **все** документы без `limit`. Открытие формы товара (ради подсказок), пустого списка (`FrequentPurchasesSection`) или статистики вытягивает всю историю семьи. При 5k–10k элементах каждое изменение товара вызывает `listEquals` на 10 000 объектах + синхронный пересчёт статистики и подсказок в UI-изоляте (50–250ms фриз) и рост биллинга Firestore. Кроме того, `renameItemsStore` читает всю коллекцию `items`.
- **Как исправить:**
  1. Для `familyItemSuggestionsProvider` ограничить запрос последними `limit: 300` товарами (или хранить денормализованный документ частых покупок).
  2. В `statisticsSummaryProvider` убрать подписку на `familyAllItemsStreamProvider` для купленных товаров (использовать только `transactions` с датным диапазоном/пагинацией, а для `totalPlanned` — запрос `where('isDone', isEqualTo: false)`).
  3. Разделить стримы активных и архивных списков (`where('isArchived', isEqualTo: false)` + пагинация архива по 30 шт.).
  4. В `renameItemsStore` фильтровать через `where('storeKey', whereIn: ...)` чанками.

#### 2.5. [P1 | M] `setState` на 60–120fps в `Swipeable*` перестраивает всю плитку товара + eager `AnimationController` на каждую строку
- **Где:** `lib/ui/components/cards/swipeable_shopping_item_tile.dart:49-93, 158-304`, `lib/ui/components/cards/swipeable_shopping_list_card.dart:54-88`, `lib/ui/components/cards/swipeable_settings_tile.dart:33-80`.
- **Что не так:** каждый кадр свайпа и пружинного возврата вызывает `setState`, заново перестраивая `ShoppingItemTile`, `StoreBadge`, `AppAvatarGlyph`, `AppCachedImage`, `ProductIconResolver.resolve` и `Semantics`. Кроме того, каждый смонтированный элемент списка сразу создаёт `AnimationController` + `Ticker` в `initState`, даже если его никогда не свайпают.
- **Как исправить:** вынести смещение в `ValueNotifier<double>` + `ValueListenableBuilder(child: tile, ...)` (плитка не перестраивается вообще), а `AnimationController` создавать лениво при первом свайпе.

#### 2.6. [P1 | S] Лазер сканера штрихкодов вызывает layout+paint на 60–120fps без `RepaintBoundary`
- **Где:** `lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:51-66, 146-172`.
- **Что не так:** `AnimatedBuilder` меняет `Positioned(top: ...)` на каждом тике бесконечной анимации, заставляя родительский `Stack` пересчитывать layout каждый кадр поверх нативного `MobileScanner` без `RepaintBoundary`.
- **Как исправить:** обернуть камеру и лазер в `RepaintBoundary`, а сам лазер двигать через `Transform.translate(offset: Offset(0, anim.value * 135), child: ...)` (только compositor, без layout).

#### 2.7. [P1 | M] Избыточные подписки (`ShoppingListDetailRouteScreen`, `SettingsScreen`) и O(N×M) без кэша в статистике/фильтрах
- **Где:**
  - `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:123`: `ref.watch(shoppingListsStreamProvider(familyId))` без `.select(...)` — изменение любого другого списка или счётчика перестраивает экран открытого списка.
  - `lib/ui/screens/settings/settings_screen.dart:49-96`: 3 широких `ref.watch` без `.select`, `ListenableBuilder` вокруг всего `Scaffold` (пересортирует `buildSortedMembersList` при переключении тумблера уведомлений) + мутация `_controller` прямо в `build()`.
  - `lib/ui/screens/statistics/providers/statistics_providers.dart:175`: `resolveSyncedStoreKey` вызывается на каждый товар без локального `storeCache` (в отличие от `shopping_list_providers.dart:228`).
  - `lib/ui/screens/shopping_list/widgets/notion_filter_popover.dart:287-405`: 6 проходов по `widget.items` и 3 некэшированных `resolveSyncedStoreKey` на элемент внутри `build()` при каждом клике по чекбоксу.
- **Как исправить:** сузить подписки через `.select`, перенести синк контроллера настроек в `ref.listen`, добавить локальный `storeCache` в `computeStatisticsSummary` и предрасчёт счётчиков в `initState`/`didUpdateWidget` поповера фильтров.

#### 2.8. [P1 | M] Сетевой водопад штрихкодов, 300 KB JSON Open Food Facts в главном изоляте и последовательный `addItem` при голосе
- **Где:** `lib/features/items/services/open_food_facts_service.dart:74-93`, `lib/features/items/services/barcode_catalog_service.dart:48-53, 373-426`, `lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:158-169`, `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:898-909`.
- **Что не так:**
  1. Запрос к Open Food Facts идёт без `?fields=...` (прилетает 50–300 KB JSON вместо ~2 KB), а `jsonDecode(utf8.decode(...))` выполняется синхронно на главном потоке.
  2. `lookupOnline` делает до 5 последовательных чтений Firestore, а затем до 5 итераций `Future.wait([kroger, walmart, off])` с 2–3 ретраями (до ~35 запросов на неизвестный штрихкод, причём ретраит даже `resource-exhausted`!), а `onDetect` не проверяет `isScanningLookup`.
  3. Добавление N товаров из голоса делает N последовательных `await repo.addItem` + N записей активности (и N пушей + N Myers-diffов) вместо `repo.addItemsBatch(newItems)`.
- **Как исправить:** добавить `?fields=product_name,product_name_ru,product_name_en,generic_name,brands,quantity,image_front_small_url,image_small_url,image_front_url,image_url,categories,stores` (сокращает трафик на ~95%), ограничить внешние запросы 2 каноническими вариантами кода, убрать `'resource-exhausted'` из ретраев, проверять `if (controller.isScanningLookup) return;` в `onDetect`, использовать `addItemsBatch`.

#### 2.9. [P1 | M] Холодный старт и каскад пост-стартовых ребилдов + ~4.3 MB лишних ассетов/шрифтов
- **Где:** `lib/main.dart:17-27`, `lib/app/app.dart:26-29`, `pubspec.yaml:85-97`, `lib/assets/images/`, `assets/fonts/`.
- **Что не так:**
  1. `main()` последовательно ждёт `Firebase.initializeApp()` и `initializeAppCheck()`, а `SharedPreferences.getInstance()` не прогревается заранее — 7+ провайдеров читают его асинхронно уже после `runApp()`, вызывая каскад перестроек `MaterialApp.router` и мигание темы/локали на первых кадрах.
  2. 26 PNG-маскотов 1024×1024 занимают **2.7 MB** (`sam_*_dark.png` — 112–160 KB каждый); 5 TTF-начертаний Inter весят **1.63 MB**, при этом `Inter-ExtraBold.ttf` (327 KB) используется в **1 строке** (`lib/ui/screens/settings/widgets/settings_dialogs.dart:129` — в мёртвом диалоге!); в папке ассетов лежат два `.DS_Store`.
- **Как исправить:** прогревать `SharedPreferences.getInstance()` параллельно с `Firebase.initializeApp()` через `Future.wait` и пробрасывать в `ProviderScope(overrides: [...])`; ужать маскоты до 640×640 WebP (-~2 MB), удалить `Inter-ExtraBold.ttf` и `.DS_Store`, сабсеттить оставшиеся 4 шрифта под Latin+Cyrillic (или перейти на 1 variable font, -~1.2 MB).

#### 2.10. [P2–P3 | S] Вторичные оптимизации рендеринга, батареи и памяти
- **Фоновый поллинг DNS в офлайне (`P2 | S`):** в `lib/core/network/sync_status_provider.dart:213` `_recoveryTimer` опрашивает `InternetAddress.lookup` каждые 5 секунд бесконечно, не приостанавливаясь в background (расход батареи).
- **Отсутствие `RepaintBoundary` и аллокации в `paint()`/`build()` (`P2 | S`):** `lib/ui/components/illustrations/mascot_illustration.dart:323-443` (`CelebrationMascot` без `RepaintBoundary` + до 1080 аллокаций `Path()` в секунду); `lib/ui/components/feedback/in_app_notification_overlay.dart:270-303` (анимация тени без `RepaintBoundary` + безразмерный `_seenEventIds`); `Listenable.merge` в `lib/ui/screens/item_form/item_form_screen.dart:368` и меню в `lib/ui/screens/statistics/statistics_screen.dart:426` пересоздаются в `build()`; `lib/ui/screens/statistics/widgets/notion_family_contribution.dart:43-123` агрегирует и сортирует покупки прямо в `build()`.
- **UI-изолят и кэш (`P2 | S`):** в `lib/ui/screens/item_form/controllers/item_form_controller.dart:802, 962-972` `VoiceItemParser.parseMultiple` прогоняется синхронно на каждый `partialResult` речи (нужен throttle ~120ms); в `lib/features/items/utils/product_icon_resolver.dart:263` `_resolveCache.clear()` при >500 вызывает cache stampede (заменить на LRU); в `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1034` отключать Myers-diff (`SliverImplicitlyAnimatedList` -> `SliverList.builder`) при поиске или >100 товарах.
- **Мелкие утечки/лишние запросы (`P3 | S`):** не закрываются `http.Client` в `OpenFoodFactsService`/`WalmartProductService`; `lib/features/items/data/items_repository.dart:249-255` делает лишний `docRef.get()` перед удалением каждого товара без фото; в `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1122` создаётся N слушателей `_isInlineAddFocusedNotifier` вместо одного `_FocusSliverIgnorePointer`.

---

## 4. Раздел 3 — UX (Пользовательский опыт и доступность)

### Текущее состояние и сильные стороны (AS-IS)
- **Продуманный интерактивный онбординг внутри списка:** 4 стартовых товара в `lib/features/items/utils/onboarding_starter_items.dart:60-118` наглядно обучают свайпу вправо, свайпу влево, редактированию по тапу и быстрому добавлению, при этом корректно исключены из статистики и подсказок.
- **Быстрый цикл добавления и защита от ошибок:** `lib/ui/screens/shopping_list/widgets/smart_action_dock.dart` позволяет добавлять товары в одну строку с быстрыми чипами количества/магазина/тега; `lib/ui/components/feedback/app_snackbar.dart:26-350` даёт визуальный таймер Undo на удаление, смену статуса и архивацию; `PopScope` защищает несохранённые изменения в `ItemFormScreen`, `StoreFormScreen` и `TagFormScreen`.
- **Хорошая база доступности (a11y):** есть специализированный тест `test/screens/accessibility_a11y_test.dart`, глобальное ограничение `MediaQuery.withClampedTextScaling(minScaleFactor: 0.85, maxScaleFactor: 2.0)` в `lib/app/app.dart:42-44`, переключение `lib/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart:90-93` в `Wrap` при `textScale >= 1.5`, `liveRegion: true` на тостах, `SyncStatusBanner` и ошибках голоса, а также объединённые семантические описания на карточках товаров/списков/KPI.
- **Нативные системные мосты:** реализованы `MethodChannel` для шаринга, `FLAG_SECURE`/blur-шторки приватности и открытия системных настроек на Android (`MainActivity.kt:15-73`) и iOS (`AppDelegate.swift:16-99`, `SceneDelegate.swift:20-47`).

### Выявленные проблемы UX и a11y и конкретные рекомендации (TO-BE)

#### 3.1. Пользовательские сценарии и точки трения

- **[P0 | M] Полностью отсутствует удаление аккаунта (блокер App Store 5.1.1(v) и Google Play Data Deletion)**
  - **Где:** `lib/ui/screens/settings/widgets/settings_section_cards.dart:461-549`, `lib/ui/screens/settings/controllers/settings_controller.dart`.
  - **Что не так:** в настройках есть только «Выйти», но нет сценария удаления учётной записи.
  - **Как исправить:** добавить пункт «Удалить аккаунт» в `SettingsSupportCard` с подтверждением + re-authentication (пароль/Google) и Cloud Function, удаляющей `users/{uid}`, `fcm_tokens`, аватар, выход/удаление семьи и пользователя Firebase Auth.

- **[P0 | S] Кнопка «Sign in with Apple» — нерабочая заглушка при активном Google Sign-In (блокер App Store 4.8)**
  - **Где:** `lib/ui/screens/auth/auth_screen.dart:98-104, 670-675`, `lib/features/auth/data/auth_service.dart:29` (`isAppleSignInEnabled = false`).
  - **Что не так:** кнопка отображается наравне с Google, но при нажатии выдаёт тост `appleAuthLater`. По правилам App Store любое приложение со сторонним соцлогином (Google) обязано поддерживать полноценный Sign in with Apple.
  - **Как исправить:** включить `isAppleSignInEnabled = true` и настроить capability в Xcode перед iOS-релизом (на Android кнопку можно не показывать или скрыть до активации).

- **[P1 | S] Потеря данных: переключатель «Добавить ещё» + голосовой ввод нескольких товаров молча удаляет всё**
  - **Где:** `lib/ui/screens/item_form/item_form_screen.dart:243-263`, `lib/ui/screens/item_form/controllers/item_form_controller.dart:1072-1086`, `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:739-742`.
  - **Что не так:** при >1 распознанном товаре `prepareSaveResult` возвращает `{'isMultiple': true, 'items': [...]}` без ключа `'name'`. При активном `_addMoreEnabled` вызывается `onSaveAndContinue` -> `_persistNewItemFromMap`, который видит пустой `name`, тихо делает `return`, очищает форму и показывает пустой тост `itemAddedContinuously('')` — все продиктованные товары теряются.
  - **Как исправить:** вынести общую функцию `_persistItemsFromResult(Map<String, dynamic> result)` с поддержкой `isMultiple == true` и вызывать её и в `onSaveAndContinue`, и в обычном сохранении.

- **[P1 | S] Свайп влево в архиве показывает серый «Архив», но выполняет безвозвратное удаление**
  - **Где:** `lib/ui/components/cards/swipeable_shopping_list_card.dart:97-101, 213-249`, `lib/ui/screens/shopping_list/archived_lists_screen.dart:175-186`.
  - **Что не так:** `ArchivedListsScreen` передаёт `isDone: true, onArchive: null, onDelete: _deletePermanently`. Фон свайпа проверяет только `isDone` и рисует серый «Архив», а `_onHorizontalDragEnd` проверяет `isDone && onArchive != null` и вызывает `onDelete()`. При свайпе вправо фон пишет «Купить» вместо «Восстановить».
  - **Как исправить:**
```dart
// lib/ui/components/cards/swipeable_shopping_list_card.dart (в _buildLeftSwipeBackground)
final showArchive = widget.isDone && widget.onArchive != null;
// Использовать showArchive вместо widget.isDone для цвета, иконки и текста,
// а для архива передать опциональный rightSwipeLabel (context.l10n.restoreAction).
```

- **[P1 | S] «Холодный» запрос разрешения на Push-уведомления до создания семьи**
  - **Где:** `lib/app/app.dart:180-190`, `lib/core/notifications/push_notification_service.dart:389-396`.
  - **Что не так:** сразу после входа/подтверждения email (ещё на `FamilySetupScreen`) приложение без объяснения выбрасывает системный диалог Push. На iOS отказ здесь необратим без похода в Настройки.
  - **Как исправить:** вызывать `requestPermissionAndRegister` только после появления `familyId != null` и после короткого pre-permission Notion-диалога («Сообщать, когда семья добавит или купит товар»).

- **[P1 | M] Голосовой ввод и сканер штрихкодов спрятаны за неочевидной иконкой `open_in_full_rounded`**
  - **Где:** `lib/ui/screens/shopping_list/widgets/smart_action_dock.dart:288-295`.
  - **Что не так:** на главном экране списка нет ни микрофона, ни иконки штрихкода — две ключевые фичи скрыты за кнопкой разворачивания формы, хотя `SingleShoppingListScreen._addItem` уже принимает `ItemInputMode.voice` и `ItemInputMode.scan`.
  - **Как исправить:** при пустом текстовом поле показывать в `SmartActionDock` компактные кнопки микрофона и штрихкода рядом с `open_in_full_rounded`.

- **[P2 | S–M] Прочие точки трения сценариев:**
  - **Длинный онбординг (11–14 действий + переключение в почту):** после создания семьи `lib/ui/screens/shopping_list/shopping_lists_overview_screen.dart:446-465` встречает пустым экраном вместо автосоздания первого списка «Продукты» со стартовыми товарами.
  - **Случайное закрытие OTP-диалога:** в `lib/ui/screens/auth/verify_email_code_screen.dart:29` стоит `barrierDismissible: true` — случайный тап мимо закрывает диалог и стирает `_pendingRegistration`, заставляя заново ждать 60с кулдаун (плюс таймер на `Timer.periodic` замирает при уходе в почтовое приложение вместо расчёта от `DateTime`).
  - **Забытая очистка купленного:** `lib/ui/components/dialogs/clear_purchased_dialog.dart` готов и локализован, но нигде не подключён в шапке Зоны 2 `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1466-1499`.
  - **Нет кнопки «Сбросить фильтры» в пустом отфильтрованном списке:** `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1393-1401` (для поиска кнопка есть, для фильтров — нет).
  - **Вшитый бейдж `PRO` у всех пользователей:** `lib/ui/screens/settings/widgets/settings_profile_card.dart:459-491` показывает `PRO` в профиле, хотя модалка подписки говорит «Скоро».
  - **Архивный список открывается без баннера «В архиве»:** `lib/ui/screens/shopping_list/archived_lists_screen.dart:186-196` делает `Navigator.pop` и открывает список как обычный активный, без кнопки «Восстановить» и с возвратом на Overview вместо Archive.

#### 3.2. Информационная архитектура, навигация, формы и обратная связь

- **[P1 | S] Плавающая нижняя панель перекрывается системной 3-кнопочной навигацией Android**
  - **Где:** `lib/ui/screens/shopping_list/shopping_list_screen.dart:64-66`.
  - **Что не так:** `final safeBottom = bottomInset > 0 ? (bottomInset - 8.0).clamp(12.0, 24.0) : 14.0;`. На Android с 3-кнопочной панелью `viewPadding.bottom == 48.0`, но `.clamp(12.0, 24.0)` срезает отступ вдвое — нижние вкладки уходят под системные кнопки.
  - **Как исправить:** `final safeBottom = bottomInset > 0 ? math.max(12.0, bottomInset + 4.0) : 14.0;` (или `SafeArea(top: false)`).

- **[P1 | S] Отрицательные числа, `NaN` и `Infinity` проходят `DecimalTextInputFormatter`**
  - **Где:** `lib/ui/screens/item_form/widgets/item_form_property_shared.dart:8-41`, `lib/ui/screens/item_form/controllers/item_form_controller.dart:1093`, `lib/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart:58`.
  - **Что не так:** `double.tryParse(newText)` пропускает `-5`, `+10`, `NaN`, `Infinity`, `1e5` при вставке; `decimalRange: 2` не учитывает JPY (`decimalDigits == 0`); а `NotionEditBudgetDialog` округляет дробный бюджет через `toStringAsFixed(0)` и не имеет `maxLength`.
  - **Как исправить:** валидировать строго регулярным выражением `RegExp(decimalRange == 0 ? r'^\d*$' : r'^\d*(\.\d{0,' '$decimalRange' r'})?$')`, проверять `price.isFinite && price >= 0` и добавить `maxLength: 9`.

- **[P1 | S] Поле кастомного количества (`5+`) не даёт стереть цифру**
  - **Где:** `lib/ui/screens/item_form/widgets/item_form_properties_card.dart:222-232`.
  - **Что не так:** при очистке поля (`val.isEmpty`) код мгновенно подставляет `'1'`, из-за чего попытка стереть `5` и ввести `12` превращается в `112`.
  - **Как исправить:** допускать пустую строку во время редактирования и нормализовать пустое/`0` -> `1` при потере фокуса или в `prepareSaveResult`.

- **[P1 | S] Нет защиты от двойного нажатия при создании списка и переключении товара**
  - **Где:** `lib/ui/screens/shopping_list/shopping_lists_overview_screen.dart:74-194`, `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:547-578`.
  - **Как исправить:** держать `_isCreatingList` (или спиннер внутри `NotionEditListDialog` до завершения Firestore-записи) и `Set<String> _togglingItemIds` на время `_toggleItem`.

- **[P2 | S] Пробелы форм, навигации и состояний:**
  - В `lib/ui/screens/auth/auth_screen.dart:346-496` нет цепочки `FocusNode` (Next на пароле попадает в иконку глазика вместо поля имени); в `ItemFormScreen` у Name/Price/Note нет `TextInputAction.next`/`done`; в `lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:422-460` нет `TextInputAction.search`/`onSubmitted`.
  - В `lib/ui/screens/settings/settings_screen.dart:53-65` отсутствует обработка `hasError` -> `ErrorState(onRetry: ...)`.
  - В `lib/ui/screens/statistics/statistics_screen.dart:416-424` при удалении выбранного списка пилюля пишет «Все списки», а провайдер продолжает фильтровать по удалённому `_selectedListId` (показывая `$0`).
  - `lib/ui/screens/shopping_list/providers/shopping_list_providers.dart:206` использует `.autoDispose`, поэтому выбранная пользователем группировка («По магазинам») сбрасывается при каждом возврате назад.
  - В `lib/ui/components/states/loading_state.dart:21` голый `CircularProgressIndicator` без скелетонов; в `lib/ui/components/states/error_state.dart:23-50` сырой Material-стиль вне `AppThemeColors`.
  - В `lib/ui/components/cards/swipeable_shopping_list_card.dart:79-106` отсутствует `HapticFeedback` (в отличие от `SwipeableShoppingItemTile`).

#### 3.3. Доступность (Accessibility / a11y)

- **[P0 | M] Свайп-действия полностью недоступны пользователям TalkBack и VoiceOver**
  - **Где:** `lib/ui/components/cards/swipeable_shopping_item_tile.dart:185-196`, `lib/ui/components/cards/swipeable_shopping_list_card.dart:140-156`, `lib/ui/components/cards/swipeable_settings_tile.dart:121-133`.
  - **Что не так:** свайпы реализованы через голый `GestureDetector(onHorizontalDrag...)` без `Semantics(customSemanticsActions: ...)`. При этом `ShoppingItemTile` даже не привязывает переданный `onToggle` ни к какому тапу — при включённом скринридере (где горизонтальный свайп листает фокус) **невозможно** отметить товар купленным, архивировать список или удалить позицию.
  - **Как исправить:** обернуть каждый `Swipeable*` в `Semantics(customSemanticsActions: { CustomSemanticsAction(label: ...): widget.onToggle, CustomSemanticsAction(label: context.l10n.deleteAction): widget.onDelete })`.

- **[P0 | M] Сломана клавиатурная/Switch-активация всех кнопок `AppButton` и `SpringyButton`**
  - **Где:** `lib/ui/components/buttons/app_button.dart:129-140`, `lib/ui/components/buttons/springy_button.dart:98-113`.
  - **Что не так:** `AppButton` оборачивает `FilledButton`/`TextButton` в `IgnorePointer` и передаёт нажатие в `SpringyButton` (`GestureDetector(onTap: ...)`). Пользователь с внешней клавиатурой или Switch Access фокусируется на кнопке, но `Enter`/`Space` не вызывают `onPressed`.
  - **Как исправить:** заменить `GestureDetector` в `SpringyButton` на `FocusableActionDetector` + `Actions` с обработкой `ActivateIntent`/`ButtonActivateIntent` (или `InkWell` с `Colors.transparent`).

- **[P1 | S–M] Неразмеченные контролы, OTP-поле, сетки и отсутствующие `liveRegion`:**
  - **Без `tooltip`/`semanticLabel`:** кнопка «Назад» в `lib/ui/components/app_top_bar.dart:49-62` и `lib/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart:179-317`; кнопки `-/+` и крестики сброса в `lib/ui/screens/shopping_list/widgets/smart_action_dock.dart:343-591`; кнопки закрытия/назад в `lib/ui/components/feedback/in_app_notification_overlay.dart:390-403`, `lib/ui/components/qr/notion_qr_scanner_dialog.dart:174-186`, `lib/ui/screens/settings/widgets/currency_picker_sheet.dart:97-110`, `lib/ui/screens/settings/widgets/avatar_picker_sheet.dart:66-82`; сетки иконок/цветов/аватаров в `NotionEditListDialog`, `TagFormScreen`, `AvatarPickerSheet`; QR `CustomPaint` (`lib/ui/components/qr/notion_qr_code_view.dart:34-53`).
  - **OTP-ввод (`lib/ui/screens/auth/verify_email_code_screen.dart:174-259`):** невидимый `TextField` без `labelText`, а 6 визуальных ячеек не обёрнуты в `ExcludeSemantics` -> дублирование озвучки.
  - **Нет `Semantics(liveRegion: true)` на асинхронных статусах:** входящие баннеры в `lib/ui/components/feedback/in_app_notification_overlay.dart:259-414`, результаты/ошибки сканера штрихкодов (`lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:178-414`), ошибка QR-сканера и `_inlineError` в `VerifyEmailCodeScreen` (`:407-414`).
  - **Нет `selected`/`expanded` на пикерах и аккордеонах**, плюс **дублирование озвучки** в 7 компонентах (`ShoppingListScreen._buildNavBarItem`, `AppSegmentedControl`, `AppButton`, `SocialAuthButton`, `_FrequentPurchaseChip`, `SyncStatusBanner`, `WelcomeScreen` Skip), где `Semantics(label: ...)` оборачивает `Text(...)` без `excludeSemantics: true`.
  - **Overlay-поповеры (`lib/ui/components/popovers/notion_anchored_popover.dart:553-585`)** используют `OverlayEntry` без `Semantics(scopesRoute: true, explicitChildNodes: true)` — скринридер уходит на фоновый экран под поповером.

- **[P1 | M] Более 20 интерактивных зон меньше минимальных 44–48 dp**
  - Критично мелкие (<36 dp): крестики сброса в `SmartActionDock` (~**15×15 dp**), карандаш названия списка в `ShoppingListSliverAppBar` (**15×15 dp**), кнопки сброса в `NotionFilterPopover`/`StoreSelector`/`TagSelector` (**13–18 dp** по высоте), ссылки «Войти/Регистрация» в `AuthScreen` (**18 dp**), кнопка закрытия в `AvatarPickerSheet`/`NotionQrScannerDialog`/`CurrencyPickerSheet` (**22–26 dp**), `-/+` в `SmartActionDock` (**26×28 dp**), кнопка удаления участника в `SettingsFamilyCard` (**28×28 dp**), пилюли количества `1–5+` (**30×28 dp**), 7-колоночные сетки иконок/цветов (~**31–36 dp** на экране 320–360 dp), кнопки `ConfirmDialog` (**32–34 dp**).
  - **Как исправить:** сохранить компактный визуальный стиль Notion, но обернуть кликабельные зоны в прозрачный hit-target `minWidth: 48, minHeight: 48` (для сеток на узких экранах использовать `crossAxisCount: 5` при `width <= 360`), и добавить в `test/screens/accessibility_a11y_test.dart` проверки `meetsGuideline(androidTapTargetGuideline)` и `meetsGuideline(labeledTapTargetGuideline)`.

---

## 5. Раздел 4 — UI (Визуальный интерфейс и дизайн-система)

> *Напоминание:* живые скриншоты экранов не предоставлены; оценка проведена по коду темы, виджетов, ассетов, ARB-файлов и правилам Notion-дизайна и локализации из `GEMINI.md`.

### Текущее состояние и сильные стороны (AS-IS)
- **Зрелая токен-архитектура:** `AppThemeColors` (76 токенов, `lib/ui/theme/app_theme.dart:15-380`) с `lerp()` и HSL-адаптацией иконок для Dark Mode (`adaptIconColor`, `adaptIconBackground`, `adaptIconBorder`); встроенный шрифт `Inter` с табличными цифрами (`AppFonts.number`); нулевые Material-рипплы (`NoSplash.splashFactory`) и нулевой `showModalBottomSheet` (везде компактные Notion-поповеры `showGeneralDialog`); квадратные Notion-чекбоксы 16–18px с радиусом 4px.
- **Проработанный арт для Dark Mode:** все 13 маскотов Sam имеют отдельные `_dark.png` версии (`lib/ui/components/illustrations/mascot_illustration.dart`), 16 аватаров используют специальные приглушённые тёмные пастели (`lib/ui/theme/app_avatars.dart`).
- **Адаптивность ширины и локализация:** ограничение `AppSpacing.maxContentWidth = 680.0` для планшетов и альбомной ориентации; идеальный паритет 620 / 620 ключей в `app_en.arb` и `app_ru.arb`.

### Выявленные проблемы UI и конкретные исправления (TO-BE)

#### 4.1. [P1 | S] Утечка захардкоженных светлых цветов из `AppTextStyles` в Dark Mode
- **Где:** `lib/ui/theme/app_text_styles.dart:29-193` и 6 вызовов без переопределения `.copyWith(color: ...)`: `lib/ui/screens/auth/auth_screen.dart:507, 641, 689`, `lib/ui/screens/auth/verify_email_code_screen.dart:412`, `lib/ui/screens/family_setup/family_setup_screen.dart:537`, `lib/ui/screens/shopping_list/widgets/notion_filter_popover.dart:629`.
- **Что не так:** вопреки комментарию в шапке файла, 12 статических стилей зашивают `AppColors.*` светлой темы. В Dark Mode `authError` (`#DC2626`) падает до **3.37:1** на `#202020`, `authDivider`/`authFooter` (`#686764`) — до **3.11:1**, `bodySecondary` (`#646464`) в поповере фильтров — до **2.75:1** (провал WCAG AA 4.5:1).
- **Как исправить:** убрать захардкоженный `color:` из `AppTextStyles` и всегда передавать `colors.error` / `colors.textSecondary` / `colors.textTertiary` в местах вызова.

#### 4.2. [P1 | S] Подтверждённые провалы контрастности WCAG AA (< 4.5:1) в активных чипах, кнопках и пастелях
- **Где и точные расчёты WCAG 2.1:**
  1. **Кнопка `_addMoreEnabled` (`lib/ui/screens/item_form/item_form_screen.dart:816-818`):** белый текст на `colors.primaryAccent` (`#6BB389` в Dark = **2.49:1**, `#639A74` в Light = **3.28:1** — провал даже AA-Large). Заменить фон на `colors.primary` (`#4A7C59`, **4.86:1**).
  2. **Активные пилюли фильтров и дока в Dark Mode (`lib/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart:268`, `lib/ui/screens/shopping_list/widgets/smart_action_dock.dart:382`):** текст использует `colors.primary` (`#4A7C59`, не меняется в `AppThemeColors.dark`) -> **2.97:1** на тёмной пилюле.
  3. **Выбранные чипы в Light Mode (`lib/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart:330`, `lib/ui/screens/item_form/widgets/item_form_properties_card.dart:127`):** `colors.primaryAccent` (`#639A74`) на `#E9F1EC` = **2.85:1**.
  4. **Светлые пастели Notion (`P2 | S`, `lib/ui/theme/app_colors.dart:68-89`):** `notionYellow` на `notionYellowBg` (**2.48:1**, используется на карточке бюджета при 80–99%!), `notionOrange` (**2.81:1**), `notionRed` (**3.71:1**), `notionBlue` (**3.95:1**), `notionGreen`/`notionPurple` (**3.99:1**); приглушённый `StoreBadge` (`lib/ui/components/chips/store_badge.dart:228`) = **2.31:1**; Undo-кнопка в `lib/ui/components/feedback/app_snackbar.dart:279` (`primary` на `primaryContainer` = **4.12:1**, заменить на `colors.onPrimaryContainer`).
  5. **Рамки неотмеченных чекбоксов (`lib/ui/screens/shopping_list/widgets/notion_filter_popover.dart:767`, `lib/ui/screens/shopping_list/widgets/recipe_import_section.dart:726`):** `outlineVariant`/`outline` дают **1.12–1.39:1** (провал WCAG 1.4.11 Non-text Contrast 3:1).
- **Как исправить:** ввести на `AppThemeColors` семантический токен `Color get primaryText => isDark ? primaryAccent : primaryDark;` (>5.1:1 в обеих темах), затемнить светлые Notion-foreground пастели на 10–15% и использовать `colors.textTertiary` для рамок чекбоксов.

#### 4.3. [P1 | S] Белое свечение тени под нижней панелью и сырые цвета тегов в Dark Mode
- **Где:**
  - `lib/ui/screens/shopping_list/shopping_list_screen.dart:92-103`: `BoxShadow(color: colors.textPrimary.withValues(alpha: 0.06))` — в Dark Mode `textPrimary` это `#E6E6E5`, поэтому панель отбрасывает белое свечение вместо тени. Заменить на `Colors.black.withValues(alpha: colors.isDark ? 0.36 : 0.06)`.
  - **5 экранов с сырым `Color(tag.colorValue)` без `adaptIconColor`:** `lib/ui/screens/settings/tags_settings_screen.dart:102`, `lib/ui/screens/settings/tag_form_screen.dart:526`, `lib/ui/screens/item_form/widgets/item_form_tag_picker.dart:71`, `lib/ui/screens/shopping_list/widgets/smart_action_dock.dart:571`, `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1066` (плюс светлые `AppColors.notionWarmGreyBg`/`notionYellowBg` зашиваются прямо в модели `StoreBreakdownEntry` в `lib/ui/screens/statistics/providers/statistics_providers.dart:197-249`). Вынести общий `resolveTagColors(Color base)` в `AppThemeColors`.
  - **Скроллбар и поповеры (`P2 | S`):** `lib/ui/theme/app_scroll_physics.dart:341` хардкодит светлый `AppColors.textSecondary` (ползунок почти невидим в Dark Mode); поповеры `lib/ui/components/popovers/notion_anchored_popover.dart:219` используют `colors.background` (`#191919`), из-за чего в Dark Mode меню темнее карточек под ним (`#202020`) — перевести на `colors.surface`.

#### 4.4. [P1 | M] Нарушения обязательного правила локализации (`GEMINI.md` Rule 1) и RU-плюрализации
- **Где:**
  1. `lib/ui/screens/item_form/widgets/item_form_voice_section.dart:409` и `lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:333`: выводят `StoreType.label` (`'Other'`) вместо уже существующего `StoreType.localizedLabel(context)`.
  2. `lib/features/items/utils/list_icon_resolver.dart:35-198` (21 метка) и `lib/features/items/utils/product_icon_resolver.dart:91-228` (18 категорий): двуязычные строки зашиты в Dart вместо ARB.
  3. `lib/core/utils/user_display_name.dart:13` (`'User'`), `lib/features/family/data/family_repository.dart:82` (`'My Family'`), `lib/ui/screens/auth/verify_email_code_screen.dart:270` (`'example@mail.ru'`), `lib/ui/screens/settings/widgets/settings_dialogs.dart:125` (`'FAMILY'`), `lib/core/notifications/push_notification_service.dart:53-55` (английский канал Android-уведомлений).
  4. **Сломанная русская плюрализация для 21, 31, 41…:** в `lib/l10n/app_ru.arb:99, 270, 294, 419, 428` написано `one{Найден 1 товар}` / `one{1 товар}` — по правилам CLDR для `ru` ветка `one` срабатывает на `21`, `31`, `41`, выводя `"Найден 1 товар"` для 21 товара! Заменить `1` на `{count}`.
  5. **Локаль форматирования чисел:** `lib/core/utils/string_utils.dart:8-52` зашивает `'en_US'` и `'k'`/`'M'` (`1,500.50 ₽` и `150.0k ₽` в RU-локали).

#### 4.5. [P1 | S–M] Двойной учёт клавиатуры и 8 конкретных точек `RenderFlex overflowed` / обрезки на 320dp и 2.0×
- **Двойной отступ клавиатуры (`P1 | S`):** `lib/ui/screens/auth/auth_screen.dart:179-212` и `lib/ui/screens/family_setup/family_setup_screen.dart:236-277` читают `MediaQuery.viewInsetsOf(context).bottom` **над** `Scaffold(resizeToAvoidBottomInset: true)` и добавляют его к `padding.bottom` в `SingleChildScrollView`, получая ~300dp мёртвого пространства под формой.
- **Блокировка скролла `NeverScrollableScrollPhysics` (`P1 | S`):** `lib/ui/screens/auth/verify_email_code_screen.dart:287-289`, `lib/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart:207-209` и пустой `lib/ui/screens/shopping_list/shopping_lists_overview_screen.dart:418-465` (у последнего также нет нижнего отступа под плавающую навигацию при `extendBody: true`). Заменить на `const SnappyBouncingScrollPhysics()` — он и так отключает скролл, когда контент помещается!
- **Переполнения и обрезка при 320dp / RU / 2.0× (`P1 | M`):**
  1. `lib/ui/components/dialogs/confirm_dialog.dart:74-123`: кнопки в `Row` без `Wrap`/`Flexible` и без `SingleChildScrollView`.
  2. `lib/ui/screens/item_form/widgets/item_form_scanner_section.dart:298-355`: 3 бейджа в `Row` без `Wrap`.
  3. `lib/ui/screens/item_form/widgets/item_form_suggestions_section.dart:72-85`: фиксированный `SizedBox(height: 150)` для 3-строчного `GridView` обрезает текст при 2.0×.
  4. `lib/ui/screens/settings/tag_form_screen.dart:503-544`: чип превью тега рядом со `Spacer()` без `Flexible`.
  5. `lib/ui/screens/shopping_list/single_shopping_list_screen.dart:1593-1620`: `_ListZoneHeader` без `Flexible` на левой группе.
  6. `lib/ui/screens/settings/widgets/settings_section_cards.dart:67-121`: `trailing`-пилюли без ограничения ширины сжимают заголовок до 1–2 букв при 2.0×.
  7. Фиксированные высоты `height: 42/44/46/38/28` у CTA-кнопок и инпутов (`auth_screen.dart:542`, `family_setup_screen.dart:551`, `welcome_screen.dart:262`, `item_form_properties_card.dart:106-186`, OTP-ячейки `boxHeight: 48` в `verify_email_code_screen.dart:172`) — заменить на `BoxConstraints(minHeight: ...)`.
  8. Локальные жёсткие зажимы `maxScaleFactor: 1.3`/`1.35` и `FittedBox(scaleDown)` в `lib/ui/components/cards/shopping_item_tile.dart:196`, `lib/ui/screens/shopping_list/widgets/group_header_delegate.dart:60` и нижней навигации (`height: 54`).

#### 4.6. [P2–P3 | S–M] Дрейф дизайн-токенов, иконки, переходы и golden-тесты
- **Разнобой радиусов (`P2 | M`):** кнопки используют 3 радиуса (`8px` в `AppButton`, `10px` в `AppTheme`, `12px` в `item_form_screen.dart:819` и `notion_edit_budget_dialog.dart:411` — нарушение `GEMINI.md` Rule 3.3 «8–10px для кнопок»); в одной строке `ShoppingItemTile` соседствуют чипы с радиусами `5px`, `6px` и `7px`; 8 экранов вручную собирают `SpringyButton + Container` вместо `AppButton`.
- **Полировка (`P3 | S`):** круглый аватар с толстой `1.5px` цветной рамкой в `lib/ui/components/feedback/in_app_notification_overlay.dart:311` (везде скворкл `AppRadius.smallBorder` + `1px`); разный цвет Pro-бейджа на карточке (фиолетовый) и в модалке (зелёный) в `lib/ui/screens/statistics/widgets/notion_pro_teaser_card.dart:58`; `Icons.g_mobiledata` вместо фирменного значка Google; резкие склейки `NoTransitionPage` в `lib/core/router/app_router.dart:197-264` и нестилизованный `SplashScreen`; отсутствие Dark Mode golden-тестов в `test/goldens/`.

---

## 6. Раздел 5 — Функционал и продуктовое развитие

### Карта текущего функционала и оценка завершённости

| Модуль | Статус | Фактическое состояние и пробелы |
|---|---|---|
| **Аутентификация (Email+OTP, Google, Сброс пароля)** | Почти готов | Серверные OTP-коды, Google Sign-In, сброс пароля. **Нет Apple Sign-In** (выключен флагом) и **нет удаления аккаунта**. |
| **Семья и приглашения (QR, диплинк, код)** | Готов (есть пробелы) | Создание, вход по 6-значному коду, QR-сканер, `ScreenPrivacyGuard`. Нет ротации утёкшего `inviteCode`, неатомарный переход между семьями, мёртвый `CreateFamilyScreen`. |
| **Списки покупок и архив** | Готов (есть баги) | Мультисписки, 2 зоны, фильтры/группировка, архив, Undo. Баг перезаписи `totalCost` при поиске, баг свайпа в архиве, не подключён `showClearPurchasedDialog`. |
| **Форма товара (ручной ввод, подсказки, фото)** | Готов (есть баги) | Автоиконки, частые покупки, сжатие фото, офлайн-очередь Storage. Баги: `Add more` + multi-voice теряет товары, `onBarcodeScanned` после `dispose`, `-`/`NaN` в цене. |
| **Голосовой ввод (офлайн NLU + Gemini AI)** | Готов | Офлайн-парсер (`voice_item_parser.dart`) + серверное уточнение Gemini (`parseVoiceItems`). Баг автостарта с `'ru'` вместо `'ru_RU'` и без текстов ошибок разрешений (`item_form_screen.dart:143-146`). |
| **Сканер штрихкодов (5 уровней)** | Готов | Память -> диск -> Firestore -> Cloud Kroger/Walmart -> UPCItemDB -> Open Food Facts. Нет фонарика; избыточный сетевой водопад при промахе; в офлайне ждёт ~15–20с и пишет «Не найдено». |
| **Импорт рецептов (URL / текст -> AI + локальный)** | Готов | Серверный Gemini + защищённый SSRF fetch + мощный локальный JSON-LD/HTML/NLU парсер в `Isolate.run`. |
| **Статистика и месячный бюджет** | Готов (есть баги) | KPI, бюджет, разбивки по магазинам/тегам, вклад участников, леджер `transactions`. Игнорирует `item.currency`, зависает фильтр удалённого списка, `allTime` не ограничен. |
| **Кастомные магазины и теги** | Готов (есть баги) | CRUD, синк переименований. Фото магазинов пишутся локальным путём и не удаляются (`stores_service.dart:466`); теги ограничены 8 символами (`tag_form_screen.dart:113` — не влезают `"Vegetables"`, `"Хозтовары"`, `"Заморозка"`). |
| **Push и In-App уведомления** | Готов (есть пробелы) | FCM-токены, серверный триггер `functions/notifications.js`, настройки по типам событий. Пуши всегда ведут на `/shopping-list` (нет `listId`), нет батчинга при массовом чеке, при снятии галочки пишет «отметил(а)». |
| **Pro / Монетизация** | Заглушка | `NotionProTeaserCard` («Скоро») + вшитый бейдж `PRO` в профиле; IAP/entitlements нет. |

### Краевые случаи (Edge Cases)

1. **Мультивалютность (`[P1 | M]`):** `lib/core/currency/currency_provider.dart:84-99` и `lib/ui/screens/statistics/providers/statistics_providers.dart:157-164` полностью игнорируют `item.currency`. Смена валюты семьи с `RUB` на `USD` без предупреждения превращает молоко `100 ₽` в `$100` и бюджет `50 000 ₽` в `$50 000`, а импорт цены из Walmart API (`USD`) складывается напрямую с рублями. **Фикс:** предупреждать при смене валюты с предложением обновить бюджет, а в статистике/строках учитывать `item.currency` (или группировать итоги по валютам).
2. **Офлайн-сканирование и плохая сеть (`[P2 | S]`):** в офлайне `lib/features/items/services/barcode_catalog_service.dart:398-426` прогоняет ретраи по всем вариантам кода ~15–20с и выдаёт «Товар не найден» вместо «Нет интернета». **Фикс:** мгновенно прерывать цепочку при `SyncStatus.offline` / `SocketException` и показывать понятное офлайн-сообщение.
3. **Исключение из семьи при открытом приложении (`[P2 | S]`):** `lib/core/router/app_router.dart:54-63` молча закрывает все диалоги и выбрасывает на `/family-setup` без объяснения причины. **Фикс:** выставлять одноразовый notice-провайдер и показывать на `FamilySetupScreen` понятное уведомление.
4. **Смерть процесса ОС при переключении в почту за OTP (`[P2 | M]`):** `_pendingRegistration` в `lib/features/auth/controllers/auth_controller.dart:39` живёт только в RAM; на Android с малым ОЗУ переключение в Gmail убивает процесс и обнуляет регистрацию. **Фикс:** добавить `restorationScopeId` и сохранять метаданные незавершённой верификации.
5. **Отказы системных разрешений (`[P1–P2 | S]`):**
   - При автостарте голоса (`lib/ui/screens/item_form/item_form_screen.dart:143-146`) не передаются `permissionDeniedMessage`/`unavailableMessage` и используется `'ru'` вместо `'ru_RU'` — баннер отказа и кнопка «Открыть настройки» вообще не появляются.
   - В пикерах фото (`lib/ui/screens/item_form/widgets/item_form_image_sheet.dart:104-166`, `lib/ui/screens/settings/controllers/settings_controller.dart:279-291`, `lib/ui/screens/settings/store_form_screen.dart:125-141`) при отказе в галерее/камере нет кнопки перехода в Настройки.
6. **Экстремальные данные (`[P2 | S–L]`):** лимит тега `8` символов в `lib/ui/screens/settings/tag_form_screen.dart:113` режет стандартные категории (поднять до `20`); при 10 000 товарах неограниченные стримы и Myers-diff тормозят UI (см. Раздел 2.4).

### Идеи по развитию функционала

#### Quick Wins (высокий эффект, сложность S–M)
1. **Кнопки Микрофона и Штрихкода прямо в `SmartActionDock` (`S`):** выводит уже готовые фичи на первый экран списка, сокращая добавление в магазине с 3 тапов до 1.
2. **Подключить «Очистить купленные» + перенос некупленных в новый список (`S`):** активировать готовый `showClearPurchasedDialog` в Зоне 2 (с сохранением записей в `transactions`).
3. **Дублирование списка / шаблоны в 1 тап (`S–M`):** семьи регулярно покупают один и тот же недельный набор — клонирование завершённого/архивного списка экономит 15+ тапов.
4. **Диплинк из уведомлений в конкретный список + антиспам пушей (`S`):** добавить `listId` в `FamilyEvent` и `route: '/shopping-list/$listId'` в `functions/notifications.js`, плюс различать «купил(а)» / «вернул(а) в список» по `details`.
5. **Фонарик (torch) + серийное сканирование штрихкодов (`S`):** `controller.toggleTorch()` в `ItemFormScannerSection` и `NotionQrScannerDialog` + режим сканирования нескольких товаров подряд.
6. **Экспорт списка чек-листом в мессенджер (`S`):** переиспользовать `InviteShareService.shareText` для отправки текстового списка (`☐ Молоко ×2`) в WhatsApp/Telegram членам семьи без приложения.
7. **Сохранение группировки и сортировка списка (`S`):** запоминать `GroupingMode` на список и добавить сортировку (по алфавиту, цене, дате добавления).

#### Стратегические фичи (удержание и монетизация, сложность M–L)
1. **OCR чеков и история цен по магазинам — реальный якорь Pro (`L`):** фото бумажного чека через Gemini Vision автоматически отмечает купленные товары, заполняет фактические цены в `transactions` и сравнивает цены в разных магазинах (превращая заглушку `NotionProTeaserCard` в ценный платный функционал).
2. **Умная кладовая и напоминания о пополнении (`M–L`):** на базе уже существующего леджера `transactions` вычислять периодичность покупок базовых продуктов (молоко раз в 4 дня, кофе раз в 2 недели) и предлагать список «Пора докупить» в 1 тап.
3. **Режим «Я в магазине» (`M`):** `wakelock` экрана, крупные чекбоксы, автогруппировка по текущему магазину, живой счётчик корзины против бюджета и пуш семье *«Алексей в магазине — успейте дописать»*.
4. **Семейная книга рецептов + планировщик меню на неделю (`L`):** расширение `RecipeImportService` с сохранением рецептов и сведением ингредиентов нескольких блюд (со сложением количеств) в один список покупок.
5. **Universal Links / App Links для инвайтов (`M`):** заменить `sambag://` на HTTPS-ссылку с перенаправлением в стор и отложенным входом в семью.
6. **Домашние виджеты (WidgetKit / Android AppWidget) и голосовые шорткаты Siri/Google Assistant (`L`):** быстрое добавление товаров и счётчик покупок с экрана «Домой».

---

## 7. План действий (Roadmap улучшений)

### Этап 1 — Критические исправления (до релиза, `P0` + критичные `P1`)
- [x] **№1 [P0 | M]** Исправить iOS Bundle ID (`com.example.*`), подключить `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`, добавить `aps-environment`, `NSPhotoLibraryUsageDescription` и локализацию `InfoPlist.strings` (EN/RU).
- [x] **№2 [P0 | M]** Реализовать полное удаление аккаунта (UI + re-auth + Cloud Function очистки данных и Auth).
- [x] **№3 [P0 | S]** Включить Sign in with Apple (`isAppleSignInEnabled = true` + Xcode capability) или убрать кнопку-заглушку до релиза iOS.
- [x] **№4 [P0 | S]** Выделить `unfilteredTotalCost` в `computeShoppingListViewState` и запретить запись `totalCost` в Firestore при поиске/фильтрации.
- [x] **№5 [P0 | S]** Захватить `pendingItemImageQueueProvider` до асинхронного замыкания в `_deleteItemWithUndo`.
- [x] **№6 [P0 | S]** Синхронно очищать баннер в `Dismissible.onDismissed` в `InAppNotificationOverlay`.
- [x] **№7 [P0 | M]** Сделать `joinFamilyByInvite` (выход из старой семьи + вход + `users.familyId`) и `createFamily` атомарными.
- [x] **№8 [P0 | M]** Добавить `Semantics(customSemanticsActions)` во все `Swipeable*` виджеты.
- [x] **№9 [P0 | M]** Починить клавиатурную/Switch-активацию `SpringyButton` / `AppButton` (`FocusableActionDetector` + `ActivateIntent`).
- [x] **№10 [P0 | S]** Заменить двойной full-screen `Opacity` на `FadeTransition` + `RepaintBoundary` в `NotionCrossFadeIndexedStack`.
- [x] **№11 [P0 | S]** Удалить `MediaQuery.of(context)` вокруг `CustomScrollView` (перейти на `paddingOf`/`viewPaddingOf`).
- [x] **№12 [P0 | S]** Добавить debounce 180ms в поиск по списку покупок.
- [x] **№13 [P0 | L]** Ограничить и пагинировать стримы Firestore (`items`, `transactions`, `lists`) и `renameItemsStore`.
- [x] **№14 [P1 | S]** Подключить Crashlytics/Sentry в `installGlobalErrorHandlers`.

### Этап 2 — Быстрые победы (Quick Wins, сложность `S` с максимальным эффектом)
- [x] **№15 [P1 | S]** Поддержать `isMultiple == true` в `onSaveAndContinue` при `Add more` + multi-voice.
- [x] **№16 [P1 | S]** Исправить фон и подписи свайпов в `SwipeableShoppingListCard` для архивных списков.
- [x] **№17 [P1 | S]** Убрать `.clamp(12, 24)` на нижнем отступе плавающей навигации Android.
- [x] **№18 [P1 | S]** Перевести анимацию лазера сканера на `Transform.translate` + `RepaintBoundary`.
- [x] **№20 [P1 | S]** Добавить `primaryText` в `AppThemeColors`, очистить цвета в `AppTextStyles`, починить тень навбара и `resolveTagColors` в Dark Mode.
- [x] **№21 [P1 | S]** Убрать двойной `viewInsets` на `AuthScreen`/`FamilySetupScreen` и `NeverScrollableScrollPhysics` на диалогах и пустом Overview.
- [x] **№23 [P1 | S]** Ужесточить `DecimalTextInputFormatter` (запрет `-`/`NaN`/`Infinity`, учёт JPY) и убрать автоподстановку `'1'` в поле `5+`.
- [x] **№24 [P1 | S]** Держать `abort`-слушатель до конца тела ответа в `pinnedHttpFetch`.
- [x] **№26 [P1 | S]** Проверять `isFamilyDocMember` в `storage.rules:isSameFamilyUser`.
- [x] **№29 [P1 | S]** Сериализовать `PendingItemImageQueue` мьютексом + `_flushPending`, починить батчи Undo/delete/addItemsBatch и `finally` в `signOut`.
- [x] **№30 [P1 | S]** Починить автостарт голоса (`ru_RU`/`en_US` + тексты ошибок) и перевести multi-voice add на `addItemsBatch`.
- [x] **№40 [P2 | S]** Подключить «Очистить купленные», кнопку сброса фильтров, баннер архива, сохранение `GroupingMode`, фонарик в сканерах, перезапуск камеры в `setMode`.
- [x] **№41 [P2 | S]** Убрать захардкоженный `PRO` бейдж, поставить `barrierDismissible: false` на OTP, добавить `FocusNode`-цепочки, защиту от двойного клика и `ErrorState` в Settings, поднять лимит тега до 20 символов.
- [x] **№43 [P2 | S]** Добавить `listId` в `FamilyEvent`, диплинки в пушах, различать «купил/вернул», защитить `sendEachForMulticast` в `notifications.js`.
- [x] **№44 [P2 | S]** Останавливать DNS-таймер `SyncStatusNotifier` в фоне, добавить `RepaintBoundary` в `CelebrationMascot`/`InAppNotificationOverlay`, убрать аллокации в `build()`/`paint()`, сделать LRU в `ProductIconResolver`, throttle голоса.

### Этап 3 — Системные и продуктовые улучшения (сложность `M–L`)
- [x] **№19 [P1 | M]** Добавить `?fields=` в Open Food Facts, сократить водопад вариантов штрихкодов, убрать ретрай `resource-exhausted`, защитить `onDetect`.
- [x] **№22 [P1 | M]** Починить RU-плюрализацию (`21`/`31`), `StoreType.localizedLabel`, локаль `NumberFormat` и убрать захардкоженные строки (`GEMINI.md` Rule 1).
- [x] **№25 [P1 | M]** Перенести IP rate-limit выше `getUserByEmail` в `requestEmailCode` и исправить recovery `verifyEmailCode`.
- [x] **№27 [P1 | M]** Проставить `_isDisposed`/`mounted`/`ref.mounted` после `await` и generation-guard в `onBarcodeScanned`.
- [x] **№28 [P1 | M]** Добавить `ErrorState`+Retry на `/splash`, `errorBuilder` в `GoRouter` и безопасный `/invite`.
- [x] **№31 [P1 | M]** Добавить кнопки Микрофона и Штрихкода в `SmartActionDock`, перенести Push-запрос после создания семьи.
- [x] **№32 [P1 | M]** Добавить `Semantics(liveRegion: true)` на уведомления/сканер/OTP и закрыть 8 точек `RenderFlex overflow` на 320dp/2.0×.
- [x] **№33 [P1 | M]** Перевести `Swipeable*` на `ValueNotifier<double>` + ленивый `AnimationController`.
- [x] **№34 [P1 | M]** Сузить `ref.watch` (`.select`) в `ShoppingListDetailRouteScreen`/`SettingsScreen`, добавить `storeCache` в статистику и предрасчёт в `NotionFilterPopover`.
- [x] **№35 [P1 | M]** Оптимизировать холодный старт (параллельный `SharedPreferences` + `Firebase.initializeApp`) и сжать ассеты (640px WebP, удалить `Inter-ExtraBold.ttf` и `.DS_Store`, сабсет Inter).
- [x] **№36 [P1 | M]** Загружать фото магазинов в Firebase Storage + разрешить удаление; добавить серверную очистку подколлекций/Storage при удалении семьи и очистку старых фото при замене.
- [x] **№37 [P1 | M]** Реализовать корректную мультивалютность (предупреждение при смене + учёт `item.currency`).
- [x] **№38 [P1 | M]** Поднять все тап-зоны до ≥44–48 dp, разметить иконки/сетки/QR, убрать дублирование `Semantics` и изолировать `OverlayEntry`.
- [x] **№39 [P2 | M]** Реализовать ротацию `inviteCode` (Cloud Function) и ограничить правку `activities` автором.
- [x] **№42 [P2 | M]** Затемнить светлые Notion-пастели и рамки чекбоксов до WCAG AA, унифицировать радиусы/поповеры/скроллбар, заменить ручные CTA на `AppButton`.
- [x] **№45 [P2 | M]** Убрать 51 пустой `catch (_) {}`, починить гонки `Locale`/`ThemeMode` и `parseFirestoreDate(null)`.
- [x] **№46 [P2–P3 | L]** Декомпозировать God-классы (`SingleShoppingListScreen`, `ItemFormController`, `SettingsController`), починить слой `features -> ui`, удалить мёртвый код и настроить динамическую версию приложения.
- [x] **№47 [P3 | L]** Расширить тесты (E2E `integration_test/`, handler-тесты Cloud Functions, Dark Mode goldens, `androidTapTargetGuideline`) и развить продуктовые фичи (дублирование списков, экспорт чек-листа, Universal Links, OCR чеков).

---

### Сводная таблица всех задач

| № | Задача | Категория | Приоритет | Сложность | Ожидаемый эффект | Файлы / Экраны |
|---:|---|---|:---:|:---:|---|---|
| 1 | Исправить iOS Bundle ID, подключить `CODE_SIGN_ENTITLEMENTS`, добавить `aps-environment`, `NSPhotoLibraryUsageDescription` и `InfoPlist.strings` (EN/RU) | Код / Натив | **P0** | M | Разблокирует App Store Review, App Attest и iOS Push | `ios/Runner.xcodeproj/project.pbxproj`, `Info.plist`, `Runner.entitlements`, `GoogleService-Info.plist` |
| 2 | Реализовать полное удаление аккаунта с re-auth и серверной очисткой данных | Функционал / UX | **P0** | M | Соответствие App Store 5.1.1(v) и Google Play | `settings_section_cards.dart`, `settings_controller.dart`, `functions/index.js` |
| 3 | Включить Sign in with Apple (или убрать заглушку до релиза iOS) | Функционал / UX | **P0** | S | Соответствие App Store 4.8 | `auth_service.dart`, `auth_screen.dart` |
| 4 | Считать `unfilteredTotalCost` отдельно и не писать в `lists/{id}.totalCost` при поиске/фильтрации | Код / Данные | **P0** | S | Устраняет порчу суммы списка в Firestore и лишние записи | `shopping_list_providers.dart`, `single_shopping_list_screen.dart` |
| 5 | Захватить `pendingItemImageQueueProvider` до замыкания в `_deleteItemWithUndo` | Код / Краш | **P0** | S | Устраняет `StateError` при выходе из списка в окно Undo | `single_shopping_list_screen.dart:392-429` |
| 6 | Удалять уведомление синхронно в `Dismissible.onDismissed` | Код / Краш | **P0** | S | Устраняет runtime-краш при смахивании баннера | `in_app_notification_overlay.dart:76-85,274` |
| 7 | Сделать `joinFamilyByInvite` (выход из старой + вход + `users.familyId`) и `createFamily` атомарными | Код / Данные | **P0** | M | Исключает split-brain членства и блокировку аккаунта | `functions/family_invite.js`, `family_setup_providers.dart`, `family_repository.dart` |
| 8 | Добавить `Semantics(customSemanticsActions)` во все `Swipeable*` виджеты | UX / a11y | **P0** | M | Делает покупку, архивацию и удаление доступными TalkBack/VoiceOver | `swipeable_shopping_item_tile.dart`, `swipeable_shopping_list_card.dart`, `swipeable_settings_tile.dart` |
| 9 | Исправить клавиатурную активацию `SpringyButton` / `AppButton` (`FocusableActionDetector` + `ActivateIntent`) | UX / a11y | **P0** | M | Включает работу всех кнопок с внешней клавиатуры и Switch Access | `springy_button.dart`, `app_button.dart` |
| 10 | Заменить двойной full-screen `Opacity` на `FadeTransition` + `RepaintBoundary` в `NotionCrossFadeIndexedStack` | Performance | **P0** | S | Убирает GPU `saveLayer()` джанк при переключении вкладок | `shopping_list_screen.dart:407-450` |
| 11 | Убрать `MediaQuery.of(context)` вокруг `CustomScrollView` (перейти на `paddingOf`/`viewPaddingOf`) | Performance | **P0** | S | Убирает 60–120fps пересборку списка при анимации клавиатуры | `single_shopping_list_screen.dart:1222-1231,1377` |
| 12 | Добавить debounce 180ms в поиск по списку | Performance | **P0** | S | Убирает лаги ввода и лишние Myers-diff на каждый символ | `single_shopping_list_screen.dart:1329` |
| 13 | Ограничить и пагинировать стримы Firestore (`items`, `transactions`, `lists`) и `renameItemsStore` | Performance | **P0** | L | Предотвращает фризы, OOM и рост биллинга на 1k–10k товарах | `items_providers.dart`, `statistics_providers.dart`, `items_repository.dart`, `shopping_lists_repository.dart` |
| 14 | Подключить Crashlytics/Sentry в `installGlobalErrorHandlers` | Надёжность | **P1** | S | Прекращает тихую потерю всех production-крашей | `global_error_handler.dart`, `pubspec.yaml` |
| 15 | Поддержать `isMultiple == true` в `onSaveAndContinue` при `Add more` + multi-voice | UX / Баг | **P1** | S | Устраняет молчаливую потерю продиктованных товаров | `item_form_screen.dart`, `single_shopping_list_screen.dart:739` |
| 16 | Исправить фон свайпов в `SwipeableShoppingListCard` для архивных списков | UX / Баг | **P1** | S | Свайп влево показывает «Удалить», вправо — «Восстановить» | `swipeable_shopping_list_card.dart`, `archived_lists_screen.dart` |
| 17 | Убрать `.clamp(12, 24)` на нижнем отступе плавающей навигации | UX / UI | **P1** | S | Устраняет перекрытие 3-кнопочной панелью Android | `shopping_list_screen.dart:64-66` |
| 18 | Заменить `Positioned.top` лазера сканера на `Transform.translate` + `RepaintBoundary` | Performance | **P1** | S | Убирает 60–120Hz layout-пересчёт поверх камеры | `item_form_scanner_section.dart:51-66,146` |
| 19 | Добавить `?fields=` в Open Food Facts, сократить водопад вариантов штрихкодов, убрать ретрай `resource-exhausted`, защитить `onDetect` | Performance / Код | **P1** | M | -95% трафика OFF, -80% лишних запросов и квоты Cloud Functions | `open_food_facts_service.dart`, `barcode_catalog_service.dart`, `item_form_scanner_section.dart` |
| 20 | Добавить `primaryText` в `AppThemeColors`, очистить цвета в `AppTextStyles`, починить тень навбара и `resolveTagColors` в Dark Mode | UI / a11y | **P1** | S | Полный WCAG AA на активных чипах/кнопках/ошибках и чистый Dark Mode | `app_theme.dart`, `app_text_styles.dart`, `shopping_list_screen.dart:94`, `item_form_screen.dart:816`, 5 экранов тегов |
| 21 | Убрать двойной `viewInsets` на `AuthScreen`/`FamilySetupScreen` и `NeverScrollableScrollPhysics` на диалогах и пустом Overview | UI / UX | **P1** | S | Убирает 300dp пустоту с клавиатурой и разблокирует скролл на 2.0× | `auth_screen.dart`, `family_setup_screen.dart`, `verify_email_code_screen.dart`, `notion_edit_budget_dialog.dart`, `shopping_lists_overview_screen.dart` |
| 22 | Починить RU-плюрализацию (`21`/`31`), `StoreType.localizedLabel`, локаль `NumberFormat` и убрать захардкоженные строки | UI / L10n | **P1** | M | Полное соответствие `GEMINI.md` Rule 1 и корректный RU-формат | `app_ru.arb`, `string_utils.dart`, `item_form_voice_section.dart`, `item_form_scanner_section.dart`, `list_icon_resolver.dart`, `product_icon_resolver.dart` |
| 23 | Ужесточить `DecimalTextInputFormatter` (запрет `-`/`NaN`/`Infinity`, учёт JPY) и убрать автоподстановку `'1'` в поле `5+` | UX / Данные | **P1** | S | Исключает битые цены и раздражающий ввод количества | `item_form_property_shared.dart`, `item_form_properties_card.dart`, `notion_edit_budget_dialog.dart` |
| 24 | Держать `abort`-слушатель до конца тела ответа в `pinnedHttpFetch` | Безопасность | **P1** | S | Закрывает Slowloris DoS в `parseRecipe` | `functions/recipe_parser.js:246-289` |
| 25 | Перенести IP rate-limit выше `getUserByEmail` в `requestEmailCode` и исправить recovery `verifyEmailCode` | Безопасность | **P1** | M | Закрывает перебор email и застревание регистрации | `functions/index.js:163-359`, `auth_controller.dart:108-123` |
| 26 | Проверять `isFamilyDocMember` в `storage.rules:isSameFamilyUser` | Безопасность | **P1** | S | Устраняет доверие к `users/{uid}.familyId` при чтении аватаров | `storage.rules:31-45` |
| 27 | Проставить `_isDisposed`/`mounted`/`ref.mounted` после `await` и generation-guard в `onBarcodeScanned` | Код / Краш | **P1** | M | Предотвращает падения при закрытии экранов во время async-операций | `settings_controller.dart`, `item_form_controller.dart`, `shopping_list_sliver_app_bar.dart`, `shopping_lists_overview_screen.dart`, `stores_provider.dart`, `tags_provider.dart` |
| 28 | Добавить `ErrorState`+Retry на `/splash`, `errorBuilder` в `GoRouter` и безопасный `/invite` | Надёжность | **P1** | M | Исключает вечный спиннер при сбое старта и битые диплинки | `app_router.dart`, `splash_screen.dart`, `push_notification_service.dart` |
| 29 | Сериализовать `PendingItemImageQueue` мьютексом + `_flushPending`, починить батчи Undo/delete/addItemsBatch и `finally` в `signOut` | Код / Данные | **P1** | S | Исключает потерю фото в очереди, падение Undo и блок выхода | `pending_item_image_queue.dart`, `shopping_lists_repository.dart`, `items_repository.dart`, `auth_controller.dart` |
| 30 | Починить автостарт голоса (`ru_RU`/`en_US` + тексты ошибок) и перевести multi-voice add на `addItemsBatch` | UX / Performance | **P1** | S | Показывает экран отказа микрофона и убирает N записей/пушей | `item_form_screen.dart:143`, `single_shopping_list_screen.dart:898` |
| 31 | Добавить кнопки Микрофона и Штрихкода в `SmartActionDock`, перенести Push-запрос после создания семьи | UX / Продукт | **P1** | M | Повышает обнаруживаемость ключевых фич и конверсию в Push | `smart_action_dock.dart`, `app.dart:180`, `push_notification_service.dart` |
| 32 | Добавить `Semantics(liveRegion: true)` на уведомления/сканер/OTP и закрыть 8 точек `RenderFlex overflow` на 320dp/2.0× | UI / a11y | **P1** | M | Озвучка всех асинхронных статусов и чистая вёрстка на 2.0× | `in_app_notification_overlay.dart`, `item_form_scanner_section.dart`, `confirm_dialog.dart`, `verify_email_code_screen.dart`, `tag_form_screen.dart`, `settings_section_cards.dart` |
| 33 | Перевести `Swipeable*` на `ValueNotifier<double>` + ленивый `AnimationController` | Performance | **P1** | M | Плавный 120fps свайп без ребилда плитки и без лишних Ticker | `swipeable_shopping_item_tile.dart`, `swipeable_shopping_list_card.dart`, `swipeable_settings_tile.dart` |
| 34 | Сузить `ref.watch` (`.select`) в `ShoppingListDetailRouteScreen`/`SettingsScreen`, добавить `storeCache` в статистику и предрасчёт в `NotionFilterPopover` | Performance | **P1** | M | Снижает CPU-нагрузку при обновлениях списков, настроек и фильтров | `single_shopping_list_screen.dart:123`, `settings_screen.dart`, `statistics_providers.dart`, `notion_filter_popover.dart` |
| 35 | Оптимизировать холодный старт (параллельный `SharedPreferences` + `Firebase.initializeApp`) и сжать ассеты (640px WebP, удалить `Inter-ExtraBold.ttf` и `.DS_Store`, сабсет Inter) | Performance | **P1** | M | Ускорение TTFF, без мигания темы и -~3.5–4.3 MB размера сборки | `main.dart`, `lib/assets/images/`, `assets/fonts/`, `pubspec.yaml` |
| 36 | Загружать фото магазинов в Firebase Storage + разрешить их удаление; добавить серверную очистку подколлекций/Storage при удалении семьи и очистку старых фото при замене | Код / Данные | **P1** | M | Синхронизация фото магазинов в семье и ноль осиротевших данных | `store_form_screen.dart`, `stores_service.dart`, `family_repository.dart`, `settings_controller.dart`, `functions/index.js` |
| 37 | Реализовать корректную мультивалютность (предупреждение при смене + учёт `item.currency`) | Функционал | **P1** | M | Устраняет искажение цен и статистики при смене валюты | `currency_provider.dart`, `statistics_providers.dart`, `single_shopping_list_screen.dart` |
| 38 | Поднять все тап-зоны до ≥44–48 dp, разметить иконки/сетки/QR и убрать дублирование `Semantics` + изолировать `OverlayEntry` | UX / a11y | **P1** | M | Соответствие Android 48dp / iOS 44pt и чистая навигация TalkBack | `smart_action_dock.dart`, `app_top_bar.dart`, `notion_filter_popover.dart`, `notion_anchored_popover.dart`, `notion_edit_list_dialog.dart`, `settings_family_card.dart` |
| 39 | Реализовать ротацию `inviteCode` (Cloud Function) и ограничить правку `activities` автором | Безопасность | **P2** | M | Позволяет отозвать утёкший код приглашения | `firestore.rules`, `functions/index.js`, `invite_screen.dart` |
| 40 | Подключить «Очистить купленные», кнопку сброса фильтров, баннер архива, сохранение `GroupingMode`, фонарик в сканерах, перезапуск камеры в `setMode` | UX / Quick Wins | **P2** | S | Закрывает мелкие пробелы повседневных сценариев | `single_shopping_list_screen.dart`, `clear_purchased_dialog.dart`, `shopping_list_providers.dart`, `item_form_controller.dart:562`, `item_form_scanner_section.dart` |
| 41 | Убрать захардкоженный `PRO` бейдж, сделать `barrierDismissible: false` на OTP, добавить `FocusNode`-цепочки, защиту от двойного клика и `ErrorState` в Settings, увеличить лимит тега до 20 символов | UX / Формы | **P2** | S | Полировка форм и честный UX без вводящих в заблуждение бейджей | `settings_profile_card.dart`, `verify_email_code_screen.dart`, `auth_screen.dart`, `settings_screen.dart`, `tag_form_screen.dart`, `shopping_lists_overview_screen.dart` |
| 42 | Затемнить светлые Notion-пастели и рамки чекбоксов до WCAG AA, унифицировать радиусы/поповеры/скроллбар, заменить ручные CTA на `AppButton` | UI / Система | **P2** | M | Единая дизайн-система без токен-дрейфа и 100% контрастность | `app_colors.dart`, `app_scroll_physics.dart`, `store_badge.dart`, `notion_anchored_popover.dart`, экраны с CTA |
| 43 | Добавить `listId` в `FamilyEvent` и диплинки в пушах + различать «купил/вернул», защитить `sendEachForMulticast` в `notifications.js` | Функционал | **P2** | S | Тап по пушу открывает нужный список; устойчивость рассылки | `family_event.dart`, `family_activity_repository.dart`, `functions/notifications.js`, `in_app_notification_overlay.dart` |
| 44 | Останавливать DNS-таймер `SyncStatusNotifier` в фоне, добавить `RepaintBoundary` в `CelebrationMascot`/`InAppNotificationOverlay`, убрать аллокации в `build()`/`paint()`, LRU в `ProductIconResolver`, throttle голоса | Performance | **P2** | S | Снижение расхода батареи и GC-давления | `sync_status_provider.dart`, `mascot_illustration.dart`, `in_app_notification_overlay.dart`, `item_form_screen.dart`, `item_form_controller.dart`, `product_icon_resolver.dart` |
| 45 | Убрать 51 пустой `catch (_) {}` (логировать + показывать SnackBar на пользовательских действиях), починить гонки `Locale`/`ThemeMode` и `parseFirestoreDate(null)` | Код / Надёжность | **P2** | M | Прозрачная диагностика и детерминированное кэширование | `settings_controller.dart`, `statistics_screen.dart`, `locale_provider.dart`, `theme_mode_provider.dart`, `firestore_date.dart`, `family_event.dart` |
| 46 | Декомпозировать God-классы (`SingleShoppingListScreen`, `ItemFormController`, `SettingsController`), починить слой `features -> ui`, удалить мёртвый код и настроить динамическую версию приложения | Архитектура / Гигиена | **P2–P3** | L | Упрощение поддержки, изоляция слоёв и тестируемость | `single_shopping_list_screen.dart`, `item_form_controller.dart`, `settings_controller.dart`, `create_family_screen.dart`, `settings_dialogs.dart` |
| 47 | Расширить тесты (E2E `integration_test/`, handler-тесты Cloud Functions, Dark Mode goldens, `androidTapTargetGuideline`) и запустить продуктовые фичи (дублирование списков, экспорт чек-листа, Universal Links, OCR чеков) | Тесты / Продукт | **P3** | L | Защита от регрессий и рост удержания/монетизации | `integration_test/`, `test/goldens/`, `test/screens/accessibility_a11y_test.dart`, `functions/test/` |
