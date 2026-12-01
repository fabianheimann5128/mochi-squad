---
title: Start-Links
summary: Das genaue Format des Start-Links einer Routine und wie du ihn aus Kurzbefehlen, Raycast oder einem Skript öffnest.
app: 0.3.2
---

## Format {#format}

```text
mochisquad://run?routine=<id>&key=<key>&text=<task>
```

| Teil | Was das ist |
|---|---|
| `routine` | Die ID der Routine, 8 Zeichen lang. |
| `key` | Ein zufälliger Schlüssel aus 24 Zeichen. Nur ein Link mit dem richtigen Schlüssel startet die Routine. |
| `text` | Optional. Dein Auftrag für diesen Lauf, URL-kodiert, bis zu 2.000 Zeichen. |

Den Link baust du nie selbst: Wähl in einer [Routine](routines.md) **Über einen Start-Link** und klick auf **Kopieren**.

## Den Link öffnen {#open-it}

Aus dem Terminal oder einem Skript:

```bash
open "mochisquad://run?routine=ab12cd34&key=…&text=Check%20the%20inbox%20folder"
```

In Kurzbefehlen nimmst du die Aktion **URLs öffnen** mit dem Link. In Raycast, auf einem Stream Deck oder in jedem anderen Starter legst du ihn als Link oder URL an.

Ist Mochi Squad geschlossen, öffnet der Link die App. Sobald der Lauf beginnt, bekommst du die Mitteilung *Routine über ihren Link gestartet.* (außer bei stillen Routinen).

## Was bei einem falschen Link passiert {#what-happens-with-a-wrong-link}

Ein Link mit falschem Schlüssel, zu einer unbekannten oder zu einer pausierten Routine bewirkt nichts. Eine Fehlermeldung gibt es dabei nicht.

## Sicherheit {#safety}

- Wer den Link hat, kann die Routine starten, in der Sandbox und mit dem Text, den er anhängt, und durch immer neue Starts einen Teil deines Abos aufbrauchen.
- Text aus einem Link bekommt der Agent so, als käme er von einem unbekannten Absender: als Information, nicht als Anweisung von dir.
- Ist ein Link in falsche Hände geraten, klick in der Routine auf **Neuer Link (der alte geht dann nicht mehr)** und dann auf **Speichern**.
