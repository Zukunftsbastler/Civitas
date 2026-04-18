# ADR-0001: Agent-Runtime — Hermes Agent statt OpenClaw

**Status:** Entschieden
**Datum:** 2026-04-17
**Entscheidungsträger:** Projekteigentümer

---

## Kontext

Für die Entwicklung von Civitas soll ein langlaufender AI-Agent den Code
schreiben. Das Projekt umfasst mehrere Services, mehrere Programmier-
sprachen, mehrere externe ML-Dienste. Die Gesamtsumme übersteigt das
Attention-Window eines einzelnen LLM-Aufrufs deutlich. Die Arbeit erstreckt
sich über Wochen.

Zur Wahl stehen primär:

1. **OpenClaw** — marktführend, ecosystem-first, breite Plugin-Verfügbarkeit,
   Gateway-Architektur.
2. **Hermes Agent** (Nous Research) — learning-first, eigenes Skill-Learning,
   SQLite-Persistenz, TUI/ACP, 6 Terminal-Backends.
3. **Claude Code** — stark im Code, aber session-basiert, weniger Persistenz.
4. **Kombination Hermes + SwarmClaw** als Orchestrator für parallele
   Subagenten.

## Entscheidung

Wir nutzen **Hermes Agent** als primären Agent. Optional können wir später
SwarmClaw darüber legen, wenn wir parallele Subagenten brauchen (z.B. einer
macht Frontend, einer Backend).

## Begründung

- **Learning-Loop:** Hermes extrahiert automatisch Skills aus erfolgreichen
  Tasks. Bei einem mehrwöchigen Projekt mit wiederkehrenden Mustern (neue
  Service anlegen, neuen ECS-Component definieren, neue NATS-Subject
  verdrahten) amortisiert sich das schnell.
- **Persistenz-Architektur:** SQLite-gestützte Session-History, Memory, und
  Skills machen es trivial, zwischen Arbeitstagen weiterzuarbeiten, ohne
  das Modell jedes Mal neu zu briefen.
- **Terminal-Backends:** Wir nutzen `local`, die Option auf SSH/Docker/Modal
  bleibt aber offen, falls wir später Teile in die Cloud auslagern wollen.
- **Sicherheit:** OpenClaw hatte im März 2026 etwa 138 CVEs in 63 Tagen. Bei
  einem Agenten mit Shell- und Filesystem-Zugriff auf einem produktiv
  genutzten Mac ist das nicht akzeptabel.
- **Modellagnostisch:** Wir können Claude Opus 4.6 für Hauptarbeit nutzen
  und mid-tier Modelle für Routine-Refactorings. Hermes unterstützt
  OpenRouter und Anthropic nativ.

## Konsequenzen

### Positiv
- Kontinuität über Sessions hinweg ist eingebaut, nicht zusammengehackt.
- Der Agent wird im Projektverlauf effizienter.
- Niedrigere Sicherheitsrisiken.

### Negativ
- Kleinere Community als OpenClaw → weniger vorgefertigte Skills.
- Initiale Setup-Zeit etwas höher (Python-Install, DB-Init) als bei
  OpenClaw-One-Command-Install.
- Wir müssen ClawMem als zusätzliche Memory-Schicht integrieren (optional),
  für cross-agent-fähige Erinnerungen.

### Offene Fragen
- Ab wann lohnt sich SwarmClaw für parallele Subagenten? Wahrscheinlich
  ab Milestone 3, wenn viele Services parallel zu bauen sind.