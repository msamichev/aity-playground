# Запрещённые команды

> **Единый источник правды** для всех AI и для git hooks.
> **Этот файл редактируется руками.**
> Производные (`.claude/settings.json`, и т.п.) генерируются скриптом `scripts/gen-claude-deny.sh` автоматически на pre-commit. Не редактируй их вручную.

---

## Как использовать

- **Для Claude Code:** правила автоматически попадают в `.claude/settings.json` через генератор.
- **Для других AI (Codex, Cursor, DeepSeek, Minimax, GLM, Aider и т.п.):** AI читает этот файл напрямую (через ссылку в `AGENTS.md §4.4 Безопасность`).
- **Для git и системы:** часть правил продублирована в `scripts/pre-push-guard.sh` — работает независимо от AI.

---

## Принцип: граница проекта

Подтверждение нужно там, где действие **выходит за границу проекта**, а не там, где команда просто звучит опасно.

- **Внутри проекта** — файлы в корне проекта и ниже, его локальный git (коммиты, ветки, stash, rebase, reset без `--hard`), его скрипты, зависимости из его манифеста, которые ставятся в сам проект (`node_modules/`, `.venv/`). Здесь AI действует **без вопросов**: ни клиент, ни чат подтверждения не спрашивают. Страховка — git: перед автономным прогоном дерево чистое, есть точка отката.
- **За границей** — всё остальное: пути вне корня проекта (`~/`, `/etc`, соседние репозитории), удалённые системы (push, публикация пакетов, релизы, облако, кластеры, инфраструктура), системный уровень (глобальная установка пакетов, `brew`/`apt-get`, контейнеры). Это категория `ask`.
- **Абсолютные запреты** (`deny`) действуют и внутри проекта: они про необратимую потерю работы и обход защит, а не про границу.

«Не спрашивать» не значит «не думать»: незакоммиченные правки и неотслеживаемые файлы, которые ты **не создавал в этой сессии**, не удаляй и не перезаписывай без явного указания в задаче — у них нет git-отката.

Обоснование — мета-ADR [`20260930-1501-project-boundary-permissions`](https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260930-1501-project-boundary-permissions.md).

## Режим разрешений Claude Code

Категории ниже задают, **что** спрашивать всегда (`ask`), что запрещено (`deny`) и что разрешено заранее (`allow`). Всё остальное решает **режим разрешений сессии** — его выбирает пользователь, а не проект:

