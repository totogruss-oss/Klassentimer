# Klassen-Timer

Ein Timer für den Unterricht, mit Eule, Lautstärke-Ampel und **Stecknadelstille**.

- **Einfache Bedienung:** Zeit antippen, Start drücken. Läuft etwas, treten die Knöpfe zurück; Mausbewegung oder Tipp holt sie wieder. Beim ersten Start führt die Eule in drei kurzen Schritten ein.
- **Zwei Designs:** „5–8“ (bunte Eule, Karopapier/Tafel) und „9–10“ (schlicht, blaue Eule) – jeweils hell und dunkel, umschaltbar unter „Einstellungen“ oder mit Taste D.
- **Ton am Ende wählbar:** Großer Gong (Kino-Gong-Stil), Schulgong, Sanfter Gong, Klangschale, Signal oder kein Ton – mit Probehören und Lautstärke. Alle Töne werden im Browser erzeugt, es gibt keine Audiodateien.
- **Lautstärke-Ampel:** echte Ampel (Grün/Gelb/Rot) neben der Zeit, die Grenze lässt sich direkt auf der Lautstärke-Anzeige verschieben.
- **Stecknadelstille:** „Stille messen“ hört 5 Sekunden zu und stellt die Grenze selbst ein. Ruhige Anzeige während der Stillephase (kleine Eule, kaum Farbe und Bewegung). Das Ziel ist in 10 Nadeln aufgeteilt. Bei Ruhe sinkt die Nadel und fällt mit leisem „pling“ auf den Boden; bei Lärm zittert sie und die Zeit steht.
- **Beides (geteilte Ansicht):** Timer und Stecknadelstille gleichzeitig – im hohen Fenster (z. B. halber Bildschirm) übereinander, im breiten nebeneinander. Reiter „Beides“ oder Taste 3.
- **Gruppen (Taste 4):** Namen einfügen (auch direkt aus Excel kopiert) oder aus einer Excel-/CSV-Datei laden. Oben wählen, was entstehen soll: **Gruppen** (nach Gruppengröße oder Anzahl; Rest wird verteilt oder bildet kleinere Gruppen), **Reihenfolge** (ganze Liste zufällig gemischt) oder **Auslosen** (Glücksrad zieht einzelne Namen, z. B. wer vorträgt, auf Wunsch ohne Wiederholung). Der Hauptknopf heißt danach „Neu würfeln“ bzw. „Neu mischen“, „Neu starten“ löscht Namen und Einteilung, „Sichern ▾“ bündelt Kopieren, Excel-Tabelle (CSV) und Drucken/PDF. **Namen werden nie gespeichert** – sie bleiben nur, solange die App offen ist; ein Hinweis (in der Mac-App auch beim Beenden) erinnert daran, die Einteilung vorher zu sichern.
- **Zahlen passen immer:** Die große Zeit verkleinert sich automatisch, wenn das Fenster schmal ist (z. B. nur auf einer Bildschirmhälfte) – nichts wird abgeschnitten.
- **Glücksrad:** Ist das Ziel erreicht, dreht die Stammgruppe ein Glücksrad mit allen Gutscheinen aus einer eigenen Liste; danach folgt eine kurze Frage zum Nachdenken. Gutscheine können sofort eingelöst oder unter „Gutscheine“ für später aufgehoben werden. Große Gutscheine (z. B. Eis) kommen erst ab einer einstellbaren Zielzeit in die Ziehung (Standard: 30 Minuten).

- Läuft in jedem aktuellen Browser (Safari, Chrome, Edge, Firefox), auf Mac, iPad und PC.
- Lässt sich als App installieren:
  - **Mac (Safari):** Ablage → *Zum Dock hinzufügen*
  - **iPad (Safari):** Teilen → *Zum Home-Bildschirm*
  - **Chrome/Edge:** Installieren-Symbol in der Adressleiste
- Funktioniert nach dem ersten Aufruf auch offline.

## Geräte-Sync (optional)

