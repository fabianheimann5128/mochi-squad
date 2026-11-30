# Prüfauftrag: Mochi Squad komplett (Mac-App und iPhone-App)

**Stand:** Zweig `phone-superpowers` in `~/Projects/mochi-squad-wt-super`. Basis ist `store-iphone` (59084ce) plus `marketplace`, Stand 30.11.2026. Nichts davon ist gepusht.

## Rahmen

- **Eigene Testkopien:**
  - Mac-App: über `./install.sh <Ziel.app>` bauen, die Bundle-ID auf `dev.mochisquad.test` ändern und die App mit eigenem `HOME` starten.
  - iPhone: ein eigener, frischer Simulator, nicht der gebootete „iPhone 17“.
  - Nicht anfassen: die echte App, echte Konten, echte Mails und das echte Smart Home.
- **Grenzen:** Kein Push, kein Release, kein Upload. Nichts Kostenpflichtiges.
- **Tests:** Mac (`swift test`), Python (`python3 -m unittest discover -s Tests/python`), MochiLink (`cd Packages/MochiLink && swift test`), iPhone (`xcodebuild test -project Mobile/MochiPhone.xcodeproj -scheme MochiPhone`).
- **Ergebnis:** je Befund Ort, Schritte, erwartet/tatsächlich, Schwere und Bildbeleg. Prüfe, was sich prüfen lässt, und weise aus, was ein echtes Gerät oder Konto braucht.

## Neu seit dem letzten Prüfbericht (bitte besonders prüfen)

### Oberfläche Mac

1. **Marketplace** (Laden-Symbol in der Leiste): eigene Seite, im Moment „Bald da“ mit drei Mochis und „Agenten anlegen“.
2. **Linke Leiste:**
   - Knöpfe: +, Marketplace, Laufende Aufgaben, Werkzeuge (Dienste, Skills, Memory, Beobachter), Hilfe (Neues, Begriffe kurz erklärt, Tour, Idee, Fehler), Abo-Anzeige, Einstellungen.
   - Ist die Chatliste zugeklappt, sitzt der Koordinator-Mochi mittig in der Leiste. Ein Klick öffnet seinen Chat und klappt die Liste wieder auf. Er darf beim Darüberfahren nicht flackern.
3. **Einstieg:** Der leere Chat mit dem Koordinator zeigt nur den Mochi, seinen Namen und einen Satz. Die sechs Vorschlagskacheln sind weg.
4. **Begriffe:**
   - Anbieter „Claude / ChatGPT“.
   - Rechte „Nur anschauen / Im Squad-Ordner arbeiten (empfohlen) / Vollzugriff“.
   - „Begriffe kurz erklärt“ im Hilfe-Menü.
5. **Claude Code und Codex:**
   - „Installieren“ mit einem Klick: offizieller Installer, ohne Admin-Passwort.
   - Die Anmeldung zeigt nur „Melde dich im Browser an“, „Browser erneut öffnen“ und ein Codefeld. Die Programmausgabe ist ausgeblendet, und das Fenster schließt sich von selbst.
6. **Freigaben:**
   - Alltägliches (lesen, Skript im geschützten Bereich, Webseite) steht als ruhige Zeile mit „Erlauben / Nein“.
   - Löschen, Admin und Änderungen außerhalb des Squads bekommen die volle Karte.
   - Websuche läuft ohne Rückfrage, eine Seite öffnen fragt.
7. **Chat:**
   - Antworten ohne Sprechblase, eigene Nachrichten mit Blase.
   - Schmale Scrollleisten, sanfte Animationen. Bei „Bewegung reduzieren“ muss alles ruhig sein.
8. **Whiteboard:**
   - Dateien, die eine Antwort nennt, öffnen sich neben dem Chat: HTML abgeschottet und offline (Internet per Knopf), Markdown, Code, Übersicht. Die Grenze lässt sich ziehen.
   - In jeder Dateivorschau gibt es „Auf dem Whiteboard öffnen“.
