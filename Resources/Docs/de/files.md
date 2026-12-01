---
title: Dateien, die die App anlegt
summary: Jede Datei und jeder Ordner, den Mochi Squad auf deinem Mac anlegt, falls du nachsehen, sichern oder aufräumen möchtest.
app: 0.3.2
---

Ordner legt die App so an, dass nur du sie lesen kannst. Einstellungsdateien schreibt sie in einem Schritt, damit nach einem Absturz nie eine halbe Datei übrig bleibt.

## App-Daten {#app-data}

In `~/Library/Application Support/Mochi Squad/`:

| Datei oder Ordner | Was darin steht |
|---|---|
| `settings.json` | Dein Name, der Name des Koordinators, Projekte, Sprache, weitere Abos, Messenger, Wachhalten, Gedächtnis-Ordner |
| `agents.json` | Deine Agenten. Eine beschädigte Datei wird als `agents.damaged-<time>.json` aufbewahrt. |
| `routines.json` | Deine Routinen |
| `routine-runs.jsonl` | Das Protokoll aller Routinen-Läufe |
| `routine-<id>.log` | Was der Zeitplaner zu einer Routine gemeldet hat |
| `routine-last/` | Das letzte Ergebnis jeder Routine, für „sag mir nur Bescheid, wenn es etwas Neues gibt“ |
| `locks/` | Verhindert, dass eine Routine zweimal gleichzeitig läuft |
| `skills.json`, `skills-hidden.json`, `skills/` | Skills, die du hinzugefügt hast, wer sie bekommt, und ausgeblendete verknüpfte Skills |
| `team/` | Die Squad-Chats |
| `messengers/whatsapp/` | Der WhatsApp-Helfer, seine Bibliothek und deine Sitzung |
| `sessions/` | Was jede laufende Sitzung darf. Wird bei jedem Start geleert. |
| `accounts/codex/<plan>/` | Anmeldung und Verläufe jedes weiteren ChatGPT-Abos |
| `computer-use.json` | Projekte, in denen die Bedienung des Computers schon eingeschaltet ist |
| `limits-claude.json`, `limits-codex*.json` | Der zuletzt gemeldete Verbrauch jedes Abos |
| `memory-history/` | Frühere Versionen deiner Notizen in Mochi Memory, die neuesten 30 pro Notiz |
| `demos/` | Aufnahmen von [Einmal vormachen](show-me.md), bis sie gesendet oder verworfen sind, und die Bilder, die du behalten wolltest |
| `Messenger files/` | Sprachnachrichten, Fotos und Dateien aus Telegram und WhatsApp, bevor sie in den Squad kommen |

## Cache {#cache}

In `~/Library/Caches/dev.mochisquad.app/`:

| Ordner | Was darin steht |
|---|---|
| `bin/post` | Der [post-Befehl](post-command.md), bei jedem Start neu kopiert |
| `outbox/` | Ein Postausgang pro Sitzung. Wird bei jedem Start geleert. |
| `skills/` | Die Kopie deiner Skills, die die Agenten lesen. Wird bei jedem Start neu aufgebaut. |

## Anderswo {#elsewhere}

| Wo | Was |
|---|---|
| `~/Library/LaunchAgents/dev.mochisquad.app.routine.<id>.plist` | Ein Zeitplan pro Routine, die zu einer Uhrzeit, alle paar Stunden oder bei einer Änderung in einem Ordner läuft |
| `~/Mochi Memory/` | Deine Notizen in Mochi Memory, sofern du keinen anderen Ordner gewählt hast |
| `~/Mochi Squad/` | Das erste Projekt, falls du den Vorschlag übernommen hast |
| `<project>/.mochi-squad/attachments/` | Dateien, die du an Nachrichten angehängt hast |
| `<project>/Whiteboards/` | Die Whiteboards des Squads (`.board.json`) und die Bilder, die du davon gesichert hast |
| Dein macOS-Schlüsselbund | Der Token deines Telegram-Bots |

Claude Code und Codex schreiben ihre eigenen Chatverläufe nach `~/.claude` und `~/.codex`. Die gehören zu den Programmen, nicht zu Mochi Squad.