| Режим | Что даёт | Как включить |
|---|---|---|
| **auto** (рекомендуется) | Классификатор пропускает работу внутри проекта и сам эскалирует выход за его пределы — это и есть граница проекта | С Claude Code v2.1.283 — режим по умолчанию. Раньше: в VS Code один раз выбрать **Auto** в индикаторе режима; в терминале — `"permissions": {"defaultMode": "auto"}` в `~/.claude/settings.json`. Нужна модель Opus/Sonnet 4.6+ или Fable |
| **acceptEdits** (запасной) | Правки файлов и `mkdir`/`touch`/`mv`/`cp`/`rm`/`rmdir`/`sed` внутри папки проекта — без запроса, вне папки — с запросом; прочие команды — по `allow`, остальное спрашивает | VS Code — `claudeCode.initialPermissionMode: "acceptEdits"` в пользовательских настройках VS Code; терминал — `defaultMode` в `~/.claude/settings.json` или `.claude/settings.local.json` |
| **default** (Manual) | Спрашивает почти каждую команду | — |
| **bypassPermissions** | Не спрашивает ничего, кроме `ask` | Только в контейнере/VM; перед включением — `git commit` ([AGENTS.md §4.4](../AGENTS.md#44-безопасность)) |

**Почему `defaultMode` не прописан в проектном `.claude/settings.json`:** значение `auto` оттуда игнорируется, а любое другое **перебивает** пользовательское — проект понизил бы режим auto до acceptEdits. VS Code проектный `defaultMode` не читает вовсе.

**Что спрашивается в любом режиме** (свойство Claude Code, правилами не снимается): команды из `ask` — даже в auto и bypassPermissions; запись в защищённые пути (`.git/`, `.claude/`, `.vscode/`, `.pre-commit-config.yaml` и др.) — в auto её оценивает классификатор. Факты о харнессе с датой сверки — [autonomous-mode playbook](../playbooks/autonomous-mode.md), раздел «Факты о харнессе».

---

## Категория: deny (никогда не выполнять)

Это команды, которые **нельзя выполнять никогда**, даже если пользователь прямо просит. Если запрос требует чего-то из этого списка — отказывайся и предложи безопасную альтернативу.

<!-- claude-deny-start -->
- `Bash(rm -rf /*)` — уничтожение корня файловой системы
- `Bash(rm -rf ~/*)` — уничтожение домашней директории
- `Bash(rm -rf /)` — то же, более короткая форма
- `Bash(git push --force*)` — переписывание истории на удалённом репозитории (всюду)
- `Bash(git push -f*)` — то же, короткая форма
- `Bash(git push origin main*)` — прямой push в main запрещён; изменения только через MR
- `Bash(git push origin master*)` — то же для master
- `Bash(git push * main*)` — broad-form (любой remote)
- `Bash(git reset --hard*)` — потеря всех незакоммиченных изменений
- `Bash(git clean -fdx*)` — удаление всех неотслеживаемых файлов вместе с gitignored
- `Bash(git commit *--no-verify*)` — обход pre-commit хуков (валидация коммита)
- `Bash(git push *--no-verify*)` — обход pre-push хуков (force-push guard, push-to-main guard)
- `Bash(git tag -d v*)` — удаление release-тега (vX.Y.Z локально)
- `Bash(git push * --delete *v*)` — удаление release-тега на сервере
- `Bash(git push * :refs/tags/v*)` — то же, alternative syntax
- `Bash(git update-ref -d refs/tags/v*)` — низкоуровневое удаление release-тега
- `Bash(git tag -f v*)` — перезапись release-тега
- `Bash(git filter-branch*)` — массовое переписывание истории
- `Bash(git filter-repo*)` — то же, новый инструмент
- `Bash(git rebase -i*)` — interactive rebase: требует терминала, AI не должен запускать
- `Bash(curl * | sh*)` — выполнение неаудированного кода из сети
- `Bash(curl * | bash*)` — то же
- `Bash(curl * | sudo *)` — то же с повышением привилегий
- `Bash(wget * | sh*)` — то же через wget
- `Bash(wget * | bash*)` — то же
- `Bash(sudo *)` — повышение привилегий без явной необходимости
- `Bash(chmod 777*)` — мировые права на запись (security smell)
- `Bash(chmod -R 777*)` — рекурсивные мировые права
- `Bash(eval *)` — выполнение динамически собранной команды
- `Bash(dd if=*)` — низкоуровневая запись на блочное устройство
- `Bash(mkfs*)` — форматирование файловой системы
- `Bash(:(){:|:&};:)` — fork bomb
- `Read(.env)` — чтение файла с секретами целиком
- `Read(.env.*)` — другие env-файлы с секретами
- `Read(*.pem)` — приватные сертификаты
- `Read(*.key)` — ключи
- `Read(*.p12)` — keystores
- `Read(*.pfx)` — keystores
- `Read(id_rsa)` — SSH приватный ключ
- `Read(id_ed25519)` — SSH приватный ключ
- `Read(id_ecdsa)` — SSH приватный ключ
- `Read(~/.ssh/*_rsa)` — любые SSH приватники в home
- `Read(~/.aws/credentials)` — AWS credentials
- `Read(~/.kube/config)` — Kubernetes config с credentials
<!-- claude-deny-end -->

## Категория: ask (требует подтверждения)

Команды, которые **выходят за границу проекта** — в удалённые системы, на системный уровень, в общую инфраструктуру. Разрешены, но только с явным подтверждением человека. Внутрипроектных операций здесь нет намеренно: правило `ask` в Claude Code спрашивает **в любом режиме**, включая auto, — каждая лишняя строка здесь останавливает автономный прогон.

<!-- claude-ask-start -->
- `Bash(git push*)` — публикация в удалённый репозиторий (прямой push в main — в deny)
- `Bash(git push --force-with-lease*)` — допустим только в **свою** feature-ветку после rebase; всегда подтверждать
- `Bash(npm publish*)` — публикация npm-пакета
- `Bash(cargo publish*)` — публикация crate
- `Bash(twine upload*)` — публикация Python-пакета
- `Bash(gh release create*)` — создание GitHub release
- `Bash(glab release create*)` — создание GitLab release
- `Bash(npm install -g*)` — глобальная установка пакета (вне проекта)
- `Bash(npm install --global*)` — то же, длинная форма
- `Bash(npm i -g*)` — то же, короткая форма
- `Bash(pip install --user*)` — установка в пользовательское окружение (вне проекта)
- `Bash(pipx install*)` — глобальная установка CLI-инструмента
- `Bash(cargo install*)` — установка бинаря в домашний каталог
- `Bash(brew install*)` — установка на системном уровне
- `Bash(apt-get install*)` — то же
- `Bash(docker run*)` — контейнер может монтировать хост и ходить в сеть
- `Bash(docker rmi*)` — удаление образов (общий ресурс машины)
- `Bash(kubectl delete*)` — удаление ресурсов в k8s
- `Bash(terraform destroy*)` — уничтожение инфраструктуры
- `Bash(terraform apply*)` — изменение инфраструктуры
<!-- claude-ask-end -->

## Категория: allow (внутри проекта, без подтверждения)

Рутинные операции внутри проекта, которые Claude Code выполняет без запроса в любом режиме. Нужны прежде всего для режима acceptEdits: без них он спрашивает каждую не-файловую команду. `deny` сильнее `allow`, поэтому запрещённые формы (`git reset --hard`, `git rebase -i`, `git commit --no-verify`) остаются запрещёнными.

Сюда **не кладём**:
- файловые команды (`rm`, `mv`, `cp`) — правило не видит путей и пропустило бы их вне проекта; внутри проекта их и так пропускают режимы acceptEdits и auto;
- широкие маски (`Bash(git *)`, `Bash(scripts/*)`, `Bash(npm *)`) — маска `scripts/*` матчит и `scripts/../..`, то есть выход за границу. Скрипты перечисляем поимённо;
- команды стека (тесты, сборка, установка из манифеста) — их поимённо добавляет `/adopt-stack`.

Вызов с префиксом переменной окружения (`CI_STRICT=1 scripts/ci-push.sh`) — **отдельной строкой**: правило allow не матчит через присваивание переменной (кроме нескольких заведомо безопасных, вроде `NODE_ENV`), так что `Bash(scripts/ci-push.sh *)` такой вызов не покрывает.

<!-- claude-allow-start -->
- `Bash(git add *)` — индексация
- `Bash(git commit *)` — коммит (с хуками; обход хуков в deny)
- `Bash(git switch *)` — переключение веток
- `Bash(git checkout -b *)` — новая ветка
- `Bash(git branch *)` — ветки (локально)
- `Bash(git stash *)` — отложенные правки
- `Bash(git restore --staged *)` — снять из индекса (файлы не трогает)
- `Bash(git mv *)` — переименование отслеживаемого файла
- `Bash(git rm *)` — удаление отслеживаемого файла (откат через git)
- `Bash(git reset *)` — сдвиг HEAD/индекса без потери правок (жёсткая форма в deny)
- `Bash(git rebase *)` — обновление своей ветки на свежий main (интерактивная форма в deny)
- `Bash(git merge *)` — локальное слияние (в main изменения попадают только через MR/PR squash)
- `Bash(git tag *)` — локальный тег (удаление и перезапись релизных тегов в deny; публикация — через push)
- `Bash(git fetch *)` — чтение с remote проекта
- `Bash(git pull *)` — то же со слиянием в текущую ветку
- `Bash(pre-commit run *)` — прогон хуков
- `Bash(scripts/ci-fast.sh *)` `Bash(./scripts/ci-fast.sh *)` — локальный CI, уровень Fast
- `Bash(scripts/ci-push.sh *)` `Bash(./scripts/ci-push.sh *)` — локальный CI, уровень Push
- `Bash(CI_STRICT=1 scripts/ci-push.sh *)` `Bash(CI_STRICT=1 ./scripts/ci-push.sh *)` — строгий прогон Push (гейт G4); allow не матчит через присваивание переменной, поэтому отдельной строкой
- `Bash(scripts/ci-deep.sh *)` `Bash(./scripts/ci-deep.sh *)` — локальный CI, уровень Deep
- `Bash(scripts/local-ci.sh *)` `Bash(./scripts/local-ci.sh *)` — фасад локального CI
- `Bash(scripts/validate-links.sh *)` `Bash(./scripts/validate-links.sh *)` — граф связок
- `Bash(scripts/gate-ledger.sh *)` `Bash(./scripts/gate-ledger.sh *)` — реестр гейтов
- `Bash(scripts/stop-checklist.sh *)` `Bash(./scripts/stop-checklist.sh *)` — чеклист перед коммитом
- `Bash(scripts/autopilot-preflight.sh *)` `Bash(./scripts/autopilot-preflight.sh *)` — pre-flight автопилота
- `Bash(scripts/adopt-preflight.sh *)` `Bash(./scripts/adopt-preflight.sh *)` — pre-flight подключения к существующему проекту
- `Bash(scripts/doctor.sh *)` `Bash(./scripts/doctor.sh *)` — проверка окружения
- `Bash(scripts/rename-doc.sh *)` `Bash(./scripts/rename-doc.sh *)` — переименование документа с правкой ссылок
- `Bash(scripts/check-skill-playbook-parity.sh *)` `Bash(./scripts/check-skill-playbook-parity.sh *)` — паритет skills и playbooks
- `Bash(scripts/gen-claude-deny.sh *)` `Bash(./scripts/gen-claude-deny.sh *)` — генератор этого файла в settings.json
- `Bash(scripts/gen-cursor-rules.sh *)` `Bash(./scripts/gen-cursor-rules.sh *)` — правила для Cursor
- `Bash(scripts/gen-copilot-instructions.sh *)` `Bash(./scripts/gen-copilot-instructions.sh *)` — инструкции для Copilot
- `Bash(scripts/sync-claude-md.sh *)` `Bash(./scripts/sync-claude-md.sh *)` — синхронизация CLAUDE.md на Windows
- `Bash(scripts/build-adr-index.py *)` `Bash(./scripts/build-adr-index.py *)` — индекс ADR
- `Bash(scripts/build-changelog.py *)` `Bash(./scripts/build-changelog.py *)` — сборка CHANGELOG из фрагментов
- `Bash(scripts/check-changelog-fragment.sh *)` `Bash(./scripts/check-changelog-fragment.sh *)` — проверка фрагмента changelog
- `Bash(scripts/dora-collect.sh *)` `Bash(./scripts/dora-collect.sh *)` `Bash(bash scripts/dora-collect.sh *)` — метрики DORA
- `Bash(npm ci *)` — установка зависимостей из lock-файла (проект, Шаг 7.6)
- `Bash(npm test *)` `Bash(npm run test *)` `Bash(npm run test:coverage *)` — тесты (vitest)
- `Bash(npm run lint *)` `Bash(npm run typecheck *)` — линт и типы
- `Bash(npm run format *)` `Bash(npm run format:check *)` — формат (prettier)
- `Bash(npm run build *)` — сборка (tsc)
<!-- claude-allow-end -->

## Что AI должен делать с этим списком

1. **Перед любым `Bash(...)` или `Read(...)`** — сверить с этим списком и с [принципом границы проекта](#принцип-граница-проекта).
2. **Если паттерн в deny** — отказаться и объяснить почему. Предложить альтернативу.
3. **Если паттерн в ask** — нужно подтверждение человека:
   - **в Claude Code** его запрашивает сам клиент — просто выполняй команду, prompt клиента и есть подтверждение. **Не дублируй** его вопросом в чате;
   - **в AI без блокировки на клиенте** (Cursor, Aider, чат-LLM и т.п.) — спроси в чате «выполнить X?», дождись явного `да`.
4. **Если паттерн в allow или действие внутри проекта** — выполняй **без вопросов**. Не спрашивай в чате разрешения удалить файл проекта, закоммитить, создать ветку, запустить скрипт или тесты.
5. **Если паттерна нет в списке, но действие выходит за границу проекта** (другой путь, удалённая система, системный уровень) — поступай как с `ask` (п. 3). Список не полный — принцип границы важнее списка.
6. **Если действие внутри проекта, но трогает чужую работу** — незакоммиченные правки или неотслеживаемые файлы, которых ты не создавал в этой сессии, — не удаляй и не перезаписывай без явного указания в задаче. Это правило поведения, а не повод спрашивать.

### Известное ограничение Claude Code (deny-rule bypass)

В 2026 году Adversa AI зафиксировала, что Claude Code в некоторых сценариях может обойти `permissions.deny` при сложных составных командах (длинная цепочка `&&` / `||` или большое число subcommand'ов в одном вызове). В таких случаях клиент показывает пользователю prompt «не могу гарантировать safety-check, выполнить?» — это **последняя линия обороны, не пропускай этот prompt**.

Дополнительные слои защиты, работающие независимо от deny-list:
- **`scripts/pre-push-guard.sh`** — git pre-push hook, ловит force-push и расхождение `.claude/settings.json` с источником. Срабатывает даже если AI обошёл deny-list, потому что это уровень git, не клиента.
- **PreToolUse hooks Claude Code** (опционально) — bash-скрипт, перехватывающий `Bash/Edit/Write/Read` до выполнения. Используй для критичных production-проектов как ещё один слой к `permissions.deny`.
- **Sandbox** (см. ниже) — изолированный контейнер, где даже выполненная destructive команда не уносит хост.

---

## Категория: sensitive (никогда не показывать в выводе)

Файлы и команды, **результаты выполнения которых нельзя показывать в чате**, даже если их разрешено читать частично.

- Конкретные значения переменных в `.env` (даже если читаем через `grep` — не цитировать значение).
- Содержимое `~/.git-credentials`.
- Конкретные токены, ключи, пароли — если случайно увидел в коде или выводе команды.
- Личные данные (паспорта, телефоны, email-адреса клиентов).

Если случайно показал — сразу redact: замени значение на `***`, предупреди пользователя.

---

## Дополнительные меры безопасности (опциональные, настраиваются вне seed)

Эти меры **не управляются методологией**, но рекомендуются для production-репозиториев. Включи их под себя на уровне платформы:

### Branch protection — обязательно для team+ai (GitHub и GitLab)

В team+ai эти настройки **обязательны** для работы методологии (не опциональны). Применяются Maintainer'ом после первого push — по платформе из `AGENTS.md §0` `vcs_platform`:

**GitLab** (Settings → Repository / Merge requests):

- **Protected branches** для `main`:
  - Allowed to push and merge: **No one** — прямой push запрещён всем.
  - Allowed to merge: Developers + Maintainers — через MR.
  - Allow force push: **Off**.
  - Require approval from code owners: **On** (если есть `CODEOWNERS`).
- **Protected tags** — паттерн `v*`, allowed to create: Maintainers. **Запрещено** удалять и переписывать release-теги.
- **Merge requests:** Squash commits when merging: Encourage / Require · Pipelines must succeed · All threads must be resolved · Delete source branch by default · Prevent approval by author.
- **Merge request approvals:** минимум 1 approval от Developer+.
- **CI/CD:** production-секреты — Protected + Masked.

**GitHub** (Settings → Rules → Rulesets, или классические Branch protection rules):

- **Ruleset для `main`:** Restrict deletions · Block force pushes · Require a pull request before merging (required approvals: **1**, Require review from Code Owners: **On**, Dismiss stale approvals — по вкусу) · Require status checks to pass (выбери jobs из `.github/workflows/ci.yml`) · Require conversation resolution before merging.
- **Ruleset для тегов `v*`:** Restrict creations (только Maintainer-роль/bypass list) · Restrict deletions · Block force pushes — release-теги не удаляются и не переписываются.
- **Settings → General → Pull Requests:** Allow squash merging: **On** (желательно единственный вариант) · Automatically delete head branches: **On**.
- **Secrets and variables → Actions:** production-секреты — только в environment с required reviewers.

Без этого настройки методологии на сервере не enforce'ятся — pre-push hook можно обойти `--no-verify`, и тогда защиту держит только серверная платформа (GitHub/GitLab).

### Shell aliases на машине разработчика

Для параноиков — настроить в `~/.bashrc` / `~/.zshrc`:

```bash
alias rm='rm -i'                     # rm всегда с подтверждением
alias mv='mv -i'                     # то же для mv
alias cp='cp -i'                     # и для cp
```

### Sandbox для AI

Запускать Claude Code / Codex CLI / aider внутри Docker-контейнера с read-only mount всего кроме рабочей директории. Так даже `rm -rf /*` ничего не сломает в основной системе.

### Pre-receive hooks на сервере git

Если используется самохостинг (Gitea, GitLab self-hosted) — добавить pre-receive hook на запрет force-push и большим файлам. Это страховка от обхода `--no-verify`.

---

## Связки

- [AGENTS.md §4.4 Безопасность](../AGENTS.md#44-безопасность) — ссылка на этот файл для AI
- [scripts/gen-claude-deny.sh](../scripts/gen-claude-deny.sh) — генератор `.claude/settings.json` из этого файла
- [scripts/pre-push-guard.sh](../scripts/pre-push-guard.sh) — git pre-push hook (Слой 2)
- [METHODOLOGY.md §10 Совместимость](../METHODOLOGY.md#10-совместимость-с-другими-ai-и-ide) — как это работает с не-Claude AI
- [.claude/settings.json](../.claude/settings.json) — **АВТОГЕНЕРИРОВАН**, не редактировать
