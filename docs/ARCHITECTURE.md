# ARCHITECTURE.md — Bounded Contexts und Datenflüsse

> Dieses Dokument ist die oberste Schicht der Architektur. Es beantwortet:
> *Wer ist für was zuständig? Wie kommunizieren die Teile?*

---

## Bounded Contexts (DDD)

Civitas zerfällt in sieben Bounded Contexts. Jeder ist ein eigener Service
mit klarer Verantwortung, eigenem Persistenz-Anteil und eigenen Events.

```
┌──────────────────────────────────────────────────────────────────────┐
│                        GATEWAY  (Node/Fastify)                       │
│              HTTP + WebSockets für Frontend + Test-Clients           │
└─────────────┬────────────────────────────────────────────────────────┘
              │
              ▼ NATS JetStream (Event Bus)
┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│  SIMWORLD    │  │  CHRONICLER  │  │  GODMODE     │  │  OBSERVER    │
│  ECS-Kern    │──▶  Narratives  │  │  Eingriffe   │  │  Inspektion  │
│  Python/esper│  │  Event-Log   │  │  verwalten   │  │  Logs/Graph  │
└──────┬───────┘  └──────────────┘  └──────┬───────┘  └──────────────┘
       │                                    │
       │                                    │
       ▼                                    │
┌──────────────┐  ┌──────────────┐  ┌──────▼───────┐
│  PORTRAITIST │  │  COMPOSER    │  │  VOICEWRIGHT │
│  Bilder-Gen  │  │  Musik-Gen   │  │  TTS         │
│  Draw Things │  │  ACE-Step    │  │  CosyVoice   │
└──────────────┘  └──────────────┘  └──────────────┘
```

---

## Context 1: **Simworld** (Simulations-Kern)

**Verantwortung:**
- Hält den gesamten ECS-State (Entities, Components, Systems)
- Führt den Tick-Loop
- Ruft LLMs für Bewohner-Cognition auf
- Persistiert Snapshots

**Kern-Entities:**
- `Resident` — ein Bewohner
- `Building` — ein Gebäude
- `Terrain` — ein Karten-Tile
- `Item` — ein verschiebbares Ding
- `LawBook` — Gesetze der Welt (ein globales Entity)
- `Weather` — Wetter (ein globales Entity)

**Kern-Components (Auswahl):**
- `Position(x, y)`
- `Needs(hunger, sleep, loneliness, fear)`
- `Personality(openness, conscientiousness, ...)` — Big 5, deterministisch
- `Biography(text, born_tick, milestones)`
- `Relationships(dict[other_id → float])`
- `MemoryRef(qdrant_collection_id)` — externer Vektorstore
- `Mood(anger, joy, grief, curiosity)`
- `Stakes(level: int)` — steuert LLM-Tier beim nächsten Tick
- `CurrentThought(text, generated_at_tick)`
- `Trauma(list of events)`
- `VoiceProfile(reference_audio_path, cached_voice_id)`
- `PortraitRef(file_path, seed)`

**Emittierte Events (an NATS):**
- `ResidentBorn`, `ResidentDied`
- `ThoughtGenerated(resident_id, text, tick)`
- `InteractionOccurred(a_id, b_id, kind)`
- `LawPassed(text)`, `BuildingErected(type, pos)`
- `DisasterStarted(kind)`, `DisasterEnded(kind)`
- `TickCompleted(tick, summary_stats)`

**Konsumierte Events (von NATS):**
- `GodmodeIntervention(kind, params)` — aus dem Godmode-Service
- `ObserverRequestsReplay(tick_from, tick_to)`

---

## Context 2: **Chronicler** (Die Erzählerin)

**Verantwortung:**
- Sammelt narrative Events aus Simworld
- Schreibt eine **Chronik** im Stil einer mittelalterlichen Historie
- Generiert Episoden-Zusammenfassungen (alle 1000 Ticks ein "Kapitel")

**Datenfluss:**
```
NATS: ResidentDied, LawPassed, DisasterStarted, ...
  │
  ▼
Chronicler-Batcher (sammelt 10–30 Events)
  │
  ▼
LLM (medium-Tier): "Schreibe einen Chronik-Eintrag zu diesen Ereignissen"
  │
  ▼
Chronik-Tabelle (Postgres) + Event "ChronicleEntryWritten"
```

