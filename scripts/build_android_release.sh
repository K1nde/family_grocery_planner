#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

resolve_abs_path() {
  local target="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$target"
    return
  fi
  if [[ "$target" != /* ]]; then
    target="$PWD/$target"
  fi
  local dir base parent
  dir="$(dirname "$target")"
  base="$(basename "$target")"
  while [[ ! -d "$dir" ]]; do
    base="$(basename "$dir")/$base"
    parent="$(dirname "$dir")"
    if [[ "$parent" == "$dir" ]]; then
      break
    fi
    dir="$parent"
  done
  if [[ -d "$dir" ]]; then
    echo "$(cd "$dir" && pwd)/$base"
  else
    echo "$target"
  fi
}

TARGET="${1:-appbundle}"
if [[ "$TARGET" != "appbundle" && "$TARGET" != "apk" ]]; then
  echo "Использование: $0 [appbundle|apk] [дополнительные флаги flutter build...]" >&2
  exit 1
fi
shift || true

PUBSPEC_VERSION="$(grep -E '^version:' "$REPO_ROOT/pubspec.yaml" | head -n1 | sed -E 's/^version:[[:space:]]*//')"
APP_VERSION="${PUBSPEC_VERSION:-1.0.0+1}"

SYMBOLS_BASE_DIR="${SYMBOLS_BASE_DIR:-$HOME/AndroidReleaseSymbols/family_grocery_planner}"
SYMBOLS_DIR="$SYMBOLS_BASE_DIR/$APP_VERSION"
DART_SYMBOLS_DIR="$SYMBOLS_DIR/dart-symbols"

RESOLVED_SYMBOLS_DIR="$(resolve_abs_path "$SYMBOLS_DIR")"
RESOLVED_REPO_ROOT="$(resolve_abs_path "$REPO_ROOT")"

if [[ "$RESOLVED_SYMBOLS_DIR" == "$RESOLVED_REPO_ROOT" || "$RESOLVED_SYMBOLS_DIR" == "$RESOLVED_REPO_ROOT/"* ]]; then
  echo "Ошибка: символы отладки должны храниться ВНЕ репозитория ($RESOLVED_SYMBOLS_DIR)." >&2
  exit 1
fi

HAS_ENV_SIGNING=false
if [[ -n "${ANDROID_KEYSTORE_PATH:-}" && -n "${ANDROID_STORE_PASSWORD:-}" && -n "${ANDROID_KEY_ALIAS:-}" && -n "${ANDROID_KEY_PASSWORD:-}" ]]; then
  HAS_ENV_SIGNING=true
fi

if [[ ! -f "$REPO_ROOT/android/key.properties" && "$HAS_ENV_SIGNING" != "true" ]]; then
  echo "Ошибка: не найдена конфигурация release-подписи Android." >&2
  echo "Запустите ./scripts/create_android_keystore.sh или задайте ANDROID_KEYSTORE_PATH, ANDROID_STORE_PASSWORD, ANDROID_KEY_ALIAS и ANDROID_KEY_PASSWORD." >&2
  exit 1
fi

mkdir -p "$DART_SYMBOLS_DIR"
RESOLVED_SYMBOLS_DIR="$(resolve_abs_path "$SYMBOLS_DIR")"
DART_SYMBOLS_DIR="$RESOLVED_SYMBOLS_DIR/dart-symbols"

cd "$REPO_ROOT"

echo "Сборка Android release ($TARGET), версия $APP_VERSION..."
echo "Символы отладки будут сохранены в: $RESOLVED_SYMBOLS_DIR"

flutter build "$TARGET" --release \
  --obfuscate \
  --split-debug-info="$DART_SYMBOLS_DIR" \
  "$@"

R8_MAPPING_SRC="$REPO_ROOT/build/app/outputs/mapping/release/mapping.txt"
if [[ -f "$R8_MAPPING_SRC" ]]; then
  cp "$R8_MAPPING_SRC" "$RESOLVED_SYMBOLS_DIR/r8-mapping.txt"
fi

echo ""
echo "Сборка завершена. Проверьте артефакты:"
if [[ "$TARGET" == "appbundle" ]]; then
  echo "  AAB: $REPO_ROOT/build/app/outputs/bundle/release/app-release.aab"
else
  echo "  APK: $REPO_ROOT/build/app/outputs/flutter-apk/app-release.apk"
fi
echo "  Символы отладки (хранить для каждого релиза):"
ls -lh "$RESOLVED_SYMBOLS_DIR" "$DART_SYMBOLS_DIR"
echo ""
echo "Для расшифровки stack trace используйте:"
echo "  flutter symbolize -i <stacktrace.txt> -d $DART_SYMBOLS_DIR/app.android-arm64.symbols"
