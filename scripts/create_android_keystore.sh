#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

KEYSTORE_PATH="${KEYSTORE_PATH:-$HOME/.android/keystores/family-grocery-planner-upload.jks}"
KEY_ALIAS="${KEY_ALIAS:-upload}"
PROPERTIES_PATH="${PROPERTIES_PATH:-$REPO_ROOT/android/key.properties}"

cleanup_secrets() {
  unset KEYSTORE_PASS STORE_PASSWORD CONFIRM_PASSWORD ESCAPED_PASSWORD || true
}
trap cleanup_secrets EXIT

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

if ! command -v keytool >/dev/null 2>&1; then
  echo "Ошибка: keytool не найден в PATH (установите JDK 17+)." >&2
  exit 1
fi

RESOLVED_KEYSTORE_PATH="$(resolve_abs_path "$KEYSTORE_PATH")"
RESOLVED_REPO_ROOT="$(resolve_abs_path "$REPO_ROOT")"

if [[ "$RESOLVED_KEYSTORE_PATH" == "$RESOLVED_REPO_ROOT" || "$RESOLVED_KEYSTORE_PATH" == "$RESOLVED_REPO_ROOT/"* ]]; then
  echo "Ошибка: release keystore нельзя хранить внутри репозитория ($RESOLVED_KEYSTORE_PATH)." >&2
  echo "Укажите путь вне каталога проекта, например: KEYSTORE_PATH=\$HOME/.android/keystores/family-grocery-planner-upload.jks" >&2
  exit 1
fi

if [[ -e "$RESOLVED_KEYSTORE_PATH" ]]; then
  echo "Ошибка: keystore уже существует: $RESOLVED_KEYSTORE_PATH" >&2
  echo "Чтобы не перезаписать ключ подписи, удалите или перенесите старый файл вручную." >&2
  exit 1
fi

read -rs -p "Введите пароль для keystore и ключа '$KEY_ALIAS' (минимум 6 символов): " STORE_PASSWORD
echo
if [[ ${#STORE_PASSWORD} -lt 6 ]]; then
  echo "Ошибка: пароль должен содержать минимум 6 символов." >&2
  exit 1
fi

read -rs -p "Повторите пароль: " CONFIRM_PASSWORD
echo
if [[ "$STORE_PASSWORD" != "$CONFIRM_PASSWORD" ]]; then
  echo "Ошибка: пароли не совпадают." >&2
  exit 1
fi

mkdir -p "$(dirname "$RESOLVED_KEYSTORE_PATH")" "$(dirname "$PROPERTIES_PATH")"

DNAME="${KEY_DNAME:-CN=Sambag, OU=Mobile, O=FamilyGroceryPlanner, L=Unknown, ST=Unknown, C=RU}"
export KEYSTORE_PASS="$STORE_PASSWORD"

keytool -genkeypair -v \
  -keystore "$RESOLVED_KEYSTORE_PATH" \
  -storetype PKCS12 \
  -alias "$KEY_ALIAS" \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -dname "$DNAME" \
  -storepass:env KEYSTORE_PASS \
  -keypass:env KEYSTORE_PASS

chmod 600 "$RESOLVED_KEYSTORE_PATH"

ESCAPED_PASSWORD="${STORE_PASSWORD//\\/\\\\}"
umask 077
cat > "$PROPERTIES_PATH" <<EOF
# Локальная конфигурация release-подписи Android (файл в .gitignore).
storePassword=$ESCAPED_PASSWORD
keyPassword=$ESCAPED_PASSWORD
keyAlias=$KEY_ALIAS
storeFile=$RESOLVED_KEYSTORE_PATH
EOF
chmod 600 "$PROPERTIES_PATH"

echo ""
echo "Release keystore создан вне репозитория: $RESOLVED_KEYSTORE_PATH"
echo "Файл настроек записан: $PROPERTIES_PATH"
echo ""
echo "Отпечатки сертификата (добавьте SHA-256 в Firebase Console -> Project Settings & App Check Play Integrity):"
keytool -list -v -keystore "$RESOLVED_KEYSTORE_PATH" -alias "$KEY_ALIAS" -storepass:env KEYSTORE_PASS | grep -E "SHA1:|SHA256:" || true
