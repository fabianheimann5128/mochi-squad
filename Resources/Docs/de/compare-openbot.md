---
title: Mochi Squad und OpenBot
summary: Ein sachlicher Vergleich mit OpenBot von Synthetify Labs, einer weiteren App, in der mehrere CLI-Agenten für dich arbeiten. Hier steht, worin sich die beiden unterscheiden und wo OpenBot vorne liegt. Stand 29. November 2026.
app: 0.3.2
---

Auch OpenBot ([github.com/nightly-labs/openbot](https://github.com/nightly-labs/openbot)) lässt Codex und Claude Code als Gruppe dauerhafter Agenten laufen, und zwar mit den Abos, die du schon hast. Wenn du dich zwischen den beiden entscheiden willst, helfen dir die folgenden Unterschiede. Alle Angaben zu OpenBot stammen aus der README, der [Lizenzdatei](https://github.com/nightly-labs/openbot/blob/main/LICENSE) und der [Preisseite](https://openbot.run/pricing) des Projekts, Stand **29. November 2026**. Dort ändert sich oft etwas, schau also am besten selbst noch einmal nach.

## Auf einen Blick {#at-a-glance}

| | Mochi Squad | OpenBot |
|---|---|---|
| Lizenz | Apache-2.0 | seit 20. August 2026 PolyForm Noncommercial 1.0.0, davor Apache-2.0 |
| Nutzung bei der Arbeit | kostenlos, ohne Gebühr pro Person | kostenlos für private Nutzung und für nichtkommerzielle Einrichtungen wie Vereine und Schulen. Kommerzielle Nutzung braucht eine bezahlte Lizenz: 10 € im Monat für eine Person, 25 € im Monat für ein Team aus zwei; weitere Plätze, jährliche Zahlung und gehostete Server haben eigene Preise auf der Preisseite |
| Was ein Agent von Haus aus darf | Er arbeitet in einer Sandbox („Nur anschauen“ oder „Im Squad-Ordner arbeiten“). Vollzugriff bekommt er nur, wenn du ihn für diesen Agenten einschaltest. | Vollzugriff ohne Rückfrage (`danger-full-access`, Freigabe `never`), nachdem du beim ersten Start einmal zugestimmt hast |
| App | native Mac-App (Swift) | Electron-App |
| Computer | Mac (macOS 14 oder neuer) | macOS, Windows, Linux, Server und Docker |
| Handy | iPhone-App, die du selbst mit Xcode baust (nicht im App Store); Telegram und WhatsApp | Apps für iPhone und Android, dazu der Browser |
| Agent-Programme | Claude Code und Codex | Codex, Claude Code, Grok, Gemini und etwa zehn weitere |
| Konto beim Anbieter | keins, denn Mochi Squad betreibt keinen Server | optional, für den Fernzugriff und gehostete Server |
| Neue Versionen | sobald eine Version fertig und geprüft ist | fast täglich |

## Wo OpenBot vorne liegt {#where-openbot-is-ahead}

Der Fairness halber:

- **Mehr Plattformen.** Für Windows, Linux, Android und den Browser gibt es Mochi Squad noch nicht.
- **Mehr Agent-Programme.** Mochi Squad unterstützt nur Claude Code und Codex.
- **Server, die ständig laufen.** OpenBot läuft auch auf einem Heimserver oder in Docker. Bei Mochi Squad muss dein Mac wach sein (siehe [Wach halten](keep-awake.md)).

## Was bei Mochi Squad anders ist {#where-mochi-squad-is-different}

- **Dauerhaft kostenlos, auch für die Arbeit.** Mehr dazu unter [Mochi Squad bei der Arbeit](work-and-license.md).
- **Von Haus aus abgesichert.** Neue Agenten starten in der Sandbox von Claude Code oder Codex, und über Vollzugriff entscheidest du für jeden Agenten einzeln. Mehr dazu unter [Zugriffsstufen](access-levels.md).
- **Schlank.** Mochi Squad ist eine native Mac-App und bringt keine eigene Browser-Engine mit.
- **Bestätigte Zustellung** ([iPhone-App](iphone-app.md#receipts)). Der Mac bestätigt jede Nachricht von deinem Handy erst, wenn sie auf seiner Festplatte gespeichert ist, und hebt sie auf, bis sie erledigt ist; „Gelesen“ erscheint erst, wenn der Verlauf des Koordinators die Nachricht enthält. Kommt keine Bestätigung, schickt das Handy sie bis zu 30 Minuten lang erneut und zeigt sie danach als nicht zugestellt an, damit du sie noch einmal senden kannst.

## Umsteigen {#moving-over}

Deine Anmeldungen bei Claude Code und Codex, deine Skills und deine Projektordner bleiben, wo sie sind. Installiere Mochi Squad ([Installieren](install.md)), öffne dieselben Ordner als Squads und leg deine Agenten an ([Dein erster Agent](first-agent.md)).

> [!NOTE]
> Mochi Squad ist ein unabhängiges Projekt und weder mit Synthetify Labs noch mit OpenBot verbunden. „OpenBot“ ist der Name ihres Produkts. Wenn du auf dieser Seite einen Fehler entdeckst, [sag uns Bescheid](feedback.md), dann korrigieren wir ihn.
