#!/usr/bin/env bash
#
# ci-deep.sh — nightly/weekly уровень: mutation testing, SBOM, container/IaC
# scan.
#
# Десятки минут. В команде **основное место запуска — nightly CI job**
# `security-deep:nightly`: GitHub — .github/workflows/ci.yml (`on: schedule`);
# GitLab — .gitlab-ci.yml (`rules: $CI_PIPELINE_SOURCE == "schedule"`).
# Платформа — поле vcs_platform в AGENTS.md §0. Локально — opt-in для отладки
# конкретной регрессии перед открытием MR/PR.
#
# Не запускается по умолчанию `/full-ahead` и не входит в pre-push гейт —
# давит психологически на 4-7 разработчиков и пайплайн.
#
# ВНИМАНИЕ: это ШАБЛОН. Команды под конкретный стек подставляются командой
# /adopt-stack. До /adopt-stack — все шаги печатают «нечего проверять».
#
# Запуск (локально, для отладки):
#   scripts/ci-deep.sh
# Или через orchestrator:
#   scripts/local-ci.sh --deep   # ci-push.sh + ci-deep.sh
#
# См. ADR:
# - https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260518-1432-split-local-ci-into-tiers.md
# - https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260522-1400-team-ai-ci-tiers-with-gitlab-nightly-deep.md
#

set -euo pipefail

# ---------------------------------------------------------------------
# Strict-режим (как в ci-push.sh)
# ---------------------------------------------------------------------
# В CI/autonomous отсутствие инструмента, который реально нужен (есть
# соответствующий артефакт — Dockerfile/infra), — ошибка, а не молчаливый skip.
# Иначе nightly security-deep вечнозелёный: тулзы не стоят на чистом раннере →
# всё «пропускается» → exit 0. В Phase 0 артефактов нет → nightly заслуженно
# зелёный. CI выставляет env CI автоматически; CI_STRICT=1 — для autonomous.
STRICT="${CI_STRICT:-0}"
[[ -n "${CI:-}" ]] && STRICT=1
SKIPPED_GATES=0
skip_gate() {  # $1 — инструмент, $2 — подсказка по установке (опц.)
  echo "  ⚠ $1 не установлен — пропускаем"
  if [[ -n "${2:-}" ]]; then echo "    $2"; fi
  SKIPPED_GATES=$((SKIPPED_GATES + 1))
}

# ---------------------------------------------------------------------
# Шаг 1: Mutation testing (incremental, на изменённых файлах)
# ---------------------------------------------------------------------
echo "==> 1. Mutation testing"
# /adopt-stack заполнит:
# - Go:        gremlins unleash --tags integration
# - Python:    mutmut run --paths-to-mutate=src/ --runner='pytest'
# - Node:      stryker run --incremental
# - Java:      ./gradlew pitest --info
# - Kotlin:    ./gradlew pitest
# - .NET:      dotnet stryker --since
# Порог: 75% базовый / 85% для критичных модулей
echo "  (нет mutation-тестера — стек не выбран)"

# ---------------------------------------------------------------------
# Шаг 2: SBOM
# ---------------------------------------------------------------------
echo "==> 2. SBOM"
if command -v cyclonedx-bom >/dev/null 2>&1 || command -v syft >/dev/null 2>&1; then
  # /adopt-stack заполнит точную команду
  echo "  (команда зависит от стека — заполняется /adopt-stack)"
else
  echo "  ⚠ SBOM-инструмент не установлен — пропускаем (CI nightly всё равно посчитает)"
fi

# ---------------------------------------------------------------------
# Шаг 3: Container / IaC scan
# ---------------------------------------------------------------------
echo "==> 3. Container / IaC scan"
if [[ -f Dockerfile ]]; then
  if command -v hadolint >/dev/null 2>&1; then
    hadolint Dockerfile
  else
    skip_gate hadolint "Установка: brew install hadolint (Dockerfile есть — линт обязателен в CI)."
  fi
fi
# Сканируем только IaC-каталоги, не весь репозиторий.
for iac_dir in infra terraform; do
  if [[ -d "$iac_dir" ]]; then
    if command -v checkov >/dev/null 2>&1; then
      checkov -d "$iac_dir" --quiet
    else
      skip_gate checkov "Установка: pip install checkov ($iac_dir/ есть — IaC-скан обязателен в CI)."
    fi
  fi
done
# Image scan: после билда образа
# trivy image <image>:<tag>

# В strict-режиме пропущенные deep-гейты (при наличии артефакта) = ошибка.
if [[ "$STRICT" == "1" && "$SKIPPED_GATES" -gt 0 ]]; then
  echo ""
  echo "✗ ci-deep (strict): пропущено $SKIPPED_GATES обязательных проверок —"
  echo "  в nightly/autonomous инструменты должны быть установлены (см. CI-шаблон)."
  exit 1
fi

echo ""
echo "✓ ci-deep пройден"
