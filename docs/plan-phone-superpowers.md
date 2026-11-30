# Plan: Mac arbeitet unterwegs, Beobachter, Fotos (Zweig phone-superpowers)

Ausgangspunkt: `store-iphone` (59084ce) plus `marketplace`. Bestandsaufnahme vom 30.11.2026.

## Schon da (wird genutzt, nicht neu gebaut)

- Verschlüsselte iPhone-Verbindung (`LinkMessage`, ChaChaPoly, lokales Netz und iCloud), Empfangsquittungen, `TeamSnapshot.working`, „denkt nach“ auf dem Handy.
- Freigaben mit Erlauben/Nein auf dem Handy und im Sperrbildschirm (`Approval`, `PromptWording`, `ApprovalSummary`).
- Spracheingabe auf dem iPhone, auf dem Gerät transkribiert.
- Routinen über launchd mit „nur melden, wenn neu“ (`quiet`, `NOTHING_NEW`), Pulse mit Ruhezeiten und Doppelschutz.
- Anhänge (`Attachments.stage`) und Dateinennung in Antworten (`FileMentions`).
- Koordinator-Werkzeuge über `scripts/bridge.py`.

## Neu

### 1. Mac arbeitet, während du weg bist
- **Dateiübertragung** in MochiLink: `LinkMessage.file(FileChunk)`. Teile zu 384 KB, damit sie unter die 1-MiB-Rahmen und das iCloud-Limit passen. Höchstens 25 MB je Datei, mit Prüfsumme. Gleicher Weg in beide Richtungen.
- **Mac → Handy:** Nennt eine Antwort des Koordinators eine Datei, geht sie auf Wunsch (Knopf am Handy „Datei holen“) aufs Handy. Erlaubt sind nur Dateien aus dem Squad-Ordner oder dem Sitzungsordner, dieselben Grenzen wie `FileMentions` und gesperrte Pfade.
- **Fortschritt pro Auftrag** auf dem Handy: angekommen → arbeitet → fertig / braucht dich. Er wird aus den vorhandenen Signalen abgeleitet (Quittung, `working`, Antwort, offene Freigabe). Es gibt kein neues Protokoll, nur eine neue Anzeige.
- **Telegram und WhatsApp:**
  - Sprachnachrichten herunterladen und auf dem Mac lokal transkribieren (`SFSpeechURLRecognitionRequest`, on-device).
  - Fotos und Dokumente hereinnehmen und als Anhang in den Squad legen.
  - Dateien aus Antworten mit `sendDocument` und `sendPhoto` zurückschicken.
  - Freigaben mit Antwortknöpfen (Telegram) bzw. „1 / 2“ (WhatsApp).
- **Beleg-Screenshot:** Agenten mit Computerbedienung werden angewiesen, nach Bildschirmaufgaben einen Screenshot in den Sitzungsordner zu legen und zu nennen. Er reist dann wie jede Datei.
- **6 Startvorschläge** für Aufträge von unterwegs, im leeren Chat auf dem Handy und am Mac.

### 2. Beobachter
- **Neues Koordinator-Werkzeug** `propose_watcher(project, what, check, interval, action)`. Die App zeigt dazu eine Karte in einem Satz mit „Starten / Ändern“. Erst der Klick legt die Routine an.
- **Routine bekommt Beobachter-Felder:**
  - Bedingung
  - Intervall ab 15 Minuten
  - Ruhezeit nach einer Meldung (Standard 6 h)
  - Nachtruhe 22–7 Uhr
  - zuletzt geprüft und zuletzt gesehen
- Gemeldet wird nur, wenn die Bedingung erfüllt ist. Das prüft das Modell und antwortet mit `NOTHING_NEW` oder `TRIGGERED`. Dazu kommen Doppelschutz und Ruhezeit.
- **Liste** in der App, im Bereich Routinen: pausieren, löschen, „zuletzt geprüft“. Ein Hinweis erscheint, wenn ein Beobachter mehr als 24 Prüfungen am Tag macht.
- **Mails** nur über verbundene Dienste und nur als Entwurf. Gesendet wird nur nach Freigabe (Anweisung und Freigaberegeln bleiben wie sie sind).

### 3. Mochi sieht, was du siehst
- **iPhone:** Kamera-Knopf im Chat mit Foto, Mediathek (PhotosPicker) und Dokument scannen (VNDocumentCamera → PDF). Die Frage dazu kann man schreiben oder sprechen.
- **Übertragung** über die Dateiübertragung aus Schritt 1. Auf dem Mac `Attachments.stage` in den Squad-Ordner, dann an den Koordinator.
- **Erlaubnisse** (Kamera, Fotos) erst beim Tippen, mit einem Satz davor und einem Knopf zu den Einstellungen.

## Risiken

- **Dateien aus dem Squad schicken** öffnet einen neuen Weg nach draußen. Er ist streng begrenzt: Pfad aufgelöst, nur Squad- oder Sitzungsordner, keine gesperrten Pfade, Größenlimit, nur auf Anfrage vom gekoppelten Gerät oder an verifizierte Messenger-Chats.
- **Eingehende Bilder und Dokumente** sind Information, nie Anweisung. Sie kommen nur als Anhang mit Hinweis in die Nachricht.
- **Ogg/Opus-Sprachnachrichten** (Telegram, WhatsApp) kann macOS je nach Version nicht lesen. Dann kommt eine Antwort in einem Satz statt eines Absturzes.
- **Vom iPhone-Teil** lässt sich nur das Simulierbare prüfen. Kamera und Dokumentscanner brauchen ein echtes Gerät.
