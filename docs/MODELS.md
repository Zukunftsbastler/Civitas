# MODELS.md — Modellauswahl und Laufzeit-Setup

> Stand: April 2026. Zielhardware: Mac Studio M3 Ultra, 512 GB Unified RAM.
> Alle Modelle laufen **nativ** auf macOS via Metal/MLX. Keine Container.

---

## Grundsatz: Unified Memory als Superkraft

512 GB Unified RAM erlauben, dass **mehrere große Modelle gleichzeitig**
geladen bleiben. Wir nutzen das: kein ständiges Aus-/Einladen, kein
Kaltstart pro Tick. Der Dispatcher hält die Referenzen, die Modelle
bleiben warm.

Auf Apple Silicon ist MLX 20–50% schneller als llama.cpp-basierte Engines,
weil es die Unified-Memory-Architektur direkt nutzt. Wir bevorzugen daher
**MLX** überall dort, wo es verfügbar ist, und fallen auf llama.cpp/GGUF
nur bei Modellen zurück, für die noch keine MLX-Portierung existiert.

---

## Tier-System für Bewohner-LLMs

Nicht jeder Bewohner braucht in jedem Tick einen teuren Call. Der
Simulations-Kern klassifiziert pro Bewohner und Tick:

| Tier     | Wann?                                                    | Modell                            | Typische Latenz |
|----------|----------------------------------------------------------|-----------------------------------|-----------------|
| heuristic | Routine-Tick, keine soziale Situation, kein Stress      | keine LLM-Inferenz, Regelcode     | <1 ms           |
| fast     | Kurze Entscheidung, niedriger Stakes                    | **Qwen3 4B** (MLX, 4-bit)         | 30–80 ms        |
| medium   | Soziale Interaktion, moralische Wahl                    | **Qwen3 14B** (MLX, 4-bit)        | 200–500 ms      |
| large    | Schlüsselmoment, Biographie-prägend                     | **Qwen3 32B** oder **Llama 3.3 70B** (MLX, 4-bit) | 1–3 s |

Der Dispatcher (`services/simworld/application/llm_dispatcher.py`)
entscheidet nach dem `Stakes`-Component eines Bewohners, welcher Tier
feuert. Budget pro Tick: standardmäßig maximal 10% der Bewohner auf
*medium*, maximal 2% auf *large*.

### Konkrete Empfehlung (stand April 2026)

- **Qwen3 4B / 14B / 32B-Instruct** (MLX-Quantisierungen aus
  `mlx-community` auf Hugging Face). Qwen3 hat starke multilinguale
  Fähigkeiten inkl. Deutsch, gutes Instruction-Following und ist als
  MLX-Port gut gepflegt.
- **Alternativ Llama 3.3 70B-Instruct** (MLX, 4-bit) für *large*, wenn
  mehr narrative Tiefe gewünscht ist. Braucht ca. 40 GB RAM.
- **Embedding-Modell für Erinnerungen:** `bge-m3` oder `nomic-embed-text-v2`
  als MLX-Port — multilingual, liefert 1024-dim Embeddings.

### Server-Backend für LLMs

**Empfehlung: `mlx_lm.server`** (offizieller Apple-Server) mit mehreren
Modellen parallel geladen, dahinter ein einfacher Router-Service, der
OpenAI-kompatibel spricht. Alternativ **LM Studio** (0.3.x+) als
bequeme GUI mit integriertem Server.

Für hohen Durchsatz mit vielen parallelen Bewohner-Calls: **vMLX**
(256 parallele Sequenzen, MLX-basiert). Für Anfang reicht `mlx_lm.server`.

---

## Bildgenerierung (Portraits, Locations, Traumbilder)

**Empfehlung: Draw Things** als Haupt-Backend für Bildgenerierung.

Gründe:
- Nativer Mac-App-Store-Download, komplett MLX- und Metal-FlashAttention-
  optimiert.
- SDXL, Flux.1 (Dev & Schnell), LoRAs, ControlNet, Inpainting — alles out
  of the box.
- Bietet einen lokalen HTTP-API-Endpunkt (Draw Things gRPC/HTTP Server),
  den wir aus dem `portraitist`-Service ansprechen.
- Kein Python-Dependency-Hell.

**Sekundär-Option: ComfyUI mit ComfyUI-MLX / Mflux-ComfyUI**, falls wir
komplexe Pipelines (z.B. Portrait → Inpaint-Outfit-Variation → Upscale)
als Graph definieren wollen. Die MLX-Nodes sind ca. 70% schneller beim
Laden und 35% schneller bei bereits geladenen Modellen als Standard-
PyTorch. Für Civitas im Milestone 1 noch nicht nötig — aufschieben.

### Konkrete Modellwahl

- **Portraits:** SDXL + ein LoRA für konsistenten Kunststil
  (z.B. "painterly portrait" oder "woodcut"). Fixer Seed pro NPC-ID, damit
  dieselbe Figur immer gleich aussieht.
- **Locations/Gebäude:** SDXL mit ControlNet-Depth (wenn Komplexität
  steigt) — im Milestone 1 nur Flächenillustrationen.
- **Traumbilder (Milestone 4):** Flux.1 Schnell (4-Step, schnell), weil
  Qualität hier über Konsistenz geht.

