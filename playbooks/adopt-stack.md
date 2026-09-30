# Adopt Stack Playbook

> **Универсальная процедура.** Читается любым AI: Claude, Codex, DeepSeek, Minimax, Cursor, Gemini, Aider и т.п.
> **Триггер:** `/adopt-stack` или соответствующая фраза на естественном языке (см. таблицу триггеров в [AGENTS.md](../AGENTS.md)).
> **Тонкая обёртка для Claude Code:** [.claude/skills/adopt-stack/SKILL.md](../.claude/skills/adopt-stack/SKILL.md).

---

Переход Phase 0 → Phase 1. Материализует структуру под выбранный тип проекта.

**Запускать когда:** идея проработана, понятен тип системы, готов писать код.
**Можно запускать повторно:** при существенном изменении типа проекта (был фронт — добавили бэк).

## Brownfield (reverse-режим): код уже есть

Если в проекте **уже есть код** (пришёл из `/adopt-project` или запущен на существующем проекте) — работай в **reverse-режиме**, а не в forward (greenfield):

- **Не скаффолди структуру** (Шаг 4) — она уже есть. Вместо этого **детектируй** существующую раскладку (`git ls-files`, манифесты) и зафиксируй её тип в `AGENTS.md §1`.
- **Стек не выбираешь — фиксируешь существующий** (Шаг 2 превращается в «подтверди детектированный стек», а не «выбери»).
- **pre-commit / CI — неразрушающе** (Шаги 5–6): если конфиги уже есть, не затирай — покажи diff и подключай гейты **инкрементально** (strangler: сначала Fast, потом Push, потом Deep), чтобы не сломать существующий пайплайн.
- **Версии рантаймов — детектируй, не навязывай** (Шаг 7.5): если в репо уже есть декларация версий (`.mise.toml` / `.tool-versions` / `.nvmrc` / `.python-version` / `*.csproj` `<TargetFramework>`) — **не затирай**, прими её как источник правды (можно лишь дополнить недостающими рантаймами). Если ни одной декларации нет — создай `.mise.toml` из детектированных версий (`package.json` engines, `go.mod`, `pyproject.toml`, `.python-version`, `*.csproj`, ...).
- **ADR** на стек создаётся как ретроспективный: `Status: Accepted (retrospective)` (решение уже принято до методологии).

Остальные шаги (заполнение `scripts/ci-push.sh` под язык, обновление `overview.md`, `/doctor`) — те же. Признак reverse-режима: на Шаге 1 «Проверка готовности» уже есть рабочий код и, как правило, заполненные `docs/idea/` от `/adopt-project`.

## Шаг 1. Проверка готовности

- [ ] `docs/idea/01-idea.md` имеет реальное содержимое (не заглушка).
- [ ] `docs/architecture/overview.md` содержит хотя бы черновое описание высокоуровневых блоков (заполняется в `/adopt-architecture`).
- [ ] `docs/idea/04-mvp.md` определяет минимум, который реализуется в этой фазе.

Если что-то не готово — предложи пользователю сначала наполнить эти разделы (через `/sync-idea` или вручную).

## Шаг 2. Уточняющие вопросы

Задай разом (одним сообщением):

1. **Тип проекта:**
   - (a) `frontend-only` — только фронт (SPA, сайт)
   - (b) `backend-only` — только бэк (API, демон, CLI)
   - (c) `fullstack` — фронт + бэк в одном репо
   - (d) `monorepo-microservices` — несколько сервисов + общий код + контракты
   - (e) `library` — публикуемая библиотека/пакет
2. **Языки/фреймворки** (по слоям). Если пользователь не определился — предложи 2-3 варианта с обоснованием.
3. **БД и хранилища** (если применимо).
4. **CI-провайдер:** не спрашивай — берётся из `AGENTS.md §0` `vcs_platform` (зафиксирован при `/init-project`, CI-конфиг уже материализован из `ci-templates/`). Спроси только если поле пустое (легаси-репо до v0.9.0).
5. **Способ деплоя:** Docker Compose / Kubernetes / serverless / static hosting.
6. **Критичные модули** (для mutation testing порог 85%) — список или «решим позже».

## Шаг 3. Создание ADR

`docs/adr/YYYYMMDD-HHmm-adopt-<type>-stack.md` — фиксирует выбор стека.