**Warum separat:** die Chronistin darf sich Zeit nehmen (Latenz ok,
10 s pro Eintrag kein Problem), während Simworld weiter-tickt.

---

## Context 3: **Godmode** (Spielereingriffe)

**Verantwortung:**
- Nimmt Befehle vom Frontend entgegen (via Gateway)
- Validiert, versioniert und leitet sie als Events an Simworld weiter
- Hält die "Story" der Interventionen (damit die Chronistin sie
  thematisieren kann)

**Kategorien (MVP):**
- **Segnung:** Ernte, Fruchtbarkeit, Heilung, Inspiration
- **Bauwerk:** Tempel, Brunnen, Mauer, Denkmal, Bibliothek
- **Plage:** Dürre, Seuche, Überfall, Feuer, Flut
- **Dekret:** Gesetz (Freitextfeld), Anführer einsetzen, verbannen,
  Festtag ausrufen
- **Wunder:** Sprache eines Bewohners in den Köpfen aller anderen
  (rare, teuer, dramatisch)

**Regel:** Jede Intervention hat ein **Mana-Kosten** (nicht Geld —
"Göttliche Aufmerksamkeit"). Der Spieler regeneriert langsam. Das
verhindert Spam und gibt dem Spiel Rhythmus. Achievements docken
daran an.

---

## Context 4: **Portraitist** (Bilder)

**Verantwortung:**
- Generiert Portraits für neue NPCs
- Regeneriert bei relevanten Events (Altern, Hochzeit, Trauma)
- Generiert Gebäude-Thumbnails und später Traumbilder

**API:**
- `POST /portrait { npc_id, age, traits[], seed }` → `{ path }`
- Intern: ruft Draw Things per HTTP-API oder ComfyUI-Workflow
- Cacht in `data/generated/portraits/<npc_id>_<event>.png`

**Wichtig:** deterministisch wo möglich. `seed = hash(npc_id)` damit
bei gleicher NPC-ID das gleiche Portrait kommt.

---

## Context 5: **Composer** (Musik)

**Verantwortung:**
- Erzeugt Ambient-Tracks für Biome/Situationen (Start-Batch)
- Generiert Bewohner-Themes on demand (wenn Spieler NPC zum ersten
  Mal fokussiert)
- Erzeugt Ereignis-Stingers (Krieg, Dürre, Hochzeit, Tod)
- Baut Traummusik (Milestone 4)

**API:**
- `POST /theme { npc_id, style_tags[] }` → `{ path, duration_s }`
- Intern: ruft ACE-Step 1.5 API via REST

**Asynchron:** Komposition dauert 15–40 s. Gateway informiert Frontend
via WebSocket, wenn fertig.

---

## Context 6: **Voicewright** (TTS)

**Verantwortung:**
- Sprachausgabe für NPC-Gedanken und Chronik-Einträge
- Verwaltet Stimmenpool und NPC→Stimme-Zuordnung
- Cacht häufig gesagte Phrasen

**API:**
- `POST /speak { text, voice_id, emotion }` → `{ path, duration_ms }`
- Intern: ruft CosyVoice-3 Server

---

## Context 7: **Observer** (Inspektion)

**Verantwortung:**
- Sammelt Cognition-Logs (was hat das LLM für welchen NPC gedacht?)
- Baut den Beziehungsgraph
- Liefert Zeitreisen-Ansichten ("wie sah NPC X vor 500 Ticks aus?")
- Export-Funktion (Clips, Chronik-PDF)

**Nur-Lese-Service** — schreibt keine Events ins Simulations-State.

---

## Kommunikation

### Synchron: HTTP/REST

Nur wo Latenz egal ist und wir Rückgabewerte brauchen:
- Frontend → Gateway → Observer (z.B. "zeige mir diesen NPC")
- Godmode → Portraitist (z.B. "generiere Portrait für neuen Anführer")

### Asynchron: NATS JetStream

Alles Simulations-Relevante. Simworld *publiziert* und *konsumiert*
über dasselbe NATS-Stream-Set.

