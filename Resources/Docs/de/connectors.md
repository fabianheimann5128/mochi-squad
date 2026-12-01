---
title: Konnektoren
summary: Konnektoren sind Dienste (MCP-Server), die deine Agenten nutzen dürfen. Du siehst und ergänzt sie in Mochi Squad, eingerichtet sind sie aber in Claude Code oder Codex.
app: 0.3.2
---

## Die Liste öffnen {#open-the-list}

Klick in der Symbolleiste auf das Puzzleteil (**Konnektoren: Dienste, die deine Agenten nutzen dürfen**) oder im [Tab Kontext](context-and-computer.md) auf **Konnektoren verwalten**. Oben wechselst du zwischen **Claude Code** und **Codex**.

Bei jedem Konnektor steht sein Zustand: *verbunden*, *Anmeldung nötig* (mit **Anmelden**), *abgeschaltet*, *Status unbekannt* oder *nicht erreichbar*.

## Einen Konnektor hinzufügen {#add-a-connector}

Trag unter **Server hinzufügen** bei **Name** einen Namen und die Adresse (`https://…`) ein und klick dann auf **Hinzufügen**. Angenommen werden nur HTTPS-Adressen oder lokale HTTP-Adressen ohne Zugangsdaten.

Konnektoren werden im jeweiligen Programm selbst eingerichtet. Sie gelten deshalb auch, wenn du Claude Code oder Codex außerhalb von Mochi Squad nutzt.

## Wer sie nutzen kann {#who-can-use-them}

- **Claude-Agenten** können deine Konnektoren aus Claude Code im Chat nutzen. Ihre Werkzeuge fragen nach, bevor sie laufen.
- **Codex-Agenten** bekommen deine Konnektoren aus Codex nur mit Vollzugriff.
- **Der Koordinator** nutzt nur die eigenen Werkzeuge von Mochi Squad.
- **Routinen** laden keine Konnektoren.

> [!WARNING]
> Konnektoren laufen außerhalb der Sandbox. Füg also nur Dienste hinzu, denen du vertraust.
