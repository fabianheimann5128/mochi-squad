---
title: Der Befehl post
summary: Agenten schreiben einander und speichern in Mochi Memory mit einem kleinen Befehl namens post. Du musst ihn nie selbst eintippen, aber hier steht, was er tut.
app: 0.3.2
---

## Befehle {#commands}

```text
post list                            zeigt die Agenten, die erreichbar sind
post send <name> <message>           stellt die Nachricht zu; die Antwort kommt als neue Nachricht im eigenen Chat an
post remember [--about-me] <fact>    speichert eine dauerhafte Tatsache in Mochi Memory
```

- **`post list`** listet die Agenten desselben Projekts auf, die der Absender erreichen darf, jeweils mit ihrem Job.
- **`post send`** stellt eine Nachricht zu. Ist der empfangende Agent beschäftigt, wartet die Nachricht, bis er frei ist. Hat er keine Sitzung, wird mit der Nachricht eine gestartet. Die Antwort kommt im Chat des Absenders als *Message from …* an.
- **`post remember`** speichert eine Zeile in der Notiz des Projekts. Mit `--about-me` landet sie in der Notiz über dich. Als Verfasser steht der Name des Agenten dabei. Mehr dazu unter [Mochi Memory](memory.md).

Das Briefing jedes Agenten erklärt den Befehl, und die Agenten nutzen ihn von sich aus.

## Wer erreichbar ist {#who-can-be-reached}

- Nur Agenten im selben Projekt.
- Nie der Koordinator.
- Ein Agent mit Vollzugriff oder mit Computer-Bedienung nur von einem Kollegen mit denselben Rechten. Eine Antwort an jemanden, der in den letzten 30 Minuten geschrieben hat, geht aber immer durch.

## Grenzen {#limits}

| Grenze | Wert |
|---|---|
| Länge einer Nachricht | 12.000 Zeichen. Längere Inhalte kommen in eine Datei, und der Agent schickt ihren Pfad. |
| Nachrichten pro Projekt | 24 pro halbe Stunde, gemeinsam mit dem Squad-Chat und den Aufträgen des Koordinators. `list` und `remember` zählen nicht mit. |
| Warten auf einen beschäftigten Agenten | bis zu 15 Minuten, danach wird die Nachricht trotzdem zugestellt. Wurde sie nach 20 Minuten noch nicht zugestellt, bekommst du einen Hinweis. |
| Länge eines Memory-Eintrags | 400 Zeichen, keine Geheimnisse. |

## So funktioniert es {#how-it-works}

Jede Sitzung hat ihren eigenen Postausgang. Nur die Sandbox dieser Sitzung darf hineinschreiben, und damit steht fest, wer eine Nachricht geschickt hat. Der Befehl selbst liegt an einer Stelle, an der keine Sandbox schreiben kann. Einzelheiten findest du unter [Sicherheit](security.md).
