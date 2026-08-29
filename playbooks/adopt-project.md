# Adopt Project Playbook (brownfield onboarding)

> **Универсальная процедура.** Читается любым AI: Claude, Codex, DeepSeek, Minimax, Cursor, Gemini, Aider и т.п.
> **Триггер:** `/adopt-project` или соответствующая фраза на естественном языке (см. таблицу триггеров в [AGENTS.md](../AGENTS.md)).
> **Тонкая обёртка для Claude Code:** [.claude/skills/adopt-project/SKILL.md](../.claude/skills/adopt-project/SKILL.md).

---

Однократное подключение методологии к **уже существующему (brownfield) проекту** — с кодом, историей, устоявшимися процессами. Это **brownfield-близнец `/init-project`**: тот стартует пустой проект из идеи в `inbox/`, а этот — **читает существующий код на месте** и реконструирует из него документы методологии.

**Запускает первый разработчик** (как `/init-project`), который заводит методологию на существующем командном репозитории. Работа идёт **в feature-ветке** и принимается командой **через MR** (вся команда ревьюит adoption). Остальные разработчики после мёрджа — `/onboard-developer`.

**Ключевой принцип: код НЕ заливается в `inbox/`.** Он уже в репозитории — читаем его там, где он лежит. `inbox/` в brownfield опционален и нужен только для того, чего нет в коде (старые дизайн-доки, экспорт из Notion/чатов, диаграммы, тикеты).

**Граница с соседними командами:**
- `/init-project` — greenfield (пустой репо, идея из `inbox/`). Отказывается на готовом репо. `/adopt-project` — наоборот, **для готового** репо, отказывается на пустом.
- `/onboard-developer` — для разработчиков №2..N после adoption. `/adopt-project` — разовый bootstrap первым разработчиком.
- `/sync-idea` — **повторяемый** top-up `docs/idea/`. После `/adopt-project` материалы подтягиваются им.
- `/adopt-architecture` и `/adopt-stack` — `/adopt-project` делает **первый проход** (overview + детект стека) сам, а глубокую проработку **делегирует** их reverse-режимам (см. Шаг 5).

## Базовый принцип — доверие к сгенерированному

Всё, что эта команда реконструирует из кода, — **черновик**, а не истина. Три правила против галлюцинированной архитектуры (best practice brownfield-документации, см. мета-ADR `20260612-0670`):

1. **Заземление на источник.** Каждое утверждение опирается на конкретный наблюдаемый артефакт (файл/директорию/манифест). Не выводится — не пишется.
2. **Пометка неуверенности.** Всё реконструированное помечается `[реконструировано — требует подтверждения]`, пока человек не подтвердит.
3. **Догадка ≠ факт.** Чего в коде нет (продуктовое «зачем», forward-looking принципы, риски) — **спрашивается у человека**, а не выдумывается.

## Что делает (на высоком уровне)

1. Pre-flight: убеждается, что репо непустое (иначе → `/init-project`); прогоняет `gitleaks`; рекомендует feature-ветку; ставит симлинк `CLAUDE.md → AGENTS.md` и pre-commit-хуки.
2. Сканирует существующий код **на месте** (read-only): стек, структура, конфиги, CI, история коммитов.
3. Реконструирует (черновиком): `docs/architecture/overview.md` (C4), `AGENTS.md §0/§1`, `docs/idea/` (5) + `docs/product/` (3).
4. Вытаскивает фактические конвенции; на конфликте с контрактом методологии — спрашивает человека.
5. Бэкфилит ретроспективные ADR на крупные уже принятые решения (индекс генерируется автоматически).
6. Инкрементально (strangler) подключает pre-commit/CI **неразрушающе**; делегирует глубину reverse-режимам `/adopt-architecture` и `/adopt-stack`.
7. Прогоняет всё через подтверждение человеком, коммитит в feature-ветку (с `Refs:`), предлагает `/open-mr`.

## Алгоритм пошагово

### Шаг 0. Pre-flight (brownfield-гард + безопасность)

**0a. Запусти детерминированный pre-flight:**

```bash
scripts/adopt-preflight.sh
```

Он проверяет инвариант **«это существующий проект»** (есть отслеживаемый код вне файлов методологии) и предупреждает, если ты на `main`/`master` (adoption должен идти через feature-ветку). Если в репо только seed-шаблоны — остановит с подсказкой:

