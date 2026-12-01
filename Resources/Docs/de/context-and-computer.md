---
title: Aktivität und Bibliothek
summary: Die Spalte rechts neben einem Chat zeigt, was ein Agent gerade tut, wie er eingestellt ist, seine Routinen und jede Datei, die er gemacht hat.
app: 0.3.2
---

## Die rechte Spalte öffnen {#open-the-right-column}

Die rechte Spalte ist beim Start zu. Du öffnest sie mit dem Chip-Knopf oben rechts im Chat (**Unter der Haube: Computer, Routinen und Auslastung des Agenten**). Sie hat zwei Tabs: **Aktivität** und **Bibliothek**. In einem breiten Fenster steht sie neben dem Chat, in einem schmalen öffnet sie sich darüber. Mit dem **×** (**Spalte ausblenden**) oder demselben Knopf blendest du sie wieder aus. Solange neben dem Chat ein [Whiteboard](whiteboard.md) offen ist, wird die Spalte nicht gezeigt.

## Aktivität {#activity}

### Gerade {#now}

Solange der Agent eine Sitzung offen hat, steht oben *… arbeitet*, *… bereit* oder *… wartet auf dich*, mit einem farbigen Punkt. Während er arbeitet, stehen darunter seine letzten drei Schritte in einfachen Worten. Die ganze Liste der Schritte steht im Chat, siehe [Dem Agenten bei der Arbeit zusehen](chat.md#live-steps).

### Einstellungen {#settings}

| Zeile | Was du ändern kannst |
|---|---|
| **Modell** | Das Modell, mit dem der Agent denkt. Das Programm (Claude Code oder Codex) steht klein darunter. Siehe [Agenten](agents.md#models). |
| **Rechte** | **Nur anschauen**, **Im Squad-Ordner arbeiten** oder **Vollzugriff**, mit einem Satz dazu, was die Wahl bedeutet. Siehe [Zugriffsstufen](access-levels.md). |
| **Bildschirm bedienen** | Ob der Agent den Computer bedienen darf: *Programme, Maus, Tastatur und Chrome* bei Claude, *Programme und Browser* bei Codex. Siehe [Den Computer bedienen](computer-use.md). |

Wie ein Agent eingestellt ist, steht fest, sobald seine Sitzung startet. Änderst du eine Zeile, während eine Sitzung läuft, erscheint *Gilt nach einem Neustart.* mit **Neu starten**.

### Routinen {#routines}

Unter den Einstellungen stehen die [Routinen](routines.md) des Agenten: Du legst eine an, änderst sie, startest einen **Testlauf** und liest ihr **Ablaufprotokoll**.

## Bibliothek {#library}

Die **Bibliothek** listet jede Datei, die der Agent im Ordner des Squads angelegt oder geändert hat, die neueste zuerst, mit ihrem Ordner und wann sie sich geändert hat. Ein Klick öffnet die Datei mit ihrer üblichen App; mit einem Rechtsklick gibt es **Öffnen** und **Im Finder zeigen**. Die Liste wird neu gelesen, sobald der Agent einen Schritt beendet.

Solange der Agent noch nichts gemacht hat, steht dort *Dateien, die … anlegt oder ändert, erscheinen hier.*

## Keine Zahlen {#context}

Die Spalte zeigt keinen Kontext-Ring und keine Werte zu Prozessor oder Arbeitsspeicher. Wird ein Chat lang, bietet eine einzelne Zeile im Chat an, ihn zusammenzufassen, siehe [Lange Chats aufräumen](tidy-up.md). Wie viel von deinen Abos verbraucht ist, zeigt die [Abo-Anzeige](plan-usage.md).
