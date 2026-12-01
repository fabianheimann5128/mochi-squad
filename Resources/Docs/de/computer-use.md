---
title: Den Computer bedienen
summary: Lass einen Agenten Bildschirm, Maus und Tastatur übernehmen oder deinen Browser steuern. Das ist anfangs aus, und du schaltest es für jeden Agenten einzeln ein.
app: 0.3.2
---

## So schaltest du es ein {#switch-it-on}

Schalte in **Agent bearbeiten** den Schalter **Darf den Computer bedienen (Bildschirm, Programme und Browser)** ein. Denselben Schalter findest du auch als **Bildschirm bedienen** im [Tab „Aktivität“](context-and-computer.md#activity) der rechten Spalte.

## Was der Agent damit bekommt {#what-the-agent-gets}

- **Claude-Code-Agenten** bekommen die Desktop-Steuerung von Claude Code, also Bildschirmfotos sowie Maus und Tastatur in jedem Programm, und steuern Chrome über die Erweiterung Claude in Chrome.
- **Codex-Agenten** behalten die Computer-Steuerung von Codex für Bildschirm, Programme und Browser.

## Das erste Mal mit Claude {#the-first-time-with-claude}

- Claude Code lässt seine Desktop-Steuerung aus, bis sie einmal pro Projekt eingeschaltet wurde. Das übernimmt Mochi Squad für dich vor der ersten solchen Sitzung, und zwar in einer kurzen eigenen Sitzung, die nichts an das Modell schickt. Ist die [Programmausgabe](chat.md#the-console) eingeschaltet, steht dort *Schalte die Bildschirmsteuerung für dieses Projekt ein*.
- macOS fragt einmal, ob du Mochi Squad in den Systemeinstellungen unter Datenschutz & Sicherheit › **Bedienungshilfen** und **Bildschirmaufnahme** erlaubst.
- Wenn Chrome installiert ist, wird es für dich geöffnet. Verbindet sich die Erweiterung beim ersten Mal nicht, beende Chrome einmal und öffne es neu.

## Das erste Mal mit Codex {#the-first-time-with-codex}

Die Computer-Steuerung von Codex kommt mit der ChatGPT-App für den Mac. Mochi Squad lässt sie nur eingeschaltet, wenn sie echt ist, also in der ChatGPT-App liegt und von OpenAI signiert ist.

## Worauf du achten solltest {#what-to-keep-in-mind}

> [!WARNING]
> Diese Werkzeuge arbeiten außerhalb des geschützten Arbeitsbereichs. Was der Agent über den Bildschirm oder den Browser tut, ist nicht an die Grenzen für Dateien gebunden, und im Browser handelt er mit deinen Anmeldungen.

- Der Agent hat die Anweisung, die Steuerung nur zu nutzen, wenn du ihn darum bittest, und darüber nie ohne dein OK etwas zu senden, zu kaufen oder zu löschen.
- Ein Agent, der den Computer bedienen darf, nimmt Aufträge nur von dir an oder von Kollegen mit denselben Rechten.
- Routinen bedienen nie den Computer.
