---
name: adopt-project
description: Onboard the team+ai methodology onto an EXISTING (brownfield) team project with code & history — run by the FIRST developer, in a feature branch, accepted via MR. Use for "/adopt-project", "у меня уже есть проект", "подключи методологию к существующему проекту", "brownfield". Brownfield twin of /init-project: it READS THE EXISTING CODE IN PLACE (do NOT dump the project into inbox/) and reconstructs docs/idea, docs/product, docs/architecture (C4) + AGENTS.md + retrospective ADRs — all as a DRAFT requiring human confirm/edit/reject, grounded on real files, never hallucinated. Non-destructive: only ADDS methodology files, never rewrites existing source/CI/CODEOWNERS. Detects (not re-chooses) the stack; on conflicts asks (default: accept as-is). Commits to a feature branch with Refs:, then /open-mr (never push to main). Delegates deep work to /adopt-stack and /adopt-architecture reverse modes. Do NOT use on an empty repo — that is /init-project. Do NOT use for developers #2..N — that is /onboard-developer.
---

# Adopt Project (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/adopt-project.md](../../../playbooks/adopt-project.md)**

## Что делать

1. Открой `playbooks/adopt-project.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не отклоняйся от шагов playbook'а — если что-то непонятно, спроси пользователя.

**Главное (team+ai):** запускает **первый разработчик**, в **feature-ветке**, принимается через **MR**. Код **не заливается** в `inbox/` — читается на месте. Всё реконструированное — **черновик с подтверждением**. Команда **неразрушающая**: существующий код/CI/CODEOWNERS не затираем (сливаем). Push в `main` запрещён — финал предлагает `/open-mr`.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/adopt-project.md](../../../playbooks/adopt-project.md) — источник правды
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
