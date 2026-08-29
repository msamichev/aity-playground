#!/usr/bin/env bash
#
# adopt-preflight.sh — детерминированный pre-flight для /adopt-project
# (методология team+ai). Запускается на Шаге 0 playbooks/adopt-project.md ДО любой работы.
#
# Что проверяет (по приоритету):
#   1. Это git-репозиторий с историей (есть HEAD).
#   2. BROWNFIELD-инвариант: в репо есть СВОЙ код, а не только seed-файлы методологии.
#      Если ничего вне seed нет → это пустой/новый проект → exit 2 с указанием на /init-project.
#      Осознанный обход для пограничных раскладок: ADOPT_ALLOW_EMPTY=1.
#   3. team+ai: предупреждение, если работаешь в main/master — adoption идёт через
#      feature-ветку + MR (вся команда ревьюит). НЕ блокер: это разовый интерактивный
#      setup, человек в цикле и сам откроет MR.
#
# adopt-project НЕРАЗРУШАЮЩАЯ: скрипт НИЧЕГО не удаляет, не коммитит, не пушит. Только читает.
# См. security/dangerous-commands.md.
#
# Использование:
#   scripts/adopt-preflight.sh        # проверка brownfield-инварианта
#

set -euo pipefail

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      grep '^#' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "adopt-preflight: неизвестный аргумент '$arg' (см. --help)" >&2
      exit 64
      ;;
  esac
done

# -----------------------------------------------------------------------------
# 1. git-репозиторий с историей
# -----------------------------------------------------------------------------

if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "❌ adopt-preflight: это не git-репозиторий. Инициализируй git (git init) или зайди в репозиторий проекта." >&2
  exit 2
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
  echo "❌ adopt-preflight: в репозитории ещё нет коммитов — нет истории существующего проекта." >&2
  echo "   /adopt-project рассчитан на проект с кодом и историей. Для старта с нуля — /init-project." >&2
  exit 2
fi

WARNINGS=()

# -----------------------------------------------------------------------------
# 2. Brownfield-инвариант: есть ли СВОЙ код вне seed-файлов методологии?
# -----------------------------------------------------------------------------

SEED_DIRS_RE='^(docs|plans|playbooks|scripts|security|inbox|retrospectives|prompts|experiments|migrations|\.claude|\.github|ci-templates|changelogs)/'
SEED_FILES_RE='^(AGENTS\.md|CLAUDE\.md|METHODOLOGY\.md|README\.md|METHODOLOGY_VERSION|CHANGELOG\.md|LICENSE|CODEOWNERS|\.gitignore|\.gitleaks\.toml|\.pre-commit-config\.yaml)$'

# grep -c вместо grep|wc -l; || true — пустой ввод даёт "0" и exit 1 под set -e/pipefail.
NON_SEED_COUNT="$(git ls-files | grep -vE "$SEED_DIRS_RE" | grep -cvE "$SEED_FILES_RE" || true)"

ALLOW_EMPTY="${ADOPT_ALLOW_EMPTY:-0}"

if [[ "$NON_SEED_COUNT" -eq 0 ]]; then
  if [[ "$ALLOW_EMPTY" == "1" ]]; then
    WARNINGS+=("своего кода вне seed не найдено, проверка обойдена (ADOPT_ALLOW_EMPTY=1)")
  else
    {
      echo "❌ adopt-preflight: не вижу кода существующего проекта — только seed-файлы методологии."
      echo "   /adopt-project — для проектов, где код УЖЕ есть (brownfield)."
      echo "   Чтобы стартовать новый проект с нуля из идеи — используй /init-project."
      echo "   Если раскладка нестандартная и код точно есть — обойди осознанно: ADOPT_ALLOW_EMPTY=1."
    } >&2
    exit 2
  fi
fi

# -----------------------------------------------------------------------------
# 3. team+ai: ветка (мягкое предупреждение, не блокер)
# -----------------------------------------------------------------------------

CURRENT_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
case "$CURRENT_BRANCH" in
  main|master|develop|release)
    WARNINGS+=("ты на ветке '$CURRENT_BRANCH'. В team+ai adoption идёт через feature-ветку + MR (вся команда ревьюит). Рекомендую: git switch -c chore/adopt-methodology, и уже там запускать /adopt-project.")
    ;;
esac

# -----------------------------------------------------------------------------
# Сводка
# -----------------------------------------------------------------------------

TOTAL_FILES="$(git ls-files | wc -l | tr -d ' ')"

echo "✅ adopt pre-flight пройден (brownfield-проект распознан)."
echo "   Ветка:            $CURRENT_BRANCH"
echo "   Файлов в индексе: $TOTAL_FILES (из них вне seed методологии: $NON_SEED_COUNT)"
echo "   Дальше:           читаем код на месте (НЕ заливаем в inbox/), см. playbooks/adopt-project.md."
echo "                     Adoption — первым разработчиком, через MR; CI/CODEOWNERS существующего проекта НЕ затираем."

if [[ ${#WARNINGS[@]} -gt 0 ]]; then
  echo ""
  echo "⚠️  Предупреждения (adopt-project может стартовать):"
  for w in "${WARNINGS[@]}"; do
    echo "   - $w"
  done
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo ""
  echo "⚠️  git-tree не чистый — правки /adopt-project подмешаются к текущим изменениям."
fi

exit 0
