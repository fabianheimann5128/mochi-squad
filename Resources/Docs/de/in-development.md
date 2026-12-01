---
title: Neu in Mochi Squad
summary: Die neuen Funktionen der nächsten Version von Mochi Squad und von 0.3.2, 0.3.1 und 0.3.0 im Überblick, jeweils mit der Seite, die sie erklärt. Die nächste Version steht zuerst.
app: 0.3.2
---

Version 0.3.2 ist der signierte [Download](install.md) und der Quellcode auf `main`. Diese Doku beschreibt auch die nächste Version, die es noch nicht als Download gibt: Ihre neuen Funktionen stehen zuerst.

## Neu in der nächsten Version {#new-in-next}

- **Seiten in einem Stil**: Einstellungen, Gedächtnis, Marketplace, laufende Aufgaben und das Glossar sind eigene Seiten; der Mochi in der Leiste links bringt dich zurück zu deinen Chats: [Die Symbolleiste](first-launch.md#the-icon-bar), [Einstellungen](settings.md).
- **Glossar und Doku in der App**: **Hilfe › Glossar & Doku** mit **Einfach erklärt** und **Dokumentation**: [Die Symbolleiste](first-launch.md#the-icon-bar).
- **Gedächtnis als Notizordner**: Ordner, `[[Links]]`, Eigenschaften, das Netz, Tagesnotizen, <kbd>⌘O</kbd>, Agenten, die die Notizen selbst schreiben, frühere Versionen und ein Schutz vor Geheimnissen: [Mochi Memory](memory.md).
- **Aktivität und Bibliothek** in der rechten Spalte, mit jeder Datei, die ein Agent gemacht hat: [Aktivität und Bibliothek](context-and-computer.md).
- **Whiteboard-Modus** und **Gesprächsmodus**: [Whiteboard](whiteboard.md).
- **Einmal vormachen**: Mach eine Aufgabe einmal vor, während dein Mochi zuschaut, und er behält sie als Skill: [Einmal vormachen](show-me.md).
- **Beobachter**: Bitte deinen Koordinator, auf etwas zu achten: [Beobachter](watchers.md).
- **Vorgeschlagene Einstellungen** und **Fragen zu Mochi Squad**: [Der Koordinator](coordinator.md#suggested-settings).
- **Dateien direkt im Chat**: [Dateien im Chat](chat.md#files-in-the-chat).
- **Einstellungen als Seite**, mit **Apples Server erlauben** fürs Diktat und Installation von Claude Code und Codex mit einem Klick: [Einstellungen](settings.md), [Installierte Versionen](sign-in.md#installed-versions).
- **Sprachnachrichten, Fotos und Dateien** aus Telegram, WhatsApp und der iPhone-App: [Telegram und WhatsApp](messengers.md#voice-photos-files), [iPhone-App](iphone-app.md#photos-scans-files).
- **Einfachere Wörter**: **Laufende Aufgaben**, **Verbundene Dienste**, **Programmausgabe** und die Rechte **Nur anschauen**, **Im Squad-Ordner arbeiten** und **Vollzugriff**: [Zugriffsstufen](access-levels.md), [Chat](chat.md#running-tasks).

Die vollständige Liste steht im [Änderungsprotokoll](changelog.md#next-version).

## Neu in 0.3.2 {#new-in-032}

- **Veraltetes Claude Code oder Codex**: Statt eines rohen API-Fehlers sagt eine Karte *Claude Code ist veraltet (…). Für dieses Modell braucht es mindestens …* mit **Jetzt aktualisieren**. Das Update läuft erst nach deinem Klick, als du und ohne Admin-Rechte, danach startet die Sitzung des Agenten von selbst neu. Klappt es nicht: **Anderes Modell wählen** oder den offiziellen Installationsbefehl kopieren: [Claude Code / Codex ist veraltet](troubleshooting.md#client-out-of-date).
- **Installierte Versionen in den Einstellungen**: Unter **Agent-Programme** steht bei jedem Programm seine Version; dasselbe Update gibt es dort und in der Ersteinrichtung, bevor der erste Agent startet: [Einstellungen](settings.md#agent-programs).
- **In den Programme-Ordner verschieben**: Vom Disk-Image oder aus „Downloads“ gestartet, bietet die App einmal an, sich zu verschieben, damit Updates funktionieren: [In den Programme-Ordner verschieben](install.md#move-to-applications).

## Neu in 0.3.1 {#new-in-031}

- **Nachrichten stehen sofort im Chat**, mit *Wartet, bis … frei ist*, *Zugestellt* oder **Erneut senden**: [Einem Agenten schreiben](chat.md#write-to-an-agent).
- **Schritte live** (*… arbeitet …*) und eine Zusammenfassung *N Schritte* unter jeder Antwort: [Dem Agenten bei der Arbeit zusehen](chat.md#live-steps).
- **Agenten bestätigen einen neuen Auftrag** in einem Satz und geben bei längerer Arbeit kurze Zwischenstände: [Einem Agenten schreiben](chat.md#write-to-an-agent).
- **Viel schnellerer Chat**: Neue Antworten erscheinen in Sekundenbruchteilen.
- **Bessere Spracheingabe**: Apples SpeechAnalyzer ab macOS 26, die Namen deiner Agenten und Squads und eine eigene Diktiersprache: [Erkennung und Sprache](dictation-and-attachments.md#recognition).
- **Ruhigerer Start**: Die rechte Spalte ist beim Start zu ([Die rechte Spalte öffnen](context-and-computer.md#open-the-right-column)); die Konsole gibt es nur noch unter **Darstellung › Konsole zeigen**, und eine Anmeldung öffnet sich in einem eigenen Fenster ([Die Konsole](chat.md#the-console)).

## Neu in 0.3.0 {#new-in-030}

0.3.0 enthält alles, was im [Änderungsprotokoll](changelog.md) unter 0.2.1 steht; 0.2.1 gab es nie als Download.

- **iPhone-App**, nicht im App Store; du baust sie selbst mit Xcode: [iPhone-App](iphone-app.md).
- **Rechtsklick auf einen Agenten**, **Gruppen** und das **Archiv**: [Agenten](agents.md#right-click-an-agent).
- **Mochi Memory in Obsidian**: [Mit Obsidian verbinden](memory.md#connect-to-obsidian).
- **Vollzugriff ohne Rückfragen**: [Zugriffsstufen](access-levels.md#full-access-without-questions).
- **Mehrere Claude-Abos** und **Weiterarbeiten, wenn ein Abo aufgebraucht ist**: [Mehrere Abos](chatgpt-plans.md#go-on-when-a-plan-is-used-up).
- **Agenten aus dem Chat**: [Agenten anlegen](coordinator.md#creating-agents).
- **Mochi schaut nach deinen Squads**: [Der Koordinator](coordinator.md#mochi-looks-after-your-squads).
- **Für Routinen aufwecken**: [Den Mac wach halten](keep-awake.md#wake-for-routines).
- **Squads**: Eine Gruppe von Agenten mit ihrem Ordner heißt überall Squad, ihr gemeinsamer Chat [Squad-Chat](team-chat.md), und die Zugriffsstufe, die früher „Im Projekt ändern“ hieß, heißt jetzt **Im Ordner ändern**.
- **Deine Sprache**: Solange du keine wählst, richtet sich die App nach deinem Mac ([Einstellungen](settings.md)).

Die vollständige Liste steht im [Änderungsprotokoll](changelog.md).