Структура: см. `docs/adr/template.md`. Особое внимание:
- `Alternatives considered` — какие стеки рассматривали, почему отказались.
- `Consequences > Follow-ups` — конкретные пункты на ближайший спринт.

Индекс ADR (`docs/adr/INDEX.md`) обновится автоматически на pre-commit (`scripts/build-adr-index.py`) — вручную ничего не дописывай.

## Шаг 4. Генерация структуры кода

В зависимости от типа:

### frontend-only

```
<root>/
├── src/                       # исходники
├── public/                    # статика
├── e2e/                       # Playwright
├── package.json
├── vite.config.ts (или next.config.js)
├── tsconfig.json
├── eslint.config.js
├── stryker.config.json        # mutation testing
└── Dockerfile (если деплой контейнером)
```

### backend-only

```
<root>/
├── src/                       # исходники
├── tests/                     # unit + integration
├── migrations/                # БД (если применимо)
├── <манифест сборки>          # build.gradle.kts / pyproject.toml / go.mod / package.json
├── Dockerfile
└── infra/                     # docker-compose, env-templates
```

### fullstack

```
<root>/
├── backend/                   # см. backend-only
├── frontend/                  # см. frontend-only
├── contracts/openapi/         # API-контракты (single source of truth)
├── infra/                     # docker-compose, nginx, postgres init
└── deploy/                    # prod-compose, env-templates
```

### monorepo-microservices

```
<root>/
├── services/
│   ├── <service-1>/
│   ├── <service-2>/
│   └── ...
├── shared/                    # общие либы
├── contracts/                 # OpenAPI / protobuf
├── infra/                     # инфра + per-service compose
└── tools/                     # CLI-утилиты для разработки
```

### library

```
<root>/
├── src/                       # исходники
├── tests/                     # unit + property-based
├── examples/                  # минимальные примеры использования
├── docs/api/                  # сгенерированный API reference
└── <манифест сборки>
```

## Шаг 5. Pre-commit конфигурация

Обнови `.pre-commit-config.yaml`. Базовые хуки (gitleaks, commitlint, end-of-file-fixer) уже стоят — добавляй **стек-специфичные**:

| Слой | Что добавить |
|---|---|
| Go | `gofmt`, `goimports`, `staticcheck` |
| Python | `ruff format`, `ruff check`, `mypy` (опционально) |
| .NET | `dotnet format`, `dotnet build -warnaserror` |
| Java | Spotless + google-java-format, SpotBugs (CI) |
| Kotlin | `ktlint`, `detekt` (CI) |
| TS/JS | `prettier`, `eslint --max-warnings 0` |
| Vue/Angular/React | как TS/JS + `eslint-plugin-no-unsanitized` |
| YAML/JSON | `yamllint`, `jsonlint` |
| Shell | `shellcheck` |
| Dockerfile | `hadolint` |

## Шаг 6. CI pipeline под трёхуровневую модель (Fast / Push / Deep)

Заполни **уже материализованный** (на `/init-project` из `ci-templates/`) CI-конфиг под платформу из `AGENTS.md §0` поле `vcs_platform`: `.github/workflows/ci.yml` (github) или `.gitlab-ci.yml` (gitlab). **Не создавай второй** — на проекте ровно одна платформа.

Принципы (см. `METHODOLOGY.md §9 «Качество кода»` и мета-ADR 20260522-1400 о ci-tiers в team+ai):

- **Логика — в `scripts/ci-*.sh`, YAML — тонкая обёртка.** В материализованном конфиге уже есть каркас: lint-jobs + placeholder'ы test/build/security + nightly job `security-deep`. Замени placeholder'ы на вызовы заполненных скриптов.
- **MR/main pipeline** вызывает `scripts/ci-fast.sh` (зеркало pre-commit) и `scripts/ci-push.sh` (build/types → SAST+secrets → SCA → tests+coverage ≥80% изменённых → jscpd).
- **Deep-проверки** (`scripts/ci-deep.sh`: mutation 75%/85%, SBOM CycloneDX, container/IaC) бегут **только в nightly job** — он уже есть в шаблоне (github: `on: schedule`; gitlab: `rules: schedule` + правило `schedule` в `workflow:rules` + Pipeline schedule в UI, см. комментарий в самом конфиге). Не дублируй их в MR-pipeline.
- Self-review — не шаг CI: это смысловой чек-лист перед `/open-mr` ([self-review.md](self-review.md)); структурные проверки ветки — субагент `merge-coordinator`.

