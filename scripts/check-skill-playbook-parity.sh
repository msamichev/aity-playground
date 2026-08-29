#!/usr/bin/env bash
#
# check-skill-playbook-parity.sh — проверяет паритет между командами-обёртками
# Claude Code (.claude/skills/<name>/SKILL.md) и их источником правды.
#
# Двухуровневая архитектура (см. playbooks/README.md): у каждой команды есть
# источник правды, читаемый любым AI, И тонкая обёртка-skill для Claude Code.
# Источник правды — это либо:
#   • playbook  — playbooks/<name>.md      (команды жизненного цикла), либо
#   • промт     — prompts/**/<name>.md     (промт-команды, см. prompts/INDEX.md).
# Дрейф — skill без источника или playbook без skill — ломает либо авто-триггер
# в Claude Code, либо кросс-вендорный доступ из других AI. Этот чекер ловит
# рассинхрон до того, как он уедет в скопированный проект.
#
# Allowlist playbook'ов, которым skill НЕ положен (читаются, не триггерятся
# командой): README (индекс), self-review (читается из /full-ahead и /open-mr),
# lifecycle (справочник по гейтам, на который ссылаются остальные playbook'и).
# Промт-файл без skill — норма: библиотечный промт, не повышенный до /команды.
#
# Использование:
#   scripts/check-skill-playbook-parity.sh   # отчёт; exit 1 при рассинхроне
#
# Регистрируется в .pre-commit-config.yaml (local hook на .claude/skills/,
# playbooks/ и prompts/).

set -euo pipefail

# Корень методологии — родитель scripts/. Независимость от CWD, как у gen-*.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

SKILLS_DIR=".claude/skills"
PLAYBOOKS_DIR="playbooks"
PROMPTS_DIR="prompts"

# Playbook'и без обёртки-skill (по дизайну). Имена без расширения, через пробел.
PLAYBOOK_ALLOWLIST="README self-review lifecycle"

if [[ ! -d "$SKILLS_DIR" ]]; then
  echo "✗ check-skill-playbook-parity: не найдена папка $SKILLS_DIR" >&2
  exit 1
fi
if [[ ! -d "$PLAYBOOKS_DIR" ]]; then
  echo "✗ check-skill-playbook-parity: не найдена папка $PLAYBOOKS_DIR" >&2
  exit 1
fi

SKILLS_TMP="$(mktemp)"
PLAYBOOKS_TMP="$(mktemp)"
PROMPTS_TMP="$(mktemp)"
SKILLS_WO_PB_TMP="$(mktemp)"
trap 'rm -f "$SKILLS_TMP" "$PLAYBOOKS_TMP" "$PROMPTS_TMP" "$SKILLS_WO_PB_TMP"' EXIT

# Skills: имена подпапок, в которых есть SKILL.md.
for d in "$SKILLS_DIR"/*/; do
  [[ -f "${d}SKILL.md" ]] || continue
  basename "${d%/}"
done | sort -u > "$SKILLS_TMP"

# Playbooks: basename без .md, кроме allowlist.
for f in "$PLAYBOOKS_DIR"/*.md; do
  [[ -e "$f" ]] || continue
  name="$(basename "$f" .md)"
  case " $PLAYBOOK_ALLOWLIST " in
    *" $name "*) continue ;;
  esac
  echo "$name"
done | sort -u > "$PLAYBOOKS_TMP"

# Промт-команды: basename файлов prompts/**/*.md (кроме INDEX/README) — это
# источник правды для skill-обёрток, повышенных из библиотеки промптов.
if [[ -d "$PROMPTS_DIR" ]]; then
  find "$PROMPTS_DIR" -type f -name '*.md' \
    ! -name 'INDEX.md' ! -name 'README.md' -print0 \
    | while IFS= read -r -d '' f; do basename "$f" .md; done
fi | sort -u > "$PROMPTS_TMP"

fail=0

# Печатает каждую строку аргумента с отступом-буллетом в stderr.
print_bullets() {
  while IFS= read -r line; do
    echo "  - $line" >&2
  done <<< "$1"
}

# Skill без playbook, затем за вычетом промт-команд (источник — файл в prompts/).
comm -23 "$SKILLS_TMP" "$PLAYBOOKS_TMP" > "$SKILLS_WO_PB_TMP"
skills_without_source="$(comm -23 "$SKILLS_WO_PB_TMP" "$PROMPTS_TMP")"
playbooks_without_skill="$(comm -13 "$SKILLS_TMP" "$PLAYBOOKS_TMP")"

if [[ -n "$skills_without_source" ]]; then
  echo "✗ Skill без источника правды (нет ни playbooks/<name>.md, ни prompts/**/<name>.md):" >&2
  print_bullets "$skills_without_source"
  fail=1
fi
if [[ -n "$playbooks_without_skill" ]]; then
  echo "✗ Playbook без skill (нет .claude/skills/<name>/SKILL.md):" >&2
  print_bullets "$playbooks_without_skill"
  echo "  Если playbook намеренно без обёртки — добавь его имя в PLAYBOOK_ALLOWLIST скрипта." >&2
  fail=1
fi

if [[ "$fail" -eq 0 ]]; then
  n="$(wc -l < "$SKILLS_TMP" | tr -d ' ')"
  np="$(wc -l < "$PROMPTS_TMP" | tr -d ' ')"
  echo "  ✓ skill↔источник паритет: $n команд синхронны (playbook-allowlist: $PLAYBOOK_ALLOWLIST; промт-файлов: $np)"
fi

exit "$fail"
