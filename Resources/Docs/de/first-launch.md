---
title: Der erste Start
summary: Wenn du Mochi Squad zum ersten Mal öffnest, richtet sich die App in drei kurzen Schritten ein. Hier erfährst du, was dich bei jedem Schritt erwartet.
app: 0.3.2
---

## Vom Disk-Image gestartet? {#started-from-the-disk-image}

Öffnest du Mochi Squad direkt vom Disk-Image oder aus „Downloads“, fragt die App zuerst, ob sie sich in den Programme-Ordner verschieben soll. Klick auf **Verschieben**: Nur von dort aus funktionieren Updates. Mehr dazu unter [In den Programme-Ordner verschieben](install.md#move-to-applications).

## Apples Befehlszeilenwerkzeuge {#apples-command-line-tools}

Die Helfer im Hintergrund von Mochi Squad brauchen Python, und das bringen Apples kostenlose Befehlszeilenwerkzeuge mit. Falls sie auf deinem Mac fehlen, siehst du das gleich auf dem ersten Bildschirm.

1. Klick auf **Befehlszeilenwerkzeuge installieren**.
2. Folge dem Installationsprogramm, das macOS dann öffnet. Meistens ist es nach ein paar Minuten fertig.
3. Sobald die Werkzeuge installiert sind, macht Mochi Squad von allein weiter.

Falls du Apples Fenster versehentlich geschlossen hast, klick auf **Installationsfenster erneut öffnen**.

## Schritt 1: Sprache und Namen {#step-1-language-and-names}

- Wähl oben **English** oder **Deutsch**. Die Sprache kannst du später jederzeit in den [Einstellungen](settings.md) ändern.
- **Wie heißt du?** Hier trägst du deinen Vornamen ein, damit deine Agenten wissen, wie sie dich nennen sollen. Die App übernimmt ihn aus deinem Benutzerkonto auf dem Mac.
- **Wie soll dein Koordinator heißen?** Wenn du nichts änderst, heißt er Mochi.

Klick dann auf **Weiter**.

## Schritt 2: dein erster Squad {#step-2-your-first-project}

Jeder Squad arbeitet in einem Ordner. Das kann Code sein, eine Sammlung von Texten oder alles andere, was du möchtest. Weitere Squads kannst du später hinzufügen. Mochi Squad schlägt dir `~/Mochi Squad` vor und legt den Ordner für dich an. Wenn du lieber einen anderen nehmen willst, klick auf den Ordner.

Ein paar Ordner sind tabu, zum Beispiel dein ganzer Benutzerordner oder `~/Library`. Mehr dazu unter [Squads](first-project.md#which-folders-are-allowed).

Klick dann auf **Weiter**.

## Schritt 3: mit deinem Abo anmelden {#step-3-sign-in-with-your-subscription}

Hier siehst du je eine Zeile für **Claude Code** und für **Codex**, und jede zeigt dir, wie weit das Programm schon ist:

| Zustand | Was du tun musst |
|---|---|
| nicht installiert | Klick auf **Anleitung**. Dann öffnet sich die Seite, auf der du das Programm installieren kannst. |
| installiert · mit deinem …-Abo anmelden | Klick auf **Anmelden**. Wie das geht, steht unter [Anmelden](sign-in.md). |
| angemeldet | Nichts, das Programm ist startklar. |

Neben dem Zustand steht die installierte Version, zum Beispiel *angemeldet · 2.1.332*. Ist diese Version zu alt für das Modell deines ersten Agenten, sagt das eine Karte unter der Zeile und bietet **Jetzt aktualisieren** an, bevor der erste Agent startet. Mehr dazu unter [Claude Code / Codex ist veraltet](troubleshooting.md#client-out-of-date).

Ein Programm reicht völlig. Solange dieser Schritt offen ist, schaut Mochi Squad alle paar Sekunden nach. Wenn du also jetzt ein Programm installierst oder dich anmeldest, erscheint das ganz von selbst. Ist nur Codex installiert, nutzt dein Koordinator Codex.

Wenn das Symbol im Dock bleiben soll, lass **Mochi Squad im Dock behalten** angehakt. Klick dann auf **Weiter**.

## Schritt 4: Mochi auf deinem Handy {#step-4-mochi-on-your-phone}

Dieser Schritt bietet dir die [iPhone-App](iphone-app.md) (die du selbst mit Xcode baust), Telegram und WhatsApp an. Einrichten kannst du sie auch später in den [Einstellungen](settings.md) unter **Handy & Messenger**. Klick dann auf **Los geht's**.

## Was du danach siehst {#what-you-see-next}

Jetzt öffnet sich das Hauptfenster, und dein Koordinator ist schon ausgewählt. Von links nach rechts siehst du:

- **Die Symbolleiste**: oben **+** für einen neuen Agenten, der **Marketplace**, **Laufende Aufgaben** und **Werkzeuge** (verbundene Dienste, Skills, Mochi Memory und Beobachter); unten dein Abo-Verbrauch, **Hilfe** (die Sprechblase mit Fragezeichen) und das Zahnrad für die [Einstellungen](settings.md). Mehr dazu unter [Die Symbolleiste](#the-icon-bar).
- **Die Chatliste**: ganz oben das Squad-Menü und das Archiv-Symbol, darunter der Squad-Chat, deine Agenten und **Weitere Chats**.
- **Den Chat** mit dem Agenten, den du gerade ausgewählt hast.
- **Die rechte Spalte** mit den Tabs **Aktivität** und **Bibliothek**. Sie ist beim Start zu; der Chip-Knopf oben rechts im Chat (**Unter der Haube**) öffnet sie.

## Die Symbolleiste {#the-icon-bar}

Die schmale Leiste ganz links enthält runde Knöpfe. Fährst du mit der Maus darüber, steht da, was der Knopf tut.

Oben:

- **+** (<kbd>⌘N</kbd>): ein neuer Agent. Mehr dazu unter [Dein erster Agent](first-agent.md).
- **Marketplace**: eine eigene Seite für fertige Squads. Die gibt es noch nicht: Die Seite sagt *Bald da* und bietet bis dahin **Agenten anlegen** an.
- **Laufende Aufgaben**: eine Seite mit den Sitzungen aller Squads, wer auf dich wartet zuerst, jeweils mit dem, was gerade passiert, dem Auftrag, **Chat öffnen** oder **Antworten** und einem Knopf zum Anhalten. Eine kleine Zahl am Knopf zählt die laufenden Sitzungen.
- **Anfragen**: erscheint nur, solange dein Koordinator auf dein Wort zum Vollzugriff für einen Agenten wartet.
- **Werkzeuge**: ein kleines Menü mit **Verbundene Dienste** ([Konnektoren](connectors.md)), **Skills** ([Skills](skills.md)), **Mochi Memory** ([Mochi Memory](memory.md)) und **Beobachter** ([Beobachter](watchers.md)).

Einstellungen, Mochi Memory, Marketplace und laufende Aufgaben öffnen sich als Seiten, die das ganze Fenster füllen. Solange eine davon offen ist oder die Chatliste eingeklappt ist, sitzt der Mochi deines Koordinators in der Leiste: Ein Klick bringt dich zurück in seinen Chat.

Unten:

- Ein runder Knopf mit einer **1**, wenn eine neue Version von Mochi Squad da ist. Mehr dazu unter [Updates](updates.md).
- Die Abo-Anzeige. Mehr dazu unter [Abo-Verbrauch](plan-usage.md).
- **Hilfe** (die Sprechblase mit Fragezeichen): **Was ist neu?**, **Glossar & Doku** (eine Seite mit zwei Ansichten: **Einfach erklärt** sagt jeden Begriff von Mochi Squad in ein, zwei einfachen Sätzen, nach Gruppen sortiert, und **Mehr lesen** neben einem Begriff öffnet seine Seite unter **Dokumentation**, dieser Doku in der App; <kbd>⌘F</kbd> sucht), **Tour noch einmal zeigen**, **Funktion vorschlagen** und **Fehler melden**. Mehr dazu unter [Feedback](feedback.md).
- Das Zahnrad: die [Einstellungen](settings.md).

Die Tour zeigt dir deinen Koordinator, das **+** für neue Agenten, die Werkzeuge und die Einstellungen, danach fragt dich dein Koordinator, woran du arbeitest. **Tour überspringen** beendet sie vorher; **Tour noch einmal zeigen** (auch in den Einstellungen unter **Allgemein**) startet sie neu.

Als Nächstes kannst du [deinen Koordinator kennenlernen](meet-the-coordinator.md) oder [deinen ersten Agenten anlegen](first-agent.md).
