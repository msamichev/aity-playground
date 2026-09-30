#!/usr/bin/env bash
#
# gate-ledger.sh — реестр прогонов гейтов методологии team+ai.
#
# Закрывает дыру «блокирующий гейт можно молча не прогнать»: раньше вызов субагента
# держался на том, что модель прочитает playbook и выполнит инструкцию, и отсутствие
# прогона ничем не проявлялось. Теперь гейт оставляет след, а машина проверяет его
# свежесть относительно того diff'а, который сейчас коммитится.
#
# Подкоманды:
#   sha                        — scope-sha текущей области проверки (staged diff)
#   required                   — какие гейты обязательны для текущего diff
#   record <гейт> <вердикт>    — записать .gates/<гейт>.md (тело отчёта — со stdin)
#   check [--if-autonomous] [<гейт>...]
#                              — проверить свежесть; без имён — обязательный набор
#
# Вердикты: approved | rework | skipped.
#   approved — гейт прошёл; rework — вернул в работу; skipped — неприменим (с причиной).
# Человекочитаемый эквивалент в теле отчёта — «ОДОБРЕНО / ВЕРНУТЬ В РАБОТУ / ПРОПУЩЕНО».
#
# Инвариант, который проверяет `check`: последний прогон гейта видел ровно тот diff,
# который сейчас коммитится. Правки после замечаний меняют diff и делают отчёт протухшим;
# повторный прогон без новых правок оставляет diff прежним — инвариант самосходящийся.
#
# Хэш области проверки считает ТОЛЬКО этот скрипт: если модель начнёт вычислять его сама,
# запись и проверка разойдутся на пробелах и переводах строк.
#
# Точки вызова: .pre-commit-config.yaml (основная) и scripts/stop-checklist.sh (доп.).
#
# merge-coordinator здесь СОЗНАТЕЛЬНО не проверяется: его область — состояние ветки
# относительно origin/main, а не staged diff, и его место в /open-mr, а не в коммите.
# См. реестр гейтов в playbooks/lifecycle.md.
# Обе ветки активны только при autonomous_mode: enabled в AGENTS.md §0.
# Аварийный выход: GATES_SKIP=1.
#
# Обоснование — мета-ADR 20260919-1452. Реестр гейтов — playbooks/lifecycle.md.
#

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$REPO_ROOT"

GATES_DIR="$REPO_ROOT/.gates"
AGENTS_MD="$REPO_ROOT/AGENTS.md"

# Гейты, обязательные всегда (в autonomous mode).
ALWAYS_REQUIRED=(code-reviewer test-runner)

# Критичные модули: security-auditor обязателен, если имя staged-файла попадает сюда.
# Список зеркалит .claude/agents/security-auditor.md — правишь там, правь и здесь.
# Префиксные основы (совпадение по началу слова):
CRITICAL_PREFIX='(auth|login|passwd|password|token|payment|billing|upload|download|deserial|secret|credential|session|oauth|jwt|prompt|langchain|llama|openai|anthropic|embed|vector)'
# Короткие/многозначные основы — только целым словом, иначе ловят «storage», «fragment»:
CRITICAL_EXACT='(rag|exec|eval|crypto|sso)'

# -----------------------------------------------------------------------------
# Утилиты
# -----------------------------------------------------------------------------

die() { echo "gate-ledger: $*" >&2; exit 1; }

sha256_stdin() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 | cut -d' ' -f1
  else
    die "не найден ни sha256sum, ни shasum"
  fi
}

# Область проверки = staged diff, приведённый к нормальной форме.
#
# Зачем нормализация. Форматирующие pre-commit-хуки (trailing-whitespace,
# end-of-file-fixer, mixed-line-ending) переписывают файл ПОСЛЕ того, как гейты
# отработали: коммит падает, разработчик делает `git add`, и отчёты протухают
# из-за правки, которая не меняет ни строчки смысла. Из текста diff убираются:
#   - строки `index <sha>..<sha>` — меняются от любой правки, даже пробельной;
#   - маркер `\ No newline at end of file` — его двигает end-of-file-fixer;
#   - хвостовые пробелы и CR в каждой строке — их правят trailing-whitespace
#     и mixed-line-ending.
# Ведущие пробелы НЕ трогаем: в Python и YAML отступ несёт смысл, и его
# изменение обязано протухлять отчёт. Проверено тестом на обе стороны.
scope_sha() {
  git diff --cached \
    | sed -e '/^index /d' -e '/^\\ No newline at end of file$/d' -e 's/[[:space:]]*$//' \
    | sha256_stdin | cut -c1-12
}

staged_is_empty() {
  git diff --cached --quiet 2>/dev/null
}

autonomous_enabled() {
  [[ -f "$AGENTS_MD" ]] || return 1
  # Шаблонная строка §0 содержит пример внутри HTML-комментария — вырезаем комментарии,
  # иначе режим ложно считается включённым на нетронутом шаблоне (тот же приём, что в
  # stop-checklist.sh).
  sed 's/<!--.*-->//' "$AGENTS_MD" 2>/dev/null \
    | grep -E '^\*\*Фаза:\*\*.*autonomous_mode:[[:space:]]*enabled' >/dev/null
}

