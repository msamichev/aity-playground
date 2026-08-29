---
name: review-project
description: Полный read-only аудит репозитория (код + доки + процесс + инфра + security) с доказательствами file:line, состязательной проверкой находок и мастер-отчётом (план P0/P1/P2) в review/<дата>/. Промт-команда из библиотеки prompts/. ТОЛЬКО ручной запуск — Claude сам её не триггерит. Use when the user types "/review-project", "сделай аудит проекта", "полное ревью репозитория", "review project".
disable-model-invocation: true
argument-hint: "[--resume] [depth=standard|deep] [scope=all|code,docs,...]"
---

# Review-project (Claude Code skill wrapper)

Это **тонкая обёртка** для Claude Code. Полный промт — в библиотеке промптов, читается любым AI:

→ **[prompts/methodology/review-project.md](../../../prompts/methodology/review-project.md)**

## Контекст запуска

- Сегодня: !`date +%F` — используй как дату каталога отчётов: `OUTPUT_DIR: review/<эта дата>/`.
- Аргументы команды (`$ARGUMENTS`) переопределяют входные параметры §0 промта
  (`--resume`, `DEPTH`, `SCOPE`, `CONCURRENCY`, `LANGUAGE`, `PROJECT_ROOT`). Пусто — бери дефолты из §0.

## Что делать

1. Открой `prompts/methodology/review-project.md` (через инструмент чтения файлов).
2. Выполни описанную там процедуру пошагово: разведка → манифест → ресёрч практик →
   поблочный анализ с доказательствами → состязательная проверка → синтез.
3. READ-ONLY на проект: пишешь **только** в `OUTPUT_DIR` (`review/<дата>/`). Не отклоняйся
   от промта — если что-то непонятно, спроси пользователя.

## Почему так

См. [METHODOLOGY.md §6](../../../METHODOLOGY.md#6-agentsmd-и-команды-помощники) — двухуровневая
архитектура команд. Промт-команда: источник правды — файл в `prompts/`, а не playbook.
Только ручной запуск (`disable-model-invocation`) — у аудита большой объём работы, его
запускают осознанно.

## Связки

- [prompts/methodology/review-project.md](../../../prompts/methodology/review-project.md) — источник правды (сам промт)
- [prompts/INDEX.md](../../../prompts/INDEX.md) — каталог библиотеки промптов
- [AGENTS.md](../../../AGENTS.md) — §6.2 промт-команды
