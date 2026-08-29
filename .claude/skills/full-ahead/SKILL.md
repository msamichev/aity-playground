---
name: full-ahead
description: Run the local pre-push CI cycle via scripts/ci-push.sh (build/types + SAST semgrep + gitleaks + SCA trivy + tests + jscpd code-clone), autonomously fix until green, then commit and push to the CURRENT FEATURE BRANCH. Use for "/full-ahead", "полный вперёд", "полный цикл", "прогнать всё". Refuses to run from main or a non-feature branch (push to main forbidden in team+ai). Do NOT use before /adopt-stack — nothing to build/test yet. Deep checks (mutation, SBOM, container scan) are NOT in the default loop — they live in scripts/ci-deep.sh and the nightly CI job security-deep:nightly (per vcs_platform). After green+push, IF it leads to /open-mr — reads self-review.md (7-point checklist) first; a plain checkpoint push skips it. In autonomous mode also runs four-gate subagent review (code-reviewer, test-runner, security-auditor, merge-coordinator) and runs ci-push with CI_STRICT=1. Suggests /open-mr if none exists for this branch.
---

# Full Ahead (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/full-ahead.md](../../../playbooks/full-ahead.md)**

## Что делать

1. Открой `playbooks/full-ahead.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не отклоняйся от шагов playbook'а — если что-то непонятно, спроси пользователя.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/full-ahead.md](../../../playbooks/full-ahead.md) — источник правды
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
