---
name: open-mr
description: Open a code review request into main from the current feature branch — GitLab Merge Request or GitHub Pull Request per AGENTS.md §0 vcs_platform. Use for "/open-mr", "/open-pr", "открой MR", "давай PR", "создай merge request", "создай pull request", or after a push when starting review. Refuses to run from main or a non-feature branch. Pre-flight: scripts/ci-push.sh green + no uncommitted changes + branch pushed to origin. Then two pre-MR/PR gates that complement (not duplicate): (1) self-review.md — 7-point SEMANTIC checklist (logic, swallowed errors, secrets/PII, compatibility; AGENTS §5 п.10); (2) merge-coordinator subagent — STRUCTURAL checks (rebase on main, no ADR timestamp collisions, changelogs/unreleased/<ID>.md fragment, Refs: trailer). Uses `glab mr create` / `gh pr create` per platform, else prints a paste-ready URL. Pre-fills title from last commit, description from the review template, adds tracker link + Refs: <ID>. Never assigns the author as reviewer (1+ approve from another developer).
---

# Open MR/PR (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/open-mr.md](../../../playbooks/open-mr.md)**

## Что делать

1. Открой `playbooks/open-mr.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не отклоняйся от шагов playbook'а — если что-то непонятно, спроси пользователя.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/open-mr.md](../../../playbooks/open-mr.md) — источник правды
- [playbooks/save-all.md](../../../playbooks/save-all.md) — что предшествует MR
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
