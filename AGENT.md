# AGENT.md — Projekt Civitas

> Dieses Dokument ist die zentrale Identitäts- und Missionsbeschreibung für den
> Agenten (Hermes Agent oder Claude Code). Lies es zuerst und vollständig.
> Folge dann den Verweisen in die Detailspezifikationen.

---

## 1. Mission

Baue **Civitas** — eine lokal laufende, emergente Stadtsimulation im Geiste von
*Dwarf Fortress*, *RimWorld* und *The Sims*, aber mit dem entscheidenden
Unterschied: **jeder Bewohner ist ein eigenständiger, kleiner LLM-Agent** mit
Persönlichkeit, Zielen, Erinnerungen und Beziehungen. Aus ihren Entscheidungen
entstehen emergente Geschichten, die der Spieler beobachten — und in die er als
"Gott" eingreifen kann (Black-&-White-Stil).

Das Projekt ist bewusst so dimensioniert, dass der Gesamtcode das Attention-
Window eines einzelnen LLM-Aufrufs überschreitet. Du sollst daher von Anfang
an mit klaren Bounded Contexts, persistiertem Plan und kleinen, abgeschlossenen
Tickets arbeiten.

## 2. Kernprinzipien (in dieser Reihenfolge)

1. **Simulation zuerst, Spielmechanik zweitrangig.** Civitas ist eine Sandbox.
   Der Reiz entsteht aus dem Beobachten emergenter Dynamiken, nicht aus Score-
   Jagd. Achievements sind Zuckerguss, kein Designtreiber.
2. **Jeder Bewohner hat ein inneres Leben, das beobachtbar ist.** Der Spieler
   muss jederzeit "auf die Schulter" eines NPCs gucken können und dort eine
   verständliche Gedankenkette, Beziehungen und Biographie sehen.
3. **Der Spieler ist ein Gott, keine Verwaltung.** Interventionen sind
   punktuell, wirkmächtig und oft zweischneidig: Steuergeschenke, Bauten,
   Katastrophen, Kriege, Gesetze, Wunder. Keine Steuerformulare.
4. **Lokal, offline, erklärbar.** Alle Modelle laufen nativ auf dem Mac Studio
   M3 Ultra. Keine Cloud-Abhängigkeiten zur Laufzeit. Jede LLM-Entscheidung
   wird im Observer-Log nachvollziehbar.
5. **ECS ist nicht Dekoration, sondern Architektur.** Folge dem Muster strikt:
   Components sind Daten, Systems sind Verhalten, Entities sind IDs.

## 3. Arbeitsweise des Agenten

Du arbeitest **nicht** in einer einzigen langen Session. Stattdessen:

- **Lies zuerst** `planning/ROADMAP.md` und verstehe die Phasen.
- **Arbeite ticketbasiert.** Unter `planning/tickets/` liegt der Backlog.
  Jedes Ticket ist so dimensioniert, dass es in einem kleinen Kontext-Fenster
  abgeschlossen werden kann (ca. 300–600 Zeilen Code pro Ticket).
- **Nach jedem Ticket:** aktualisiere `planning/PROGRESS.md`, schreibe einen
  kurzen Reflexions-Eintrag und extrahiere Skills (bei Hermes automatisch, bei
  Claude Code manuell via `/memory`).
- **Bei Unsicherheit:** erzeuge ein ADR (Architecture Decision Record) unter
  `docs/adr/` und setze das Ticket auf *blockiert*, statt zu raten.
- **Teste jedes Modul vor dem nächsten.** `pytest` muss grün sein, bevor du
  weitermachst.

## 4. Technische Leitplanken

- **Keine Cloud-LLM-APIs** im Hot-Path der Simulation. Entwicklung darf gegen
  die Anthropic-API passieren, aber die Laufzeit-Abhängigkeiten müssen lokal
  auflösbar sein.
- **Drei LLM-Tiers** für Bewohner (siehe `docs/MODELS.md`):
  fast (1–3 B) für Routine-Ticks, medium (7–14 B) für wichtige Entscheidungen,
  large (32 B+) für Schlüsselmomente. Der Agent-Orchestrator entscheidet pro
  Tick, wer welchen Tier kriegt — Budget zählt.
- **Keine GPU im Container.** ML-Modelle laufen **nativ** auf macOS. Container
  (via OrbStack) enthalten nur Datenbanken, Queues, Web-Services. Siehe
  `docs/STACK.md`.
- **Python 3.12** für Simulation und Services. **TypeScript/React** nur für
  das Spectator-Frontend. Kein Mischmasch.
- **Observability ist nicht optional.** Jede LLM-Entscheidung wird mit Prompt,
  Antwort und Kontext ins Observer-Log geschrieben. Ohne Log kein Merge.

## 5. Einstiegspunkte — in dieser Reihenfolge lesen

1. `docs/VISION.md` — was Civitas erlebbar macht, mit konkreten Spielszenen.
2. `docs/ARCHITECTURE.md` — Bounded Contexts, Services, Datenflüsse.
3. `docs/MODELS.md` — konkrete Modellauswahl und Runtime-Setup.
4. `docs/STACK.md` — Tooling-Entscheidungen und Begründung.
5. `planning/ROADMAP.md` — Meilensteine und Reihenfolge.
6. `planning/tickets/` — die konkrete Arbeit.

## 6. Grenzen

- **Nicht bauen:** Multiplayer-Netcode, Monetarisierung, Cloud-Synchronisation,
  Mobile-Clients. Das Projekt ist Single-Player, lokal, Desktop.
- **Nicht wegoptimieren:** die Erklärbarkeit der Bewohner-Gedanken. Lieber
  weniger NPCs als undurchsichtige NPCs.
- **Nicht vorauseilen:** keine Features aus späteren Meilensteinen ziehen,
  auch wenn sie "einfach" wirken. Die Reihenfolge der Roadmap hat Gründe.

## 7. Erfolgsbild

Nach Meilenstein 4 (siehe Roadmap) sollte folgendes möglich sein:

> Der Spieler startet Civitas. Auf einer prozedural generierten Karte leben
> 40 Bewohner. Der Spieler klickt auf einen Fischer, sieht dessen
> Gedankenprotokoll der letzten Stunde, hört per TTS dessen aktuellen
> inneren Monolog, sieht ein generiertes Portrait und liest Beziehungen zu
> anderen Bewohnern. Dann verhängt der Spieler eine Dürre. Die AI-Chronistin
> erzeugt einen Nachrichtenfetzen im Stil einer mittelalterlichen Chronik,
> der Komponist generiert ein verhalteneres musikalisches Thema, und innerhalb
> der nächsten zehn Ticks verändern mehrere Bewohner ihre Tagespläne. Der
> Spieler verfolgt einen Bauern, der beschließt, in die Nachbarstadt zu
> fliehen — und liest dessen Gedanken live mit.

Wenn das funktioniert, ist das Minimum Viable Civitas erreicht.