Тулзы под язык:

| Язык | Mutation tester | SAST |
|---|---|---|
| Go | `gremlins` | `gosec` |
| Python | `mutmut` | `bandit` |
| .NET | `Stryker.NET` | `Roslyn analyzers` |
| Java | **PIT (Pitest)** | `SpotBugs` |
| Kotlin | Pitest + Kotlin plugin | `detekt` |
| TS/JS/React/Vue/Angular | **Stryker** | `eslint-plugin-security` |

Все секреты CI — через переменные окружения провайдера (`GITHUB_TOKEN`, `GITLAB_TOKEN`, `SONAR_TOKEN`, ...).

## Шаг 7. Заполни scripts/ci-push.sh и scripts/ci-deep.sh

`scripts/local-ci.sh` — фасад обратной совместимости, его **не трогаем**. Заполняются два уровневых скрипта (в них уже есть структура шагов и мульти-языковые примеры в комментариях — замени плейсхолдеры на команды стека):

**`scripts/ci-push.sh`** (гейт перед каждым push в feature-ветку, должен укладываться в минуты):

- Шаг 1 «Build & types» — `<команды-под-стек>` (компиляция, tsc, mypy, go vet, ...).
- Шаг 2 «SAST» — стек-релевантный SAST из таблицы Шага 6 (gosec / bandit / spotbugs / eslint-plugin-security), semgrep уже подключён.
- Шаг 4 «Tests + coverage» — `<test-команды>`; **enforce** порога: coverage изменённых файлов ≥ 80% (например, `diff-cover` для Python/JS, `go test -coverprofile` + порог в команде). Порог должен **падать**, а не печататься.
- Шаг 5 «Code duplication» — при необходимости замени jscpd на стек-релевантный (dupl / CPD / pylint duplicate-code).
- Шаг 6 «Mutation (diff-only)» — подставь diff-only команду стека (порог ≥80% на изменённом коде; ADR 20260611-0531): StrykerJS `--incremental`, `mutmut run`, `cargo mutants --in-diff <(git diff origin/main)`, pitest `withHistory`. Для Go зрелого diff-only нет — оставь заглушку, полный прогон в ci-deep.
- Тесты: для модулей с инвариантами (парсинг/сериализация round-trip, идемпотентность, money/date-арифметика) подключи **property-based testing** (ADR 20260611-0533): Python — `hypothesis`, JS/TS — `fast-check`, Java/Kotlin — `jqwik`, Go — `rapid`, Rust — `proptest`. Это рекомендация, не гейт.

**`scripts/ci-deep.sh`** (nightly job в CI / opt-in локально):

- Шаг 1 «Mutation testing» — инструмент из таблицы Шага 6, incremental-режим, порог 75% (85% для критичных модулей из Шага 2).
- Шаг 2 «SBOM» — CycloneDX-генератор стека (`cyclonedx-npm`, `cyclonedx-py`, ...).
- Шаг 3 «Container/IaC scan» — `trivy image <образ>`, `hadolint Dockerfile`, `checkov -d infra/` — если в проекте есть Docker/IaC.

Gitleaks, trivy fs, jscpd уже встроены в шаблоны скриптов и работают без правок.

## Шаг 7.5. Сгенерируй `.mise.toml` (фиксация версий рантаймов)

