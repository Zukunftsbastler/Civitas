# M0-01: Docker Compose Fundament

**Milestone:** 0 — Fundament
**Dependency:** keine
**Schätzung:** 1 Arbeitstag
**Status:** offen

---

## Ziel

Eine `docker-compose.yml` (OrbStack-kompatibel) hochziehen, die
Postgres, Redis, Qdrant und NATS JetStream bereitstellt. Services
sollen mit sinnvollen Default-Credentials laufen (nur lokal, keine
Secrets). Außerdem ein `infrastructure/scripts/up.sh`, das alles
hochfährt und auf Gesundheit prüft.

## Kontext

- OrbStack läuft bereits auf dem Mac Studio, kein Docker-Desktop.
- Wir wollen **keine** GPU-Beschleunigung in Containern (CPU-only ist
  hier absichtlich ok, siehe `docs/STACK.md`).
- Services sind über eine Docker-Bridge-Netzwerk erreichbar, nativ
  laufende ML-Services sprechen über `host.docker.internal`.

## Akzeptanzkriterien

- [ ] `docker-compose.yml` existiert unter `infrastructure/compose/`
- [ ] Folgende Services sind definiert und laufen:
  - [ ] `postgres` (Image `postgres:16-alpine`, Port 5432)
  - [ ] `redis` (Image `redis:7-alpine`, Port 6379)
  - [ ] `qdrant` (Image `qdrant/qdrant:latest`, Port 6333/6334)
  - [ ] `nats` (Image `nats:2.10-alpine`, Port 4222, JetStream aktiv)
- [ ] Jeder Service hat Healthcheck definiert
- [ ] Volumes sind benannt (keine Bind-Mounts für Daten), damit Daten
      persistieren zwischen Neustarts
- [ ] `infrastructure/scripts/up.sh` startet alle Services und pollt
      Healthchecks bis alle grün
- [ ] `infrastructure/scripts/down.sh` stoppt alles sauber
- [ ] Das README erklärt in maximal 3 Shell-Befehlen, wie die Infra
      hochgefahren wird
- [ ] Keine Credentials im Code — `.env.example` mit Defaults, echte
      `.env` in `.gitignore`

## Implementierungshinweise

- NATS JetStream braucht die Flags `-js -sd /data` — prüfen, dass das
  Volume `nats_data` darauf gemountet ist.
- Postgres: eine initiale Datenbank `civitas` anlegen, User `civitas`
  mit zufälligem Dev-Passwort (in `.env`).
- Qdrant hat zwei Ports: 6333 (HTTP), 6334 (gRPC). Beide exposen.
- OrbStack mag aggressive Healthchecks — `interval: 5s, retries: 10`
  reicht.

## Test-Plan

- `docker compose ps` zeigt alle Services als `healthy`
- `psql -h localhost -U civitas -d civitas -c 'SELECT 1'` liefert `1`
- `redis-cli -h localhost PING` liefert `PONG`
- `curl http://localhost:6333/healthz` liefert 200
- `nats-cli server check connection --server nats://localhost:4222`
  liefert OK
- `./up.sh && ./down.sh && ./up.sh` funktioniert (idempotent)

## Nicht Teil des Tickets

- Kein Anwendungs-Code (weder Python noch Node)
- Keine Services-Namespaces in Postgres (kommen in M0-02)
- Keine NATS-Streams oder Subjects konfiguriert (kommt in M0-05)