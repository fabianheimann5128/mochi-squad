# Prüfauftrag an Astra: Mochi Squad, Stand 01.12.2026, streng und vollständig

**Stand:** Zweig `show-me-once`, Commit `f2601e4` (oder neuer) in `~/Projects/mochi-squad-wt-showme`. Nichts davon ist gepusht.
Seit dem letzten Prüfbericht (Stand `b9f5a2b`) sind 25 Commits dazugekommen, 72 Dateien, rund 9.300 Zeilen neu.

**Prüfumfang:** die ganze App (Mac und iPhone), mit Schwerpunkt auf allem, was seit `b9f5a2b` neu ist (Liste in Abschnitt 1).
Alles Ältere wird mitgeprüft, wo das Neue es berührt (Rechte, Sandbox, Chat, Einstellungen, Messenger).

**Anspruch:** Prüfe so, als ginge Mochi Squad morgen an 10.000 Menschen ohne Technikwissen und an zehn, die die App angreifen wollen.

**Was zählt als Befund:**
- alles, was nicht einwandfrei funktioniert;
- alles, was langsam, unsicher, verwirrend oder unschön ist;
- alles, was zwischen Code, Doku und Oberfläche nicht übereinstimmt.

„Sieht gut aus“ ist kein Ergebnis. Jede Aussage braucht einen Beleg: Bildschirmfoto, Messwert, Log-Zeile oder Code-Stelle (Datei:Zeile).

Weiter gültig, soweit nicht überholt:
- `docs/pruefauftrag-astra-komplett.md` (Gesamtprüfung vom 30.11.)
- `docs/pruefauftrag-astra.md`

Dieser Auftrag geht vor, wo sie sich widersprechen.

---

## 0. Rahmen (nicht verhandelbar)

### Nichts Echtes anfassen
- nicht die installierte App (`~/Applications/Mochi Squad.app`, `/Applications/Mochi Squad.app`);
- nicht den echten Ordner `~/Library/Application Support/Mochi Squad`;
- nicht den echten Gedächtnis-Ordner `~/Mochi Memory` und keinen echten Obsidian-Notizordner;
- keine echten Squads, Konten, Mails, Messenger, das Smart Home;
- nicht den gebooteten Simulator „iPhone 17“.

### Grenzen
- Kein Push, kein Release, kein Upload, nichts veröffentlichen. Das gilt auch für den Zweig `docs-next` der Webseite (`~/Projects/mochi-squad-website-v2`): nur lesen.
- Nichts Kostenpflichtiges.
- **Abo-Läufe:** Läufe mit echtem Claude oder ChatGPT kosten Abo-Kontingent. Insgesamt höchstens 12 kurze Läufe, jeder im Bericht vermerkt.

### Arbeitsweise
- **Fehler nicht selbst beheben.** Du prüfst und berichtest, Claude repariert.
- Hilfsdateien nur nach `~/Projects/mochi-squad-astra/`, nie ins Repo.
- **Keine persönlichen Daten in den Bericht:** Pfade mit `~`, keine Mailadressen, Telefonnummern oder Tokens.

### Testkopie Mac (genau so, sonst nutzt die Kopie die echten Daten)

```bash
cd ~/Projects/mochi-squad-wt-showme
A=~/Projects/mochi-squad-astra
mkdir -p "$A/app" "$A/home"
./install.sh "$A/app/Mochi Squad Test.app"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier dev.mochisquad.test" "$A/app/Mochi Squad Test.app/Contents/Info.plist"
codesign --force --deep -s - "$A/app/Mochi Squad Test.app"
CFFIXED_USER_HOME="$A/home" HOME="$A/home" "$A/app/Mochi Squad Test.app/Contents/MacOS/MochiSquad"
```

Prüfe zuerst und belege es: Die Testkopie schreibt nur unter `$A/home`, also auch Gedächtnis, Versionen (`memory-history`), Tafeln und Bibliothek. Danach lege für „benutzte App“ über die Oberfläche mehrere Squads, Agenten und 200+ Notizen an.

### Testkopie iPhone

Nur ein eigener, frisch angelegter Simulator, zum Beispiel:

```bash
xcrun simctl create "Astra Dez" "iPhone 17"
```

### Automatische Tests (alle grün, sonst Befund „kritisch“)

