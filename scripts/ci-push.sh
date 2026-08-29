#!/usr/bin/env bash
#
# ci-push.sh — pre-push уровень: build & types, SAST + secrets, SCA + license,
# tests + coverage.
#
# Минуты. Запускается перед `git push` в feature-ветку. Это дефолт
# `/full-ahead` и значение `scripts/local-ci.sh` без флагов.
#
# ВНИМАНИЕ: это ШАБЛОН. Команды под конкретный стек подставляются командой
# /adopt-stack. До /adopt-stack — выполняются только базовые шаги (gitleaks,
# trivy fs).
#
# Подразумевается, что pre-commit hook установлен (`pre-commit install`) и
# `ci-fast.sh` зелёный к моменту запуска. Если pre-commit не настроен —
# сначала прогнать `scripts/ci-fast.sh` или `scripts/local-ci.sh --fast`.
#
# Запуск:
#   scripts/ci-push.sh
# Или через orchestrator (это дефолт):
#   scripts/local-ci.sh
#
# Self-review checklist в команде читается **перед `/open-mr`**, а не перед
# каждым feature-checkpoint push — см. playbooks/self-review.md и
# playbooks/open-mr.md.
#
# См. ADR:
# - https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260518-1432-split-local-ci-into-tiers.md
# - https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260522-1400-team-ai-ci-tiers-with-gitlab-nightly-deep.md
#

set -euo pipefail

# ---------------------------------------------------------------------
# Strict-режим безопасности
# ---------------------------------------------------------------------
# По умолчанию отсутствующий инструмент = предупреждение (soft). Но в CI и в
# autonomous/autopilot молчаливый skip security-гейта = ложная зелёность:
# AI видит exit 0 и считает контур пройденным. CI_STRICT=1 (его выставляют
# /full-ahead и /autopilot в autonomous mode) или любой признак CI делают
# отсутствие инструмента ошибкой. Пропуски собираются и проверяются единой
# сводкой в конце — чтобы показать сразу все недостающие инструменты.
STRICT="${CI_STRICT:-0}"
[[ -n "${CI:-}" ]] && STRICT=1
SKIPPED_GATES=0
skip_gate() {  # $1 — инструмент, $2 — подсказка по установке (опц.)
  echo "  ⚠ $1 не установлен — пропускаем"
  if [[ -n "${2:-}" ]]; then echo "    $2"; fi
  SKIPPED_GATES=$((SKIPPED_GATES + 1))
}

# ---------------------------------------------------------------------
# Шаг 1: Build & types
# ---------------------------------------------------------------------
echo "==> 1. Build & types"
# /adopt-stack заполнит:
# - Go:      go build ./... && go vet ./...
# - Python:  ruff check && mypy src/
# - Node:    npm run build && npm run typecheck
# - Kotlin:  ./gradlew build -x test
# - .NET:    dotnet build --no-restore -warnaserror
npm run build
npm run typecheck

# ---------------------------------------------------------------------
# Шаг 2: SAST + Secret Detection
# ---------------------------------------------------------------------
echo "==> 2. SAST + Secret Detection"
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks detect --no-banner --redact || { echo "  ✗ gitleaks нашёл секреты"; exit 1; }
else
  skip_gate gitleaks "Установка: brew install gitleaks (или см. gitleaks/gitleaks)."
fi
# semgrep — кросс-языковой SAST с custom rules, recommended после ADR-1500.
# Severity-политика (мета-ADR 20260611-0534): ERROR блокирует; WARNING —
# задача со сроком; расширение охвата — осознанно через ADR (METHODOLOGY §9).
# Конфиг: p/security-audit (общий блокер-набор). --severity ERROR — только
# блокеры. Отдельный p/insecure-deserialization НЕ подключаем: пак удалён из
# реестра semgrep.dev (HTTP 404). Эту категорию закрывают стек-шаги: в Python —
# bandit (B301/B403), в JS — eslint-плагины.
# Без --quiet: находки и ошибки видны в логе CI. Гейт различает exit-коды:
# 1 = найдены ERROR-проблемы (блок); прочее ≠0 (напр. 7 = invalid config) =
# ошибка запуска — тоже блок, но с честным текстом, чтобы «мёртвый» конфиг не
# маскировался под находку (как раньше делал удалённый пак с 404).
# В команде semgrep также может бежать server-side на MR/PR-pipeline
# (GitHub Actions / GitLab CI) — локально это первая линия защиты,
# server-side — вторая.
if command -v semgrep >/dev/null 2>&1; then
  semgrep_ec=0
  semgrep --config "p/security-audit" --severity ERROR --error . || semgrep_ec=$?
  if [[ "$semgrep_ec" -eq 1 ]]; then
    echo "  ✗ semgrep нашёл ERROR-уязвимости"; exit 1
  elif [[ "$semgrep_ec" -ne 0 ]]; then
    echo "  ✗ semgrep: ошибка запуска/конфигурации (exit $semgrep_ec) — не находка, но гейт не пройден"; exit 1
  fi
else
  skip_gate semgrep "Установка: pip install semgrep (или brew install semgrep)."
fi
# /adopt-stack дополнит стек-специфичный SAST:
# - Go:      gosec ./...
# - Python:  bandit -r src/   (+ semgrep --config p/python)
# - Node:    semgrep --config p/javascript src/
# - Java:    spotbugs (в gradle) + semgrep --config p/java
# - .NET:    встроенные roslyn analyzers + semgrep --config p/csharp

