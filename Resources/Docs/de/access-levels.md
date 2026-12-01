---
title: Zugriffsstufen und geschützter Arbeitsbereich
summary: Für jeden Agenten legst du fest, was er anfassen darf. Zwei der Stufen laufen in einem geschützten Arbeitsbereich (der Sandbox von Claude Code oder Codex), Vollzugriff schaltest du nur bewusst ein.
app: 0.3.2
---

## Die drei Stufen {#the-three-levels}

| Stufe | Was der Agent darf |
|---|---|
| **Nur anschauen** | Schaut sich die Dateien im Squad-Ordner an, ändert aber nichts. Fragt dich im Chat, wenn mehr nötig ist. Mit dieser Stufe startet ein leerer neuer Agent. |
| **Im Squad-Ordner arbeiten** | Legt Dateien im Squad-Ordner an und ändert sie, liest ohne Rückfrage Downloads, Dokumente und Schreibtisch und nutzt das Web. Alles andere auf deinem Mac bleibt geschützt. Die App markiert diese Stufe mit *Empfohlen*. |
| **Vollzugriff** | Kein geschützter Arbeitsbereich und keine Rückfragen: Er kann jede Datei und jedes Programm auf diesem Mac lesen, ändern und löschen. |

Die Vorlagen im Assistenten für neue Agenten bringen ihre eigene Stufe mit: **Entwickler**, **Researcher** und **Autor** starten mit **Im Squad-Ordner arbeiten**, **Reviewer** mit **Nur anschauen**. Das kannst du ändern, bevor du den Agenten anlegst.

Innerhalb seiner Stufe fragt ein Agent nicht nach: Lesen, und mit **Im Squad-Ordner arbeiten** auch Schreiben im Squad-Ordner, passiert ohne Rückfrage.

Die Stufe wählst du beim Anlegen des Agenten. Ändern kannst du sie später in **Agent bearbeiten** unter **Rechte** oder im [Tab „Aktivität“](context-and-computer.md#activity) unter **Rechte**.

## Was der geschützte Arbeitsbereich sperrt {#what-the-sandbox-locks}

Mit **Nur anschauen** und **Im Squad-Ordner arbeiten** läuft der Agent in der Sandbox von Claude Code oder Codex, die die App geschützten Arbeitsbereich nennt. Mochi Squad stellt sie so ein, dass der Agent

- außerhalb des Squad-Ordners nichts schreiben kann und mit **Nur anschauen** auch innerhalb nicht,
- die Programmeinstellungen und Git-Hooks im Projekt nicht ändern kann (`.claude/`, `.codex/`, `.git/hooks/`, `.git/config`) und sich so auch nicht selbst mehr Rechte verschafft,
- weder deine Zugangsdaten noch die Daten anderer Programme lesen kann, also zum Beispiel `~/.ssh`, `~/.aws`, `~/.claude`, `~/.codex`, den Schlüsselbund, `~/Library/Application Support` sowie die Daten deines Browsers und deiner Mail-App,
- keine Dienste auf `localhost` und keine offenen Ports erreicht.

Und falls die Sandbox einmal nicht startet, beendet sich das Programm, statt ungeschützt weiterzuarbeiten.

Für Mochi Memory gelten eigene Regeln: Was Agenten dort lesen und schreiben dürfen, steht unter [Mochi Memory](memory.md).

Wenn das Programm etwas tun möchte, wofür es dein OK braucht, fragt es im Chat. Mehr dazu unter [Chat und Programmausgabe](chat.md#answering-questions).

## Wobei dir der geschützte Arbeitsbereich im Weg steht {#what-the-sandbox-gets-in-the-way-of}

Diese Grenzen sind gewollt, aber bei manchen alltäglichen Dingen stören sie:

- **Git einrichten.** `git init` oder `git remote add` schlagen fehl, weil sie `.git/config` ändern. Diese Befehle führst du am besten selbst aus.
- **Lokale Server und Tests, die einen Port öffnen.** Im geschützten Arbeitsbereich kann ein Agent keinen Entwicklungsserver starten. Starte ihn selbst oder gib dem Agenten dafür Vollzugriff.
- **Lesen außerhalb des Squad-Ordners.** Die Datei-Werkzeuge lesen im Squad-Ordner und mit **Im Squad-Ordner arbeiten** auch in Downloads, Dokumente und Schreibtisch. Befehle im geschützten Arbeitsbereich können auch außerhalb lesen, nur nicht an den gesperrten Stellen.

## Vollzugriff {#full-access}

Mit Vollzugriff fallen all diese Grenzen weg. Claude Code läuft dann im Modus `bypassPermissions`, Codex mit `danger-full-access`. Der Agent kann deine Zugangsdaten lesen, die Daten der App ändern und anderen Agenten Dinge unterschieben.

> [!WARNING]
> Gib Vollzugriff nur Agenten, denen du voll vertraust, und auf keinen Fall Agenten, die fremde Webseiten oder Dateien lesen. Routinen laufen nie mit Vollzugriff.

### Vollzugriff ohne Rückfragen {#full-access-without-questions}

Ein Agent mit Vollzugriff arbeitet selbstständig, in Claude Code genauso wie in Codex. Er muss nicht bestätigen, dass er seinem Ordner vertraut, und Start- und Freigabefragen der Programme beantwortet die App für ihn. Echte Auswahlfragen des Programms, etwa zwischen zwei Möglichkeiten, bleiben bei dir. Vor kostenpflichtigen Aktionen soll der Agent dich fragen; das ist eine Anweisung an das Modell, keine Sperre für deine Rechnung (siehe [Was es kostet](pricing.md)).

Dein Koordinator kann Vollzugriff beantragen, wenn er [einen Agenten für dich anlegt](coordinator.md#creating-agents). Der Agent startet dann mit **Im Squad-Ordner arbeiten**, bis du in der App auf **Vollzugriff geben** klickst. Offene Anfragen warten unter **Anfragen** in der Leiste links, solange die App läuft: eine pro Agent, höchstens 20 (die ältesten weichen), und sie sind weg, wenn du die App beendest.

## Rechte zwischen Agenten {#rights-between-agents}

Ein Agent mit Vollzugriff oder mit der Erlaubnis, den Computer zu bedienen, nimmt Aufträge nur von dir an oder von einem Kollegen, der dieselben Rechte hat. Ein eingeschränkter Agent kann ihm also keine Aufgabe geben, ihn nicht per Erwähnung in den Squad-Chat holen und ihm keine Agenten-Post schicken. Eine Antwort ist aber immer möglich, wenn der andere in der letzten halben Stunde geschrieben hat.

Zwischen **Nur anschauen** und **Im Squad-Ordner arbeiten** gibt es keine solche Schranke.

## Zugriff aufs Internet {#web-access}

- Im Chat sucht jeder Agent ohne Rückfrage im Internet, in Claude Code genauso wie in Codex.
- Ein Agent mit **Im Squad-Ordner arbeiten** oder Vollzugriff öffnet auch Webseiten ohne Rückfrage. Ein Claude-Agent mit **Nur anschauen** fragt dich, bevor er eine Seite öffnet, weil eine Seite Anweisungen enthalten kann.
- Eine Routine darf nur ins Internet, wenn du **Darf im Internet suchen und Seiten lesen** ankreuzt. Mehr dazu unter [Routinen](routines.md).

Das vollständige Sicherheitsmodell findest du unter [Sicherheit](security.md).
