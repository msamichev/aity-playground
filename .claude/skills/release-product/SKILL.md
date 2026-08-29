---
name: release-product
description: Release the PRODUCT your team builds with this methodology — bump the product's version and finalize its changelog. Use for "/release-product", "релиз продукта", "выкатываем продукт", "зарелизим продукт", "выпускаем версию", and the generic "делаем релиз" / "выкатываем новую версию" inside a product project. This is NOT the methodology release — to bump the methodology template's own METHODOLOGY_VERSION use /release instead. Versions the product via its stack manifest (package.json / pyproject.toml / Cargo.toml / *.csproj / git tag, set at /adopt-stack) and a product changelog kept separate from the methodology's CHANGELOG.md. Runs CI_STRICT=1 ci-push.sh gates + security audit first; bumps semver (user confirms level); creates a product tag vX.Y.Z. Usually run by the release engineer. Does NOT push and does NOT publish a hosting release (GitHub/GitLab Release per vcs_platform).
---

# Release Product (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полная процедура — в общем playbook'е, который читается любым AI:

→ **[playbooks/release-product.md](../../../playbooks/release-product.md)**

## Что делать

1. Открой `playbooks/release-product.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово.
3. Не путай с `/release` (релиз методологии): эта команда релизит **продукт**. Уровень bump'а подтверждает пользователь; push тега — шаг релиз-инженера.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая архитектура команд. Контент один, но Claude Code получает skill с авто-триггером по `description`, а другие AI читают playbook напрямую через `AGENTS.md`.

## Связки

- [playbooks/release-product.md](../../../playbooks/release-product.md) — источник правды
- [playbooks/release.md](../../../playbooks/release.md) — релиз методологии (не путать)
- [AGENTS.md](../../../AGENTS.md) — общая таблица триггеров
