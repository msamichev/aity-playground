#!/usr/bin/env bash
#
# pre-push-guard.sh — git pre-push hook.
#
# Этот hook работает НЕЗАВИСИМО от AI. Защищает от:
#   - force-push в main / master
#   - push, когда рабочая директория грязная (опасно — закоммитятся непроверенные изменения)
#   - push, когда .claude/settings.json расходится с источником
#
# Регистрируется через .pre-commit-config.yaml (stages: [pre-push]).
#
# Внимание: pre-commit framework передаёт хукам аргументы git pre-push hook
# (remote, url) через stdin. Мы их игнорируем — нам важно факт push.
#

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$REPO_ROOT"

ERRORS=0

# -----------------------------------------------------------------------------
# 1. Текущая ветка
# -----------------------------------------------------------------------------

CURRENT_BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null || echo "DETACHED")"

# -----------------------------------------------------------------------------
# 2. Защита main/master: запрет push и force-push — по refspec'ам из stdin
# -----------------------------------------------------------------------------
#
# git передаёт pre-push hook'у строки `<local ref> <local sha> <remote ref>
# <remote sha>` через stdin (pre-commit framework их форвардит). Без разбора
# stdin guard видел только ТЕКУЩУЮ ветку и пропускал `git push origin HEAD:main`
# (или `feature/x:main`) с feature-ветки. Разбираем remote ref каждого
# пушимого рефспека; если stdin пуст (ручной запуск/тест) — fallback на ветку.

PUSH_TARGETS=""
if [[ ! -t 0 ]]; then
  while read -r _local_ref _local_sha remote_ref _remote_sha; do
    [[ -z "${remote_ref:-}" ]] && continue
    PUSH_TARGETS="$PUSH_TARGETS ${remote_ref#refs/heads/}"   # refs/heads/main → main
  done
fi
if [[ -z "${PUSH_TARGETS// /}" ]]; then
  PUSH_TARGETS="$CURRENT_BRANCH"
fi

for target in $PUSH_TARGETS; do
  case "$target" in
    main|master) ;;
    *) continue ;;   # feature-ветки пушить можно
  esac
  REMOTE_REF="refs/remotes/origin/$target"
  if git rev-parse --verify "$REMOTE_REF" >/dev/null 2>&1; then
    REMOTE_SHA="$(git rev-parse "$REMOTE_REF")"
    LOCAL_SHA="$(git rev-parse HEAD)"

    # 2a. Force-push в main/master — запрещён всегда (не обходится env-флагом).
    if ! git merge-base --is-ancestor "$REMOTE_SHA" "$LOCAL_SHA" 2>/dev/null; then
      echo "✗ Force-push в $target запрещён." >&2
      echo "  Локальный HEAD ($LOCAL_SHA) не является потомком origin/$target ($REMOTE_SHA)." >&2
      echo "  В team+ai $target защищён и теги релизов не переписываются." >&2
      ERRORS=$((ERRORS + 1))
    fi

    # 2b. Любой push в main/master — только релиз-инженером с явным env-флагом.
    if [[ "${PRE_PUSH_GUARD_ALLOW_MAIN:-0}" != "1" ]]; then
      echo "✗ Push в $target запрещён (в т.ч. вида git push origin <ветка>:$target)." >&2
      echo "  В team+ai все изменения в $target идут только через MR (см. AGENTS.md §4.3)." >&2
      echo "  Создай feature-ветку: git checkout -b feature/<ID>-<slug>; /open-mr." >&2
      echo "  Исключение для релиз-инженера (push release-коммита + тега):" >&2
      echo "    PRE_PUSH_GUARD_ALLOW_MAIN=1 git push origin $target" >&2
      echo "    PRE_PUSH_GUARD_ALLOW_MAIN=1 git push origin vX.Y.Z" >&2
      ERRORS=$((ERRORS + 1))
    fi
  else
    # 2c. Origin не имеет $target — это первый push при init-project.
    # Разрешаем без env-флага (это однократный bootstrap репозитория).
    echo "ℹ origin/$target не существует — это первый push (bootstrap)." >&2
    echo "  После этого push не забудь включить server-side защиту $target:" >&2
    echo "  GitHub — branch protection rule / ruleset; GitLab — protected branch." >&2
  fi
done

# -----------------------------------------------------------------------------
# 3. Проверка: рабочая директория чистая
# -----------------------------------------------------------------------------
#
# Push с грязной рабочей директорией обычно означает: «забыл что-то закоммитить»
# или «закоммитил половину». Это часто приводит к сломанному main.

if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
  echo "✗ Рабочая директория не чистая." >&2
  echo "  Незакоммиченные или непроиндексированные изменения:" >&2
  git status --short | sed 's/^/    /' >&2
  echo "  Закоммить или спрячь (git stash) перед push." >&2
  ERRORS=$((ERRORS + 1))
fi

# -----------------------------------------------------------------------------
# 4. Проверка: .claude/settings.json синхронизирован с источником
# -----------------------------------------------------------------------------

if [[ -x "$REPO_ROOT/scripts/gen-claude-deny.sh" ]]; then
  if ! "$REPO_ROOT/scripts/gen-claude-deny.sh" --check >/dev/null 2>&1; then
    echo "✗ .claude/settings.json расходится с security/dangerous-commands.md" >&2
    echo "  Запусти: scripts/gen-claude-deny.sh" >&2
    ERRORS=$((ERRORS + 1))
  fi
fi

# -----------------------------------------------------------------------------
# Финал
# -----------------------------------------------------------------------------

if [[ $ERRORS -gt 0 ]]; then
  echo "" >&2
  echo "Push заблокирован: $ERRORS ошибок." >&2
  echo "Чтобы обойти (НЕ рекомендуется): git push --no-verify" >&2
  exit 1
fi

exit 0