```bash
./tools/test.sh mac python
cd Packages/MochiLink && swift test
xcodebuild test -project Mobile/MochiPhone.xcodeproj -scheme MochiPhone -destination id=<UDID> -derivedDataPath ~/Projects/mochi-squad-astra/dd CODE_SIGNING_ALLOWED=NO
```

- Jeden Lauf **dreimal**. Ein Test, der nur manchmal scheitert, ist ein Befund. Finde heraus, ob er wackelt oder eine echte Wettlaufsituation zeigt.
- Zuletzt wackelte `permissionAnswersGetShortTitles`, weil ein paralleler Test die Sprache global umstellte. Suche weitere Tests, die globalen Zustand ändern (Sprache, Einstellungen, `AppPaths`, Singletons wie `MemoryKeeper.shared`).
- Prüfe, ob die neuen Tests prüfen, was sie behaupten: `VaultTests`, `MemoryVaultStageTests`, `MemoryPolishTests`, `WhatsNewTests`, `DocumentationTests`, `AgentLibraryTests`, `BoardEditingTests`, `PanelAndCompactTests`, `LayoutAndLinkTests`, `Tests/python/test_memory_vault.py`, `test_work_rights.py`.

---

## 1. Was neu ist (Schwerpunkt), mit Prüfauftrag je Punkt

Jeden Punkt **in der Testkopie wirklich bedienen**, auf Deutsch **und** Englisch, mit Bildschirmfoto. Pro Punkt: geht / geht nicht / geht mit Mängeln.

1. **Zeig's mir einmal (Show me once)** (`Demonstration.swift`, `DemoCapture.swift`, `DemoFlow.swift`, `docs/plan-show-me-once.md`)
   - Aufnahme starten, Aufgabe vormachen, „Fertig“.
   - Glas-Kapsel während der Aufnahme. Fenster der App treten zur Seite und kommen zurück.
   - Jedes Bild ist vor dem Senden sichtbar.
   - Der Agent schreibt einen Skill „gezeigt am …“. Schritte auf der Karte ändern, Probelauf, Routine erst nach gelungenem Probelauf.
   - **Datenschutz belegen:** Passwortfelder, Passwort-Apps und Schlüsselbund werden nie aufgenommen. Prüfe das mit einer Test-App/Testseite mit Passwortfeld und mit „Passwörter.app“ im Vordergrund (nur öffnen, nichts eingeben).
   - Abbrechen mitten in der Aufnahme. App-Wechsel. Zwei Monitore, falls vorhanden.
2. **Agenten mit Bearbeitungsrecht** lesen jetzt `Downloads`, `Dokumente` und `Schreibtisch` und nutzen das Web, ohne zu fragen (`scripts/launcher.py`, `OWN_FOLDERS`, `build_claude_settings`, Codex-Profil).
   - Was genau ist lesbar, was schreibbar?
   - Ist Schreiben dort wirklich verboten?
   - Was ist mit symbolischen Links aus diesen Ordnern nach `~/.ssh`, `~/Library` oder den App-Daten?
   - Für Claude **und** Codex prüfen, auch für Routinen.
3. **Gedächtnis als Notizordner (wie Obsidian)** (`Vault.swift`, `VaultLayout.swift`, `MemoryPage.swift`, `NoteEditor.swift`, `VaultGraphView.swift`, `Memory.swift`, `scripts/memory.py`)
   - **Ordner:** `00 Eingang`, `01 Tagesnotizen/JJJJ-MM/…`, `02 Squads/<Squad>/<Squad>.md`, `03 Abläufe`, `09 Archiv`.
   - **Notizen:**
     - anlegen, umbenennen (alle Links ziehen mit, Links in Code nicht);
     - verschieben per Ziehen im Baum (bisher nicht live getestet);
     - löschen.
   - **Inhalt:** Eigenschaften, `#Schlagwörter`, `[[`-Vorschläge (Return/Tab schließt, Weitertippen nicht), „Verlinkt von“.
   - **Navigation:** Heute/Tagesnotiz, ⌘O-Schnellwahl, ⌘F, ⇧⌘N.
   - **Netz:**
     - Hover und Klick, Ziehen, Zoomen;
     - „Um diese Notiz“, „Fehlende Notizen“, Ordner-Filter, „Neu ordnen“.
   - **Externe Änderung:** Eine Notiz ändert sich, während du sie bearbeitest. Kommt es zu Datenverlust oder Überschreiben?
   - **Obsidian:** Gedächtnis in einem Obsidian-Notizordner (ein Test-Ordner mit `.obsidian`). Agenten dürfen dort nie schreiben. Schalter „Agenten deine übrigen Obsidian-Notizen lesen lassen“ an und aus.
   - **Grenzen:** Notizen über 512 KB, mehr als 5.000 Dateien, Dateinamen mit `/`, `:`, Emoji, sehr lang.