Der Geräte-Sync ist standardmäßig **verborgen**; die App nimmt dann keinerlei Verbindung nach außen auf. Freischalten: Hilfe (ℹ️) öffnen und 5× schnell auf die Versionsnummer tippen (erneut 5× = wieder verbergen). Danach lassen sich unter „Einstellungen“ → „Erweitert“ → **Geräte-Sync** Mac und iPad über einen zufälligen 10-stelligen Code verbinden. Abgeglichen werden Stecknadel-Zeit, Ziel, Gutschein-Listen und aufgehobene/eingelöste Gutscheine – nicht Lautstärke-Grenzen, Design oder Ton. Die Daten liegen bei Supabase (Rechenzentrum Frankfurt); Zugriff nur über zwei Datenbankfunktionen (`kt_get`, `kt_put`), die Tabelle selbst ist gesperrt. Ohne Internet läuft alles weiter und wird später abgeglichen. Hinweis: Kostenlose Supabase-Projekte werden nach 7 Tagen ohne Nutzung pausiert und müssen dann im Supabase-Dashboard mit „Restore“ wieder gestartet werden.

## Datenschutz

Keine Konten, keine Werbung, keine Tracker. Externe Dienste nur, wenn der Geräte-Sync eingeschaltet ist (siehe oben).
Das Mikrofon misst nur die Lautstärke. Es wird nichts aufgenommen, gespeichert oder übertragen.
Auf dem Gerät gespeichert werden nur die gesammelte Stecknadel-Zeit, das Ziel, der Belohnungstext und die Einstellungen. Es werden keine Namen gespeichert – auch nicht im Gruppengenerator; Excel- und CSV-Dateien werden nur lokal im Browser gelesen.

## Mac-App

Unter [Releases](../../releases/latest) liegt eine Mac-App (`Klassen-Timer-Mac.zip`). Sie enthält denselben Timer, kann aber zusätzlich:

- **immer im Vordergrund schweben**, auch über Vollbild-Apps (z. B. Explain Everything),
- über eine **Eule in der Menüleiste** mit einem Klick gezeigt oder versteckt werden (Rechtsklick: Menü),
- per Menü oder **⌥⌘1–8** in eine Ecke, eine Bildschirmhälfte oder auf den ganzen Bildschirm springen.
- **Schwebende Eule:** Ist der Timer verdeckt (z. B. von einer Vollbild-App) oder versteckt, erscheint am Bildschirmrand eine kleine Eule. Ein Klick darauf holt den Timer zurück, Ziehen verschiebt sie, Rechtsklick öffnet das Menü. Abschaltbar im Menü der Eule.
- **Beenden:** roter Knopf, ⌘Q oder Rechtsklick auf eine der Eulen → „Klassen-Timer beenden“ (läuft gerade ein Timer, fragt die App nach). Nur verstecken: Klick auf die Eule in der Menüleiste oder ⌘W.

Neue Versionen des Timers selbst lädt die Mac-App beim Start automatisch von GitHub. Ändert sich die Mac-Hülle, meldet die App das von selbst (beim Start, höchstens einmal am Tag, nie während ein Timer läuft) und aktualisiert sich mit einem Klick auf „Jetzt aktualisieren“: neue Version laden, ersetzen, neu starten. Von Hand geht es jederzeit über das Eulen-Menü → *Nach Updates suchen …*. Liegt die App nicht im Ordner *Programme* oder fehlen Schreibrechte, öffnet sich stattdessen die Download-Seite. Die Update-Funktion gibt es ab der ersten Version, die sie enthält – diese muss einmalig von Hand installiert werden. Nach einem Update fragt macOS unter Umständen noch einmal nach dem Mikrofon, weil die App nicht von Apple signiert ist.

Installation: ZIP entpacken, `Klassen-Timer.app` in *Programme* ziehen, beim ersten Start unter *Systemeinstellungen → Datenschutz & Sicherheit* „Dennoch öffnen“ bestätigen (die App ist nicht von Apple signiert).
Die App wird automatisch von GitHub Actions gebaut (`mac/`, `.github/workflows/mac-app.yml`).

## Lizenzen

Schriften und Symbole sind in `index.html` eingebettet und dürfen frei genutzt werden, siehe [LIZENZEN.md](LIZENZEN.md).