Из того же выбора языков/версий, что наполнил `expected-tools.md` (contextual) и `AGENTS.md §1`, создай в **корне репозитория** файл **`.mise.toml`** — машинную декларацию версий рантаймов для [`mise`](https://mise.jdx.dev). Один файл на все языки проекта (как `.nvmrc`, но кросс-языковой). Ставится одной командой `mise install`. Зачем: живому разработчику — единый способ зафиксировать версии («у меня работает» → воспроизводимо у всех); изолированным бот-песочницам (профиль автономных исполнителей, см. мета-ADR про дешёвых бот-исполнителей) — декларация тулчейна, по которой лёгкий образ собирает нужные рантаймы вместо «жирного» универсального.

**Маппинг язык → запись `[tools]`** (версии — примеры; ставь те же, что зафиксировал в `AGENTS.md §1`, обычно текущий LTS):

| Язык / слой стека | Запись в `[tools]` |
|---|---|
| TS/JS (Node) | `node = "20"` |
| Python | `python = "3.12"` |
| Go | `go = "1.23"` |
| Java | `java = "temurin-21"` |
| Kotlin | `java = "temurin-21"` (+ опц. `kotlin = "2.0"`) |
| .NET | `dotnet = "8"` |
| Rust | `rust = "1.82"` |

Для `fullstack` / `monorepo-microservices` — несколько строк (например, `python` + `node`). Пример для Python-бэк + TS-фронт:

```toml
# .mise.toml — версии рантаймов проекта (сгенерировано /adopt-stack).
# Ставит: mise install. Зависимости проекта НЕ дублирует — их ставит npm ci / pip / go mod по манифесту.
[tools]
python = "3.12"
node = "20"
```

**Опционально — стек-CLI**, которых нет в базовом образе песочницы и которые `mise` умеет ставить (backends `npm:` / `pipx:` / `cargo:` / `go:` / `aqua:` / `ubi:`). Добавляй только то, что нужно самому тулчейну (не зависимости проекта):

```toml
[tools]
"npm:pnpm" = "9"          # если пакетный менеджер — pnpm
"pipx:poetry" = "1.8"     # если Python-сборка на poetry
```

**Границы (контракт с песочницей — менять формат не нужно):**
- Файл — `.mise.toml` в корне (приоритетно); `.tool-versions` допустим как альтернатива.
- Содержит **язык-рантаймы** + опц. **стек-CLI**. **Не** дублирует зависимости проекта (их песочница ставит сама по манифесту).
- Версии **не противоречат** `expected-tools.md` (contextual) и `AGENTS.md §1` — источник выбора один.
- **Brownfield (reverse-режим):** существующую mise/`.tool-versions`/`.nvmrc`-декларацию **не затирай** — см. раздел «Brownfield» выше.
- **Обратная совместимость:** проект без `.mise.toml` продолжает работать — песочница фолбэчит на дефолты базового образа.

## Шаг 7.6. Впиши команды стека в `allow`

Чтобы Claude Code в режиме acceptEdits не спрашивал подтверждение на каждый прогон тестов, допиши в [`security/dangerous-commands.md`](../security/dangerous-commands.md), в категорию `allow` (между маркерами `claude-allow-start` и `claude-allow-end`), команды выбранного стека — **поимённо**:

- тесты, линтер, сборка — например `Bash(npm test *)`, `Bash(npm run lint *)`, `Bash(npm run build *)`, `Bash(pytest *)`, `Bash(ruff check *)`, `Bash(go test *)`, `Bash(cargo test *)`;
- установка зависимостей **из манифеста** — `Bash(npm ci *)`, `Bash(pip install -r *)`, `Bash(uv sync *)`, `Bash(poetry install *)`, `Bash(go mod download *)`.

Команды с префиксом переменной окружения (`CI_MUTATION=1 scripts/ci-push.sh`) добавляй **отдельной строкой** — allow не матчит через присваивание. Не добавляй широкие маски (`Bash(npm *)`, `Bash(npm run *)`, `Bash(python *)`, `Bash(node *)`): это произвольное выполнение кода в обход границы проекта. Установку **новых** пакетов (`npm install <pkg>`, `pip install <pkg>`) в `allow` не клади — перед ней обязателен чек-лист [`security/supply-chain.md`](../security/supply-chain.md). `.claude/settings.json` перегенерирует pre-commit (`scripts/gen-claude-deny.sh`). Принцип — [граница проекта](../security/dangerous-commands.md#принцип-граница-проекта).

## Шаг 8. Обнови AGENTS.md

- §0: убрать метку `🚧 stack: not yet chosen`, поставить `✅ stack: <type>`.
- §1: заполнить таблицу «Стек» с конкретикой.
- §1: заполнить поле **`model_tiers`** — какие модели закрывают тиры T1 (планирование, критика, безопасность), T2 (код, тесты, ревью), T3 (механика) и, если используется, T0 (эскалация). Спроси, какие модели реально доступны команде (корпоративная подписка / общие API-ключи), и запиши **имена моделей только сюда** — в playbooks и агентах остаются метки T0–T3. Если пользователь не хочет разделять — так и напиши: `model_tiers: T1=T2=T3=<одна модель>` либо оставь поле пустым, это валидное состояние (работает как сегодня, одна модель на всё). Карта ролей — [lifecycle](lifecycle.md), раздел «Тиры моделей по ролям».
- §3: ничего не делать — индекс ADR (`docs/adr/INDEX.md`) обновится автоматически на pre-commit.
- §4.1: дописать конвенции имён файлов под стек, если нужно (например, миграции `V{N}__snake_case.sql` для Flyway).

## Шаг 9. Обнови docs/architecture/overview.md

Добавь C4-диаграмму на Mermaid:

```mermaid
graph TB
    User[Пользователь]
    User -->|HTTPS| Frontend[Frontend SPA]
    Frontend -->|REST| Backend[Backend API]
    Backend -->|SQL| DB[(PostgreSQL)]
    Backend -->|S3 API| Storage[Object Storage]
```

И заполни секции под выбранный тип:
- `core/` — какие модули
- `data/` — какие сущности и связи
- `flows/` — главные потоки данных
- `integrations/` — внешние системы
- `stack/` — детальное описание стека (продолжение AGENTS.md §1)
- `nfr/` — нефункциональные требования
- `roadmap/` — первая фича + что дальше

В каждом — секция `## Связки`.

## Шаг 10. Финальный коммит

```bash
git add -p   # просмотри изменения
# CI-конфиг — по vcs_platform (на проекте один):
git add .github/workflows/ 2>/dev/null || git add .gitlab-ci.yml
git add .pre-commit-config.yaml scripts/ci-push.sh scripts/ci-deep.sh \
        AGENTS.md docs/ <папки-кода>
git commit -m "feat(scaffold): adopt <type> stack

- Generated <type> structure: <папки>
- Configured pre-commit for <языки>
- CI pipeline with Fast/Push/Deep quality tiers (deep -> nightly)
- See ADR YYYYMMDD-HHmm-adopt-<type>-stack"
```

Не пушим автоматически — push отдельной командой.

## Шаг 11. Запусти /doctor и /skills-suggest

После коммита прогони две команды:

1. **`/doctor`** (см. [doctor playbook](doctor.md)) — проверит стек-специфичные `contextual` инструменты, которые этот же `/adopt-stack` дописал в [`.claude/expected-tools.md`](../.claude/expected-tools.md) на Шаге 5–6. Покажет, чего не хватает, и команды установки.
2. **`/skills-suggest`** (см. [skills-suggest playbook](skills-suggest.md)) — посмотрит на новый стек и предложит skills из каталога [`.claude/recommended-skills.md`](../.claude/recommended-skills.md): фронтовые / React-специфичные / документные / тестировочные — в зависимости от выбора.

Обе команды — **только показывают**, не устанавливают. Если пользователь уже подтверждал `/doctor`-отчёт ранее в этом проекте — `doctorAcknowledged` в `.claude/settings.local.json` отключит автоматический повтор; `/skills-suggest` запускается всегда (он не повторяется навязчиво — каждый запуск даёт свежие рекомендации под текущий стек).

Не блокируй сессию даже если в `contextual` или `required` чего-то нет.

## Шаг 12. Финальный отчёт

> ✅ Phase 1 завершена. Стек: `<type>`.
>
> **Создано:**
> - Структура кода: `<список папок>`
> - Pre-commit: `<хуки>`
> - CI: `<provider>` с уровнями Fast/Push/Deep (deep — nightly)
> - `scripts/ci-push.sh` и `scripts/ci-deep.sh` под выбранный стек
> - `.mise.toml` — версии рантаймов выбранного стека (`mise install`)
> - `allow`-список: команды тестов, сборки и установки из манифеста — в `security/dangerous-commands.md`
> - ADR: `YYYYMMDD-HHmm-adopt-<type>-stack.md`
>
> **Состояние окружения:** см. вывод `/doctor` выше. Если в required или contextual чего-то нет — доустанавливай перед запуском `/full-ahead`.
>
> **Рекомендованные skills:** см. вывод `/skills-suggest` выше.
>
> **Следующий шаг:**
> - `/plan <first-feature>` — план первой фичи
> - Запусти `/full-ahead` чтобы проверить, что пайплайн зелёный на пустом коде

## Связки

- [METHODOLOGY.md §3](../METHODOLOGY.md#3-четыре-фазы-жизни-проекта) — четыре фазы жизни проекта
- [docs/adr/template.md](../docs/adr/template.md) — шаблон ADR
- [init-project playbook](init-project.md) — предыдущий шаг
- [plan playbook](plan.md) — следующий шаг
- [full-ahead playbook](full-ahead.md) — полный цикл проверок