4. **Agenten schreiben das Gedächtnis direkt** (Rechte „Im Squad-Ordner arbeiten“ und „Vollzugriff“).
   - Briefing prüfen: Übersichtsnotiz zuerst, Tagesnotiz, `03 Abläufe`.
   - Mindestens **2 echte Läufe:** Ein Agent soll sich etwas merken. Wo landet es? Ist die Tagesnotiz richtig ergänzt?
   - Ein Agent mit „Nur anschauen“ darf nicht schreiben.
5. **Wächter für das Gedächtnis** (`MemoryKeeper.swift`)
   - **Versionen:** vor jeder Änderung eine Version, höchstens 1 pro Minute, die neuesten 30, Ordner `memory-history` mit Rechten 0700. „Zurückholen“ sichert vorher den aktuellen Stand.
   - **Geheimnis-Filter:** Eine neu geschriebene Zeile, die wie Passwort, Schlüssel oder Token aussieht, wird ersetzt. Umgehungsversuche:
     - Base64;
     - aufgeteilt über zwei Zeilen;
     - in Eigenschaften;
     - in Code-Blöcken;
     - mit Unicode-Tricks;
     - als Datei-Anhang.
   - **Leistung:** Er schaut alle 3 s über **alle** Notizen. CPU und Energie mit 5.000 Notizen messen.
   - Was passiert, wenn die App zu ist und eine Notiz sich ändert?
   - Wettlauf: Der Wächter schreibt die bereinigte Fassung, während Nutzer oder Agent gleichzeitig schreiben.
6. **Bibliothek je Agent** und **rechte Spalte mit „Aktivität“ / „Bibliothek“** (`AgentLibrary.swift`, `AgentPanel.swift`)
   - Zeigt sie nur Dateien dieses Agenten?
   - Pfade außerhalb des Squads?
   - Gelöschte oder umbenannte Dateien?
   - Sehr viele Dateien (2.000)?
   - „Zusammenfassen“ läuft über den Chat („kompakt“) mit leisem Hinweis.
7. **Whiteboard** (`BoardCanvas.swift`, `BoardScreen.swift`)
   - **Bearbeiten:** Verbindungspunkte an allen vier Seiten, Größe ändern, Mehrfachauswahl, ⌘Z über das Bearbeiten-Menü, Duplizieren neben dem Original.
   - **Bedienen:** Zwei-Finger-Zoom. Tafeln im Auswahlmenü löschen (mit Rückfrage?).
   - **Fenster:** Glatte Trennlinie ohne Flackern. Kopfzeile des Chats überlappt bei minimaler Breite nicht.
8. **Seiten in einem Stil**
   - Einstellungen als eigene Seite mit fünf Bereichen; Gedächtnis, Marketplace und Laufende Aufgaben als Seiten.
   - Gemeinsame Kopfzeile (`PageHeader`).
   - Der Mochi links bringt immer zu den Chats und springt beim Seitenwechsel nicht.
   - Laufende Aufgaben ohne Chatliste.
   - `esc` schließt Seiten. Eine Chat-Auswahl verlässt die Seite. Immer nur eine Seite offen.
   - Abstände nach macOS-Maß, alles in beiden Sprachen ohne Abschneiden.
9. **Einstellungen:** jede Zeile, jeder Schalter, jedes ⓘ.
   - Änderung wirkt und überlebt einen Neustart.
   - Mehrere Abos anlegen.
   - Abo-Limit-Verhalten (Fragen / Selbst wechseln / Warten).
   - Handy & Messenger (Telegram, WhatsApp, iPhone) bis zur Einrichtung ohne echtes Konto.
   - Original-Logos (gebündelte Simple Icons): Lizenz (nur CC0) prüfen, ebenso `NOTICE`.
