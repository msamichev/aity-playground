#!/usr/bin/env bash
#
# check-changelog-fragment.sh — CI-гейт: MR/PR должен добавить changelog-фрагмент.
#
# team+ai ведёт CHANGELOG паттерном «один файл = одна запись»: каждый MR кладёт
# changelogs/unreleased/<ID-NNN>-slug.md (см. AGENTS.md §9, changelogs/unreleased/
# README). Аккумулирующая секция [Unreleased] не ведётся (merge-конфликты). Этот
# скрипт проверяет, что в диффе от базовой ревизии есть хотя бы один НОВЫЙ фрагмент.
#
# Escape-hatch: если изменения не требуют записи в changelog (мелкий chore, правка
# только тестов/CI/комментариев) — добавь маркер [skip changelog] в заголовок MR/PR.
#
# Использование:
#   scripts/check-changelog-fragment.sh <base-ref-or-sha> [mr-title]
#     <base-ref-or-sha> — против чего дифать:
#                           GitHub  — ${{ github.event.pull_request.base.sha }}
#                           GitLab  — $CI_MERGE_REQUEST_DIFF_BASE_SHA
#     [mr-title]        — заголовок MR/PR для проверки [skip changelog]
#                         (если не передан — берётся из env MR_TITLE).
#
# Вызывается из ci-templates/github/ci.yml и ci-templates/gitlab/.gitlab-ci.yml.

set -euo pipefail

# Корень методологии — родитель scripts/. Независимость от CWD, как у gen-*.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

BASE="${1:-}"
TITLE="${2:-${MR_TITLE:-}}"

if [[ -z "$BASE" ]]; then
  echo "✗ check-changelog-fragment: не передана базовая ревизия (arg1)." >&2
  echo "  GitHub: \${{ github.event.pull_request.base.sha }}" >&2
  echo "  GitLab: \$CI_MERGE_REQUEST_DIFF_BASE_SHA" >&2
  exit 2
fi

# Escape-hatch: [skip changelog] в заголовке MR/PR.
case "$TITLE" in
  *"[skip changelog]"*)
    echo "  • [skip changelog] в заголовке — проверка changelog-фрагмента пропущена."
    exit 0 ;;
esac

# Новые (Added) .md в changelogs/unreleased/, кроме README.
added="$(git diff --name-only --diff-filter=A "$BASE...HEAD" -- 'changelogs/unreleased/' 2>/dev/null \
         | grep -E '\.md$' | grep -viE '(^|/)README\.md$' || true)"

if [[ -n "$added" ]]; then
  echo "  ✓ changelog-фрагмент(ы) добавлен(ы) в MR/PR:"
  while IFS= read -r f; do
    echo "    + $f"
  done <<< "$added"
  exit 0
fi

echo "✗ MR/PR не добавляет changelog-фрагмент в changelogs/unreleased/." >&2
echo "  team+ai: один MR = одна запись (AGENTS.md §9). Создай файл" >&2
echo "  changelogs/unreleased/<ID-NNN>-slug.md (подсекции Added/Changed/Fixed/...)." >&2
echo "  Если запись в changelog не нужна — добавь [skip changelog] в заголовок MR/PR." >&2
exit 1