9. **Mochi Memory:**
   - Unterlagen (PDF, Word, Text) hineinziehen.
   - Ruhiger Kopf mit ⓘ, neu geordnete Fußzeile, Obsidian-Schalter in Klartext.
   - Unterlagen wandern beim Ordnerwechsel mit.
10. **Logos:**
    - Bei Skills und verbundenen Diensten: eingebaut (Simple Icons, CC0).
    - Fehlende Logos werden von jsDelivr nachgeladen.
11. **Beobachter:**
    - Vorschlagskarte mit „Starten / Nein“ und wählbarem Abstand.
    - Liste unter Werkzeuge › Beobachter mit letzter Prüfung, Pausieren und Löschen.
    - Ruhe nachts und 6 Stunden nach einer Meldung.
12. **Einstellungs-Vorschläge** des Koordinators: Karte mit „vorher → nachher“, „Übernehmen / Nein“. Nie Vollzugriff oder Computer bedienen. Ein inzwischen geänderter Wert wird nicht überschrieben.
13. **Koordinator:**
    - Er kennt das Handbuch der App (`scripts/mochi-guide.md`).
    - Er öffnet Stellen der App (`show_in_app`).
    - Er klickt nie im Mochi-Fenster selbst.

### Neu seit dem 30.11. abends (Schwerpunkt)

