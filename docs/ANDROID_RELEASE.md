# Защита и сборка Android Release

## 1. Создание release keystore вне репозитория

Никогда не храните `.jks` / `.keystore` и `android/key.properties` в git.

```bash
./scripts/create_android_keystore.sh
```

Скрипт:
1. Создаёт 4096-битный RSA PKCS12 keystore по умолчанию в `~/.android/keystores/family-grocery-planner-upload.jks` (строго вне дерева проекта) с правами `600`.
2. Генерирует `android/key.properties` (добавлен в `.gitignore`).
3. Выводит `SHA1` и `SHA256` отпечатки — добавьте `SHA256` в **Firebase Console → Project Settings** (Google Sign-In) и **App Check → Android → Play Integrity**.

> ⚠️ Сделайте резервную копию `.jks` и паролей в менеджере паролей. Без этого ключа нельзя обновлять приложение в Google Play (или без перевыпуска Upload Key через поддержку Google Play).

---

## 2. Сборка с R8, shrinking и обфускацией

В `android/app/build.gradle.kts` для `buildTypes.release` включены:
- строгий отказ при отсутствии release-подписи (сборка никогда не падает на debug-ключ);
- `isMinifyEnabled = true` и `isShrinkResources = true` (R8 + ProGuard-правила в `android/app/proguard-rules.pro`);
- `ndk.debugSymbolLevel = "SYMBOL_TABLE"`.

Для сборки используйте скрипт:

```bash
# Google Play App Bundle (AAB)
./scripts/build_android_release.sh

# Или локальный Release APK
./scripts/build_android_release.sh apk
```

Скрипт запускает:
```bash
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info="$HOME/AndroidReleaseSymbols/family_grocery_planner/<version>/dart-symbols"
```
и копирует `build/app/outputs/mapping/release/mapping.txt` в тот же внешний каталог под именем `r8-mapping.txt`.

---

## 3. Хранение символов отладки и деобфускация

Для каждой опубликованной версии храните папку `<version>/` (`dart-symbols/` + `r8-mapping.txt`) вне репозитория (например, в защищённом архиве релиза):
- **Dart stack trace**:
  ```bash
  flutter symbolize -i crash.txt -d ~/AndroidReleaseSymbols/family_grocery_planner/<version>/dart-symbols/app.android-arm64.symbols
  ```
- **Kotlin/Java (R8)**: загрузите `r8-mapping.txt` в **Google Play Console → App bundle explorer** для соответствующей версии.

---

## 4. Сборка в CI/CD без `android/key.properties`

Передайте путь к временному keystore (вне каталога репо) и креды через переменные окружения:
- `ANDROID_KEYSTORE_PATH`
- `ANDROID_STORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