# ---------------------------------------------------------------------
# Шаг 3: SCA + License Scan
# ---------------------------------------------------------------------
echo "==> 3. SCA + License Scan"
if command -v trivy >/dev/null 2>&1; then
  # --exit-code 1 обязателен: без него trivy возвращает 0 даже при найденных
  # уязвимостях, и гейт становится декоративным.
  trivy fs --quiet --severity HIGH,CRITICAL --exit-code 1 . \
    || { echo "  ✗ trivy: найдены HIGH/CRITICAL уязвимости в зависимостях"; exit 1; }
else
  skip_gate trivy "Установка: brew install trivy (или см. aquasecurity/trivy)."
fi

# ---------------------------------------------------------------------
# Шаг 4: Tests + coverage
# ---------------------------------------------------------------------
echo "==> 4. Tests + coverage"
# /adopt-stack заполнит. Требование: coverage изменённых файлов ≥ 80%.
npm run test:coverage

# ---------------------------------------------------------------------
# Шаг 5: Code duplication (AI-induced)
# ---------------------------------------------------------------------
# Защита от документированной AI-патологии (GitClear 2024: 8x рост
# дубликатов от AI, -44% YoY доли рефакторинга). ADR-1530.
# В команде дубликаты особенно вредны: рефакторить чужой код после squash
# merge дороже, чем переиспользовать существующий хелпер сразу.
echo "==> 5. Code duplication"
# Запуск ДЕТЕРМИНИРОВАННЫЙ через npx с привязкой к major: «голый» jscpd с PATH
# на CI-раннере может зарезолвиться в посторонний бинарь (наблюдался Rust-CLI
# без --gitignore → ложное падение). npx --yes jscpd@4 гарантирует именно
# npm-пакет; фолбэк — глобально установленный jscpd; иначе — пропуск.
# --ignore '**/CLAUDE.md': CLAUDE.md — симлинк на AGENTS.md; без исключения
# jscpd идёт по симлинку и считает его 100%-клоном, раздувая дупликацию
# артефактом (не настоящим дублем).
if command -v npx >/dev/null 2>&1; then
  JSCPD=(npx --yes jscpd@4)
elif command -v jscpd >/dev/null 2>&1; then
  JSCPD=(jscpd)
else
  JSCPD=()
fi
if [[ "${#JSCPD[@]}" -gt 0 ]]; then
  "${JSCPD[@]}" --threshold 5 --gitignore --ignore "**/CLAUDE.md" --silent . \
    || { echo "  ✗ jscpd: превышен порог 5% дубликатов"; exit 1; }
else
  skip_gate jscpd "Установка: npm install -g jscpd (или pip install jscpd-py)."
fi
# /adopt-stack заменит на стек-релевантный:
# - Go:     dupl -threshold 50 ./...
# - Java:   ./gradlew check (с CPD task)
# - Python: pylint --disable=all --enable=duplicate-code src/  (или jscpd)
# - JS/TS:  jscpd (как есть — это его родной стек)
# - .NET:   dotnet duplications

# ---------------------------------------------------------------------
# Шаг 6: Mutation testing — diff-only (БЛОКИРУЮЩИЙ где есть инструмент,
#        ADR 20260611-0531 + 20260612-0630)
# ---------------------------------------------------------------------
# Coverage не ловит «AI-тесты ради покрытия» (кейс: 93% coverage / 58%
# mutation score) — поэтому mutation должен иметь блокирующую точку.
# Diff-only прогон по изменённым файлам укладывается в минуты и даёт
# обратную связь до MR, а не в nightly. Порог: ≥80% на изменённом коде
# (85% для критичных модулей проверяет nightly ci-deep.sh).
# /adopt-stack подставит diff-only команду стека и сделает её БЛОКИРУЮЩЕЙ
# (exit 1 при score < порога) — НЕ опциональной:
# - JS/TS:   npx stryker run --incremental   (порог в stryker.conf)
# - Python:  mutmut run                       (инкрементален по дизайну)
# - Rust:    cargo mutants --in-diff <(git diff origin/main)
# - Java:    pitest withHistory
# - Go:      зрелого diff-only нет — гейт только nightly (ci-deep.sh) +
#            проверка nightly score в /release-product (это отмечается явно)
echo "==> 6. Mutation (diff-only)"
echo "  (не настроен — стек не выбран; /adopt-stack подставит diff-only команду)"

# В strict-режиме пропущенные гейты = ошибка (единой сводкой по всем).
if [[ "$STRICT" == "1" && "$SKIPPED_GATES" -gt 0 ]]; then
  echo ""
  echo "✗ ci-push (strict): пропущено $SKIPPED_GATES обязательных проверок —"
  echo "  в CI/autonomous отсутствие инструментов недопустимо. Установи их и повтори."
  exit 1
fi

echo ""
echo "✓ ci-push пройден"
echo ""
echo "→ Если за этим push следует /open-mr — прочитай playbooks/self-review.md"
echo "  (7-пунктный смысловой чек-лист, дополняет merge-coordinator subagent)."
echo "  Глубокие проверки (mutation, SBOM, container scan) — opt-in:"
echo "  scripts/local-ci.sh --deep  (основное место в команде — nightly CI"
echo "  job 'security-deep:nightly': .github/workflows/ci.yml или .gitlab-ci.yml)."
