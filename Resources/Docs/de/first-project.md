---
title: Squads
summary: Ein Squad ist ein Ordner mit eigenem Koordinator und eigenen Agenten. Du kannst weitere Squads hinzufügen, zwischen ihnen wechseln oder einen wieder entfernen.
app: 0.3.2
---

## Was ein Squad ist {#what-a-project-is}

Jeder Squad arbeitet in einem Ordner auf deinem Mac und hat einen eigenen Koordinator, eigene Agenten und einen eigenen Squad-Chat. Lesen dürfen alle Agenten alles im Ordner ihres Squads, schreiben aber nur die, denen du es erlaubst. Wie das geht, steht unter [Zugriffsstufen](access-levels.md).

## Squad wechseln, hinzufügen oder entfernen {#switch-add-or-remove-a-project}

Klick oben in der Chatliste auf den Namen des Squads. Im Menü findest du:

- deine Squads, wobei der gerade geöffnete einen Haken hat,
- **Squad hinzufügen …**, wenn du einen weiteren Ordner wählen willst,
- **Im Finder öffnen**, um den aktuellen Ordner zu öffnen,
- **Squad aus Mochi Squad entfernen …**, sobald du mehr als einen Squad hast.

Sobald du einen neuen Squad öffnest, bekommt er seinen eigenen Koordinator.

Wenn du einen Squad entfernst, verschwinden seine Agenten und deren Routinen aus Mochi Squad. Der Ordner selbst und die Chatverläufe bleiben auf deinem Mac erhalten.

## Welche Ordner erlaubt sind {#which-folders-are-allowed}

Mochi Squad lässt keine Ordner zu, in denen Agenten an deine Zugangsdaten oder an Systemdateien herankämen. Dazu gehören:

- dein Benutzerordner selbst und alle Ordner darüber,
- `~/Library` und `~/Applications`,
- versteckte Ordner in deinem Benutzerordner, zum Beispiel `~/.ssh`, `~/.claude` oder `~/.codex`.

Nimm stattdessen einen Ordner innerhalb deines Benutzerordners, etwa `~/Mochi Squad` oder `~/Documents/My Project`.

> [!WARNING]
> Jeder Agent kann den gesamten Projektordner lesen. Leg dort deshalb nichts Geheimes ab, zum Beispiel keine `.env`-Datei mit Schlüsseln für den Live-Betrieb.