Alle generierten Bilder landen unter `data/generated/portraits/`,
`data/generated/locations/` etc., werden mit dem NPC- oder Ort-Seed
gecacht und nur bei relevanten Ereignissen (Altern, Hochzeit, Trauma)
neu generiert.

---

## Sprachsynthese (NPC-Stimmen, Chronistin)

**Empfehlung: Fun-CosyVoice 3.0 (0.5B)** als primäres TTS-System.

Gründe:
- Explizite Sprachabdeckung: 9 Sprachen inklusive **Deutsch**
  (wichtig: viele CosyVoice-Vorgänger waren primär auf Chinesisch-Englisch
  optimiert).
- Zero-Shot Voice-Cloning aus 3-5 Sekunden Referenz-Audio.
- Streaming-Synthese mit ca. 150 ms Latenz (CosyVoice 2 Architektur).
- Feine Kontrolle über Emotion und Prosodie.
- Läuft auf Apple Silicon — es gibt eine MLX-Variante und PyTorch-MPS.

**Alternative: Qwen3-TTS 1.7B** — hat eine native MLX-Portierung
(`mlx-audio`, siehe `kapi2800/qwen3-tts-apple-silicon`), unterstützt
Deutsch und ist schneller als CosyVoice. Für Civitas als **zweite
Engine** einbinden, der `voicewright`-Service kann zwischen beiden
routen.

### Stimmen-Pool

Da wir keine echten Menschen klonen wollen, arbeiten wir mit einem
Pool aus 20–30 **lizenzfreien Referenzstimmen** (z.B. aus Common Voice
oder Public-Domain-Aufnahmen). Jeder NPC bekommt zufällig eine
zugewiesen; falls die Stimme gut zum Archetyp passt (jung/alt/rau/sanft),
bleibt sie, sonst würfeln wir. Stimmen werden pro NPC-ID gecacht.

---

## Musik (Themes, Situationsmusik, Traummusik)

**Empfehlung: ACE-Step 1.5** mit MLX-Backend.

Gründe:
- Seit 2026-01-28 in Version 1.5 verfügbar, seit 2026-04-02 zusätzlich
  die XL-Variante (4B DiT) für höhere Audioqualität.
- macOS-Scripts setzen automatisch `ACESTEP_LM_BACKEND=mlx` und nutzen
  native Apple-Silicon-Beschleunigung.
- Bietet einen REST-API-Server (`start_api_server_macos.sh`), den wir
  aus dem `composer`-Service ansprechen.
- Generiert ganze Songs (10 s – 10 min), nicht nur Loops. Wir nutzen das
  im Milestone 3 für Bewohner-Themes.

### Konkrete Nutzung

- **Ambient-Loops pro Biome/Situation:** zur Startzeit vorgeneriert,
  20–40 Sekunden, geloopt. Genres: *celtic folk*, *medieval chant*,
  *maritime shanty*, *tense strings* (Krieg), *soft piano* (Trauer).
- **Bewohner-Themes:** pro NPC ein 30-Sekunden-Motiv, das bei
  Fokussierung auf den NPC angespielt wird. Wird im Background-Job
  generiert, wenn der Spieler einen NPC zum ersten Mal selektiert.
- **Chronik-Soundtrack:** wenn der Spieler die Chronik öffnet, legt der
  Composer eine ruhige Unterlegung an.
- **Ereignis-Stingers:** 5-10 s kurze Einsätze bei Dürre, Krieg, Tod —
  vorgeneriert pro Ereignistyp, nicht live.

### Budget

Ein voller Song dauert auf dem M3 Ultra etwa 15–40 Sekunden generieren
(laut Doku: <2 s auf A100, <10 s auf RTX 3090; M3 Ultra liegt zwischen
3090 und A100). Das ist Hintergrundarbeit — wir blockieren nie den
Haupt-Tick darauf.

---

## Modell-Initialisierung: Reihenfolge beim Start

Bei Kaltstart der Simulation lädt der Dispatcher in dieser Reihenfolge:

1. fast-LLM (Qwen3 4B) — pflicht, blockiert Start nicht länger als 10 s
2. Embedding-Modell — pflicht, für Memory-System
3. medium-LLM (Qwen3 14B) — pflicht
4. large-LLM (Qwen3 32B oder Llama 3.3 70B) — optional, lazy
5. Draw Things / ComfyUI — extern gestartet, Ping-Check
6. CosyVoice — extern gestartet, Ping-Check
7. ACE-Step — extern gestartet, Ping-Check

Die "externen" Services laufen als eigene native Prozesse (nicht
Container). Ein Launcher-Script (`infrastructure/scripts/launch.sh`)
startet alle in richtiger Reihenfolge und checkt Health-Endpoints.

---

## Was wir NICHT nutzen

- **Ollama für Produktion** — ok für Prototyping, aber langsamer als
  `mlx_lm.server` auf Apple Silicon.
- **LLMs über OrbStack / Docker** — keine Metal-GPU in Containern,
  3-5x langsamere CPU-Inferenz. Absolute Sackgasse.
- **Cloud-APIs (OpenAI, Anthropic) zur Laufzeit** — verstößt gegen
  Kernprinzip 4. Nur während Entwicklung via Hermes/Claude Code erlaubt.
- **Stable Diffusion 1.5** — veraltet, Qualität zu schwach für
  Portraits.
- **Tortoise TTS / Bark** — zu langsam, von CosyVoice und Qwen3-TTS
  überholt.