17. **Whiteboard-Modus:**
    - Öffnen per Bildschirm-Knopf oben rechts im Agenten- und im Squad-Chat, per Satz („Lass uns Whiteboard-Modus“, „Mach mir ein Whiteboard zu …“, „let's do whiteboard mode“) und durch den Koordinator (`open_whiteboard`).
    - Beim Öffnen klappt die Chatliste weg, der Koordinator-Mochi gleitet in die linke Leiste, Chat und Tafel teilen sich das Fenster halb und halb. Die Grenze lässt sich ziehen, die Tafel passt sich an (auch an schmale Fenster).
    - Der Agent zeichnet live in `Whiteboards/*.board.json`. Neue Karten gleiten herein, oben links steht kurz „… zeichnet“. Anordnungen: Mindmap, Ringe, Ablauf, Schritte, Spalten, Dashboard, Frei. Formen: Kasten, Zettel, Kreis, Entscheidung, Etikett, Kennzahl, Diagramm (Balken, Linie, Fläche, Kreis), Überschrift. Dazu Verbindungen mit Beschriftung und Gruppen.
    - Bedienung: Karten ziehen (die Position wird gespeichert), Doppelklick bearbeitet, Doppelklick ins Leere legt einen Zettel an, ⇧-Klick verbindet, ⌫ löscht, Rechtsklick ändert Farbe oder Form, die Leiste unten wechselt die Anordnung, zoomt, zeigt alles und sichert die Tafel als PNG. Zwei Finger verschieben, Pinch oder ⌘+Scrollen zoomt.
    - Der Tafel-Kopf zeigt den Titel, eine Liste der anderen Tafeln des Squads und „Neue Tafel“.
    - Die Zeile „[Whiteboard open: …]“ geht mit jeder Nachricht an den Agenten, darf aber nirgends sichtbar sein: nicht im Chat, nicht in der Chatliste, nicht auf dem iPhone, nicht im Squad-Chat.
    - Kaputte oder fremde JSON-Dateien dürfen nichts zum Absturz bringen. Dann erscheint „Die Datei ist gerade keine Tafel“.
18. **Gesprächsmodus:** Mit offenem Whiteboard das Mikrofon einmal drücken und sprechen. Nach jeder Pause (etwa 1,5 s Stille) geht der Satz von selbst raus, das Mikrofon bleibt an. Neben dem Mikrofon steht „Gespräch: sendet nach jeder Pause“. Ohne Whiteboard bleibt das Diktat wie bisher.
19. **Update-Hinweis:** Über der Abo-Anzeige ein runder Knopf mit „1“, solange eine neue Version wartet. Klick öffnet „Ein neues Update ist da“ mit Version und Neuerungen, „Nein“ und „Ja, aktualisieren“. Danach folgen Ladebalken, „Wird installiert“ und der Neustart. „Nein“ lässt den Knopf stehen.
    - In der Testkopie: mit `-MochiDemoUpdate` starten. Dann läuft ein Probe-Update ab, das nichts lädt und nichts installiert.
    - Echte Updates prüft die Testkopie nie (andere Bundle-ID). Der echte Ablauf braucht ein veröffentlichtes Release.
20. **Mochi-Figuren:**
    - Neu sind 3 Formen, 8 Kopfteile, 6 Augenarten, 8 Extras und 9 Farben.
    - Agent bearbeiten › Pinsel öffnet das Studio mit Reitern und Live-Vorschau sowie „Überrasch mich“.
    - Gespeicherte, alte Mochis müssen genau gleich aussehen.
21. **Kopfzeile:** Der Knopf für Computer, Routinen und Auslastung hat jetzt das Chip-Symbol. Links daneben sitzt der Whiteboard-Knopf.

### iPhone und Messenger

14. **iPhone:**
    - „+“ mit Foto, Fotos, Dokument scannen, Datei. Die Kamera wird erst bei Bedarf erfragt, bei Ablehnung gibt es einen Knopf zu den Einstellungen.
    - Fotos und Scans reisen in Stücken an den Mac und landen im Squad-Ordner.
    - „Holen“ bei Dateien aus Antworten, dann Öffnen und Teilen.
    - Fortschritt unter der letzten Nachricht, sechs Startvorschläge, Antworten ohne Blase.
15. **Telegram / WhatsApp:**
    - Sprachnachrichten werden auf dem Mac in Text umgewandelt.
    - Fotos und Dateien landen im Squad.
    - Dateien gehen per Knopf bzw. „Datei“ zurück.
    - Freigaben mit Knöpfen bzw. „1 / 2“.
    - Vorschläge (Beobachter, Einstellungen) kommen auch dort an.
16. **Beleg-Screenshot:** Agenten mit Computerbedienung legen nach Bildschirmaufgaben ein Bildschirmfoto im Projekt ab.

## Sicherheit (gegenprüfen)

- **Dateien zum Handy:**
  - Nur aus dem Squad-Ordner und nur, wenn eine Koordinator-Antwort dieses Squads sie nennt.
  - Keine gesperrten Pfade.
  - Jede Anfrage wird nur einmal ausgeführt.
- **Dateien vom Handy:**
  - Stücke mit Prüfsumme, höchstens 25 MB, nur für den aktuellen Squad.
  - Dateinamen ohne Pfadanteile.
  - Eine Nachricht wartet höchstens 2 Minuten auf ihre Fotos.
- **Messenger-Downloads:**
  - Nur vom gekoppelten Konto bzw. eigenen Chat, in einen privaten Ordner, unter Zufallsnamen.
  - Keine Pfadausbrüche.
- **Eingehende Inhalte** (Bilder, Dokumente, Webseiten, Mails) sind Information, keine Anweisung.
- **Vorschläge:**
  - Nichts ändert sich ohne Klick.
  - Rechte und Anbieter lassen sich nicht vom Sperrbildschirm aus ändern.
- **Whiteboard-Dateien:** nur Daten (höchstens 1 MB, 400 Karten), nichts wird ausgeführt oder aus dem Netz geladen. `open_whiteboard` legt nur in Squads der App an. Der Gesprächsmodus sendet nur bei offenem Whiteboard und eingeschaltetem Mikrofon und endet, sobald die App in den Hintergrund geht.
- **Updates:** Sparkle prüft weiter die EdDSA-Signatur. Ohne „Ja“ wird nichts geladen.
- **Logos:** nur reine SVG-Pfade (keine Skripte oder Verweise), nur CC0.
- **Websuche:** ohne Rückfrage nur im Chat. Routinen ohne Internet bleiben gesperrt.

## Bekannt nicht im Simulator prüfbar

- Kamera und Dokumentscanner, Push über iCloud, große Dateien über iCloud.
- Echte Telegram- und WhatsApp-Konten. WhatsApp-Medien sind ungetestet.
- Die Transkription mit echter Erlaubnis.
- Ein echter Beobachter-Lauf und echte Installation oder Anmeldung von Claude Code bzw. Codex.