> Похоже, это пустой/новый проект. Для старта с нуля — `/init-project`. `/adopt-project` — для проектов, где код уже есть.

**0b. Заведи feature-ветку для adoption** (если ещё на `main`/`master`):

```bash
git switch -c chore/adopt-methodology
```

**0c. `inbox/` (если есть) и репо — untrusted input** (AGENTS.md §4.4). До разбора:

```bash
gitleaks detect --source=. --no-banner 2>/dev/null || echo "⚠ gitleaks нашёл потенциальные секреты — изучи отчёт"
[ -d inbox/ ] && gitleaks detect --source=inbox/ --no-banner 2>/dev/null
```

**0d. Симлинк `CLAUDE.md → AGENTS.md`** (как в `/init-project` Шаг 1) — если его ещё нет. **Если у проекта уже есть свой `CLAUDE.md`** (не симлинк) — НЕ затирай: покажи и спроси, как объединить (его правила → в `AGENTS.md`).

**0e. Установи pre-commit-хуки** (как в `/init-project` Шаг 1.5). Если в проекте **уже** есть `.pre-commit-config.yaml` — не затирай, на Шаге 5 разберёмся, что слить.

### Шаг 1. Scan существующего кода (read-only, на месте)

Построй «карту реальности». **Ничего не пиши в исходный код** — только читай.

```bash
git ls-files | head -300
git ls-files | sed 's:/[^/]*$::' | sort -u | head -80   # директории
ls package.json pyproject.toml go.mod Cargo.toml pom.xml build.gradle* *.csproj composer.json Gemfile 2>/dev/null
ls README* docs/ 2>/dev/null
ls .github/workflows/ .gitlab-ci.yml Dockerfile docker-compose* CODEOWNERS 2>/dev/null
git log --oneline -30
git log --format='%an' | sort | uniq -c | sort -rn | head   # активные авторы (для CODEOWNERS)
```

Извлеки: **стек** (языки/фреймворки/БД/тесты), **тип проекта**, **точки входа/модули** (для C4), **существующий процесс** (формат коммитов, CI, линтеры, тесты, есть ли CODEOWNERS). Резюмируй пользователю **до** записи чего-либо.

### Шаг 2. Reconstruct документы (всё — ЧЕРНОВИК с пометкой)

**2a. `docs/architecture/overview.md` — C4 «снизу вверх».** Из наблюдаемой структуры — компоненты по директориям, roll-up в System Context / Container. Это **первый проход**; глубину сделает reverse-режим `/adopt-architecture` (Шаг 5). Заземляй на пути, помечай `[реконструировано — требует подтверждения]`.

**2b. `AGENTS.md §0/§1`** (как в `/init-project` Шаги 5, но из кода):
- `<PROJECT_NAME>`, one-liner (из README или спроси).
- **Команда** (§0): `team_size`, `external_tracker`, `tracker_url`, `id_prefix` — **спроси** (из кода не выводится). Если в истории видны ID задач (`PROJ-142`) — предложи распознанный `id_prefix`.
- `vcs_platform` — автодетект из `git remote get-url origin`.
- §1 «Стек» — заполни **детектированным** стеком (НЕ выбираем новый).

**2c. `docs/product/` (3) и `docs/idea/` (5) — реконструкция ТЕКУЩЕГО состояния** (снимок того, что есть, а не оригинальный замысел):

| Файл | Откуда реконструировать | Если нет |
|---|---|---|
| `product/vision.md` | README, описание репо | Спроси: что продукт делает и для кого. |
| `product/audience.md` | README, роли в коде | Спроси про пользователя и боль. |
| `product/goals.md` | roadmap, issues, milestones | Спроси про цели на 3–6 мес. |
| `idea/01-idea.md` | README + суть продукта | Спроси ядро идеи. |
| `idea/02-research.md` | docs, ADR (если были) | Стаб «не реконструируется из кода». |
| `idea/03-principles.md` | **forward** — не выводится | **Спроси** «что важно, чего НЕ делаем». |
| `idea/04-mvp.md` | реализованные фичи = де-факто scope | Сформулируй + спроси, что отложено. |
| `idea/05-risks.md` | **forward** — не выводится | **Спроси**. Не выдумывай. |