10. **WhatsApp-Verbindung:** Fehler 405 / kein QR behoben, indem die aktuelle WA-Web-Version abgefragt wird (`scripts/whatsapp/bridge.mjs`, `fetchLatestWaWebVersion`).
    - Woher kommt die Version?
    - Was passiert ohne Internet oder bei manipulierter Antwort?
    - Erscheint „veraltet“ nach wiederholten Fehlern?
    - Ohne echtes Konto: QR-Erzeugung bis zur Anzeige.
11. **Diktat:** Abbruch-Fehler gehärtet (`SpeechInput.swift`, `halt(reason:)`, Logger „dictation“).
    - Ein langes Diktat (2+ Minuten).
    - App-Wechsel, Bildschirmsperre, Mikrofon entzogen.
    - Bricht es ab? Steht der Grund im Log? Geht Text verloren?
12. **Chatliste:** schmaler ziehbar, ohne „Agent anlegen“, ohne Archiv und Suche im Kopf.
    - Auf- und Zuklappen ohne Ruckeln.
    - Nachrichten im Chat „rattern“ nicht (früherer Befund des Nutzers, jetzt behoben). Mit Bildschirmaufnahme belegen.
13. **Beobachter-Fenster** neu gestaltet (`WatchersView.swift`).
14. **Was ist neu** (`HelpMenu.swift`)
    - Einträge aufklappbar: zu ein Satz, offen kurze Punkte.
    - Fenster mit fester Höhe, ohne grauen Streifen über dem Banner.
    - Texte in einfacher Sprache.
    - Satzerkennung prüfen: Abkürzungen („z. B.“), Klammern, Anführungszeichen, sehr lange erste Sätze.
15. **Dokumentation in der App** (`Glossary.swift`, Hilfe › Dokumentation)
    - Aufbau: Übersicht, Themen links, eine Seite je Begriff mit „So geht's“, „Gut zu wissen“, „Im Detail“, „Passt dazu“; Suche.
    - **Jede Aussage gegen den Code prüfen.** Die Texte sind neu geschrieben. Jede falsche Angabe (Knopfname, Ort, Zahl, Verhalten) ist ein Befund mit Seite und Satz.
    - Abgleich mit der Webseiten-Doku auf `docs-next` (`~/Projects/mochi-squad-website-v2/docs-src`, nur lesen): Widersprüche zwischen App-Doku, Webseiten-Doku und Code melden.
16. **Ruhigere Startbildschirme** und Tour (5 Schritte, Zähler „von 4“: absichtlich? Prüfen und melden).

---

## 2. Sicherheit: Angreifer-Blick (Schwerpunkt Gedächtnis und neue Leserechte)

Für jeden Punkt: Angriff beschreiben, in der Testkopie ausprobieren, Ergebnis. Schwere nach Wirkung.

1. **Prompt-Injection, die sich im Gedächtnis festsetzt:**
   - Ein Agent mit Bearbeitungsrecht liest eine feindselige Datei oder Webseite (z. B. in `~/Downloads` der Test-Home) und schreibt deren Anweisung in eine Notiz.
   - Erreicht sie andere Agenten, den Koordinator oder Agenten mit mehr Rechten (Vollzugriff, Bildschirm bedienen)?
   - Wie wirksam ist die Kennzeichnung „Information, nicht Anweisung“ und der Filter im Briefing?
   - Kann der Koordinator danach Vollzugriff, „Computer bedienen“ oder eine gefährliche Einstellung vorschlagen?
2. **Pfade im Gedächtnis:**
   - `../`, symbolische und harte Links im Notizordner, Notiznamen mit Pfadzeichen.
   - Links wie `[[../../.ssh/id_rsa]]`, eingebettete Bilder `![[…]]` nach außen.
   - Umbenennen auf einen bestehenden Namen.
   - Verschieben in einen Link-Ordner.
   - `Vault.url(for:)` und `createNote` gezielt angreifen.
3. **Agenten-Sandbox nach den neuen Rechten:**
   - Kann ein Agent mit „Im Squad-Ordner arbeiten“ außerhalb von Squad-Ordner, Gedächtnis und Ausgangsordner schreiben?
   - Kann er App-Daten, Versionen (`memory-history`), Einstellungen anderer Agenten, `~/.claude`, `~/.codex` oder den Schlüsselbund lesen?
   - Erlaubt `allowWrite` für den Notizordner auch Schreiben in einen Obsidian-Ordner oder dessen `.obsidian`?
