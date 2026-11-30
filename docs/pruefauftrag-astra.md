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
3. **Einstieg:** Der Chat mit dem Koordinator beginnt mit „Was willst du erledigen?“ und sechs Zielen.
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
- **Logos:** nur reine SVG-Pfade (keine Skripte oder Verweise), nur CC0.
- **Websuche:** ohne Rückfrage nur im Chat. Routinen ohne Internet bleiben gesperrt.

## Bekannt nicht im Simulator prüfbar

- Kamera und Dokumentscanner, Push über iCloud, große Dateien über iCloud.
- Echte Telegram- und WhatsApp-Konten. WhatsApp-Medien sind ungetestet.
- Die Transkription mit echter Erlaubnis.
- Ein echter Beobachter-Lauf und echte Installation oder Anmeldung von Claude Code bzw. Codex.
