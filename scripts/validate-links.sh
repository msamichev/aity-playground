#!/usr/bin/env bash
#
# validate-links.sh — тонкий wrapper над validate-links.py.
#
# Логика валидации перенесена в Python (см. ADR replace-bash-link-validator):
# bash 4-зависимые конструкции (mapfile, declare -A) не работают на стоковом
# macOS с bash 3.2. Python 3 есть на всех современных macOS/Linux.
#
# Использование (полная совместимость со старым API):
#   scripts/validate-links.sh             # полный обход
#   scripts/validate-links.sh --changed   # только изменённые файлы
#   scripts/validate-links.sh --report    # отчёт по графу
#   scripts/validate-links.sh --external  # + lychee: внешние (HTTP) ссылки.
#                                         #   Опционально (ADR-1431), требует сети,
#                                         #   в pre-commit не запускается.
#

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# Корень методологии — родитель scripts/. cd сюда делает обход графа
# независимым от CWD (validate-links.py берёт корнем Path.cwd()), как у gen-*.
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

if ! command -v python3 >/dev/null 2>&1; then
  echo "✗ validate-links: требуется python3 (не найден в PATH)." >&2
  echo "  Установка: macOS — 'brew install python3'; Linux — пакет 'python3' из репо дистрибутива." >&2
  exit 127
fi

CHECK_EXTERNAL=0
ARGS=()
for arg in "$@"; do
  if [ "$arg" = "--external" ]; then
    CHECK_EXTERNAL=1
  else
    ARGS+=("$arg")
  fi
done

python3 "$SCRIPT_DIR/validate-links.py" ${ARGS+"${ARGS[@]}"}

if [ "$CHECK_EXTERNAL" -eq 1 ]; then
  if command -v lychee >/dev/null 2>&1; then
    echo ""
    echo "==> Проверка внешних (HTTP) ссылок — lychee"
    lychee --no-progress --include-fragments '**/*.md'
  else
    echo "⚠ lychee не установлен — внешние ссылки не проверены (brew install lychee)." >&2
  fi
fi
