# M0-04: Alembic-Migrations-Setup

**Milestone:** 0 — Fundament
**Dependency:** M0-03
**Schätzung:** 0.5 Arbeitstage
**Status:** offen

---

## Ziel

Alembic-Setup für `simworld` und `chronicler` einrichten. Initiale
leere Migration anlegen. `make db-upgrade` wendet alle Migrationen an.

## Kontext

In M1 kommen die ersten echten Schemas (Residents, World-State).
Alembic soll von Anfang an konfiguriert sein, damit Migrations später
reibungslos dazukommen. Jeder Service hat eine eigene Alembic-History
in seiner eigenen Postgres-Schema.

## Akzeptanzkriterien

- [ ] `services/simworld/alembic.ini` und `services/simworld/alembic/`
      vorhanden
- [ ] `services/chronicler/alembic.ini` und `services/chronicler/alembic/`
      vorhanden
- [ ] Jeder Service nutzt sein eigenes Postgres-Schema (z.B. `simworld`,
      `chronicler`) — kein Schema-Clash
- [ ] `make db-upgrade` führt `alembic upgrade head` für alle Services aus
- [ ] Initiale leere Migration existiert (beweist, dass Alembic konfiguriert ist)
- [ ] `make ci` bleibt grün

## Implementierungshinweise

- Alembic async setup mit `asyncpg` (kein sync driver).
- `env.py` liest DSN aus `BaseServiceSettings`.
- Postgres-Schemas: `SET search_path TO simworld` via `include_schemas=True`
  oder `schema=` in MetaData.

## Test-Plan

```bash
make db-upgrade
# Keine Fehler, "Running upgrade -> <hash>, initial migration" in Output
psql civitas -c '\dn'  # → simworld und chronicler Schemas sichtbar
```

## Nicht Teil des Tickets

- Keine echten Tabellen-Definitionen (kommen in M1)
- Kein godmode/observer/portraitist/composer/voicewright — diese haben
  ggf. eigene Schemas, aber das ist M1-Scope
