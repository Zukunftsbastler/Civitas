# ADR-0002: ML-Modelle laufen nativ, nicht in Containern

**Status:** Entschieden
**Datum:** 2026-04-17
**Entscheidungsträger:** Projekteigentümer

---

## Kontext

Civitas braucht zur Laufzeit mehrere neuronale Netze gleichzeitig: LLMs
(drei Größenklassen), Bildgenerierung (SDXL/Flux), TTS (CosyVoice),
Musik (ACE-Step), Embeddings. Alle sollen lokal auf dem Mac Studio M3
Ultra (512 GB RAM) laufen.

OrbStack ist als Container-Laufzeit auf dem Mac installiert. Die
naheliegende Versuchung wäre, alles als Container zu orchestrieren.

## Entscheidung

**Alle Modell-Inferenz läuft nativ auf macOS als Host-Prozess**, nicht
in Containern. OrbStack nutzen wir nur für *zustandshaltende Dienste*
(Postgres, Redis, Qdrant, NATS) und später ggf. für unsere eigenen
Python-/Node-Services.

Kommunikation zwischen Container-Services und nativen ML-Services läuft
über `host.docker.internal` (OrbStack bietet das automatisch).

## Begründung

- **Kein GPU-Passthrough für Container auf macOS.** OrbStack (und auch
  Docker Desktop) haben keinen Metal-/MPS-Zugriff. Alle Inferenz in
  Containern läuft CPU-only, was 3–5x langsamer ist als Metal und für
  Audio-/Bildgenerierung praktisch unbrauchbar.
- **MLX nutzt Unified Memory direkt.** Auf Apple Silicon ist MLX 20–50%
  schneller als llama.cpp-basierte Engines, weil keine separaten
  Memory-Pools existieren. Container würden diese Optimierung unnötig
  aufbrechen.
- **512 GB Unified Memory sind ein echtes Asset.** Wir können mehrere
  große Modelle parallel laden und warmhalten — das ist der Grund,
  diese Hardware zu kaufen. In Containern ginge das verloren.
- **Die Tools sind so gedacht:** Draw Things ist eine native Mac-App,
  ACE-Step hat explizite macOS-Launch-Scripts (`start_api_server_macos.sh`)
  mit MLX-Backend, `mlx_lm.server` ist von Apple selbst.

## Konsequenzen

### Positiv
- Maximale Performance der Modelle.
- Einfacheres Debugging (nativer Python-Prozess statt in einer VM in
  einem Container).
- Keine Container-Image-Größen-Probleme (SDXL + Flux + LLMs wären
  zusammen >100 GB Images).

### Negativ
- Weniger Portabilität. Wenn das Projekt mal auf einem Linux-Server
  laufen soll (CUDA-GPU), muss ein separater Pfad gebaut werden. Das
  ist bewusst Scope-out für Civitas.
- Setup-Aufwand höher. Ein `infrastructure/scripts/launch.sh` muss die
  nativen Services starten, pingen, ggf. neustarten.
- Die Abhängigkeiten werden auf der Host-Python-Installation installiert
  bzw. in Venvs pro Tool, nicht hermetisch.

### Offene Fragen
- Soll `launch.sh` die nativen Services als LaunchAgents registrieren?
  Vorerst nein — wir starten sie on-demand beim `make start`.

## Querverweise
- `docs/STACK.md`
- `docs/MODELS.md`