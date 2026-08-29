---
name: release
description: Bump the METHODOLOGY-TEMPLATE's own METHODOLOGY_VERSION and finalize its CHANGELOG. Use ONLY for releasing the methodology itself — "/release", "релиз методологии", "bump версии методологии", "новая версия методологии". To release the PRODUCT your team builds (the common case — "делаем релиз", "выкатываем новую версию", "релиз продукта") use /release-product instead, NOT this. Reads changelogs/unreleased/*.md fragments (one per MR/PR — GitLab CHANGELOG-conflict pattern, same on GitHub) + git log since last bump, proposes MAJOR/MINOR/PATCH with reasoning, waits for user confirmation. Then bumps METHODOLOGY_VERSION, runs scripts/build-changelog.py to assemble fragments into a `## [X.Y.Z] — DATE` block in CHANGELOG.md (and git rm's the fragments), creates an annotated local tag `vX.Y.Z` (never deleted/rewritten), creates a release commit. For MINOR/MAJOR — drafts a migration guide. Does NOT push (push of main + tag is a manual Maintainer step). In a product project the methodology METHODOLOGY_VERSION is a frozen baseline for migration guides.
---

# Release (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/release.md](../../../playbooks/release.md)**

## Что делать

1. Открой `playbooks/release.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Шаг 3 (уровень bump'а) — **обязательно подтверждение пользователя**. Не двигай METHODOLOGY_VERSION молча.
4. Не отклоняйся от шагов playbook'а — если что-то непонятно, спроси.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд.
Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/release.md](../../../playbooks/release.md) — источник правды
- [METHODOLOGY_VERSION](../../../METHODOLOGY_VERSION), [CHANGELOG.md](../../../CHANGELOG.md), [migrations/](../../../migrations/)
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
