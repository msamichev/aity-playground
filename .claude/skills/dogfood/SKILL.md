---
name: dogfood
description: Generate and facilitate a guided task-based walkthrough of the product — it does NOT run tests for you, it produces the APPROACH (persona + goal-tasks + success criteria) a human then follows by driving the real app as a first-time user. Use when the user says "/dogfood", "догфуд", "прогон по продукту", "пройди продукт глазами пользователя", "сделай сценарий прохода", "юзабилити-прогон", "подготовь показ", "сделай демо-сценарий", "walkthrough", "usability walkthrough", "demo script". Works in two modes chosen at start: A = usability walkthrough (RITE + task-based usability testing: find friction, fix small things live, replay); B = demo/показ (turn the same persona then goal then journey scaffold into a showcase script). Follows the "you are not the user" (false-consensus) rule: tasks are persona GOALS, never UI steps or button names; user thinks aloud, facilitator stays silent and scribes findings with Nielsen severity 0-4 into walkthroughs/SNN-findings.md; a finding is closed only after 2-3 clean replays. Do NOT use for automated test authoring (that's unit/integration/e2e) — this is human-driven product walkthrough. Product-agnostic: the concrete persona/tasks are generated for the current product.
---

# Dogfood (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/dogfood.md](../../../playbooks/dogfood.md)**

## Что делать

1. Открой `playbooks/dogfood.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не отклоняйся от шагов playbook'а — если что-то непонятно, спроси пользователя.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/dogfood.md](../../../playbooks/dogfood.md) — источник правды
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
