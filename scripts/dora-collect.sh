#!/usr/bin/env bash
#
# dora-collect.sh — тонкий helper для сырых DORA-данных из git за период.
#
# Не пишет в файлы. Печатает на stdout сырые числа по Deployment Frequency
# и Lead Time (proxy). Change Failure Rate и MTTR заполняются вручную в
# retrospectives/YYYY-MM-DD-release-vX.Y.Z.md из incident tracker.
#
# Использование:
#   scripts/dora-collect.sh                  # с последнего тега vX.Y.Z до HEAD
#   scripts/dora-collect.sh <ref>            # с указанного ref до HEAD
#                                            # (ref может быть тегом, sha, датой)
#
# Примеры:
#   scripts/dora-collect.sh v0.4.0
#   scripts/dora-collect.sh "30.days.ago"
#   scripts/dora-collect.sh 2026-05-01
#
# См. ADR https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260522-1700-dora-four-keys-in-team-retro-and-solo-weekplan.md
#

# Это data-collection скрипт: он должен выдавать пустые/неполные результаты
# для репо без релизных тегов, а не валиться. Поэтому set -e и pipefail
# намеренно НЕ включены. Сохраняем -u для отлова опечаток в переменных.
set -u

# Аргумент или последний тег vX.Y.Z, или 30 дней назад
SINCE="${1:-$(git describe --tags --match 'v*' --abbrev=0 2>/dev/null || echo '30.days.ago')}"
TODAY=$(date +%Y-%m-%d)

# Граница периода как КОММИТ. Тег/sha — напрямую; дата («2026-05-01»,
# «30.days.ago») — через rev-list --before (синтаксис «дата..HEAD» в git
# не работает: дата — не ревизия).
BOUNDARY=$(git rev-parse --verify --quiet "${SINCE}^{commit}" 2>/dev/null || true)
if [ -z "$BOUNDARY" ]; then
  BOUNDARY=$(git rev-list -1 --before="$SINCE" HEAD 2>/dev/null || true)
fi
if [ -n "$BOUNDARY" ]; then
  RANGE="$BOUNDARY..HEAD"
else
  # Дата старше первого коммита или нераспознанный ввод — берём всю историю.
  RANGE="HEAD"
fi

# Самый старый коммит в диапазоне — для оценки длительности периода
OLDEST_COMMIT_DATE=$(git log "$RANGE" --pretty=format:%cd --date=short 2>/dev/null | tail -1)
if [ -z "$OLDEST_COMMIT_DATE" ]; then
  OLDEST_COMMIT_DATE="(нет коммитов в диапазоне)"
fi

echo "===================================================================="
echo " DORA Four Keys — сырые данные из git"
echo " Период: с $SINCE по $TODAY"
echo " Самый старый коммит в диапазоне: $OLDEST_COMMIT_DATE"
echo "===================================================================="
echo

# --- 1. Deployment Frequency -----------------------------------------------
echo "1. DEPLOYMENT FREQUENCY"
echo
echo "   Релизных тегов (vX.Y.Z) ЗА ПЕРИОД (не за всю историю):"
# Теги периода = достижимы из HEAD, но не из границы периода.
if [ -n "$BOUNDARY" ]; then
  TAGS_IN_PERIOD=$(git tag --sort=-creatordate --merged HEAD --no-merged "$BOUNDARY" 2>/dev/null | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)
else
  TAGS_IN_PERIOD=$(git tag --sort=-creatordate --merged HEAD 2>/dev/null | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)
fi
TAG_COUNT=$(printf '%s' "$TAGS_IN_PERIOD" | grep -c . 2>/dev/null)
TAG_COUNT=${TAG_COUNT:-0}
printf '%s\n' "$TAGS_IN_PERIOD" \
  | head -10 \
  | while read -r tag; do
      [ -z "$tag" ] && continue
      tag_date=$(git log -1 --format=%cd --date=short "$tag" 2>/dev/null || echo "?")
      echo "     $tag_date  $tag"
    done
echo
echo "   Всего тегов за период: $TAG_COUNT"
echo "   Категория (примерно): "
if [ "$TAG_COUNT" -ge 30 ]; then
  echo "     ✓ multiple per day"
elif [ "$TAG_COUNT" -ge 7 ]; then
  echo "     ✓ daily"
elif [ "$TAG_COUNT" -ge 1 ]; then
  echo "     ✓ weekly или monthly (зависит от длины периода)"
else
  echo "     ✓ less than monthly"
fi
echo

# --- 2. Lead Time for Changes ---------------------------------------------
echo "2. LEAD TIME (proxy через squash-коммиты в main)"
echo
echo "   Squash on merge НЕ создаёт merge-коммитов (правило AGENTS.md §4.3),"
echo "   поэтому каждый first-parent коммит main ≈ один смерженный MR/PR."
echo "   Коммиты в main за период (первая колонка = дата merge):"
git log "$RANGE" --first-parent --no-merges --pretty="format:%cd  %h  %s" --date=short 2>/dev/null \
  | head -20 \
  | sed 's/^/     /'
echo
echo "   Точные Lead Time — из платформы (created_at -> merged_at):"
echo "     GitLab: glab mr list --merged --per-page 50"
echo "             (или API: updated_at-created_at по merged MR за период)"
echo "     GitHub: gh pr list --state merged --limit 50 --json number,createdAt,mergedAt"
echo "   Медиана 10-20 точек = впиши в retro. Если CLI нет — ручной подсчёт:"
echo "     Lead Time = дата squash-коммита - дата начала работы над задачей (из трекера)."
echo

# --- 3. Change Failure Rate (proxy) ---------------------------------------
echo "3. CHANGE FAILURE RATE (proxy — заполнить вручную)"
echo
echo "   Прокси: PATCH-релизы (v*.*.X где X != 0) после MINOR/MAJOR за период."
PATCH_COUNT=$(printf '%s' "$TAGS_IN_PERIOD" | grep -cE '^v[0-9]+\.[0-9]+\.[1-9][0-9]*$' 2>/dev/null)
PATCH_COUNT=${PATCH_COUNT:-0}
echo "   PATCH-тегов за период: $PATCH_COUNT (из $TAG_COUNT релизных)"
if [ "$TAG_COUNT" -gt 0 ]; then
  CFR_PROXY=$(( PATCH_COUNT * 100 / TAG_COUNT ))
  echo "   Грубая прокси CFR: ${CFR_PROXY}%"
fi
echo
echo "   Лучше — из incident tracker:"
echo "     • Сколько релизов потребовали hotfix/rollback в 48ч после релиза?"
echo "     • Сколько релизов открыли P1/P2 инциденты?"
echo "     • CFR = (количество failure-релизов / общее количество релизов) * 100%"
echo

# --- 4. MTTR ---------------------------------------------------------------
echo "4. MEAN TIME TO RECOVER (заполнить вручную из incident tracker)"
echo
echo "   Если инцидентов не было — N/A."
echo "   Если были — медиана времени от появления инцидента до восстановления."
echo "   Источники: incident tracker (PagerDuty/Opsgenie/GitLab Incidents), Slack/MS Teams каналы."
echo

echo "===================================================================="
echo " Перепиши эти данные в retrospectives/$TODAY-release-vX.Y.Z.md"
echo " (секция «5. DORA Four Keys»). Тренд vs прошлой ретро — стрелка."
echo "===================================================================="
