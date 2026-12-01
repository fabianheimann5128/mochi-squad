---
title: Whiteboard
summary: Eine Tafel neben dem Chat, auf der der Agent mitzeichnet, während ihr redet, ein Gesprächsmodus, der jeden gesprochenen Satz von selbst schickt, und Dateien eines Agenten direkt neben dem Chat.
app: 0.3.2
---

Das Whiteboard steht neben dem Chat, halb und halb. Es zeigt entweder eine **Tafel**, auf der der Agent zeichnet (Whiteboard-Modus), oder eine **Datei**, die ein Agent gemacht hat.

## Whiteboard-Modus öffnen {#open-whiteboard-mode}

- Klick oben rechts in einem Chat auf den Knopf mit dem kleinen Bildschirm (**Whiteboard: der Agent zeichnet mit, während ihr redet**).
- Oder bitte im Chat darum, zum Beispiel *lass uns den Whiteboard-Modus machen*, *mach mir ein Whiteboard zu …* oder *öffne ein Whiteboard*. Die Tafel öffnet sich, bevor die Nachricht rausgeht. Ein Satz, der Nein sagt (*bitte keinen Whiteboard-Modus*), öffnet nichts.

Die Tafel öffnet sich neben dem Chat und nimmt die Hälfte des Fensters ein. Zieh an der Grenze dazwischen, um den Platz anders aufzuteilen; die Aufteilung bleibt. Die Chatliste klappt so lange weg, und dein Koordinator sitzt links in der Symbolleiste, einen Klick von den Chats entfernt. Ist das Fenster für beides nebeneinander zu schmal, steht der Chat über der Tafel.

Derselbe Knopf (oder **×**, **Whiteboard schließen**, im Kopf der Tafel) schließt sie wieder.

Solange die Tafel offen ist, sagt jede Nachricht, die du schickst, dem Agenten, um welche Tafel es geht, damit er mitzeichnet. Diese Zeile siehst du im Chat nicht.

## Was der Agent zeichnet {#what-the-agent-draws}

Eine leere Tafel sagt *Erzähl einfach, … zeichnet mit*. Der Agent wählt die Anordnung, die zu dem passt, was du sagst:

| Anordnung | Was sie ist |
|---|---|
| **Mindmap** | Eine Mitte mit Ästen; jeder erste Ast hat eine eigene Farbe. |
| **Ringe** | Ringe um eine Mitte. |
| **Ablauf** | Ein Ablauf mit Entscheidungen. |
| **Schritte** | Nummerierte Schritte nacheinander. |
| **Spalten** | Karten in Spalten. |
| **Dashboard** | Kennzahlen und Diagramme. |
| **Frei** | Karten dort, wo sie hingelegt wurden. |

Karten können ein **Kasten**, ein **Zettel**, ein **Kreis**, eine **Entscheidung** oder ein **Etikett** sein, außerdem eine große Zahl mit ihrer Veränderung oder ein Diagramm (Balken, Linie, Fläche oder Torte). Karten lassen sich verbinden, auch mit einer Beschriftung an der Verbindung, und in Gruppen zusammenfassen. Neue Karten gleiten an ihren Platz. Während der Agent die Tafel ändert, steht ein paar Sekunden lang *… zeichnet …* da.

## Auf der Tafel arbeiten {#work-on-the-board}

- **Neue Karte:** Doppelklick auf eine freie Stelle legt einen eigenen Zettel an, oder nimm **Zettel hinzufügen** und **Kasten hinzufügen** in der Werkzeugleiste.
- **Text bearbeiten:** Doppelklick auf eine Karte, oder wähl sie und drück <kbd>↩</kbd>.
- **Verschieben:** Zieh eine Karte. Sie rastet an Kanten und Mitten anderer Karten ein, und eine feine Linie zeigt die Ausrichtung.
- **Größe ändern:** Zieh an der Ecke einer Karte.
- **Verbinden:** Zieh einen Punkt am Rand einer Karte auf eine andere Karte. Mit der Tastatur verbindet <kbd>⇧</kbd> mit einer Pfeiltaste die gewählte Karte mit der nächsten.
- **Mehrere wählen:** <kbd>⇧</kbd>-Klick, oder halt <kbd>⇧</kbd> gedrückt und zieh auf der freien Tafel einen Rahmen auf. <kbd>⌘A</kbd> wählt alle Karten.
- **Löschen:** <kbd>⌫</kbd>.
- **Farbe, Form, Kopie, Löschen:** die kleinen Werkzeuge über den gewählten Karten, oder Rechtsklick auf eine Karte (**Text bearbeiten**, **Farbe**, **Form**, **Löschen**). Eine Karte, die du von Hand platziert hast, hat **Wieder automatisch anordnen**.
- **Anordnung:** Das Anordnungs-Menü in der Werkzeugleiste wechselt zu einer anderen. Von Hand platzierte Karten ordnen sich dann wieder mit ein.

