# Retro Playbook

> **Универсальная процедура.** Читается любым AI: Claude, Codex, DeepSeek, Minimax, Cursor, Gemini, Aider и т.п.
> **Триггер:** `/retro` или соответствующая фраза на естественном языке (см. таблицу триггеров в [AGENTS.md](../AGENTS.md)).
> **Тонкая обёртка для Claude Code:** [.claude/skills/retro/SKILL.md](../.claude/skills/retro/SKILL.md).

---

**В team+ai ретро — общекомандная, после релиза**, а не после каждой сессии каждого разработчика. Файл создаётся релиз-инженером / тимлидом, заполняется командой (например, на retro-митинге), коммитится в `retrospectives/`.

Личные посессионные ретро **не коммитятся** в командный репо — для них есть локальный scratch (например, `~/notes/`) или приватная папка вне репо. Это сознательное решение: иначе через 3 месяца `retrospectives/` становится нечитаемой свалкой (см. мета-ADR [`20260521-1100-team-ai-methodology-on-top-of-solo-ai`](https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260521-1100-team-ai-methodology-on-top-of-solo-ai.md) — раздел про AI PR-noise crisis 2025-2026).

## Алгоритм

1. Определи версию релиза, по итогам которого делается ретро: `RELEASE_VERSION=$(cat METHODOLOGY_VERSION)` (или возьми из последнего тега `vX.Y.Z`).
2. Имя файла: `retrospectives/$(date +%Y-%m-%d)-release-v${RELEASE_VERSION}.md`.
3. Скопировать `retrospectives/TEMPLATE.md` в новый файл.
4. Заполнить **командно** (по итогам обсуждения / retro-митинга):
   - **Что вошло в релиз** — список основных фич/фиксов со ссылками на задачи в трекере (`Refs: PROJ-...`).
   - **Что прошло хорошо** — практики, инструменты, решения, которые сработали.
   - **Что можно было лучше** — что замедлило/осложнило работу.
   - **Что меняем в процессе** — конкретные действия с владельцами (`@<handle>`) и сроками. Если действие — ужесточение/расширение методологии, заведи отдельный план или ADR.
   - **DORA Four Keys** — четыре цифры по [DORA 2025 методологии](https://dora.dev/dora-report-2025/). **Обязательно**, даже если приблизительно. Запиши как есть, без округления вверх:
     - **Deployment Frequency** (как часто релизили в прод за период с прошлой ретро): `N релизов / X дней` или категория `daily | weekly | monthly | less`.
     - **Lead Time for Changes** (медиана времени от первого коммита feature-ветки до merge в `main` + релиз): `Y часов | дней | недель`. Не среднее — **медиана**; средние врут на хвостах распределения.
     - **Change Failure Rate** (% релизов, потребовавших hotfix/rollback в течение 48 часов после релиза): `Z%`. Грубая прокси: PATCH-релизы после MINOR/MAJOR за тот же период.
     - **MTTR** (медиана времени от появления инцидента до восстановления): `W минут | часов | дней`. Если инцидентов не было — `N/A`.
     - **Тренд** (опционально) — стрелка vs прошлой ретро: ↑↑ / ↑ / → / ↓ / ↓↓. Если AI-tool изменился — отметить (например, «↑ throughput, ↓ stability после перехода на Claude Sonnet 4.6»).
     - Helper: `bash scripts/dora-collect.sh` выводит сырые данные из git (Deployment Frequency, медиану Lead Time из squash-merge коммитов). Change Failure Rate и MTTR заполнить вручную из incident tracker / памяти команды.
5. Если по итогам ретро появились action items — заведи их как задачи в трекере (или плановые ADR) и **сразу пропиши Refs в файле ретро**.

## Правила

- Ретро — **после каждого релиза** (тег `vX.Y.Z`). Не реже раза в 2 недели даже если релизов меньше.
- Файл — **один на релиз**, не один на участника. Если разные подгруппы делают разные части — секции внутри.
- **Личные посессионные ретро не коммитим** — для этого есть локальный scratch (например, `~/notes/<project>/`) или приватная папка в `.gitignore`.
- **DORA Four Keys — обязательны, даже если приблизительно.** Цель — видеть тренд, а не идеальную точность. Через 3-5 ретро тренд становится очевидным; без записанных чисел — не видно ничего. Обоснование — [DORA 2025 Report](https://dora.dev/dora-report-2025/): «AI is an amplifier» (амплифицирует и хорошее, и плохое; без метрик не видно в какую сторону).
- Не пиши воду — лучше короче и честнее.
- Если релиз прошёл скучно — так и напиши: «без сюрпризов, всё по плану». Это тоже сигнал.

## Связки

- [retrospectives/TEMPLATE.md](../retrospectives/TEMPLATE.md)
- [retrospectives/README.md](../retrospectives/README.md)
- [release playbook](release.md) — что предшествует ретро
- [scripts/dora-collect.sh](../scripts/dora-collect.sh) — helper для сырых DORA-данных из git
- [AGENTS.md §4.1](../AGENTS.md#41-имена-файлов) — формат имени файла
- [DORA 2025 Report](https://dora.dev/dora-report-2025/) — обоснование «AI is an amplifier»
- [DORA Four Keys определения](https://dora.dev/quickcheck/) — авторитетный источник по 4 ключам
- [https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260522-1700-dora-four-keys-in-team-retro-and-solo-weekplan.md](https://github.com/msamichev/methodology-ai/blob/main/docs/adr/20260522-1700-dora-four-keys-in-team-retro-and-solo-weekplan.md) — ADR с обоснованием
