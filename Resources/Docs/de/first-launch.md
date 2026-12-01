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

Dieser Schritt bietet dir die [iPhone-App](iphone-app.md) (die du selbst mit Xcode baust), Telegram und WhatsApp an. Einrichten kannst du sie auch später in den Einstellungen unter **Dein Handy**. Klick dann auf **Los geht's**.

## Was du danach siehst {#what-you-see-next}

Jetzt öffnet sich das Hauptfenster, und dein Koordinator ist schon ausgewählt. Von links nach rechts siehst du:

- **Die Symbolleiste** mit diesen Knöpfen: neuer Agent, Prozesse, Konnektoren, Skills und Mochi Memory. Weiter unten folgen dein Abo-Verbrauch, Was ist neu, Feedback und ein Knopf mit deinem Anfangsbuchstaben, der die Einstellungen öffnet.
- **Die Chatliste**: ganz oben das Squad-Menü und das Archiv-Symbol, darunter der Squad-Chat, deine Agenten und **Weitere Chats**.
- **Den Chat** mit dem Agenten, den du gerade ausgewählt hast.
- **Die rechte Spalte** mit den Tabs **Computer**, **Routinen** und **Kontext**. Sie ist beim Start zu; der Bildschirm-Knopf oben rechts im Chat öffnet sie.

Als Nächstes kannst du [deinen Koordinator kennenlernen](meet-the-coordinator.md) oder [deinen ersten Agenten anlegen](first-agent.md).
