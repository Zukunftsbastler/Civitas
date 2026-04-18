# ROADMAP.md — Meilensteine

> Sieben Meilensteine, jede mit einem klaren Ergebnisbild. Der Agent
> arbeitet strikt in dieser Reihenfolge ab. Features aus späteren
> Meilensteinen sind tabu, bis die früheren grün sind.

---

## Milestone 0 — Fundament (ca. 6–10 Tickets)

**Ziel:** `docker compose up` startet Postgres, Redis, Qdrant, NATS. Ein
leeres FastAPI-Skelett für Simworld, Gateway und Observer antwortet auf
`/healthz`. CI läuft lokal grün (pytest + ruff + mypy).

**Definition of Done:**
- Alle Container laufen in OrbStack, alle Health-Checks grün.
- Ein End-to-End-Test: Frontend → Gateway → Simworld → "pong".
- README erklärt in unter 10 Minuten, wie man die Umgebung startet.

**Nicht-Ziele M0:** Keine Simulation, keine LLMs, kein Frontend-UI
außer einer einzigen Debug-Seite.

---

## Milestone 1 — Die tote Welt (ca. 15–20 Tickets)

**Ziel:** Eine Karte wird prozedural generiert (einfache Tile-Map:
Wasser, Strand, Gras, Wald, Berg, Acker). 25 Bewohner werden ausgewürfelt
und erscheinen als Punkte. Tick-Loop läuft. Needs (Hunger, Schlaf)
steigen, und Bewohner bewegen sich per **regelbasierter** Pathfinding-
Logik zu Nahrung und Betten. Keine LLMs.

**Definition of Done:**
- ECS mit esper läuft, mindestens 5 Systems implementiert
- Frontend (PixiJS) zeigt Karte und Bewohner als bewegte Punkte
- Bewohner überleben einen 24-h-Zyklus ohne Hack-Lösung
- Save/Load über Snapshot funktioniert
- Tests: ein Property-Test, der prüft, dass `sum(needs)` nach 100 Ticks
  beschränkt bleibt (nicht explodiert)

**Nicht-Ziele M1:** Keine LLMs, kein TTS, keine Bilder, keine Chronik.

---

## Milestone 2 — Der erste Gedanke (ca. 12–18 Tickets)

**Ziel:** Bewohner denken. Die LLM-Integration ist implementiert. Der
Dispatcher wählt pro Tick eine Teilmenge der Bewohner (nach Stakes)
und lässt sie einen Gedanken generieren. Die Gedanken werden angezeigt,
wenn der Spieler auf einen Bewohner klickt. Embedding-basiertes Memory
funktioniert (Qdrant).

**Definition of Done:**
- `mlx_lm.server` läuft nativ, drei Tiers (fast/medium/large) über
  denselben Endpoint verfügbar.
- Bei 25 Bewohnern bleibt die durchschnittliche Tick-Dauer unter 500 ms
  (d.h. max. ~5 LLM-Calls pro Tick parallel, rest heuristisch).
- Jeder generierte Gedanke landet im Cognition-Log.
- Ein Bewohner erinnert sich nach 20 Ticks an eine Begegnung mit
  einem anderen Bewohner (Memory-Retrieval funktioniert).
- Der Spieler kann einen NPC anklicken und dessen letzte 10 Gedanken
  lesen.

**Nicht-Ziele M2:** Kein TTS, keine Bilder, keine Chronik, keine
Godmode-Aktionen außer "pause/resume".

---

## Milestone 3 — Stimmen und Gesichter (ca. 10–14 Tickets)

**Ziel:** NPCs haben Portraits (SDXL/Flux via Draw Things) und können
per CosyVoice sprechen. Die Chronistin beginnt zu schreiben.

**Definition of Done:**
- Jeder NPC hat ein konsistentes Portrait (gleicher Seed bei gleicher
  NPC-ID).
- Der Play-Button neben Gedanken im NPC-Panel funktioniert (TTS).
- Chronicler-Service sammelt Events und schreibt alle ~200 Ticks einen
  Chronik-Eintrag.
