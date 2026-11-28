# Klassen-Timer

Ein Timer für den Unterricht, mit Eule, Lautstärke-Ampel und **Stecknadelstille**.

- **Zwei Designs per Schalter:** „5–8“ (Eule, Karopapier/Tafel) und „9–10“ (schlicht, modern) – jeweils hell und dunkel.
- **Ton am Ende wählbar:** Großer Gong (Kino-Gong-Stil), Schulgong, Sanfter Gong, Klangschale, Signal oder kein Ton – mit Probehören und Lautstärke. Alle Töne werden im Browser erzeugt, es gibt keine Audiodateien.
- **Lautstärke-Ampel:** echte Ampel (Grün/Gelb/Rot) neben der Zeit, mit einstellbarer Grenze.
- **Stecknadelstille:** Das Ziel ist in 10 Nadeln aufgeteilt. Bei Ruhe sinkt die Nadel und fällt mit leisem „pling“ auf den Boden; bei Lärm zittert sie und die Zeit steht.
- **Gutschein ziehen:** Ist das Ziel erreicht, zieht die Stammgruppe per Zufall einen Gutschein aus einer eigenen Liste (nie zweimal hintereinander derselbe), danach folgt eine kurze Frage zum Nachdenken. Große Gutscheine (z. B. Eis) kommen erst ab einer einstellbaren Zielzeit in die Ziehung (Standard: 30 Minuten).

- Läuft in jedem aktuellen Browser (Safari, Chrome, Edge, Firefox), auf Mac, iPad und PC.
- Lässt sich als App installieren:
  - **Mac (Safari):** Ablage → *Zum Dock hinzufügen*
  - **iPad (Safari):** Teilen → *Zum Home-Bildschirm*
  - **Chrome/Edge:** Installieren-Symbol in der Adressleiste
- Funktioniert nach dem ersten Aufruf auch offline.

## Datenschutz

Keine Konten, keine Werbung, keine Tracker, keine externen Dienste.
Das Mikrofon misst nur die Lautstärke. Es wird nichts aufgenommen, gespeichert oder übertragen.
Auf dem Gerät gespeichert werden nur die gesammelte Stecknadel-Zeit, das Ziel, der Belohnungstext und die Einstellungen. Es werden keine Namen gespeichert.

## Mac-App

Unter [Releases](../../releases/latest) liegt eine Mac-App (`Klassen-Timer-Mac.zip`). Sie enthält denselben Timer, kann aber zusätzlich:

- **immer im Vordergrund schweben**, auch über Vollbild-Apps (z. B. Explain Everything),
- über eine **Eule in der Menüleiste** mit einem Klick gezeigt oder versteckt werden (Rechtsklick: Menü),
- per Menü oder **⌥⌘1–8** in eine Ecke, eine Bildschirmhälfte oder auf den ganzen Bildschirm springen.

Installation: ZIP entpacken, `Klassen-Timer.app` in *Programme* ziehen, beim ersten Start unter *Systemeinstellungen → Datenschutz & Sicherheit* „Dennoch öffnen“ bestätigen (die App ist nicht von Apple signiert).
Die App wird automatisch von GitHub Actions gebaut (`mac/`, `.github/workflows/mac-app.yml`).