### Event-Schema

Alle Events sind JSON mit Pflichtfeldern:
```json
{
  "event_id": "uuid-v4",
  "event_type": "ResidentDied",
  "emitted_at": "2026-04-17T14:22:00.123Z",
  "sim_tick": 14872,
  "payload": { ... }
}
```

Versionierung per `event_type` — wenn wir `ResidentDied` erweitern,
wird es `ResidentDied.v2`. Alte Consumer können alte Version weiter
lesen.

---

## Persistenz-Verantwortlichkeiten

| Service      | Was persistiert es?                                 | Wo?          |
|--------------|-----------------------------------------------------|--------------|
| Simworld     | ECS-Snapshots, NPC-Memories (Embeddings)            | Postgres, Qdrant |
| Chronicler   | Chronik-Einträge, Kapitel                           | Postgres     |
| Godmode      | Interventions-Historie                              | Postgres     |
| Portraitist  | generierte Bilder (Blob) + Metadaten                | Dateisystem + Postgres |
| Composer     | generierte Audio-Files + Metadaten                  | Dateisystem + Postgres |
| Voicewright  | TTS-Cache, Stimmenpool-Mapping                      | Dateisystem + Postgres |
| Observer     | nichts eigenes — liest quer                         | -            |

---

## Typische Use-Cases als Sequenzdiagramm (Skizze)

### UC-01: Der Spieler klickt auf einen NPC

```
Frontend ──"show NPC 42"──> Gateway ──> Observer
                                         │
                                         ├── Postgres: Biografie, Beziehungen
                                         ├── Qdrant:   letzte 10 Erinnerungen
                                         ├── Postgres: Cognition-Log letzte 60 Ticks
                                         ├── Filesystem: Portrait-Pfad
                                         └── Returns: combined JSON
Frontend <── NPC-Panel-Daten
```

### UC-02: Ein Bewohner denkt einen Gedanken

```
Simworld: CognitionSystem wählt NPC 42 für LLM-Call (stakes=medium)
  │
  ├── baut Prompt aus: Personality + Needs + 5 letzten Erinnerungen
  │                    + 3 Beziehungen + aktuellem Sensor-Input
  │
  ├── ruft mlx_lm.server mit Qwen3-14B → Antwort
  │
  ├── schreibt Thought in CurrentThought-Component
  ├── schreibt Embedding in Qdrant (neue Erinnerung)
  ├── schreibt Cognition-Log nach Postgres
  │
  └── publiziert Event "ThoughtGenerated" → NATS
                                               │
                                               ├──> Chronicler (filtert nach Relevanz)
                                               ├──> Observer (loggt)
                                               └──> Gateway → Frontend
                                                    (wenn NPC gerade fokussiert ist)
```

### UC-03: Der Spieler verhängt eine Dürre

```
Frontend ──"godmode: disaster=drought, duration=30 ticks"──> Gateway
                                                               │
                                                               ▼
                                                            Godmode
                                                               │
                                                               ├── validiert (Mana-Kosten?)
                                                               ├── erzeugt Intervention-Record
                                                               └── publiziert "DisasterStarted"
                                                                       │
                                                                       ├──> Simworld
                                                                       │     └── aktiviert Drought-Component auf Terrain-Entities
                                                                       │     └── passt Weather-Component an
                                                                       │     └── erhöht Stakes für betroffene Bewohner
                                                                       │
                                                                       ├──> Chronicler (schreibt dramatischen Eintrag)
                                                                       └──> Composer  (wechselt Ambient auf "tense")
```

---

## Wichtige Nicht-Ziele der Architektur

- **Kein Microservice-Overkill.** Sieben Services sind das Maximum.
  Wir fassen lieber zusammen, als willkürlich zu splitten.
- **Kein "eventual consistency" zwischen Simworld-Kern-State.** Der
  ECS-State ist die Source of Truth. Andere Services haben nur Kopien.
- **Keine Idempotenz-Garantie für alle Events.** Wir markieren wo nötig.
  Ein doppelt erzeugtes Portrait ist ok, ein doppelt ausgeführter
  Todesfall nicht.