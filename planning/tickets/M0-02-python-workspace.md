# M0-02: Python-Workspace und Tooling

**Milestone:** 0 — Fundament
**Dependency:** M0-01
**Schätzung:** 0.5 Arbeitstage
**Status:** offen

---

## Ziel

Das Python-Workspace-Layout für alle Simulations- und Service-Pakete
festlegen. Tooling einrichten (uv, ruff, mypy, pytest). Ein
gemeinsames "common"-Paket für geteilte Typen und Events. Am Ende
läuft `make ci` grün, auch wenn die Services noch leer sind.

## Kontext

- Wir nutzen **uv** (nicht Poetry, nicht pip), weil es 10-100x schneller
  ist und mit Monorepo-Workspaces gut umgeht.
- Python 3.12 ist Pflicht — schon wegen `TypeAlias`-Syntax und
  verbesserter `asyncio`.
- Alle Services sind kleine eigene Pakete unter `services/<name>`,
  aber teilen sich ein Workspace und eine Lockfile.

## Akzeptanzkriterien

- [ ] `pyproject.toml` im Root mit `[tool.uv.workspace]`-Config
- [ ] Jedes Service-Verzeichnis (`simworld`, `chronicler`, `godmode`,
      `portraitist`, `composer`, `voicewright`, `observer`) hat eine
      eigene `pyproject.toml`
- [ ] Ein gemeinsames Paket `services/common` mit:
  - [ ] `events.py` — Pydantic-Modelle aller NATS-Events (Auswahl ok,
        kann in späteren Tickets erweitert werden)
  - [ ] `config.py` — Base-Konfigurations-Loader (Pydantic-Settings)
  - [ ] `logging.py` — structlog-Setup
- [ ] Root-Level `Makefile` mit Zielen:
  - [ ] `make install` (uv sync)
  - [ ] `make lint` (ruff check + format --check)
  - [ ] `make typecheck` (mypy)
  - [ ] `make test` (pytest)
  - [ ] `make ci` = lint + typecheck + test
- [ ] Ein Minimal-Test pro Service (`test_smoke.py` importiert das
      Paket), damit pytest nicht leer läuft
- [ ] `.gitignore`, `.pre-commit-config.yaml`, `ruff.toml`, `mypy.ini`
      im Root

## Implementierungshinweise

- **uv workspace:** mit `[tool.uv.workspace] members = ["services/*"]`
  reicht das.
- **Pydantic v2** für alle Models, nicht v1.
- **ruff.toml:** target-version "py312", line-length 100, viele Rules
  aktiviert (E, F, I, N, UP, B, C4, ANN, PL — siehe Ruff-Docs).
- **mypy:** `strict = True` — macht später weniger Ärger.
- **structlog:** JSON-Output in Prod, "console" in Dev (via ENV
  `CIVITAS_LOG_FORMAT`).

## Test-Plan

- `uv sync` läuft durch
- `make ci` ist grün
- Ein Developer kann mit `uv run pytest services/simworld/tests/`
  einen einzelnen Service testen
- `uv run python -c "from civitas_common.events import EventBase"`
  importiert den gemeinsamen Event-Base

## Nicht Teil des Tickets

- Kein Service-spezifischer Code (nur Skeleton-Imports)
- Keine Alembic-Setups (kommt in M0-04)
- Keine NATS-Client-Implementierungen (kommt in M0-05)