Объём — **полный** (8 файлов), всё помечено `[реконструировано — требует подтверждения]`. Где данных нет и человек не ответил — стаб + план `plans/YYYY-MM-DD-<ID>-fill-idea-gaps.md`. В каждом файле — `## Связки`.

### Шаг 3. Discover conventions + политика конфликта

Выдели фактические конвенции (структура, нейминг, формат коммитов, тест-подход, ветвление). На **конфликте** с контрактом методологии (`AGENTS.md §4`) — предложи человеку выбор, **дефолт — (а)**:

- **(а) Принять как есть** *(по умолчанию)* — зафиксировать существующую конвенцию как локальное отклонение в `AGENTS.md` (strangler: не ломаем устоявшийся процесс команды).
- **(б) Мигрировать на стандарт** — завести `plans/YYYY-MM-DD-<ID>-adopt-<convention>.md`.
- **(в) tech-debt ADR** — если решение спорное.

Не блокируй онбординг из-за конфликтов — собери, проговори, по умолчанию прими как есть.

### Шаг 4. Backfill ретроспективных ADR

Зафиксируй **только крупные** уже принятые решения (стек, паттерн архитектуры, БД, интеграции, авторизация):

- **Bootstrap-ADR** `docs/adr/YYYYMMDD-HHmm-adopt-methodology-on-existing-project.md` — факт подключения методологии, версия (из `METHODOLOGY_VERSION`), источники реконструкции.
- **Ретро-ADR** на крупные решения: `Status: Accepted (retrospective)`. Источники — git-археология, манифесты, опрос команды. Причина неизвестна — пиши честно.

**Индекс ADR (`docs/adr/INDEX.md`) обновляется автоматически** на pre-commit (`scripts/build-adr-index.py`) — вручную в `AGENTS.md` ничего не дописывай.

**Правило неизменности** (append-only, supersede) действует с момента создания ретро-ADR — см. [adr playbook](adr.md).

### Шаг 5. Wire-in инкрементально (strangler) + делегирование reverse-режимам

Внедряй процесс/гейты **по частям, не ломая существующий пайплайн**.

**5a. CI / pre-commit — НЕРАЗРУШАЮЩЕ:**
- В seed есть `ci-templates/` (оба варианта CI+шаблон ревью). Определи `vcs_platform` и материализуй **один** вариант — **но только если у проекта ещё нет CI**. Если `.github/workflows/` или `.gitlab-ci.yml` **уже есть** — **НЕ затирай**: покажи, что у нас в шаблоне, и предложи слить гейты инкрементально (Fast → Push → Deep). Удали неиспользуемый вариант из `ci-templates/` и саму папку, когда определились.
- `.pre-commit-config.yaml`: если есть — слей; если нет — поставь, начиная с Fast.

**5b. CODEOWNERS — неразрушающе:**
- Если `CODEOWNERS` **уже есть** — НЕ затирай. Предложи дописать строки на командные файлы методологии (`AGENTS.md`, `playbooks/`, `scripts/`, `security/`, `docs/adr/`).
- Если нет — создай (как в `/init-project` Шаг 5.5), хэндлы спроси у человека (можно из активных авторов git history).

**5c. `.gitignore`** — добавь `CLAUDE.local.md` и `.claude/settings.local.json`, если их там нет.

**5d. Делегируй глубину:**
- **Архитектура:** `/adopt-architecture` в **reverse-режиме** (документирует существующий код, не выбирает).
- **Стек:** `/adopt-stack` в **reverse-режиме** (детектит структуру, не скаффолдит; заполняет `ci-push.sh` под язык).

### Шаг 6. Подтверждение, коммит, /open-mr, финал

**6a. Подтверждение (confirm/edit/reject).** Пройдись с человеком по всему `[требует подтверждения]`. Сними пометку только с подтверждённого.

**6b. Коммит в feature-ветку** (поимённо, с `Refs:` trailer; **без push в main**):

```bash
git add AGENTS.md CLAUDE.md CODEOWNERS .gitignore docs/
git commit -m "chore: adopt methodology on existing project

- Reconstructed docs/idea, docs/product, docs/architecture from existing code
- Backfilled retrospective ADRs for major decisions
- Detected stack and conventions; conflicts recorded in AGENTS.md
- CI/CODEOWNERS merged non-destructively

Refs: <ID или chore — без ID>"
```

