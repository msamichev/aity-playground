---
name: autopilot
description: Execute a whole multi-phase plan autonomously, phase by phase, committing each phase WITHOUT pushing. Use for "/autopilot", "автопилот", "выполни план автономно", "иди по плану сам", "продолжи план" (NOT "работай автономно" — that toggles /autonomous). Do NOT use on main or a protected branch, in Phase 0 / 0.5, or for a one-file change. In team+ai works ONLY on the developer's own feature branch (after rebase on origin/main), NEVER on main or others' branches, and never pushes — push and /open-mr stay manual. Each phase: write code → four-gate subagents + /critic → mark acceptance criteria → commit with a Refs: trailer → append to the run journal; from phase 3 on a long run it also runs the experimental anti-erosion gate G4′ (duplication and complexity-concentration vs the run's base SHA — warning only, never blocks the run or the MR). Questions are front-loaded at the start only; on a real blocker it stops with a report. Handles RESUME ("/autopilot --resume", "продолжи план"): rehydrates from the plan (Фазы/Критерий приёмки/Журнал) + git, continues from the first unchecked phase. Boundaries: /autonomous = config toggle, /full-ahead = one CI cycle + push, /autopilot = whole plan without push.
---

# Autopilot (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/autopilot.md](../../../playbooks/autopilot.md)**

## Что делать

1. Открой `playbooks/autopilot.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не отклоняйся от шагов playbook'а — вопросы только на старте; работай только в своей feature-ветке (не `main`); при настоящем тупике останавливайся с отчётом (Шаг 4), push/MR оставляй человеку.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/autopilot.md](../../../playbooks/autopilot.md) — источник правды
- [playbooks/autonomous-mode.md](../../../playbooks/autonomous-mode.md) — тумблер/конфиг режима
- [playbooks/full-ahead.md](../../../playbooks/full-ahead.md) — финализатор/CI (граница ответственности)
- [playbooks/open-mr.md](../../../playbooks/open-mr.md) — открытие MR после прогона
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