| Tasten | Was sie tun |
|---|---|
| <kbd>⌘Z</kbd> / <kbd>⇧⌘Z</kbd> | Deinen letzten Schritt zurücknehmen / wiederholen. Was der Agent gezeichnet hat, steht nicht auf dieser Liste. |
| <kbd>⌘D</kbd> | Die gewählten Karten duplizieren. |
| <kbd>⌘C</kbd>, <kbd>⌘V</kbd> | Karten kopieren und einfügen. |
| Pfeiltasten | Die nächste Karte in diese Richtung wählen. |
| <kbd>esc</kbd> | Bearbeiten beenden oder die gewählten Karten loslassen. |

## Sich bewegen {#move-around}

Zwei Finger auf dem Trackpad verschieben die Tafel; Aufziehen mit zwei Fingern, oder <kbd>⌘</kbd> mit dem Scrollrad, zoomt um den Zeiger. In der Werkzeugleiste gibt es **Verkleinern**, **Vergrößern** und **Alles zeigen**. Auf einer schmalen Tafel liegen die selteneren Werkzeuge unter **Mehr**.

## Tafeln und Dateien {#boards-and-files}

Jede Tafel ist eine Datei im Ordner des Squads, unter `Whiteboards`, benannt nach ihrem Titel und dem Tag (`….board.json`). Das Menü am Namen der Tafel im Kopf listet die anderen Tafeln des Squads und hat **Neue Tafel** und **Diese Tafel löschen …**. Eine gelöschte Tafel kommt in den Papierkorb.

**Als Bild im Squad-Ordner sichern** speichert die Tafel als PNG neben der Tafel-Datei.

- Habt du und der Agent im selben Moment dieselbe Karte geändert, bleibt deine Änderung: *… hat gerade dieselbe Karte geändert; deine Änderung bleibt.*
- Konnte deine Änderung nicht geschrieben werden, steht **Nicht gesichert** da, mit **Erneut versuchen** und **Kopie sichern …**.
- Eine Datei, die keine lesbare Tafel ist, zeigt *Diese Tafel lässt sich nicht öffnen*. Darin wird nichts geändert oder überschrieben.

## Gesprächsmodus {#conversation-mode}

Ist eine Tafel offen, kannst du einfach reden:

1. Drück einmal auf das Mikrofon im Nachrichtenfeld. Dort steht **Gespräch: sendet nach jeder Pause**.
2. Sprich. Stehen die Worte etwa anderthalb Sekunden still und ist es ruhig, geht der Satz von selbst an den Agenten.
3. Das Mikrofon bleibt für den nächsten Satz an. Drück noch einmal darauf, um aufzuhören.

Schließt sich die Tafel, wird nichts mehr von selbst geschickt. Ohne offene Tafel diktiert das Mikrofon wie gewohnt: siehe [Diktieren](dictation-and-attachments.md).

## Dateien auf dem Whiteboard {#files-on-the-whiteboard}

Nennt ein Agent in seiner Antwort eine Datei, die er gerade gemacht hat (eine Webseite, ein Dokument, ein Bild, eine Tabelle, ein Video), öffnet sie sich auf dem Whiteboard neben dem Chat; nicht, wenn das Fenster für beides zu schmal ist. Jede Dateivorschau im Chat hat außerdem **Auf dem Whiteboard öffnen**.

- **Webseiten** (und SVG) öffnen sich in einer abgeschotteten Ansicht: Sie lesen nur ihren eigenen Ordner, und Links, die die Seite verlassen, öffnen sich in deinem Browser. Inhalte aus dem Internet (Schriften, Bilder, Skripte anderer Seiten) sind gesperrt, bis du im Kopf auf den Netzwerk-Knopf klickst; ein weiterer Klick sperrt sie wieder.
- **Markdown** erscheint als formatiertes Dokument.
- **Code und Text** erscheinen so, wie sie sind.
- **Alles andere** (PDF, Bilder, Video, Audio, Office- und iWork-Dokumente, Tabellen) zeigt die Übersicht (Quick Look).

Ändert der Agent die Datei, lädt das Whiteboard neu. Im Kopf gibt es **Neu laden**, **Im Finder zeigen**, bei gewöhnlichen Dokumenten und Medien **Mit Standard-App öffnen**, und **Whiteboard schließen**.