- Chronik ist im Frontend abrufbar.

**Nicht-Ziele M3:** Noch keine Musik-Generation, keine Godmode-
Interventionen außer den vorbereiteten Test-Interventions.

---

## Milestone 4 — Der Gott greift ein (ca. 15–20 Tickets)

**Ziel:** Das Godmode-Panel ist voll funktionsfähig. Segnung, Bauwerk,
Plage und Dekret können ausgeführt werden. Mana-System läuft. Der
Composer erzeugt erste Ambient-Tracks und Ereignis-Stingers.

**Definition of Done:**
- Mindestens je 3 Varianten in jeder der 4 Kategorien implementiert.
- Dürre als durchgängiges Szenario: Plage auslösen → Bewohner-Stakes
  steigen → LLMs reagieren entsprechend → Chronistin schreibt darüber
  → Composer wechselt Musik-Mood.
- Achievement-System (optional, klein): 10 grundlegende Achievements
  (z.B. "Erster Regen", "Ein Gesetz erlassen", "100 Jahre überlebt").
- Session-Test: eine 2-stündige Spielsession lässt sich durchspielen,
  ohne dass etwas abstürzt.

---

## Milestone 5 — Emergenz-Politur (ca. 10–14 Tickets)

**Ziel:** Die Simulation fühlt sich "lebendig" an. Beziehungen wachsen
und zerbrechen sichtbar. Bewohner bilden Gruppen. Predigten, Gerüchte
und Traditionen pflanzen sich fort. Bewohner-Themes (Musik pro NPC)
werden on-demand generiert.

**Definition of Done:**
- Ein Test-Szenario ("The Heretic"): ein NPC bekommt eine abweichende
  Meinung durch ein Godmode-Wunder. Innerhalb von 1000 Ticks sollte
  messbar sein, ob sich die Meinung verbreitet hat.
- Der Spieler kann die Beziehungen als Graph-Ansicht einsehen.
- Mindestens 60% der Testspieler (informelle Feedback-Runde) bezeichnen
  die Simulation als "überraschend" oder "emergent" in einem
  Freiform-Feedback.

---

## Milestone 6 — Träume und Polish (ca. 8–12 Tickets)

**Ziel:** Das Feature, das Civitas "echt" macht: Nachts träumen Bewohner.
Traum-Monologe, -Bilder, -Musik. Export-Funktion (Clips, Chronik-PDF).
UI-Polish.

**Definition of Done:**
- Nachts wird für ~20% der schlafenden Bewohner ein Traum generiert.
- Ein Clip-Export ist möglich: MP4 mit Standbild + Audio + Untertitel.
- Chronik ist als PDF exportierbar (mit Portraits, in Buch-Layout).

---

## Milestone 7 — Robustheit (ca. 6–10 Tickets)

**Ziel:** Stabilität und Performance. Keine neuen Features.

**Definition of Done:**
- 24-h-Dauerlauf ohne Crash, ohne Memory-Leak.
- Performance: bei 100 Bewohnern noch mindestens 2 Ticks pro Sekunde
  (d.h. 5x realtime).
- Alle LLM-Prompts sind versioniert und können zurückgespielt werden.
- Dokumentation vollständig: Contributor-Guide, API-Referenz,
  Runbook für häufige Probleme.

---

## Ticket-Regeln

1. **Ein Ticket = ein PR = ein Arbeitstag.** Wenn ein Ticket größer
   wirkt, splitten.
2. **Jedes Ticket hat einen expliziten Test-Plan.** Ohne Tests kein
   Merge.
3. **Jedes Ticket führt zu grünem `make ci`.** Ruff, mypy, pytest,
   eslint.
4. **Bei Unsicherheit → ADR.** Schreibe ein `docs/adr/NNNN-titel.md`
   Dokument mit Context, Decision, Consequences, und frage dann
   gezielt nach Review.
5. **Aufräumen ist Teil des Tickets.** Tote Code-Pfade, auskommentierte
   Zeilen, `TODO`s ohne Ticket-Referenz → nicht gemerget.