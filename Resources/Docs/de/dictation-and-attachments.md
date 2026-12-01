---
title: Diktieren und Anhänge
summary: Sprich eine Nachricht ein, statt sie zu tippen, und schick Bilder oder Dateien mit.
app: 0.3.2
---

## Diktieren {#dictate}

1. Klick im Eingabefeld auf das Mikrofon (**Nachricht einsprechen**).
2. Sprich los. Eine Pegelanzeige zeigt dir, dass die App dich hört.
3. Klick noch einmal darauf (**Aufnahme beenden**) oder schick die Nachricht einfach ab.

Beim ersten Mal fragt macOS, ob Mochi Squad das Mikrofon und die Spracherkennung nutzen darf. Falls du abgelehnt hast, kannst du es in den Systemeinstellungen unter Datenschutz & Sicherheit erlauben.

Die Aufnahme endet, wenn du die Nachricht abschickst, wenn du auf Stopp klickst und sobald die App in den Hintergrund geht. Diktieren funktioniert in den Chats der Agenten und im Squad-Chat.

Was du sagst, erscheint schon beim Sprechen im Feld und wird genau einmal übernommen. Du kannst während des Diktats tippen; dein Getipptes bleibt stehen.

Ist neben dem Chat ein Whiteboard offen, wird das Mikrofon zum Gespräch: Jeder Satz geht nach einer Pause von selbst raus, und das Mikrofon bleibt an. Mehr dazu unter [Whiteboard](whiteboard.md).

## Erkennung und Sprache {#recognition}

- **Ab macOS 26:** Mochi Squad nutzt Apples SpeechAnalyzer, der direkt auf dem Mac erkennt; der Ton bleibt auf deinem Mac. Beim ersten Diktat in einer Sprache lädt macOS das Sprachmodell einmalig; eine Zeile neben dem Mikrofon sagt dir das (*Das Sprachmodell für … wird einmalig geladen …*). Bietet der SpeechAnalyzer deine Sprache nicht an, übernimmt die ältere Erkennung.
- **macOS 14 und 15** und Sprachen, die der SpeechAnalyzer nicht anbietet: Die App nutzt die ältere Erkennung, nur auf dem Mac. Von selbst weicht das Diktat nie auf Apples Server aus. Kann der Mac die Sprache nicht selbst erkennen, startet das Diktat nicht und sagt dir, warum.
- **Apples Server erlauben:** ein Schalter in den [Einstellungen](settings.md) unter **Sprache**, aus, bis du ihn einschaltest. Ist er an, nutzt die ältere Erkennung Apples Server, und die Aufnahme und die Namen deiner Agenten und Squads gehen an Apple.
- **Squad-Vokabular:** Die Erkennung bekommt die Namen der Agenten deines Squads, deines Koordinators und deiner Squads sowie ein paar feste Begriffe wie Mochi, Claude, Codex und Obsidian, sonst nichts. Wie stark das hilft, dokumentiert Apple nicht eindeutig.
- **Diktiersprache:** In den [Einstellungen](settings.md) steht **Diktat** unter **Sprache**, direkt unter **App**: **Wie die App**, **Deutsch** oder **English**. So kannst du zum Beispiel bei englischer Oberfläche deutsch diktieren.

## Bilder und Dateien anhängen {#attach-images-and-files}

- Klick auf die Büroklammer (**Bilder oder Dateien anhängen**) oder zieh Dateien auf das Eingabefeld.
- Über dem Feld erscheint eine Vorschau. Mit dem **×** darauf entfernst du die Datei wieder.
- Schick die Nachricht wie gewohnt ab.

Anhänge funktionieren im eigenen Chat eines Agenten.

## Wo die Anhänge landen {#where-attachments-go}

Angehängte Dateien werden ins Projekt kopiert, nach `.mochi-squad/attachments`, und bleiben dort. Jeder Agent des Projekts kann sie lesen.

- Eine Datei darf bis zu 100 MB groß sein. Ordner werden nicht angehängt.
- In einem Projekt, das nur gelesen werden darf, kannst du keine Dateien anhängen. Deinen Text kannst du trotzdem schicken.
- Lässt sich eine von mehreren Dateien nicht anhängen, wird keine angehängt.
- Im Chat öffnet ein Klick ein Bild. Andere Dateien werden im Finder gezeigt und nie ausgeführt.