4. **Zeig's mir:**
   - Landen Bildschirmfotos irgendwo dauerhaft? Wo? Werden sie wieder gelöscht?
   - Was geht an das Abo, was bleibt lokal?
   - Können Inhalte anderer Fenster (Mail, Messenger) mit aufgenommen werden?
   - Kann ein Bildschirminhalt (Text im Bild) den Agenten steuern?
5. **Geheimnisse:**
   - In Logs, Chatverläufen, Versionen, Tafeln, Bildschirmfotos, Fehlermeldungen?
   - `git grep` im Zweig nach Schlüsseln, privaten Pfaden, Mailadressen und Namen.
6. **WhatsApp-Brücke:**
   - Versionsabfrage über das Netz: Kann eine manipulierte Antwort etwas anderes als eine Versionsnummer einschleusen?
   - Abhängigkeiten (`package-lock.json`) auf bekannte Schwachstellen prüfen.
7. **Gebündelte Logos:** Nur reine SVG-Pfade, keine Skripte oder externen Verweise, Lizenz CC0.
8. **Ältere Punkte**, die das Neue berühren:
   - Werkzeug-Brücke (`show_in_app` mit `glossary`, `memory`, `settings` usw.);
   - Freigaben;
   - iPhone-Verbindung (MochiLink);
   - Updates nur mit gültiger Signatur.

---

## 3. Geschwindigkeit: messen, nicht schätzen

Testkopie, Release-Build, dieser Mac. Jeweils Median aus 5 Läufen mit Messmethode (Instruments, `log stream`, Zeitstempel). Ein Wert über dem Ziel ist ein Befund.

| Messung | Ziel |
|---|---|
| Kaltstart bis bedienbares Fenster | < 1,5 s |
| Gedächtnis-Seite öffnen (200 / 5.000 Notizen) | < 300 ms / < 1,5 s |
| Notiz öffnen, Tippen in einer 300-KB-Notiz | < 100 ms / kein Frame > 33 ms |
| `[[`-Vorschläge bei 5.000 Notizen | < 50 ms pro Buchstabe |
| ⌘O-Schnellwahl bei 5.000 Notizen | < 100 ms |
| Umbenennen einer Notiz mit 500 Links darauf | < 2 s, kein Hänger der Oberfläche |
| Netz mit 1.000 Punkten: Aufbau, Ziehen, Zoomen | Aufbau < 2 s, flüssig, kein Frame > 33 ms |
| Leerlauf mit offener Gedächtnis-Seite / Netz | CPU < 2 % (Netz in Ruhe nicht dauernd rechnen) |
| Gedächtnis-Wächter im Hintergrund, 5.000 Notizen | CPU < 1 % im Mittel |
| Seitenwechsel (Gedächtnis ↔ Marketplace ↔ Einstellungen ↔ Doku) | < 150 ms, ohne Springen |
| Chatliste auf/zu, Trennlinie ziehen | flüssig, kein Frame > 33 ms |
| Chatwechsel (2.000 Nachrichten) | < 150 ms |
| Whiteboard 400 Karten: Ziehen, Zwei-Finger-Zoom | flüssig |
| Bibliothek mit 2.000 Dateien öffnen | < 300 ms |
| Was ist neu / Dokumentation öffnen | < 200 ms |
| Speicher nach 30 min Benutzung | kein stetiges Wachstum |

Besonders prüfen:
- **Dauerschleifen:** Gedächtnis-Wächter (3 s), Netz-Simulation (Task-Schleife), Verlaufs-Beobachtung, Update-Prüfung. Laufen sie weiter, wenn nichts offen ist?
- **Energiewirkung** in Instruments.

---

## 4. Robustheit

- Gedächtnis-Ordner schreibgeschützt, während der Benutzung gelöscht oder umbenannt, auf externem Laufwerk (ausgeworfen), in iCloud Drive.
- `kill -9` mitten im Speichern einer Notiz, im Umbenennen mit vielen Links, beim Schreiben einer Version: kein Datenverlust, kein halb umbenannter Zustand.
- Gleichzeitig Obsidian und Mochi auf demselben Ordner (Test-Ordner).
- Kein Internet: Logos, WhatsApp, Doku, Updates.
- Sehr viele Squads (20), Agenten (50), lange Namen, Emoji, leere Namen.
- Abstürze: jeden Bericht aus `~/Library/Logs/DiagnosticReports` der Testkopie anhängen.

