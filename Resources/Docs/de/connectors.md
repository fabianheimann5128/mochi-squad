---
title: Verbundene Dienste
summary: Verbundene Dienste (Konnektoren, MCP-Server) sind Dienste, die deine Agenten nutzen dürfen. Du siehst und ergänzt sie in Mochi Squad, eingerichtet sind sie aber in Claude Code oder Codex.
app: 0.3.2
---

## Die Liste öffnen {#open-the-list}

Klick in der Leiste links auf **Werkzeuge** (**Werkzeuge: Dienste, Skills und Gedächtnis deiner Agenten**) und dann auf **Verbundene Dienste**. Die Liste öffnet sich in einem eigenen Fenster; **Fertig** schließt es. Über der Liste wechselst du zwischen **Claude Code** und **Codex**.

Bei jedem Dienst stehen sein Logo, sein Name (lange Namen in zwei Zeilen, der ganze Name beim Darüberfahren) und sein Zustand: *verbunden*, *Anmeldung nötig* (mit **Anmelden**), *abgeschaltet*, *Status unbekannt* oder *nicht erreichbar*. Einen Dienst, den du auf claude.ai eingerichtet hast, markiert die App mit *aus claude.ai*.

## Einen Dienst hinzufügen {#add-a-connector}

Klapp **Eigenen Dienst hinzufügen (für Profis)** auf, trag bei **Name** einen Namen und bei **Adresse (https://…)** die Adresse ein und klick dann auf **Hinzufügen**. Angenommen werden nur HTTPS-Adressen oder lokale HTTP-Adressen ohne Zugangsdaten.

Diese Dienste werden im jeweiligen Programm selbst eingerichtet. Sie gelten deshalb auch, wenn du Claude Code oder Codex außerhalb von Mochi Squad nutzt.

## Wer sie nutzen kann {#who-can-use-them}

- **Claude-Agenten** können deine Dienste aus Claude Code im Chat nutzen. Ihre Werkzeuge fragen nach, bevor sie laufen.
- **Codex-Agenten** bekommen deine Dienste aus Codex nur mit Vollzugriff.
- **Der Koordinator** nutzt nur die eigenen Werkzeuge von Mochi Squad.
- **Routinen** laden keine verbundenen Dienste.

> [!WARNING]
> Verbundene Dienste laufen außerhalb des geschützten Arbeitsbereichs. Füg also nur Dienste hinzu, denen du vertraust.
