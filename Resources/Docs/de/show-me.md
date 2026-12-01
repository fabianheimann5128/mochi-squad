---
title: Einmal vormachen
summary: Mach eine Aufgabe einmal vor, während ein Agent zuschaut. Er schreibt sie als Skill auf, du prüfst jeden Schritt, und nach einem Probelauf kann er die Aufgabe allein erledigen, auch als Routine.
app: 0.3.2
---

Mit **Zeig's mir** machst du eine Aufgabe einmal so vor, wie du sie immer machst, während ein Agent zuschaut. Der Agent schreibt die Aufgabe danach als [Skill](skills.md) auf und kann sie dann allein erledigen.

## Starten {#start}

Klick oben rechts im Chat eines Agenten auf das Auge (**Zeig's mir: Mach eine Aufgabe einmal vor, während … zuschaut; danach kann … sie allein**). Auch eine kurze Nachricht, die nur darum bittet, startet es, zum Beispiel *ich zeig dir das*, *schau mir zu* oder *dann zeig ich es dir*. Eine längere Nachricht, in der solche Wörter nur vorkommen, geht so an den Agenten, wie sie ist.

Das Auge ist ausgegraut, solange eine Aufnahme offen ist oder der Agent noch eine liest.

Solange macOS noch nach seinen Erlaubnissen fragen muss, erklärt zuerst eine Karte, was passiert (**Zeig …, wie du es machst**):

- **Bilder deiner Schritte**: Bei jedem Schritt ein Bild vom Fenster, in dem du arbeitest, was du anklickst und einträgst, und neue Dateien. Kein Video, keine Tastenanschläge.
- **Nie deine Passwörter**: Passwortfelder, Passwort-Apps, der Schlüsselbund und Mochi Squad selbst bleiben draußen, ebenso alles, was wie ein Schlüssel aussieht.
- **Du entscheidest, was mitgeht**: Du siehst jedes Bild, bevor es an die KI des Agenten geht (Anthropic bei Claude-Agenten, OpenAI bei ChatGPT-Agenten).

macOS fragt einmal nach zwei Erlaubnissen: **Bildschirmaufnahme** (Bilder vom Fenster, in dem du arbeitest) und **Bedienungshilfen** (was du anklickst). Bei jeder steht, ob sie erteilt ist, sonst mit **Einstellungen öffnen**. Ist **Dabei erklären** an, läuft das Diktat mit und deine Sätze gehen mit den Schritten mit (*Sag, warum, nicht nur was. Das macht den Skill besser.*). **Vormachen starten** (oder **Erlauben und starten**) beginnt, **Jetzt nicht** schließt die Karte.

Sind die Erlaubnisse erteilt, startet das Auge die Aufnahme sofort, ohne Karte.

## Während du es vormachst {#while-you-show-it}

Oben am Bildschirm schwebt eine schmale Kapsel, über allen Apps und auf jedem Space; du kannst sie zur Seite ziehen. Sie zeigt den Mochi des Agenten mit *… schaut zu*, die Zahl der Schritte und den letzten Schritt, dazu drei Knöpfe:

- **Pause** hält die Uhr, die Bilder und das Mikrofon an. Solange pausiert ist, wird nichts aufgenommen. **Weiter** macht weiter.
- **Abbrechen und löschen** beendet, ohne etwas zu behalten.
- **Fertig** beendet die Aufnahme und macht ein letztes Bild vom Fenster, in dem du gearbeitet hast.

Eine Aufnahme fasst bis zu 15 Minuten Vormachen (Pausen zählen nicht), 150 Bilder und 600 Schritte. Kurz bevor die Zeit um ist, sagt die Kapsel *Noch etwa eine Minute*; an einer Grenze endet die Aufnahme, als hättest du **Fertig** gedrückt.

## Was nie aufgenommen wird {#what-is-never-recorded}

- Tastenanschläge und Video. Ein Bild zeigt nur das Fenster, in das du geklickt hast, nie den ganzen Bildschirm und nie ein Fenster von Mochi Squad.
- Passwortfelder und Felder, die wie ein Passwort oder ein Code heißen (PIN, TAN, Einmalcode, Sicherheitscode, Token und Ähnliches).
- Passwort-Manager (zum Beispiel 1Password, Bitwarden, Apples Passwörter), der Schlüsselbund, Authenticator-Apps, Nachrichten und Mochi Squad selbst.
- Browserseiten, die gespeicherte Passwörter oder Anmeldeeinstellungen zeigen, und die Einstellungsseiten der Browser selbst.
- Was in einem Feld wie ein Schlüssel, Passwort oder Token aussieht, fällt ganz weg; Kartennummern und IBANs werden unkenntlich gemacht.
- Der Text von Terminals und Code-Editoren.

Ein Moment in einem Passwortfeld, einer privaten App oder auf einer privaten Seite zählt als *privater Moment ausgelassen*; davon wird nichts behalten.

## Prüfen, bevor es rausgeht {#check-before-it-goes}

Nach **Fertig** zeigt der Chat des Agenten **Das hat … gesehen**: jedes Bild, nummeriert, mit dem, was bei diesem Schritt passiert ist, und **Alle Schritte als Text**. Nimm jedes Bild und jeden Schritt heraus, der nicht mitgehen soll. Kleine Hinweise zeigen, wie viele Schritte und Bilder es sind, *mit deinen Worten*, wenn du erklärt hast, und wie viele private Momente ausgelassen wurden.

- **Bilder auf diesem Mac behalten**: anfangs aus; die Bilder werden dann gelöscht, sobald der Skill geschrieben ist.
- **Verwerfen** wirft die Aufnahme weg.
- **An … geben** schickt sie dem Agenten.

Während der Agent liest, zeigt eine Karte, wie weit er ungefähr ist. Kommt sein Programm nicht in Gang oder antwortet er ohne Skill, den die App lesen kann, sagt die Karte das, mit **Nochmal senden**; **Nicht mehr warten** gibt auf.

## Der Skill {#the-skill}

Der Agent antwortet mit einem Skill. Er wird in deinen [Skills](skills.md) gespeichert, für diesen Agenten, und erscheint im Chat als Karte mit **GELERNT** und dem, was er tut, Punkt für Punkt. Bei jedem Punkt steht, was er braucht: **allein**, **braucht den Bildschirm** oder **fragt dich**. Rechtsklick auf einen Punkt bietet **… bitten, das zu ändern**.

Das Menü **…** der Karte hat:

- **Ganzen Skill ansehen**.
- **Genaue Schritte ändern**: Jeder Schritt hat dann **Schritt ändern** und **Schritt herausnehmen**, die den Skill sofort ändern. **Genaue Schritte ausblenden** klappt sie wieder ein.
- **Skill verwerfen** entfernt ihn wieder.

Mit **Stimmt nicht ganz** sagst du dem Agenten im Chat, was anders sein soll; sein korrigierter Skill ersetzt diesen.

Braucht ein Schritt den Bildschirm, sagt die Karte, dass der Agent ihn dir überlässt, oder du lässt ihn [den Computer bedienen](computer-use.md). Darf der Agent in diesem Squad nur anschauen, sagt die Karte, dass er zum Ablegen von Dateien das Recht zum Bearbeiten braucht (**Agent bearbeiten › Zugriff**, siehe [Zugriffsstufen](access-levels.md)).

## Probelauf und Routine {#trial-run-and-routine}

1. **Mach's einmal, ich schaue zu** bittet den Agenten, die Aufgabe einmal mit seinem neuen Skill zu erledigen; jeden Schritt siehst du im Chat. Bevor er etwas bezahlt, abschickt, veröffentlicht oder löscht, fragt er.
2. Danach sagt die Karte *Der Probelauf hat geklappt. Jetzt kann es regelmäßig laufen.* oder *Der Probelauf hing* mit dem Grund. **Nochmal probieren** lässt ihn noch einmal laufen.
3. Nach einem Probelauf, der geklappt hat, öffnet **Ab jetzt regelmäßig** das Routinen-Formular des Agenten mit ausgefülltem Auftrag. Siehe [Routinen](routines.md).

Eine Aufnahme, die weder geschickt noch behalten wurde (weil die App während der Aufnahme beendet wurde, zum Beispiel), wird beim nächsten Start gelöscht.