**6c. Changelog-фрагмент** (team-паттерн): создай `changelogs/unreleased/<slug>.md`, если методология сама апдейтилась; для adoption продукта это обычно не нужно.

**6d. `/doctor`** — покажет, что из инструментов стека установлено.

**6e. Финальный отчёт + следующие шаги:**

> ✅ Методология подключена к существующему проекту (в ветке `chore/adopt-methodology`).
>
> **Реконструировано (черновик → подтверждено):** `docs/architecture/overview.md` (C4), `AGENTS.md §0/§1`, `docs/idea/` (5) + `docs/product/` (3), ретро-ADR `<список>` + bootstrap.
> **Конвенции:** `<принято как есть / помечено к миграции>`. **CI/CODEOWNERS:** `<слиты неразрушающе>`.
>
> **Дальше:**
> - Подтвердить оставшиеся `[требует подтверждения]`.
> - `/adopt-architecture` (reverse) — глубокая архитектура + ADR на паттерны.
> - `/adopt-stack` (reverse) — детальные pre-commit/CI/скрипты под стек.
> - **`/open-mr`** — открыть MR, чтобы команда отревьюила adoption (push в `main` запрещён).
> - После мёрджа: первый push/branch-protection (если репо новый для методологии), остальные разработчики — `/onboard-developer`.

Brownfield-проект входит сразу в **Phase 2 (steady state)** — стек и архитектура уже существуют, их «задняя история» реконструирована ретроспективно.

## Что НЕ делает adopt-project

- **Не переписывает существующий исходный код.** Только добавляет файлы методологии. Гарантия неразрушения.
- **Не затирает существующие** `CLAUDE.md` / CI / `CODEOWNERS` / `.pre-commit-config.yaml` — сливает по согласованию.
- **Не выбирает новый стек и не скаффолдит код** — фиксирует существующий.
- **Не выдумывает** продуктовое «зачем» и forward-looking решения — спрашивает.
- **Не пушит в `main`** — коммит в feature-ветку, дальше `/open-mr`.

## Чек-лист после завершения

- [ ] `scripts/adopt-preflight.sh` отработал; работаешь в feature-ветке (не `main`).
- [ ] `CLAUDE.md` существует (симлинк/merge), pre-commit-хуки активированы.
- [ ] `gitleaks` по репо/`inbox/` прогнан, секреты не перенесены в `docs/`.
- [ ] `docs/architecture/overview.md` — C4 первого прохода, заземлён на реальные пути.
- [ ] `AGENTS.md §0` (team-конфиг + платформа) и §1 (детект стека) заполнены.
- [ ] `docs/idea/` (5) + `docs/product/` (3) реконструированы; неподтверждённое помечено.
- [ ] Bootstrap-ADR + ретро-ADR (`(retrospective)`) созданы; `docs/adr/INDEX.md` сгенерирован на pre-commit.
- [ ] Конфликты конвенций проговорены, дефолт «принять как есть» применён или выбрано иное.
- [ ] Существующий код/CI/CODEOWNERS **не затёрты** (слиты неразрушающе).
- [ ] `scripts/validate-links.sh` зелёный.
- [ ] Коммит в feature-ветку с `Refs:`, без push в `main`; предложен `/open-mr`.

## Связки

- [METHODOLOGY.md](../METHODOLOGY.md) — методология в целом
- [init-project playbook](init-project.md) — greenfield-близнец (граница ответственности)
- [onboard-developer playbook](onboard-developer.md) — для разработчиков №2..N (граница)
- [sync-idea playbook](sync-idea.md) — повторяемый top-up после adoption (граница)
- [adopt-architecture playbook](adopt-architecture.md) — reverse-режим для глубокой архитектуры
- [adopt-stack playbook](adopt-stack.md) — reverse-режим для детального стека
- [adr playbook](adr.md) — ретроспективные ADR (`Accepted (retrospective)`)
- [open-mr playbook](open-mr.md) — открыть MR на ревью adoption
- [inbox/README.md](../inbox/README.md) — роль inbox в brownfield
