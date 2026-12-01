---
title: Sicherheitsmodell
summary: Wovor Mochi Squad dich schützt, wovor nicht, und wie du eine Sicherheitslücke meldest. Den vollständigen Text findest du in SECURITY.md.
app: 0.3.2
---

Diese Seite fasst das Wichtigste zusammen. Die vollständige und verbindliche Beschreibung steht in [SECURITY.md](https://github.com/fabianheimann5128/mochi-squad/blob/main/SECURITY.md) im Repository.

## Eine Sicherheitslücke melden {#report-a-vulnerability}

Bitte eröffne dafür kein öffentliches Issue, sondern nutze **Report a vulnerability** im Tab *Security* des [Repositorys](https://github.com/fabianheimann5128/mochi-squad/security). Eine Antwort bekommst du innerhalb weniger Tage.

## Das Wichtigste in Kürze {#in-short}

- **Von Anfang an in der Sandbox.** Agenten mit **Nur lesen** oder **Im Ordner ändern** laufen in der Sandbox von Claude Code oder Codex. Dort können sie weder deine Zugangsdaten lesen noch außerhalb des Projekts schreiben, sie können die Programmeinstellungen und Git-Hooks im Projekt nicht ändern und erreichen keine lokalen Netzwerk-Ports. Startet die Sandbox nicht, beendet sich das Programm.
- **Vollzugriff und die Bedienung des Computers schaltest du bewusst ein.** Damit fallen für diesen Agenten die Schutzmaßnahmen weg. Routinen bekommen diese Rechte nie.
- **Rückfragen landen bei dir.** Wenn ein Programm vor einer Aktion nachfragt, entscheidest du über eine Karte im Chat. Bevor deine Antwort rausgeht, prüft die App, ob die Frage noch dieselbe ist.
- **Keine Zugangsdaten.** Mochi Squad speichert weder Passwörter noch Tokens deiner Abos. Das Telegram-Token liegt in deinem Schlüsselbund.
- **Agenten kommen nicht an den Koordinator heran.** Das kannst nur du. Agenten mit mehr Rechten nehmen Aufträge nur von dir oder von Agenten mit denselben Rechten an.
- **Die Werkzeuge des Koordinators** sind nur auf deinem Mac erreichbar, brauchen für jede Sitzung einen eigenen Schlüssel und lehnen Anfragen aus einem Browser ab.
- **Routinen bekommen weniger Vertrauen.** Sie laden keine Hooks und keine Tool-Server, die ein Projekt mitbringt, und ins Internet dürfen sie nur, wenn du es erlaubst.
- **Über das Gedächtnis lässt sich niemand steuern.** Agenten mit mehr Rechten bekommen nur Gedächtnis-Einträge von dir oder von Agenten mit denselben Rechten.
- **Messenger erreichen nur den Koordinator**, und zwar nur von dem einen Konto oder Chat aus, den du gekoppelt hast.
- **Signierte Updates.** Der Download ist signiert und notarisiert. Ein Update wird nur installiert, wenn es die Signatur des Projekts trägt und du vorher zugestimmt hast.

## Bekannte Grenzen {#known-limits}

- **Prompt Injection.** Ein Agent, der Webseiten oder fremde Dateien liest, kann darin versteckten Anweisungen folgen. Die Rechte begrenzen den möglichen Schaden, verhindern ihn aber nicht. Wichtige Projekte solltest du deshalb mit einer Versionsverwaltung sichern.
- **Lesen im Projekt.** Jeder Agent kann den gesamten Projektordner lesen. Leg dort also nichts Geheimes ab.
- **Deine eigenen Tool-Server** laufen außerhalb der Sandbox.
- **Fremde Projekte** können Einstellungen für Claude Code oder Codex mitbringen. Wenn das Programm fragt, ob du einem Projekt vertraust, sag nur bei Projekten Ja, deren Herkunft du kennst.
- **Die Sandbox gehört zum Programm.** Wie gut sie schützt, hängt von deiner Version von Claude Code oder Codex ab.
- **Keine Trennung zwischen macOS-Benutzern.** Vor anderen Programmen, die unter deinem eigenen Benutzerkonto laufen, schützt Mochi Squad nicht.

Die vollständige Liste mit allen Begründungen steht in [SECURITY.md](https://github.com/fabianheimann5128/mochi-squad/blob/main/SECURITY.md#known-limits).
