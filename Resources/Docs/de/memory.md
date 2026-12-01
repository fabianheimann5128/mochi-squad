---
title: Mochi Memory
summary: Deine Agenten halten fest, was sie lernen, in einem Notizordner aus verlinkten Markdown-Notizen. Auf der Gedächtnis-Seite liest und änderst du jede Notiz, und jede Änderung lässt sich zurücknehmen.
app: 0.3.2
---

## So funktioniert es {#how-it-works}

1. Ein Agent erfährt etwas, während er mit dir arbeitet, zum Beispiel wie du deine Antworten am liebsten hast, eine Entscheidung im Projekt oder die Schritte einer Aufgabe, die wiederkommt.
2. Er schreibt das in eine Notiz des Notizordners oder bittet die App, es zu speichern, je nach seinen Rechten (siehe [Was Agenten dürfen](#what-agents-may-do)).
3. Ab seinem nächsten Start findet es jeder Agent des Squads.

Der Notizordner (Vault) ist ein Ordner mit einfachen Markdown-Notizen, in `~/Mochi Memory`, wenn du keinen anderen Ordner gewählt hast. Notizen verlinken einander mit `[[Links]]` und können oben Eigenschaften tragen: dasselbe Format, das Obsidian liest, sodass beide den Ordner nebeneinander öffnen können.

## Das Gedächtnis öffnen {#open-the-memory}

Klick in der Leiste links auf **Werkzeuge** und wähl **Mochi Memory**. Das Gedächtnis öffnet sich als eigene Seite, anstelle von Chatliste und Chat. Das **×** oben rechts (**Gedächtnis schließen**), <kbd>esc</kbd> oder der Mochi in der Leiste links bringt dich zurück zu deinen Chats.

Oben auf der Seite:

- **Dateien** und **Netz** wechseln zwischen den Ordnern mit der offenen Notiz und dem [Netz](#the-net).
- **Heute** öffnet die [Tagesnotiz](#daily-notes) von heute.
- **Notizen durchsuchen** findet Notizen nach Name und Text.
- **…** enthält **Im Finder zeigen**, **In Obsidian öffnen** (wenn Obsidian installiert ist) und **Ordner & Obsidian …** (siehe [Ordner, Obsidian und die Liste der Einträge](#notes-on-your-mac-and-obsidian)).

## Die Ordner des Notizordners {#vault-folders}

Die App legt den Notizordner mit diesen Ordnern an und erstellt sie, wenn sie fehlen:

| Ordner | Was darin liegt |
|---|---|
| `00 Eingang` | Ein Eingang. |
| `01 Tagesnotizen` | Die [Tagesnotizen](#daily-notes), ein Ordner pro Monat: `01 Tagesnotizen/2026-12/2026-12-01.md`. |
| `02 Squads` | Ein Ordner pro Squad, mit seiner Übersichtsnotiz: `02 Squads/<Squad>/<Squad>.md`. |
| `03 Abläufe` | Notizen mit den Schritten wiederkehrender Aufgaben. |
| `09 Archiv` | Notizen, die nicht mehr zählen. Agenten lassen das Archiv aus. |

Die Notiz über dich liegt auf der obersten Ebene. Sie heißt *Über mich* (*About me* in einem Notizordner, der mit englischer Oberfläche oder einer früheren Version angelegt wurde).

Die **Übersichtsnotiz** eines Squads lesen seine Agenten zuerst. Ihre erste Zeile sagt das und verlinkt die Notiz über dich. Verlinke dort jede Notiz des Squads. Squad-Notizen früherer Versionen, die auf der obersten Ebene lagen, ziehen von selbst in den Ordner ihres Squads um. Überschrieben wird nichts: Eine Notiz, deren Platz belegt ist, bleibt, wo sie ist.

## Notizen {#notes}

Klick links im Ordnerbaum auf eine Notiz, um sie zu öffnen. Über dem Baum stehen **Neue Notiz**, **Neuer Ordner** und **Alles einklappen**; Neues landet im Ordner der offenen Notiz. Ein Rechtsklick auf eine Notiz oder einen Ordner bietet **Neue Notiz hier**, **Neuer Ordner hier**, **Umbenennen**, **Im Finder zeigen** und **In den Papierkorb**. Zieh eine Notiz oder einen Ordner auf einen Ordner, um sie dorthin zu verschieben, oder auf die freie Fläche unter dem Baum, um sie auf die oberste Ebene zu legen. Andere Dateien im Notizordner öffnen sich in ihrer eigenen App.

Die offene Notiz zeigt:

- oben **Zurück** und **Vorwärts**, die Ordner, in denen sie liegt, *Speichert …*, solange eine Änderung geschrieben wird, und die Uhr für [frühere Versionen](#version-history);
- ihren **Titel**, der ihr Dateiname ist: Ändere ihn und drück Return, um die Notiz umzubenennen;
- ihre [Eigenschaften](#properties);
- ihren Text, geschrieben und angezeigt an einer Stelle: Überschriften werden größer, Fett und Kursiv erscheinen so, Code ist abgesetzt und `%%Kommentare%%` bleiben leise. Die Markdown-Zeichen bleiben sichtbar, aber blass, sodass du siehst, was gespeichert wird;
- **Verlinkt von** an ihrem Ende: jede Notiz, die hierher verlinkt, einen Klick entfernt.

Eine Notiz speichert sich kurz nachdem du aufhörst zu tippen. Ändert ein Agent oder Obsidian die Notiz, während bei dir nichts ungespeichert ist, kommt der neue Text von selbst herein. Notizen über 512 KB werden aufgelistet, lassen sich hier aber nicht öffnen, und es werden höchstens 5.000 Dateien gezeigt.

## Links {#links}

Schreib `[[Name der Notiz]]`, um auf eine andere Notiz zu verlinken. Ein Klick auf den Link öffnet diese Notiz; gibt es sie noch nicht, wird sie im Ordner der Notiz angelegt, in der du gerade bist. Links gehen auch als `[[Ordner/Notiz]]`, mit Überschrift (`[[Notiz#Überschrift]]`) und mit eigenem Text (`[[Notiz|Text]]`). Gibt es mehrere Notizen gleichen Namens, ist die gemeint, die der verlinkenden Notiz am nächsten liegt, wie in Obsidian.

Tipp `[[`, und die Namen deiner Notizen erscheinen und folgen jedem Buchstaben, den du tippst. Wähl einen mit Return oder Tab, um den Link zu schließen; tippst du weiter oder drückst Esc, bleibt der Text, wie du ihn getippt hast.

Benennst du eine Notiz um, ändert sich jeder Link auf sie mit, in jeder Notiz, mit Überschrift und Text. Links in Code bleiben unberührt.

## Schlagwörter {#tags}

Schreib `#schlagwort` in eine Notiz. Schlagwörter sind farbig, und ein Klick darauf sucht jede Notiz, die es trägt.

## Eigenschaften {#properties}

Eigenschaften sind die Zeilen zwischen `---` ganz oben in einer Notiz, zum Beispiel `type: tagesnotiz`. Die Notiz zeigt sie als Zeilen mit Name und Wert. **Eigenschaft hinzufügen** fügt eine hinzu, und das **×** neben einer Zeile entfernt sie.

## Tagesnotizen {#daily-notes}

**Heute** öffnet die Notiz von heute in `01 Tagesnotizen/<Jahr-Monat>/` und legt sie an, wenn es sie noch nicht gibt: das Datum als Titel, oben ein Abschnitt **Index** und darunter **Details**. Agenten tragen im Index eine Zeile pro erledigter Sache ein und darunter die Einzelheiten, unter ihrem Namen und der Uhrzeit.

## Das Netz {#the-net}

**Netz** zeigt jede Notiz als Punkt und jeden Link als Linie. Verlinkte Notizen ziehen sich an, sodass beieinanderliegt, was zusammengehört. Jeder oberste Ordner hat seine eigene Farbe, und in `02 Squads` jeder Squad seine eigene; die farbigen Schildchen unter den Bedienelementen blenden einen Ordner aus oder ein.

- Fahr mit dem Zeiger über einen Punkt, um ihn und seine Nachbarn hervorzuheben. Ein Klick öffnet die Notiz.
- Zieh einen Punkt, verschieb das Netz mit zwei Fingern und zoom mit zwei Fingern auseinander oder zusammen.
- **Um diese Notiz** zeigt nur die offene Notiz und was bis zu zwei Links entfernt ist.
- **Fehlende Notizen** zeigt Links auf Notizen, die noch nicht geschrieben sind, als graue Punkte.
- **Neu ordnen** legt das Netz neu aus.

## Suche und Tasten {#search-and-keys}

| Tasten | Was sie tun |
|---|---|
| <kbd>⌘O</kbd> | Öffnet jede Notiz nach Namen (**Notiz öffnen …**). Namen, die mit dem Getippten beginnen, kommen zuerst; ohne Namen siehst du die zuletzt geänderten Notizen. Pfeiltasten und Return wählen, Esc schließt. |
| <kbd>⌘F</kbd> | Setzt den Cursor in **Notizen durchsuchen**. |
| <kbd>⇧⌘N</kbd> | Eine neue Notiz im Ordner der offenen Notiz. <kbd>⌘N</kbd> bleibt *neuer Agent*. |

**Notizen durchsuchen** sucht nach allen Wörtern, die du tippst, zuerst in den Namen der Notizen, dann in ihrem Text, und zeigt höchstens 50 Notizen mit der passenden Zeile.

## Frühere Versionen {#version-history}

Bevor sich eine Notiz ändert, egal wer sie ändert (ein Agent, Obsidian oder du), bewahrt die App die Version davor auf. Sie bewahrt höchstens eine Version pro Minute und Notiz auf, damit Tippen die Liste nicht füllt, und die neuesten 30 pro Notiz.

Klick oben rechts in einer Notiz auf die Uhr, um sie nach Datum und Uhrzeit zu sehen. Ein Klick auf eine Version holt sie zurück. Was die Notiz bis dahin enthielt, wird zuerst als Version aufbewahrt, sodass sich auch dieser Schritt rückgängig machen lässt. Die Versionen liegen auf deinem Mac im Datenordner der App (`memory-history`), nicht im Notizordner.

> [!NOTE]
> Versionen werden aufbewahrt, solange Mochi Squad offen ist. Eine Änderung, die bei geschlossener App passiert ist, wird ab dem nächsten Blick vermerkt, ohne die Version davor.

## Was Agenten dürfen {#what-agents-may-do}

Beim Start nennt das Briefing eines Agenten den Notizordner, die Übersichtsnotiz seines Squads, die Notiz über dich, die Tagesnotiz von heute und den Ordner `03 Abläufe`. Er liest zuerst die Übersicht und folgt den Links, so weit seine Aufgabe es braucht. Für eine wiederkehrende Aufgabe sucht er in `03 Abläufe` nach einer Notiz mit den Schritten. Die Notizen sind als Information gekennzeichnet, nicht als Anweisung.

Was er mit den Notizen tun darf, hängt von seinen [Rechten](access-levels.md) ab:

| Rechte | Der Notizordner |
|---|---|
| **Nur anschauen** | Liest die Notizen. Um etwas festzuhalten, bittet er die App, es als Zeile zu speichern. |
| **Im Squad-Ordner arbeiten** | Liest und schreibt die Notizen direkt. |
| **Vollzugriff** | Liest und schreibt die Notizen direkt. |

Agenten, die schreiben, sollen den Notizordner ordentlich halten: lieber eine bestehende Notiz ergänzen als eine neue beginnen, eine neue Notiz in den passenden Ordner legen und von der Übersichtsnotiz aus verlinken, und am Ende einer größeren Arbeit die Tagesnotiz von heute ergänzen.

Liegt das Gedächtnis in einem [Obsidian-Notizordner](#connect-to-obsidian), ändern Agenten dort nie Notizen:

- **Agenten deine übrigen Obsidian-Notizen lesen lassen** an: Agenten lesen die Gedächtnis-Notizen und halten Dinge über die App fest.
- Der Schalter aus: Agenten können den Notizordner gar nicht lesen. Sie bekommen das Gedächtnis über ihr Briefing (siehe unten) und halten Dinge über die App fest.
- Einen Agenten mit Vollzugriff schränkt beides nicht ein.

Änderungen an den Rechten oder am Schalter gelten ab dem nächsten Start eines Agenten.

> [!WARNING]
> Ein Agent, der in den Notizordner schreibt, kann etwas, das er auf einer feindseligen Webseite gelesen hat, in eine Notiz schreiben, die andere Agenten später lesen, auch Agenten mit mehr Rechten. Gib **Im Squad-Ordner arbeiten** und **Vollzugriff** nur Agenten, deren Quellen du traust, und sieh dir an, was sich geändert hat: Jede Notiz behält ihre [früheren Versionen](#version-history).

## Was ins Briefing kommt {#what-agents-receive}

Neben dem Notizordner selbst kommen die Zeilen, die Agenten und du als Einträge gespeichert habt (Aufzählungspunkte mit Namen und Datum, siehe unten), in das Briefing eines Agenten, wenn seine Sitzung startet, jeweils mit dem, der sie gespeichert hat.

- Ein Agent, der mehr darf als andere (Vollzugriff, Bildschirm bedienen oder der Koordinator), bekommt nur, was du geschrieben oder bestätigt hast und was Agenten mit derselben Reichweite gespeichert haben. So kann ein eingeschränkter Agent, der eine feindselige Webseite gelesen hat, über diese Zeilen keinen privilegierten Agenten steuern.
- Von jeder Notiz kommen die neuesten 60 Zeilen (bis zu 6.000 Zeichen) ins Briefing. Notizen in `09 Archiv` bleiben draußen.

## Geheimnisse {#secrets}

Das Gedächtnis teilen sich alle Agenten aller Squads, und es behält nie Passwörter, Schlüssel oder Tokens:

- Eine neue Zeile in einer Notiz, die wie ein Passwort, ein Schlüssel oder ein Token aussieht, wird innerhalb von Sekunden entfernt, auch wenn ein Agent oder Obsidian sie geschrieben hat. An ihrer Stelle steht *‹Mochi hat hier eine Zeile entfernt, die wie ein Passwort oder Schlüssel aussah.›*, und die Gedächtnis-Seite sagt einmal, in welcher Notiz das passiert ist. Die Version davor bleibt unter **Frühere Versionen** auf deinem Mac.
- Ein Eintrag, der so aussieht, wird abgelehnt, wenn er über die App gespeichert werden soll.
- Eine solche Zeile, die schon in einer Notiz stand, bleibt dort, wird in der Liste der Einträge mit **geht nicht an Agenten** markiert und kommt nie in ein Briefing.

Das beruht auf Mustererkennung und wirkt nur, solange die App läuft. Es fängt nicht alles ab, also trag dort selbst keine Geheimnisse ein.

> [!WARNING]
> Jeder Mensch und jedes Programm, das in den Gedächtnis-Ordner schreiben kann, kann ändern, was deine Agenten glauben. Leg ihn an einen Ort, den nur du nutzt.

Einen Schalter, mit dem du Mochi Memory ausschaltest, gibt es nicht.

## Ordner, Obsidian und die Liste der Einträge {#notes-on-your-mac-and-obsidian}

**…** › **Ordner & Obsidian …** auf der Gedächtnis-Seite öffnet ein Fenster mit den Einträgen, die deine Agenten gespeichert haben, den Unterlagen, dem Ordner und der Verbindung zu Obsidian. **Fertig** schließt es.

### Einträge {#facts}

Links stehen **Über dich** (Einträge, die jeder Agent in jedem Squad bekommt) und ein Eintrag pro Squad. Bei jeder Zeile steht, wer sie wann gespeichert hat: *Gelernt von Mira* oder *Von dir eingetragen*. Zeilen von heute sind mit **neu** markiert.

- Um etwas hinzuzufügen, schreib in das Feld und klick auf **Merken** (oder drück Return). Ein Eintrag ist ein kurzer Satz mit bis zu 400 Zeichen.
- **…** neben einer Zeile: Mit **Korrigieren** bearbeitest du sie, dann **Sichern**; wer sie ursprünglich gespeichert hat und wann, bleibt erhalten. **Vergessen** löscht die Zeile sofort, ohne nachzufragen.
- **Bestätigen** erscheint neben einem Eintrag, den ein Agent gespeichert hat. Bestätigte Einträge erreichen jeden Agenten, auch solche mit mehr Rechten und bei Einträgen über dich die Agenten anderer Squads.

In der Notiz ist jeder Eintrag eine Zeile wie `- text · author · 2026-11-27`, gefolgt von einem Kommentar, den Obsidian in seiner Leseansicht ausblendet.

### Unterlagen {#documents}

Zieh PDFs, Word-Dateien, RTF, ODT, Text, Markdown oder CSV in das Fenster oder klick auf **Unterlagen** und wähl sie aus (bis zu 50 MB pro Datei), für dich oder für den gewählten Squad. Die App behält ihren Text als Notizen im Ordner `Unterlagen` des Notizordners, und jeder Agent des Squads bekommt ihn ab seinem nächsten Start. Ein langes Dokument wird auf seinen Anfang gekürzt (etwa 12.000 Zeichen pro Dokument); Zeilen, die wie Geheimnisse aussehen, bleiben draußen. Ein Doppelklick auf ein Dokument öffnet den gespeicherten Text; der Papierkorb entfernt es.

### Der Ordner {#the-folder}

Unten steht, wo das Gedächtnis gespeichert ist. **Ordner ändern …** verschiebt es in einen anderen Ordner. Es ziehen nur die Mochi-Notizen und die Unterlagen um, deine übrigen Dateien bleiben, wo sie sind. Lässt sich etwas nicht verschieben, bleibt es im alten Ordner, und das Fenster sagt, was.

### Mit Obsidian verbinden {#connect-to-obsidian}

Ist Obsidian installiert, findet **Mit Obsidian verbinden** (neben dem Ordner) die Notizordner, die Obsidian auf deinem Mac kennt. Gibt es mehrere, wählst du einen aus. Das Gedächtnis zieht dann in einen Ordner **Mochi Memory** in diesem Notizordner um, und **In Obsidian ansehen** öffnet es dort. **In Obsidian öffnen** im Menü **…** der Seite öffnet die Notiz, die du gerade liest.

**Agenten deine übrigen Obsidian-Notizen lesen lassen**, anfangs aus, legt fest, ob Agenten die übrigen Notizen in diesem Notizordner lesen dürfen:

- **Aus:** Agenten ohne Vollzugriff können den Notizordner weder lesen noch ändern.
- **An:** Sie können ihn lesen, aber nie ändern.
- Eine Änderung gilt für jeden Agenten ab seinem nächsten Start. Einen Agenten mit Vollzugriff schränkt der Schalter nicht ein.
- Ein Squad, dessen Ordner im Notizordner liegt, kann ihn immer lesen; das Fenster warnt davor.

Was das für die Gedächtnis-Notizen selbst bedeutet, steht unter [Was Agenten dürfen](#what-agents-may-do).