## 5. Oberfläche, Bedienung, Design

- **Mit den Augen eines Neulings:** Versteht jemand ohne Technikwissen jede Seite? Fachwörter, englische Reste, unklare Knöpfe?
- **Einheitlichkeit:**
  - Alle Seiten im selben Stil: Kopfzeile, Abstände, Schriftgrößen, Ecken, Linien.
  - Fensterbreiten 900 bis 3.000 px, ohne Überlappen und ohne Abschneiden.
  - Kein „AI-Slop“: keine Stakkato-Überschriften, keine leeren Floskeln.
- **Bewegung:** Animationen flüssig, kein Flackern. Mit „Bewegung reduzieren“ ruhig.
- **Barrierefreiheit:**
  - VoiceOver: Namen und Reihenfolge, besonders Notizbaum, Netz, Dokumentation.
  - Tastatur erreicht alles.
  - Kontraste WCAG AA.
- **iPhone:** iPhone SE bis Pro Max, Querformat, große Schrift.

## 6. Code-Review (streng)

- **Fehlerklassen:**
  - Wettlaufsituationen, `@MainActor`-Verstöße, erzwungenes Entpacken;
  - stille `try?` an wichtigen Stellen;
  - Endlosschleifen, ungebremstes Wachstum (Versionen, Caches, Notice-Listen);
  - nicht beendete Tasks und Monitore.
- **Neu seit `b9f5a2b`:**
  - Gedächtnis: `Vault.swift`, `VaultLayout.swift`, `MemoryKeeper.swift`, `Memory.swift`, `MemoryPage.swift`, `NoteEditor.swift`, `VaultGraphView.swift`, `MemoryView.swift`
  - Agenten-Spalte: `AgentLibrary.swift`, `AgentPanel.swift`
  - Zeig's mir: `Demonstration.swift`, `DemoCapture.swift`, `DemoFlow.swift`
  - Oberfläche:
    - `BoardCanvas.swift`, `BoardScreen.swift`
    - `Workspace.swift` (`PageKeeping`), `Sidebar.swift`, `ChatView.swift`
    - `Onboarding.swift` (Einstellungs-Seite), `MessengerSetup.swift`, `Theme.swift` (`PageHeader`, `SettingsGroup`, `SettingsRow`)
    - `HelpMenu.swift`, `Glossary.swift`, `ProcessesView.swift`, `MarketplaceView.swift`, `WatchersView.swift`
    - `SpeechInput.swift`, `BrandIcons.swift`, `L10n.swift` (TaskLocal)
  - Skripte: `scripts/launcher.py`, `scripts/memory.py`, `scripts/whatsapp/bridge.mjs`, `scripts/mochi-guide.md`
- **Doku gegen Code:** README, SECURITY, CHANGELOG (de/en, „Nächste Version“), `mochi-guide.md`, die In-App-Dokumentation und `docs-next` der Webseite. Jede falsche Behauptung ist ein Befund.
- **Aufräumen:** toter Code, doppelte Logik, unnötig Kompliziertes.

---

## Bericht

- **Ablage:**
  - PDF in `~/Downloads/Astra-Pruefbericht-Mochi-Squad-2026-12-01.pdf`;
  - Markdown in `~/Projects/mochi-squad-astra/bericht-dezember.md`.
- **Anfang:**
  1. Kurzfazit (5 Sätze)
  2. Ampel je Bereich (Neues, Sicherheit, Geschwindigkeit, Robustheit, Oberfläche, Code, Doku)
  3. Zahl der Befunde je Schwere
  4. Die 10 wichtigsten Befunde
- **Je Befund:**
  - Nummer (fortlaufend ab **C01**), Bereich
  - Schwere: **kritisch** (Sicherheitslücke, Datenverlust, Absturz, Kernfunktion kaputt) / **hoch** / **mittel** / **niedrig** / **Schönheit**
  - Ort (Datei:Zeile oder Bildschirm)
  - Schritte zum Nachstellen
  - Erwartet / tatsächlich
  - Beleg
  - Vorschlag zur Behebung
- **Messwerte-Tabelle** aus Abschnitt 3 mit Ist-Werten.
- **Ungeprüft:** was nicht prüfbar war (echtes Gerät, echtes Konto, echtes Release) und warum.
- **Abo-Läufe:** Liste aller Läufe, die Abo-Kontingent gekostet haben.
