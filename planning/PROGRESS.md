# PROGRESS.md — Arbeitstagebuch des Agenten

> Jedes Ticket, das der Agent abschließt, bekommt hier einen kurzen
> Eintrag. Dient als Gedächtnis zwischen Sessions und als Basis für
> das Hermes-Skill-Extraction.

**Format pro Eintrag:**
```
## YYYY-MM-DD — MX-NN: Kurztitel

**Status:** done | partial | blocked
**Commit:** <hash>

### Was ich gemacht habe
- Stichpunkt 1
- Stichpunkt 2

### Was überraschend war
- (weggelassen, wenn nichts)

### Was ich gelernt habe (→ Skill-Kandidat?)
- ...

### Offene Folge-Tickets
- MX-MM: ...
```

---

<!-- ANFANG DER EINTRÄGE — Einträge chronologisch, neuester oben -->

## 2026-04-20 — Flensburg-Seed (Pre-M1)

**Status:** done
**Commit:** (ausstehend)

### Was ich gemacht habe
- `data/seeds/flensburg/city.yaml` — Stadtmetadaten, aktuelle Spannungen, Wirtschaft
- `data/seeds/flensburg/districts.yaml` — 9 Flensburger Stadtteile mit Tile-Typen
- `data/seeds/flensburg/locations.yaml` — 16 Schlüsselorte (Rathaus, KBA, Förde-Ufer, ...)
- `data/seeds/flensburg/public_figures.yaml` — 7 reale öffentliche Personen:
  - Dr. Fabian Geyer (OB, parteilos)
  - Henning Brüggemann (Kämmerer)
  - Martin Lorenzen (SSW-Fraktionsvorsitzender)
  - Prof. Dr. Christiane Hipp (EUF-Präsidentin)
  - Richard Damm (KBA-Präsident)
  - Michael Seip (Flensburger Brauerei GF)
  - Simone Lange (ex-OB, SPD)
- `data/seeds/flensburg/archetypes.yaml` — 12 Flensburg-spezifische NPC-Archetypen
- `services/simworld/civitas_simworld/seed.py` — Pydantic-Modelle + `load_flensburg_seed()`

### Was überraschend war
- Flensburg hat einen erstaunlich reichen Fundus an Spannungsfeldern:
  dänische Minderheit, Hafen-Ost, KBA als Bundesbehörde, Rum-Geschichte.
- Simone Lange ist national bekannt (SPD-Vorsitz-Kandidatin 2018), macht sie
  zu einer politisch interessanten Opposition im Spiel.

### Offene Folge-Tickets
- M1: ECS laden der Seed-Daten beim Weltstart
- M1: Prozedurale Namens- und Hintergrundgenerierung für Archetyp-NPCs
- Eventuell weitere Public Figures recherchieren (Kunstszene, Kirche, Gewerkschaft)

---

## 2026-04-20 — M0-03: FastAPI- und Gateway-Skeletons

**Status:** partial (Dateien bereit, nicht auf Zielmaschine ausgeführt)
**Commit:** (ausstehend)

### Was ich gemacht habe
- `civitas_simworld/app.py` mit `/healthz` und `/ping`
- `civitas_observer/app.py` mit `/healthz`
- Tests (`test_healthz.py`) für beide Services
- `services/gateway/` — Fastify-App mit `/healthz`, `/api/*`-Proxy und `public/debug.html`
- Makefile um `install-gateway`, `nats-setup`, `test-e2e` erweitert
- `make dev` startet simworld + observer + gateway

### Offene Folge-Tickets
- M0-04: Alembic-Setup für simworld und chronicler
- M0-05: NATS JetStream-Streams einrichten
- M0-06: E2E-Smoke-Test und Debug-Seite (teilweise in M0-03 vorbereitet)

---

## 2026-04-20 — Strukturreorganisation (Pre-M0-01/M0-02)

**Status:** done
**Commit:** (ausstehend)

### Was ich gemacht habe
- Alle Dateien in die richtigen Verzeichnisse verschoben (git mv):
  - `M0-0*.md`, `_TEMPLATE.md` → `planning/tickets/`
  - `0001-*.md`, `0002-*.md` → `docs/adr/`
  - `docker-compose.yml` → `infrastructure/compose/`
  - `up/down/launch/stop.sh` → `infrastructure/scripts/`
  - `civitas_common`-Package → `services/common/civitas_common/`
  - `test_smoke.py` → `services/common/tests/`
- 7 Service-Skeletons angelegt: simworld, chronicler, godmode, portraitist,
  composer, voicewright, observer (je pyproject.toml + __init__.py + smoke-test)
- `.env.example` vollständig befüllt
- `.pre-commit-config.yaml` erstellt (ruff + pre-commit-hooks)
- `_PROJECT_ROOT` in `config.py` von parents[4] auf parents[3] korrigiert
- `Skript`-Artefakt gelöscht

### Was überraschend war
- `infrastructure/services/common/` enthielt den civitas_common-Code, aber
  ohne `civitas_common/`-Unterverzeichnis — `__init__.py` lag fälschlicherweise
  im Repo-Root.

### Offene Folge-Tickets
- M0-01: Docker Compose auf Zielmaschine ausführen und verifizieren
- M0-02: `uv sync && make ci` auf Zielmaschine grün machen