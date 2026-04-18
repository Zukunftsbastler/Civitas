# STACK.md — Tooling-Entscheidungen

> Warum wir was nutzen — und was nicht. Kurz und direkt.

---

## Grundprinzip: Zwei Welten sauber trennen

```
┌───────────────────────────────────────────────────────────┐
│  NATIVE macOS-Prozesse (brauchen Metal/GPU)                │
│  ─────────────────────────────────────────                 │
│  mlx_lm.server   Draw Things   ACE-Step   CosyVoice        │
│  ├─ Port 8080    ├─ Port 7860  ├─ 7861    ├─ 7862          │
│  └─ OpenAI-API   └─ gRPC/HTTP  └─ REST    └─ REST          │
└─────────────────────────┬─────────────────────────────────┘
                          │ HTTP / gRPC
                          │ via host.docker.internal
┌─────────────────────────┴─────────────────────────────────┐
│  CONTAINERISIERT via OrbStack (CPU-only ist hier ok)       │
│  ─────────────────────────────────────────                 │
│  PostgreSQL    Redis    Qdrant    NATS     Observability   │
│  Gateway       Sim-Core Chronicler Composer Portraitist    │
│  (alles als Python-/Node-Services)                         │
└───────────────────────────────────────────────────────────┘
```

**Regel:** Wenn ein Service ein neuronales Netz ausführt, läuft er nativ.
Alles andere gehört in OrbStack.

---

## Entwickler-Werkzeuge

### Agent-Runtime: **Hermes Agent**

Gewählt, **nicht** OpenClaw. Begründung:

- Hermes hat ein ausgereiftes Ticket/Skill-System mit Self-Improvement-Loop
  ("execute → evaluate → extract skill → retrieve") — genau das, was ein
  mehrwöchiges Projekt braucht.
- Sechs Terminal-Backends (local, Docker, SSH, Daytona, Singularity, Modal).
  Wir nutzen `local`, weil alles auf dem Mac läuft.
- Model-agnostisch: Entwicklung läuft gegen Claude Opus 4.6 via Anthropic-API,
  zum Refactoring können wir auf DeepSeek-R1 o.ä. wechseln.
- OpenClaw hatte im März 2026 ca. 138 CVEs in 63 Tagen — für ein lang-
  laufendes Projekt mit lokalem File- und Shell-Zugriff zu riskant.

**Optional:** SwarmClaw als Orchestrator-Layer, wenn wir später parallele
Subagenten brauchen (z.B. einer baut das Frontend, einer die Sim-Engine).
Nicht in Milestone 1.

### Code-Ausführung: **Hermes mit `local`-Backend**

Direkt auf dem Mac, nicht in Container. Grund: Dev-Loop-Geschwindigkeit.
Die Produktions-Simulation läuft später in einer klar definierten
Python-Venv (`civitas-runtime`), unabhängig von der Dev-Venv
(`civitas-dev`).

### Persistentes Memory für den Agent: **ClawMem**

Open-Source, lokal, SQLite-basiert, integriert sich als
Hermes-MemoryProvider-Plugin. Dann bleibt Projekt-Kontext über
Sessions erhalten (Entscheidungen, Handoffs, stale notes).

### IDE: **neutral** — der Agent arbeitet in `cwd`, der Nutzer kann
beliebige IDEs/Editoren nutzen. Empfehlung: VS Code mit dem
Hermes-Plugin (falls vorhanden) oder einfach terminal.

---

## Simulations-Kern: **Python 3.12 + esper ECS**

- **esper** ist das meistgenutzte Python-ECS, klein, schnell, aktiv
  gepflegt. Ca. 500 KB, keine Abhängigkeiten außer stdlib.
- Alternative wäre **WECS** (mehr Features, größer) — für uns overkill.
- **Rust/Bevy** wäre objektiv schneller, aber Python reicht bei 40–200
  Bewohnern locker, und die LLM-Calls sind ohnehin der Flaschenhals.

### Tick-Loop

Fest: **1 Tick = 1 Spielminute = 100 ms Wallclock** (konfigurierbar).
Systems laufen in fester Reihenfolge pro Tick:

