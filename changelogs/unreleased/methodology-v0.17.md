### Changed

- **Каркас методологии поднят с 0.8.0 до 0.17.0** (`METHODOLOGY_VERSION`) — девять релизов за один заход. Принесены 16 новых файлов, в том числе справочник [`playbooks/lifecycle.md`](../../playbooks/lifecycle.md) (классы задач XS/S/M/L, гейты G0–G6, рубрика декомпозиции G0, экспериментальный анти-эрозионный G4′, тиры моделей по ролям), шаблон эпика [`plans/epic-TEMPLATE.md`](../../plans/epic-TEMPLATE.md), команды `/dogfood`, `/adopt-project`, `/release-product`, `/review-project`, скрипты `doctor.sh`, `adopt-preflight.sh`, `check-skill-playbook-parity.sh`, `check-changelog-fragment.sh`, политика цепочки поставок `security/supply-chain.md`. Обновлено 57 отставших файлов каркаса: playbooks, скиллы, все четыре read-only агента (теперь несут тиры моделей T2/T2/T1/T3), `METHODOLOGY.md`, шаблоны планов и ADR, скрипты. Файл версии переименован `VERSION` → `METHODOLOGY_VERSION` (миграция v0.14→v0.15), принесены восемь недостающих гайдов миграции.

### Fixed

- **`AGENTS.md §0` не содержал поля `vcs_platform`** — оно появилось в методологии после 0.8.0, а без него playbooks (`/open-mr`, `/save-all`, `/full-ahead`, `/release`) не могут определить платформу хостинга. Добавлено `vcs_platform: github` по факту (`.github/workflows/`, GitHub-remote).
- **`CODEOWNERS`** ссылался на `VERSION` и не покрывал `.github/` — поправлено, владельцы проекта сохранены.
- **`docs/adr/INDEX.md`** пересобран новым `build-adr-index.py` (изменился порядок сортировки записей).

### Preserved

- Локальные наработки: команды стека `npm run build` / `typecheck` / `test:coverage` перенесены в новый `scripts/ci-push.sh` (в нём появились `CI_STRICT`, починенный semgrep-pack и jscpd-фильтры); блок `eslint` сохранён в новом `.pre-commit-config.yaml`; в `AGENTS.md` не тронуты §0 (описание полигона, `team_size`, трекер) и §1 (таблица стека); `CODEOWNERS` сохранил реальных владельцев. Их однojob'ный CI-пайплайн `gate` не заменялся: к нему добавлены только два инвариантных job'а — `validate-links` и `build-adr-index-check`.
