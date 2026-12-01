---
title: Den Mac wach halten
summary: Dein Mac bleibt wach, solange Agenten arbeiten. Läuft dein Squad rund um die Uhr auf einem Mac, hältst du ihn am besten dauerhaft wach.
app: 0.3.2
---

## Während Agenten arbeiten {#while-agents-work}

Solange ein Agent arbeitet, verhindert Mochi Squad, dass der Mac in den Ruhezustand geht. Der Bildschirm darf trotzdem ausgehen. Arbeitet kein Agent, schläft der Mac wie gewohnt.

## Die ganze Zeit {#all-the-time}

Schalte in den [Einstellungen](settings.md) unter **Dieser Mac** die Option **Diesen Mac wach halten, solange Mochi Squad offen ist** ein. Dann finden Routinen und Nachrichten von deinem Handy ihn immer wach vor.

## Für Routinen aufwecken {#wake-for-routines}

Schalte in den Einstellungen unter **Dieser Mac** die Option **Diesen Mac für Routinen aufwecken** ein. Ein schlafender Mac wacht dann eine Minute vor jeder Routine mit fester Uhrzeit auf und schläft danach wieder ein. Beim ersten Mal fragt macOS nach deinem Administratorpasswort, denn nur das System darf den Mac aufwecken. Ohne das Passwort laufen deine Routinen trotzdem, sobald der Mac wach ist.

## Was es nicht kann {#what-it-cannot-do}

- **Ein zugeklapptes MacBook im Akkubetrieb schläft trotzdem** und wird auch für Routinen nicht geweckt. Schließ es ans Stromnetz an und nutze einen externen Bildschirm, oder nimm einen Mac mini.
- **Ein ausgeschalteter Mac führt nichts aus.** Routinen und Nachrichten funktionieren nur, solange der Mac an und wach ist.
- Es funktioniert nur, solange Mochi Squad offen ist. Wähl beim Beenden **Im Hintergrund weiterlaufen**, dann bleibt die App ausgeblendet offen.
