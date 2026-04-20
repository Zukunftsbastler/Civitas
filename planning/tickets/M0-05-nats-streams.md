# M0-05: NATS JetStream-Streams einrichten

**Milestone:** 0 — Fundament
**Dependency:** M0-01
**Schätzung:** 0.5 Arbeitstage
**Status:** offen

---

## Ziel

NATS JetStream-Streams und Consumer für alle Event-Kategorien anlegen.
Ein Python-Hilfsskript richtet die Streams idempotent ein (create-or-update).

## Kontext

NATS JetStream braucht vorab definierte Streams, damit Events nicht
verloren gehen, wenn der Consumer offline ist. Die Subject-Konvention
steht bereits in `civitas_common/events.py`:
`civitas.<context>.<event_name>`

## Akzeptanzkriterien

- [ ] `infrastructure/scripts/setup_nats.py` legt folgende Streams an:
  - [ ] `CIVITAS_SIMWORLD` — subjects: `civitas.simworld.>`
  - [ ] `CIVITAS_GODMODE` — subjects: `civitas.godmode.>`
  - [ ] `CIVITAS_CHRONICLER` — subjects: `civitas.chronicler.>`
  - [ ] `CIVITAS_ASSETS` — subjects: `civitas.portraitist.>`,
        `civitas.composer.>`, `civitas.voicewright.>`
- [ ] Script ist idempotent (zweimal ausführen = kein Fehler)
- [ ] `make nats-setup` ruft das Script auf
- [ ] Retention: `WorkQueue` für godmode-Events (processed-once),
      `Limits` für alle anderen (history: 10000)
- [ ] Integration-Test: Event publishen → Consumer empfängt es

## Implementierungshinweise

- `nats-py` async API: `js.add_stream(StreamConfig(...))`.
- Timeout: `max_age = 7 * 24 * 3600 * 1e9` Nanoseconds (7 Tage).
- Integration-Test mit `@pytest.mark.integration`.

## Test-Plan

```bash
make nats-setup
nats stream list  # → 4 Streams sichtbar
uv run pytest -m integration services/common/tests/test_nats_integration.py
```

## Nicht Teil des Tickets

- Keine Consumer-Definitionen (kommen mit den jeweiligen Services)
- Keine NATS-Key/Value-Stores (kommt mit Memory in M2)
