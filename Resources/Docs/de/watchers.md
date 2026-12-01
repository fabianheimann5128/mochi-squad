---
title: Beobachter
summary: Ein Beobachter prüft in festen Abständen etwas für dich und meldet sich nur, wenn es eintritt. Dein Koordinator schlägt ihn vor, du startest ihn, und unter Werkzeuge › Beobachter pausierst oder entfernst du ihn.
app: 0.3.2
---

Ein Beobachter passt für dich auf etwas auf, zum Beispiel auf einen Preis, eine Webseite oder Termine, die frei werden. Er prüft in seinem Abstand und meldet sich erst, wenn eingetreten ist, worauf er achtet.

## Einen Beobachter anfragen {#ask-for-a-watcher}

Sag deinem [Koordinator](coordinator.md), worauf er achten soll, zum Beispiel *Sag mir, wenn der Preis von … unter 200 € fällt.* Er schlägt einen Beobachter vor; bevor du ihn startest, läuft nichts.

Der Vorschlag erscheint im Chat des Koordinators (und im Squad-Chat) als Karte, **Vorschlag: Beobachter**, mit einem Satz dazu, was er tun wird, und darunter, was wirklich gespeichert wird:

- **Prüft**: die Bedingung in klaren Worten.
- **Dann**: worauf er schaut und was er tut, sobald die Bedingung erfüllt ist.
- Der Abstand, als Menü, das du ändern kannst: alle 15 oder 30 Minuten, jede Stunde, alle 2, 4 oder 8 Stunden oder einmal am Tag.
- **nutzt das Internet**, wenn das Prüfen das Internet braucht, und **nachts still**.
- Würde der Beobachter mehr als 24-mal am Tag prüfen, eine Warnung: *Prüft …-mal am Tag; das verbraucht spürbar von deinem Abo.*

**Starten** startet ihn, **Nein** verwirft ihn. Der Squad-Chat vermerkt beides (*Beobachter gestartet: …* oder *Beobachter nicht gestartet: …*).

Du kannst den Vorschlag auch in der [iPhone-App](iphone-app.md), in [Telegram oder WhatsApp](messengers.md) beantworten: Er kommt dort als Frage mit **Starten** und **Nein** und denselben Angaben. Ein Vorschlag, der für eine Mitteilung zu lang ist, wird dort beantwortet, wo man ihn ganz lesen kann.

## So arbeitet ein Beobachter {#how-a-watcher-works}

- Ein gestarteter Beobachter ist eine stille [Routine](routines.md) des Koordinators im Squad, mit dem Abstand, den du gewählt hast, und mit Internetzugang nur, wenn auf der Karte **nutzt das Internet** stand.
- Bei jeder Prüfung schaut der Agent, ob die Bedingung erfüllt ist. Wenn nicht, notiert er in einer Zeile, was er gesehen hat (etwa den aktuellen Preis), und bleibt still. Wenn ja, meldet er es in zwei, drei Sätzen und tut, was der Auftrag für diesen Fall sagt. Meldungen gehen dorthin, wohin auch Ergebnisse von Routinen gehen: siehe [Wohin die Ergebnisse gehen](routines.md#where-results-go).
- Nach einer Meldung ruht er 6 Stunden.
- Nachts, von 22:00 bis 07:00 Uhr, ist er still. Ein Beobachter, der einmal am Tag prüft, läuft zu einer festen Uhrzeit am Tag.
- Solange er ruht (nachts oder nach einer Meldung), startet kein Modell, er verbraucht also nichts von deinem Abo.
- Ein Beobachter hat die Anweisung, nie etwas zu schicken, zu kaufen, zu veröffentlichen oder zu löschen, ohne dich zu fragen; Antworten, die er schreibt, sind Entwürfe, die du freigibst. E-Mails liest er nur über [verbundene Dienste](connectors.md).
- Was er auf Webseiten, in E-Mails oder Dateien liest, gilt als Information, nicht als Anweisung.

Der kürzeste Abstand ist 15 Minuten. Wer jede Stunde oder seltener prüfen lässt, schont sein Abo.

## Deine Beobachter im Blick {#the-watchers-list}

**Werkzeuge › Beobachter** in der Symbolleiste (**Worauf Mochi für dich aufpasst**) listet jeden Beobachter aller Squads. Jede Zeile zeigt die Bedingung, den Abstand, den Agenten und den Squad und wie die letzte Prüfung lief:

- *Noch nicht geprüft.*
- *Zuletzt geprüft …: noch nicht*, mit dem, was er gesehen hat.
- *Gemeldet ….*
- *Die letzte Prüfung … hat nicht geklappt.*

Der Schalter pausiert einen Beobachter oder lässt ihn weiterlaufen; der Papierkorb entfernt ihn nach einer Rückfrage (**Diesen Beobachter entfernen?**). Ein Beobachter, der oft prüft, trägt dieselbe Warnung wie auf der Karte.

Gibt es noch keinen Beobachter, zeigt die Liste drei Ideen (ein Preis, eine Seite, die sich ändert, Termine, die frei werden). Klick eine an, und sie landet im Nachrichtenfeld deines Koordinators, zum Anpassen und Abschicken.
