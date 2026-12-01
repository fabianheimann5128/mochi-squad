---
title: Mochi Squad und OpenClaw
summary: Ein sachlicher Vergleich mit OpenClaw (früher Clawdbot und Moltbot), dem quelloffenen persönlichen Agenten, den du über Messenger erreichst. Stand 29. November 2026.
app: 0.3.2
---

OpenClaw hieß zuerst **Clawdbot** und danach **Moltbot**. Es ist ein kostenloser, quelloffener persönlicher Agent, der auf deiner eigenen Hardware läuft und dem du über Messenger schreibst. Die Angaben zu OpenClaw stammen aus seiner [README](https://github.com/openclaw/openclaw) und seiner Dokumentation zu [mehreren Agenten](https://docs.openclaw.ai/concepts/multi-agent) und zur [Mac-App](https://docs.openclaw.ai/platforms/mac/bun), Stand **29. November 2026**.

## Auf einen Blick {#at-a-glance}

| | Mochi Squad | OpenClaw |
|---|---|---|
| Gedacht für | einen Squad aus Agenten mit eigenen Namen für deine Projekte, in einer Mac-App | persönliche Agenten, denen du in deinen Messengern schreibst; mehrere getrennte Agenten mit je eigenem Arbeitsbereich können in einem Gateway laufen |
| Lizenz und Kosten | Apache-2.0, kostenlos | MIT, kostenlos |
| Wo es läuft | auf deinem Mac | auf deinem Computer oder Server: macOS, Linux, Windows (WSL2) |
| Modelle | Claude Code und Codex, also die offiziellen Programme mit deinem eigenen Abo | viele gehostete und lokale Modelle, darunter Claude und Codex |
| Was ein Agent von Haus aus darf | Er arbeitet in der Sandbox („Nur anschauen“ oder „Im Squad-Ordner arbeiten“). Vollzugriff bekommt er nur, wenn du ihn einschaltest. | Werkzeuge laufen in der Hauptsitzung direkt auf dem Computer, sofern du keine Sandbox einrichtest |
| So nutzt du es | native Mac-App mit Chat, Whiteboard und Squad-Chat; iPhone-App, die du selbst mit Xcode baust; Telegram und WhatsApp | über Messenger (WhatsApp, Telegram, iMessage, Signal, Slack, Discord und weitere), dazu Begleit-Apps |
| Einrichtung | App installieren, Ordner wählen | Installer über die Befehlszeile (macOS, Linux, WSL2); auf dem Mac auch eine App, die eine lokale Einrichtung ohne Terminal übernimmt |

## Wo OpenClaw vorne liegt {#where-openclaw-is-ahead}

- **Deutlich mehr Messenger und Modelle,** darunter auch lokale Modelle.
- **Mehr Plattformen,** auch Linux und Windows.
- **Ebenfalls mehrere Agenten,** jeder mit eigenem Arbeitsbereich, angesteuert aus deinen Messengern.
- **Eine sehr große Community** mit vielen Erweiterungen.

## Was bei Mochi Squad anders ist {#where-mochi-squad-is-different}

- **Von Haus aus abgesichert.** Neue Agenten starten in der Sandbox von Claude Code oder Codex. Vollzugriff schaltest du für jeden Agenten einzeln und bewusst ein. Mehr dazu unter [Zugriffsstufen](access-levels.md) und im [Sicherheitsmodell](security.md).
- **Ein Squad, dem du zuschauen kannst.** Mehrere Agenten mit eigenen Aufgaben, ein Koordinator, ein gemeinsamer Squad-Chat, den alle sehen, und eine Live-Ansicht, in der du siehst, was jeder gerade tut. Mehr dazu unter [Computer-Ansicht](context-and-computer.md).
- **Eine signierte Mac-App,** die sich selbst aktualisiert, nachdem sie dich gefragt hat.
- **Die offiziellen Programme.** Deine Agenten sind das unveränderte Claude Code und Codex, angemeldet mit deinem eigenen Abo.

> [!NOTE]
> Mochi Squad ist ein unabhängiges Projekt und weder mit OpenClaw noch mit seiner Stiftung verbunden. „CloudBot“ wird oft mit dem alten Namen Clawdbot verwechselt. Wenn du einen Fehler entdeckst, [sag uns Bescheid](feedback.md).
