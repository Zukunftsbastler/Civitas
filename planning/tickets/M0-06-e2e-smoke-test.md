# M0-06: End-to-End-Smoke-Test und Debug-Seite

**Milestone:** 0 — Fundament
**Dependency:** M0-03, M0-04, M0-05
**Schätzung:** 0.5 Arbeitstage
**Status:** offen

---

## Ziel

M0 ist fertig, wenn ein automatisierter Test den vollen Pfad
`Browser (Debug-Seite) → Gateway → Simworld → "pong"` nachweist.
Außerdem eine minimale Debug-HTML-Seite, die alle Healthchecks anzeigt.

## Kontext

Das ist die Definition of Done für M0. Nach diesem Ticket kann M1
beginnen. Kein richtiges Frontend — nur genug, um zu sehen, dass
alles zusammenhängt.

## Akzeptanzkriterien

- [ ] `services/gateway/public/debug.html` — einfache HTML-Seite, die
      per `fetch` alle `/healthz`-Endpunkte abfragt und Status anzeigt
- [ ] Gateway serviert `public/` als statische Dateien unter `/`
- [ ] `tests/e2e/test_m0_smoke.py` (pytest, `@pytest.mark.integration`):
  - [ ] Alle vier Docker-Container sind `healthy`
  - [ ] `GET gateway:3000/healthz` → 200
  - [ ] `GET gateway:3000/api/ping` → `"pong"` (via simworld-Proxy)
  - [ ] `GET simworld:8001/healthz` → 200
  - [ ] `GET observer:8003/healthz` → 200
- [ ] `make test-e2e` führt den Test aus (benötigt laufende Infra)
- [ ] `make ci` bleibt grün (E2E-Tests sind hinter `@pytest.mark.integration`)

## Implementierungshinweise

- Debug-Seite: reines HTML + inline JS, kein Build-Step nötig.
- pytest-httpx oder direkt `httpx` für die HTTP-Assertions.
- `conftest.py` mit `@pytest.fixture` für Gateway-Base-URL aus ENV.

## Test-Plan

```bash
make up          # Container starten
make dev         # Services starten
make test-e2e    # E2E-Test
```

Ergebnis: alle Tests grün, Browser auf http://localhost:3000 zeigt
Debug-Seite mit 4x grünem Healthcheck-Status.

## Nicht Teil des Tickets

- Kein echtes Frontend-Design (kommt in M1)
- Keine Auth
- Keine Simulation
