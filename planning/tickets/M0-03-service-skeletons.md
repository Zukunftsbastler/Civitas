# M0-03: Service-Skeletons mit /healthz

**Milestone:** 0 — Fundament
**Dependency:** M0-02
**Schätzung:** 1 Arbeitstag
**Status:** offen

---

## Ziel

Drei Services antworten auf `/healthz`:
- `simworld` (FastAPI, Port 8001)
- `observer` (FastAPI, Port 8003)
- `gateway` (Node/Fastify, Port 3000) — leitet `/api/*` an simworld weiter

Damit ist der End-to-End-Pfad `Client → Gateway → Simworld` nachweisbar.

## Kontext

M0 braucht keinen echten Code — nur das Gerüst, das `make dev` hochfährt
und auf Pings antwortet. Simulation, LLMs, Datenbank-Schemas kommen ab M1.

Gateway ist bewusst in Node/Fastify (nicht Python), weil es WebSocket-
Fanout, Auth-Middleware und statisches Frontend-Serving braucht — das ist
in Fastify einfacher als in FastAPI.

## Akzeptanzkriterien

- [ ] `simworld` startet mit `uvicorn civitas_simworld.app:app --port 8001`
  - [ ] `GET /healthz` → `{"status": "ok", "service": "simworld"}`
  - [ ] `GET /ping` → `"pong"`
- [ ] `observer` startet mit `uvicorn civitas_observer.app:app --port 8003`
  - [ ] `GET /healthz` → `{"status": "ok", "service": "observer"}`
- [ ] `gateway` startet mit `node dist/server.js` (oder `tsx src/server.ts`)
  - [ ] `GET /healthz` → `{"status": "ok", "service": "gateway"}`
  - [ ] `GET /api/ping` → proxied an simworld, antwortet `"pong"`
- [ ] `make ci` bleibt grün (neue Python-Dateien bestehen ruff + mypy)
- [ ] Smoke-Test für jede `/healthz`-Route (pytest für Python, jest für Node)

## Implementierungshinweise

- Python-Services: `app.py` in `civitas_<name>/`, kein Router-Split nötig.
- FastAPI Lifespan statt `@app.on_event` (deprecated).
- Gateway: TypeScript, `@fastify/http-proxy` für Forwarding.
- Ports: `simworld=8001`, `chronicler=8002`, `observer=8003`, `godmode=8004`,
  `portraitist=8005`, `composer=8006`, `voicewright=8007`, `gateway=3000`.

## Test-Plan

```bash
# Python Services
curl http://localhost:8001/healthz  # → {"status":"ok","service":"simworld"}
curl http://localhost:8001/ping     # → "pong"
curl http://localhost:8003/healthz  # → {"status":"ok","service":"observer"}

# Gateway Proxy
curl http://localhost:3000/healthz     # → {"status":"ok","service":"gateway"}
curl http://localhost:3000/api/ping    # → "pong"
```

## Nicht Teil des Tickets

- Keine echten Datenbankverbindungen
- Keine NATS-Anbindung
- Keine Authentifizierung
- Kein Frontend-UI (kommt in M0-06)