# Печатает обязательный набор гейтов для текущего staged diff, по одному в строке.
required_gates() {
  local g
  for g in "${ALWAYS_REQUIRED[@]}"; do echo "$g"; done

  local names
  names="$(git diff --cached --name-only 2>/dev/null | tr '[:upper:]' '[:lower:]')"
  [[ -z "$names" ]] && return 0

  # grep без -q: ранний выход по первому совпадению убивает echo сигналом SIGPIPE,
  # а под `set -o pipefail` это читается как «не совпало» (см. историю stop-checklist.sh).
  if echo "$names" | grep -E "(^|[^a-z])${CRITICAL_PREFIX}" >/dev/null \
     || echo "$names" | grep -E "(^|[^a-z])${CRITICAL_EXACT}([^a-z]|\$)" >/dev/null; then
    echo "security-auditor"
  fi
}

# Значение поля из шапки отчёта: header_field <файл> <поле>
header_field() {
  sed -n "s/^$2:[[:space:]]*//p" "$1" | head -1
}

# -----------------------------------------------------------------------------
# record
# -----------------------------------------------------------------------------

cmd_record() {
  local gate="${1:-}" verdict="${2:-}"
  [[ -n "$gate" ]] || die "record: не указан гейт"
  [[ -n "$verdict" ]] || die "record: не указан вердикт (approved|rework|skipped)"

  case "$verdict" in
    approved|rework|skipped) ;;
    *) die "record: неизвестный вердикт '$verdict' (ожидается approved|rework|skipped)" ;;
  esac

  mkdir -p "$GATES_DIR"
  local out="$GATES_DIR/$gate.md"
  local body
  # Тело отчёта читаем со stdin; при запуске из терминала без пайпа оно пустое — это ок,
  # шапки достаточно для проверки, тело нужно человеку.
  if [[ ! -t 0 ]]; then body="$(cat)"; else body=""; fi

  {
    echo "gate: $gate"
    echo "verdict: $verdict"
    echo "scope-sha: $(scope_sha)"
    echo "date: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo ""
    echo "---"
    echo ""
    [[ -n "$body" ]] && echo "$body"
  } > "$out"

  echo "gate-ledger: записан $gate → $verdict (scope $(scope_sha))"
}

# -----------------------------------------------------------------------------
# check
# -----------------------------------------------------------------------------

cmd_check() {
  local if_autonomous=0
  while [[ $# -gt 0 && "$1" == --* ]]; do
    case "$1" in
      --if-autonomous) if_autonomous=1; shift ;;
      *) die "check: неизвестный флаг '$1'" ;;
    esac
  done

  if [[ "$if_autonomous" -eq 1 ]] && ! autonomous_enabled; then
    exit 0
  fi

  if [[ "${GATES_SKIP:-0}" == "1" ]]; then
    echo "gate-ledger: проверка гейтов пропущена (GATES_SKIP=1)" >&2
    exit 0
  fi

  # Нет staged-изменений — области проверки нет, проверять нечего.
  if staged_is_empty; then
    exit 0
  fi

  local gates=()
  if [[ $# -gt 0 ]]; then
    gates=("$@")
  else
    while IFS= read -r g; do [[ -n "$g" ]] && gates+=("$g"); done < <(required_gates)
  fi

  local current errors=()
  current="$(scope_sha)"

  local gate file verdict recorded
  for gate in "${gates[@]}"; do
    file="$GATES_DIR/$gate.md"
    if [[ ! -f "$file" ]]; then
      errors+=("$gate: гейт не прогонялся — нет .gates/$gate.md")
      continue
    fi
    recorded="$(header_field "$file" "scope-sha")"
    verdict="$(header_field "$file" "verdict")"
    if [[ "$recorded" != "$current" ]]; then
      errors+=("$gate: отчёт протух — он про diff $recorded, коммитится $current")
      continue
    fi
    case "$verdict" in
      approved|skipped) ;;
      rework) errors+=("$gate: вердикт «вернуть в работу» — замечания не закрыты") ;;
      *) errors+=("$gate: в отчёте нет валидного вердикта (найдено: '${verdict:-пусто}')") ;;
    esac
  done

  [[ ${#errors[@]} -eq 0 ]] && exit 0

  {
    echo "⛔ Блокирующие гейты не закрыты для этого коммита:"
    for e in "${errors[@]}"; do echo "  - $e"; done
    echo ""
    echo "Прогони гейт и запиши вердикт:"
    echo "  <отчёт субагента> | scripts/gate-ledger.sh record <гейт> approved"
    echo ""
    echo "Порядок и формат — playbooks/lifecycle.md, раздел «Реестр гейтов»."
    echo "Разовый обход (осознанно, под свою ответственность): GATES_SKIP=1 git commit ..."
  } >&2
  exit 1
}

# -----------------------------------------------------------------------------
# Диспетчер
# -----------------------------------------------------------------------------

case "${1:-}" in
  sha)      shift; scope_sha ;;
  required) shift; required_gates ;;
  record)   shift; cmd_record "$@" ;;
  check)    shift; cmd_check "$@" ;;
  ""|-h|--help)
    sed -n '3,30p' "$0" | sed 's/^# \{0,1\}//'
    ;;
  *) die "неизвестная подкоманда '$1' (sha|required|record|check)" ;;
esac