1. `TimeSystem` — Uhr weiterstellen, Tag/Nacht
2. `NeedsSystem` — Hunger/Müdigkeit erhöhen
3. `PerceptionSystem` — was sieht jeder Bewohner?
4. `CognitionSystem` — LLM-Calls (nur für ausgewählte Bewohner!)
5. `ActionSystem` — Bewegung, Interaktion
6. `RelationshipSystem` — Beziehungen updaten
7. `ChroniclerSystem` — narrative Events sammeln
8. `PersistenceSystem` — Snapshot alle N Ticks

---

## Services und Protokolle

### Gateway-Service (`services/gateway`)

**Node.js + Fastify**. Spricht:
- REST für REST-Clients (Test-Scripts)
- WebSockets für das Spectator-Frontend
- Forwarded Ports zu den nativen ML-Backends

### Simulation-Core (`services/simworld`)

**Python 3.12 + esper + FastAPI**. Hält den ECS-State. Events gehen über
NATS (JetStream) an alle anderen Services.

### Chronicler, Composer, Portraitist, Voicewright, Observer

Alles **Python 3.12 + FastAPI**-Services. Jeder ist klein (eine Sache
richtig machen). Kommunikation via NATS.

### Frontend (`services/frontend`)

**TypeScript + React + Vite**. 2D-Rendering mit **PixiJS** (WebGL) für
die Karte, normale React-Components für Panels und Chronik. Keine 3D-
Engine — bewusste Entscheidung für Fokus auf Sim, nicht auf Grafik.

---

## Datenbanken

| Zweck                              | Wahl                           |
|------------------------------------|--------------------------------|
| Relationale Daten (NPCs, Events)   | **PostgreSQL 16** (container)  |
| Vektor-Memory pro NPC              | **Qdrant** (container)         |
| Pub/Sub + Event-Streaming          | **NATS JetStream** (container) |
| Session-Cache, Tick-Locks          | **Redis 7** (container)        |

Alle über OrbStack laufen, alle per `docker compose up` hochgefahren.

### Warum nicht alles in Postgres (pgvector)?

Könnten wir — aber die NPCs schreiben *viel* ins Memory (jeder Tick
potentiell ein Embedding). Qdrant ist dafür optimiert und entlastet
Postgres. Im Milestone 1 können wir zu Beginn alles in Postgres +
pgvector packen und später migrieren, falls Skalierung nötig.

---

## Observability

- **Structured Logs:** jedes Service schreibt JSON-Logs nach stdout,
  Docker/OrbStack sammelt sie. `pino` (Node) und `structlog` (Python).
- **LLM-Decision-Log:** separates Log pro Bewohner-Entscheidung. Landet
  in Postgres (`cognition_log`-Tabelle) **und** ins Observer-Dashboard.
  Enthält: NPC-ID, Tick, Prompt (volltext), Antwort, Modell, Latenz,
  Tokens, Stakes.
- **Metriken:** Prometheus-kompatibler `/metrics`-Endpoint pro Service.
- **Traces:** vorerst nicht. Milestone 3, falls nötig.

---

## Persistenz und Saves

Der ECS-State wird alle 600 Ticks (= 10 In-Game-Stunden) als **Snapshot**
in Postgres serialisiert. Zusätzlich werden alle Events in den Event-
Log geschrieben, sodass wir Replay machen können.

Snapshots sind JSON + Blob-Referenzen für generierte Assets (Bilder,
Audio). Saves sind portabel — ein Save ist eine `.civitas`-Datei
(ein Zip mit Snapshot + Assets + Chronik).

---

## Was wir explizit NICHT nutzen

- **Unity / Unreal** — viel zu schwer für ein 2D-Projekt, Lizenzfragen,
  Agent hat Schwierigkeiten damit.
- **Godot** — wäre machbar, aber Python ist für den Sim-Kern einfacher,
  und das Frontend ist eh Web.
- **LangChain / LangGraph** — zu schwerfällig. Wir brauchen präzise
  Prompts, kleine Memory-Strukturen, direkten Modell-Zugriff. Selbst
  gebaut in ca. 300 LoC.
- **Bun / Deno** für Gateway — Node-Ökosystem ist stabiler für WebSockets
  + Fastify.
- **MongoDB** — relationale Beziehungen zwischen Bewohnern sind zentral,
  Postgres passt besser.