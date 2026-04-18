# VISION.md — Was Civitas erlebbar macht

> Dieses Dokument beschreibt in Szenen, nicht in Features, was Civitas
> ausmacht. Jede Szene ist ein Zielbild für spätere Tickets.

---

## Grundton

Civitas ist eine **beobachtende Sandbox**. Der Spieler greift sparsam, aber
wirkmächtig ein. Zwischen den Eingriffen sieht er zu. Der Soundtrack passt
sich an. Die AI-Chronistin schreibt mit. Kein Countdown, kein Fail-State —
nur Geschichten, die weiterlaufen, solange die Simulation läuft.

---

## Szene 1: Der erste Morgen

Der Spieler erstellt eine neue Welt. Ein Seed wird gesetzt, die Karte
generiert (prozedurales Tilemap: Küste, Wald, Acker, Fluss, ein bisschen
Hügelland). 25 Bewohner werden mit zufälligen Archetypen ausgewürfelt:
Fischer, Bäuerin, Schmiedin, Priester, Kind. Jeder bekommt per LLM eine
kleine Biographie, per Flux/SDXL ein Portrait und — bei Bedarf — per
TTS eine Stimme.

Die Kamera zeigt die Siedlung. Die Sonne geht auf. Der Komponist erzeugt ein
einführendes Motiv (ACE-Step, ~30 Sekunden, pastoral, ruhig). Die Chronistin
schreibt ins Log: *"Am 12. Tag des Frühlingsmonds erwachten die Bewohner
von Ødesby zum Geräusch der Möwen."*

## Szene 2: Über die Schulter geschaut

Der Spieler klickt auf **Astrid**, eine Fischerin. Ein Panel klappt rechts
auf. Oben: ihr Portrait und eine kurze Bio ("Tochter eines ertrunkenen
Seemanns, misstraut Fremden, liebt ihren Hund"). Darunter: **Needs & Moods**
als schlichte Balken (Hunger, Schlaf, Einsamkeit, Angst). Darunter: ihre
**Beziehungen** als Graph-Fragment. Und ganz unten — der wichtigste Bereich —
ihr **Gedankenprotokoll**:

    06:14  "Der Wind kommt heute von Nordost. Schlecht für die Netze."
    06:21  "Henrik hat mich gestern wieder nicht angesehen. Vielleicht
           weiß er Bescheid."
    06:40  Entscheidung: geht zum Hafen statt zur Marktversammlung.

Ein kleines Play-Icon neben jedem Eintrag. Klickt der Spieler drauf, liest
CosyVoice den Gedanken in Astrids geklonter Stimme vor.

## Szene 3: Eine Intervention

Der Spieler öffnet das **God-Panel** (Hotkey G). Vier Kategorien:
**Segnungen** (Ernten verdoppeln, Regen, Inspiration), **Bauten**
(Tempel, Mauer, Brunnen, Denkmal), **Plagen** (Dürre, Seuche, Überfall),
**Dekrete** (Gesetz erlassen, Anführer einsetzen, Volk vertreiben).

Er wählt **Dekret → neues Gesetz**. Ein Eingabefeld: *"Fischen ist am
Siebten Tag der Woche verboten."* Die Simulation nimmt das Gesetz in ihren
`LawBook`-Component auf. Beim nächsten Wochenwechsel wird es in die
Prompts der Bewohner injiziert. Manche halten sich dran. Manche nicht.
Astrid, die der Dorf-Obrigkeit ohnehin misstraut, fischt trotzdem. Wird
erwischt. Landet im Pranger. Die Chronistin vermeldet: *"Astrid die
Fischerin, die Erste, die dem Sabbat trotzte."*

## Szene 4: Emergenz

Der Spieler hat die Welt drei In-Game-Wochen laufen lassen. Ohne sein
Zutun haben sich zwei Bewohner verliebt, eine Ernte ist fehlgeschlagen,
weil ein bestimmter Bauer die Aussaat verpasst hat (er hatte Streit mit
seinem Nachbarn und ging trinken), und der Priester hat eine Predigt
gehalten, die von der Chronistin wörtlich protokolliert wurde — und
die nun in den Prompts jüngerer Bewohner als "Kulturelles Gedächtnis"
auftaucht.

Die Chronistin hat 84 Einträge geschrieben. Der Spieler scrollt durch die
Chronik wie durch ein Geschichtsbuch. Er findet einen Satz, der ihn
berührt, markiert ihn, exportiert die Szene als Clip: Standbild (Portrait
des NPCs), Audio (Chronistenstimme liest den Satz, leise Musik darunter),
Untertitel.

## Szene 5: Der Krieg

Der Spieler wird übermütig. Er erschafft per Dekret einen zweiten Siedlungs-
kern 50 Tiles östlich, gibt dieser Siedlung einen Anführer mit dem
Persönlichkeits-Tag *"gierig, charismatisch, rachsüchtig"*. Zwei Wochen
später greift diese Siedlung Ødesby an. Bewohner sterben. Die Chronistin
wechselt den Ton, der Komponist wechselt die Tonart. Die Portraits der
Gefallenen werden in einer Gedächtnishalle archiviert. Überlebende
Bewohner bekommen einen permanenten `Trauma`-Component, der ihre
Entscheidungen für viele weitere Ticks beeinflusst.

## Szene 6: Das Feature, das Civitas "echt" macht

Der Spieler schaut einem Bewohner beim Träumen zu. Nachts, wenn Bewohner
schlafen, generiert ein kleines LLM aus ihren letzten Erinnerungen und
Emotionen einen **Traum-Monolog**. Der Komponist erzeugt eine 20-sekündige
verfremdete Version ihres persönlichen Themas. SDXL generiert ein leicht
surreal verzerrtes Traumbild. All das gibt es nicht als Gameplay-Mechanik —
der Spieler kann nichts damit tun. Es ist nur da. Das macht Civitas anders.

---

## Was Civitas ausdrücklich **nicht** ist

- Keine City-Builder-Optimierung (keine "60 FPS 200-Bewohner Effizienz-
  Simulation"). Lieber 40 Bewohner mit echtem Innenleben als 400 Marionetten.
- Keine Story-Generator-SaaS. Civitas ist Spielzeug, kein Buchautomat.
- Keine "LLM fakest Dwarf Fortress"-Oberflächlichkeit. Die Komponenten
  müssen ineinandergreifen: Wenn ein Bewohner sagt "Ich habe Hunger",
  dann steht das im Hunger-Component, nicht nur im Prompt.
- Keine moralische Bewertung durch die Simulation. Die Chronistin erzählt
  auch von Gräueltaten, ohne zu urteilen. Die Welt kommentiert sich nicht
  selbst.