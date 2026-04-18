# Civitas

> Eine lokal laufende, emergente Stadtsimulation, in der jeder Bewohner ein
> eigener kleiner LLM-Agent ist. Der Spieler beobachtet — und greift als
> Gott punktuell ein.

**Status:** Work in Progress — siehe `planning/ROADMAP.md`.
**Zielhardware:** Mac Studio M3 Ultra, 512 GB RAM, macOS 14+.
**Autonom gebaut von:** einem Hermes Agent (siehe `docs/adr/0001-agent-runtime.md`).

---

## Für den Agenten

Wenn du ein Agent bist und dies liest: **öffne zuerst `AGENT.md`** und
folge den Verweisen. Dieses README ist für menschliche Besucher.

## Für Menschen

### Was ist Civitas?

Civitas ist eine Sandbox-Simulation im Geist von *Dwarf Fortress* und
*RimWorld*, aber jeder der ~40 Bewohner denkt mit einem eigenen LLM-Call
pro relevantem Tick. Du kannst jedem NPC über die Schulter schauen, seine
Gedanken lesen, seine Stimme hören, sein Portrait sehen. Und du kannst
eingreifen: Segen, Bauwerke, Plagen, Dekrete. *Black-&-White* trifft auf
*The Sims* trifft auf *Smallville-Agenten*.

Vier Szenen, die Civitas ausmachen, findest du in `docs/VISION.md`.

### Schnellstart (wenn das Projekt grün ist)

```bash
# 1. Container-Infrastruktur (Postgres, Redis, Qdrant, NATS)
./infrastructure/scripts/up.sh

# 2. Native ML-Services (LLMs, Draw Things, ACE-Step, CosyVoice)
./infrastructure/scripts/launch.sh

# 3. Python-Services und Frontend
make install
make dev
```

Danach Browser auf `http://localhost:5173`.

### Was läuft wo?

```
┌─────────────────────────────────────────┐
│   NATIVE auf macOS (brauchen Metal-GPU) │
├─────────────────────────────────────────┤
│   mlx_lm.server     :8080  LLM-Tiers    │
│   Draw Things       :7860  Bildgen      │
│   ACE-Step          :7861  Musik        │
│   CosyVoice         :7862  TTS          │
└─────────────────────────────────────────┘
            ▲  HTTP via host.docker.internal
            │
┌───────────┴─────────────────────────────┐
│   IN OrbStack-Containern (CPU-only ok)  │
├─────────────────────────────────────────┤
│   Postgres   Redis   Qdrant    NATS     │
│   Simworld   Gateway Chronicler ...     │
└─────────────────────────────────────────┘
```

Warum diese Aufteilung? Weil Container auf macOS keinen Metal-Zugriff
bekommen — ML-Services liefen in Containern 3–5× langsamer. Details:
`docs/adr/0002-native-ml-runtime.md`.

### Verzeichnisstruktur

```
civitas/
├── AGENT.md                    # Briefing für den Agent
├── README.md                   # dieses Dokument
├── Makefile                    # alle Dev-Aufgaben
├── pyproject.toml              # uv workspace root
├── docs/                       # Architektur, Vision, ADRs
│   ├── VISION.md
│   ├── ARCHITECTURE.md
│   ├── STACK.md
│   ├── MODELS.md
│   └── adr/
├── planning/
│   ├── ROADMAP.md              # Meilensteine M0–M7
│   ├── PROGRESS.md             # Arbeitstagebuch
│   └── tickets/                # atomic work units
├── services/                   # Python-Services
│   ├── common/                 # geteilte Types, Events, Config
│   ├── simworld/               # ECS-Kern
│   ├── chronicler/             # Narrativ-Service
│   ├── godmode/                # Spielereingriffe
│   ├── portraitist/            # Bildgen-Adapter
│   ├── composer/               # Musik-Adapter
│   ├── voicewright/            # TTS-Adapter
│   ├── observer/               # Inspektion/Readonly
│   └── gateway/                # Node/Fastify-Gateway
├── frontend/                   # React + PixiJS (kommt in M1)
├── infrastructure/
│   ├── compose/                # docker-compose.yml
│   └── scripts/                # up.sh, down.sh, launch.sh
└── data/                       # generierte Assets, Saves (gitignored)
```

### Entwicklung

Alle Arbeit läuft über Tickets unter `planning/tickets/`. Wenn du
beitragen willst (oder ein Agent dich gebeten hat, ein Ticket anzuschauen):

1. Lies das Ticket
2. Prüfe die Abhängigkeiten oben im Ticket
3. Implementiere, sodass alle Akzeptanzkriterien erfüllt sind
4. `make ci` muss grün sein
5. Trage deine Arbeit in `planning/PROGRESS.md` ein

### Lizenz

(wird im ersten Release festgelegt — wahrscheinlich MIT oder AGPL)

### Kontakt

Projektinhaber: Till, Flensburg.