### Changed

- **Каркас методологии поднят с 0.17.0 до 0.19.0** (`METHODOLOGY_VERSION`) — вдогонку к апгрейду 0.8.0 → 0.17.0 в той же ветке, в main уходят одним PR. Принесены субагент `critic` (гейт G3 в изолированном контексте) и реестр прогонов гейтов `scripts/gate-ledger.sh` с pre-commit-хуком (активен только при `autonomous_mode: enabled`); исправлен SIGPIPE, из-за которого Stop hook в autonomous mode молча выходил с нулём.
- **Принцип «граница проекта» в `security/dangerous-commands.md`.** Внутри проекта (файлы, локальный git, скрипты, зависимости из lock-файла) AI работает без подтверждений; `ask` — только для выхода за границу: `git push` (и `--force-with-lease` в свою ветку), публикации, релизы, глобальные и системные установки, docker, kubectl, terraform. Из `ask` убраны `rm`, `rmdir`, `git reset`, `git rebase`, `git merge`, `git tag`, `git checkout --`, `npm install`, `pip install`. Появилась категория `allow` → `permissions.allow`: локальные git-операции, скрипты методологии и команды стека (`npm ci`, тесты, линт, типы, формат, сборка).

### Preserved

- Кастом проекта сохранён трёхсторонним слиянием: хуки стека в `.pre-commit-config.yaml`, записи Node + TypeScript в `.gitignore`, формулировка про GitLab Flow в `README.md`, удалённый блок `_hooks_example` в `.claude/templates/settings.local.json.example`, заполненные разделы `AGENTS.md`.
