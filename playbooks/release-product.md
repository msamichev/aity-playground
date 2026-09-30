# Release Product Playbook

> **Универсальная процедура.** Читается любым AI: Claude, Codex, DeepSeek, Cursor, Gemini, Aider и т.п.
> **Триггер:** `/release-product` или фразы «релиз продукта», «выкатываем продукт», «зарелизим продукт», «выпускаем версию», «делаем релиз», «выкатываем новую версию».
> **Тонкая обёртка для Claude Code:** [.claude/skills/release-product/SKILL.md](../.claude/skills/release-product/SKILL.md).

---

## Что делает

Финализирует версию **вашего продукта** (приложения/библиотеки, который команда строит с помощью этой методологии): двигает версию продукта в его манифесте, дописывает раздел в changelog продукта, создаёт git-тег продукта. **Не пушит** — push тега и релиз-коммита делает релиз-инженер.

> **Не путать с [`/release`](release.md).** `/release` релизит **саму методологию-шаблон** (корневые `METHODOLOGY_VERSION` + `CHANGELOG.md` — baseline методологии для migration-гайдов; в вашем проекте заморожен). `/release-product` релизит **продукт**. Источники версий раздельные — мета-ADR `20260612-0600-release-product-vs-methodology-release.md`.

## Когда запускать

- Готов выпуск новой версии продукта (закрыт релизный объём, прошли гейты и ревью).
- Обычно запускает **релиз-инженер / maintainer** на релизной ветке или после набора смерженных MR.
- НЕ на каждый коммит.

## Шаг 0. Где живёт версия продукта

Источник версии продукта зафиксирован на `/adopt-stack` (зависит от стека). Найди его (спроси, если неоднозначно):

- **Node:** `version` в `package.json`. **Python:** `version` в `pyproject.toml`. **Rust:** `version` в `Cargo.toml`. **.NET:** `<Version>` в `*.csproj`. **Go / без файловой версии:** git-тег (или файл `PRODUCT_VERSION`).

Changelog продукта — **отдельный** от методологического `CHANGELOG.md` и **вне** граф-папок `docs/{architecture,idea,adr,product}` (иначе валидатор связок потребует `## Связки`). Дефолт без коллизии — `CHANGES.md` в корне (или changelog-локация стека, зафиксированная на `/adopt-stack`).

## Шаг 1. Зафиксируй текущую версию и diff

```bash
git describe --tags --abbrev=0 2>/dev/null || echo "(тегов продукта ещё нет)"
git log --oneline "$(git describe --tags --abbrev=0 2>/dev/null || echo HEAD)"..HEAD
```

## Шаг 2. Гейты перед релизом продукта (обязательно)

```bash
CI_STRICT=1 scripts/ci-push.sh   # build/types, SAST+secrets, SCA, тесты, code-clone
```

Красный → фикс отдельным MR. Сверь статус последнего nightly `security-deep:nightly` (mutation, SBOM, container/IaC). **Security-аудит** по diff с прошлого тега продукта (read-only субагент `security-auditor`, либо чек-лист вручную) — Sev1 блокирует релиз. Вердикт запиши: `<отчёт> | scripts/gate-ledger.sh record security-auditor approved`.

## Шаг 3. Предложи уровень bump'а (semver продукта)

- **PATCH** — только багфиксы. **MINOR** — обратносовместимые фичи. **MAJOR** — breaking-changes публичного контракта продукта.

Покажи обоснование по diff из Шага 1. **Уровень подтверждает пользователь.**

## Шаг 4. Двинь версию продукта и changelog

Подними версию в манифесте стека (Шаг 0). Допиши блок `## [X.Y.Z] — DATE` (разделы Keep a Changelog) в changelog продукта. Если продукт собирает changelog из фрагментов — используй свой механизм (по аналогии с методологическим `changelogs/unreleased/`, но в продуктовой локации).

## Шаг 5. Release-коммит и тег

```bash
git add <манифест-с-версией> <changelog-продукта>
git commit -m "chore(release): product vX.Y.Z"
git tag -a vX.Y.Z -m "Product release X.Y.Z"
```

Тег — **локально**. Push коммита (через MR в `main` или релиз-веткой) и тега — шаг релиз-инженера. Тег не переписывается ([AGENTS.md §4.3](../AGENTS.md#43-git)).

## Что НЕ делает

- **Не трогает версию методологии** (`METHODOLOGY_VERSION`/`CHANGELOG.md` методологии) — для этого `/release`.
- **Не пушит** и **не публикует релиз на хостинге** (GitHub Release / GitLab Release по `vcs_platform`) — это релиз-инженер.

## Связки

- [release.md](release.md) — релиз **методологии** (не путать)
- [full-ahead.md](full-ahead.md) — гейты качества перед релизом
- [adopt-stack.md](adopt-stack.md) — где фиксируется источник версии продукта
- [AGENTS.md](../AGENTS.md) — общая таблица триггеров
