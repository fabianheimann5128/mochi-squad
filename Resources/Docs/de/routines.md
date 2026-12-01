---
title: Routinen
summary: Lass einen Agenten eine Aufgabe selbstständig erledigen: zu einer Uhrzeit, alle paar Stunden, wenn sich ein Ordner ändert, auf ein Stichwort vom Handy oder über einen Start-Link.
app: 0.3.2
---

## Eine Routine anlegen {#create-a-routine}

1. Öffne den Chat des Agenten und rechts den Tab **Aktivität**. Die Routinen stehen unter **Routinen**.
2. Klick auf **Neue Routine**.
3. Schreib unter **Auftrag**, was der Agent jedes Mal tun soll.
4. Wähl unter **Wann**, wodurch die Routine startet (siehe unten).
5. Kreuz die Optionen an, die du möchtest.
6. Klick auf **Routine anlegen**.

Eine neue Routine ist sofort **Aktiv**. Mit **Testlauf** startest du sie gleich einmal, auch wenn sie gerade pausiert ist.

Mit dem Schalter oben pausierst du sie und lässt sie wieder laufen. **Löschen** entfernt sie.

## Wann sie startet {#when-it-starts}

| Auswahl | Was du einstellst | Läuft sie, wenn die App geschlossen ist? |
|---|---|---|
| **Zur Uhrzeit** | Stunde, Minute (in 5er-Schritten) und die Tage. Alle Tage heißt täglich. | Ja |
| **Alle paar Stunden** | Alle 1, 2, 3, 4, 6 oder 12 Stunden. | Ja |
| **Wenn sich ein Ordner ändert** | Einen Ordner, der beobachtet wird. | Ja |
| **Wenn ich ein Stichwort schicke** | Ein Wort, zum Beispiel `#report`. | Nein, die App muss geöffnet sein |
| **Über einen Start-Link** | Nichts, der Link wird für dich erstellt. | Der Link öffnet die App |

Die ersten drei übergibt Mochi Squad an die Zeitplanung von macOS, deshalb laufen sie auch, wenn die App geschlossen ist.

### Wenn sich ein Ordner ändert {#when-a-folder-changes}

macOS startet die Routine, sobald sich etwas im Ordner ändert, höchstens alle zwei Minuten. Sie läuft aber nur, wenn sich wirklich Dateien geändert haben; versteckte Dateien zählen nicht. Beim ersten Mal merkt sie sich nur den aktuellen Stand.

### Wenn ich ein Stichwort schicke {#keyword}

Schreib das Stichwort deinem Koordinator aus der gekoppelten [iPhone-App](iphone-app.md) oder per [Telegram oder WhatsApp](messengers.md), zum Beispiel `#report what changed in the docs?`. Die Routine startet, und der Rest deiner Nachricht geht als Teil des Auftrags mit. Du bekommst *▶︎ Gestartet: …* zurück und später das Ergebnis.

- Ein Stichwort ist ein einzelnes Wort mit bis zu 32 Zeichen. Das `#` wird für dich ergänzt.
- Jedes Stichwort gehört zu genau einer Routine. Zwei Routinen können sich keins teilen.
- Es funktioniert für Routinen aus dem Projekt, mit dem dein Messenger verbunden ist.

### Über einen Start-Link {#with-a-start-link}

Die Routine bekommt einen Link wie `mochisquad://run?routine=…&key=…`. Klick auf **Kopieren** und öffne ihn aus Kurzbefehlen, Raycast, einem Stream Deck oder einem Skript. Hängst du `&text=…` an, gibst du dem Lauf einen Auftrag mit. Mehr dazu unter [Start-Links](start-links.md).

> [!WARNING]
> Jeder, der den Link hat, kann die Routine starten. Behalte ihn also für dich. Ist er doch nach außen gelangt, klick auf **Neuer Link (der alte geht dann nicht mehr)** und danach auf **Speichern**.

## Optionen {#options}

- **Nur melden, wenn es etwas Neues gibt.** Der Agent vergleicht mit seinem letzten Lauf. Gibt es nichts Neues, bleibt er still: keine Mitteilung, keine Nachricht aufs Handy, kein Eintrag im Chat. Im Ablaufprotokoll steht dann *nichts Neues*.
- **Darf im Internet suchen und Seiten lesen.** Ohne diese Option sind die Internet-Werkzeuge für die Routine abgeschaltet.

## Wohin die Ergebnisse gehen {#where-results-go}

- Eine **Mitteilung auf dem Mac** mit dem Namen des Agenten und den letzten Zeilen seiner Antwort.
- Eine **Nachricht aufs Handy**, wenn Telegram oder WhatsApp verbunden ist und die Routine zum Projekt des Messengers gehört.
- Der **Chat des Agenten**: Jeder Lauf, der nicht still geblieben ist, erscheint dort.
- Das **Ablaufprotokoll** unter dem Formular zeigt die letzten 10 Läufe: *fertig*, *nichts Neues*, *übersprungen* oder *Fehler*.

Der Agent erfährt, dass du gerade nicht da bist. Deshalb stellt er keine Rückfragen und legt seine Ergebnisse als Dateien im Projekt ab.

Ergebnisse von Läufen, die fertig wurden, während die App geschlossen war, bekommst du beim nächsten Start: bis zu 5 aus dem letzten Tag.

## Was eine Routine darf {#what-a-routine-may-do}

- Sie läuft immer in der Sandbox, mit den Rechten des Agenten, aber nie mit Vollzugriff oder mit der Erlaubnis, den Computer zu bedienen.
- Sie lädt keine Tool-Server oder Hooks, die ein Projekt mitbringt, weil niemand da ist, der die Vertrauensfrage beantworten könnte.
- Sie nutzt das Modell und das Abo des Agenten so, wie sie gerade eingestellt sind. Änderst du den Agenten, zieht die Routine mit.
- Dieselbe Routine läuft nie zweimal gleichzeitig. Ein zweiter Start wird *übersprungen*.
- Nach drei Stunden wird ein Lauf abgebrochen.

## Grenzen {#limits}

- **Stichwörter und Start-Links brauchen die laufende App.** Ein Start-Link öffnet die App, wenn sie geschlossen ist; ein Stichwort funktioniert nur, solange sie geöffnet ist.
- **Ein schlafender Mac führt nichts aus.** Ein zugeklapptes MacBook im Akkubetrieb schläft. Mehr dazu unter [Den Mac wach halten](keep-awake.md).
- Entfernst du einen Agenten, verschwinden auch seine Routinen.
- Eine Routine des Koordinators läuft als normaler Agent, ohne die Werkzeuge des Koordinators.

## Andere Wege zu einer Routine {#other-ways}

- **Beobachter:** Dein Koordinator kann eine Prüfung in festen Abständen vorschlagen, die sich nur meldet, wenn etwas eintritt. Ein gestarteter Beobachter ist eine Routine des Koordinators. Mehr dazu unter [Beobachter](watchers.md).
- **Einmal vormachen:** Hat der Probelauf einer Aufgabe geklappt, die du einem Agenten vorgemacht hast, öffnet **Ab jetzt regelmäßig** das Routinen-Formular mit dem Auftrag schon eingetragen. Mehr dazu unter [Einmal vormachen](show-me.md).
