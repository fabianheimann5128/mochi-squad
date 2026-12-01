---
title: Einstellungen
summary: Alle Einstellungen in der Reihenfolge, in der die Einstellungsseite sie zeigt: Allgemein, Abos & Programme, Handy & Messenger, Dieser Mac und Daten.
app: 0.3.2
---

Die Einstellungen öffnest du mit dem Zahnrad unten in der Leiste links (**Einstellungen: Sprache, Abos, Messenger**). Sie öffnen sich als eigene Seite, anstelle von Chatliste und Chat. Links wählst du einen von fünf Teilen, rechts steht die Einstellung selbst. Schalter und Auswahlen wirken sofort; was du tippst, wird übernommen, wenn du zu einem anderen Teil wechselst oder die Seite verlässt. Das **×** oben rechts (**Einstellungen schließen**), <kbd>esc</kbd> oder der Mochi in der Leiste links bringt dich zurück zu deinen Chats.

Hat eine Zeile eine kurze Erklärung mit mehr dahinter, findest du die Einzelheiten im Info-Hinweis daneben.

## Allgemein {#general}

| Einstellung | Was sie bewirkt |
|---|---|
| **Du › Dein Name** | Dein Vorname. Die Agenten verwenden ihn, wenn sie über dich sprechen. |
| **Du › Koordinator** | Der Name deiner Koordinatoren, in allen Squads. Voreingestellt ist Mochi. Lässt sich der Name nicht in jedem Squad verwenden, sagt eine Zeile darunter, warum, und bis dahin bleibt der alte Name. |
| **Sprache › App** | **English** oder **Deutsch** für die Oberfläche. Solange du nichts wählst, richtet sich die App nach deinem Mac: Deutsch bei jedem Deutsch, sonst Englisch. Die Agenten antworten in der Sprache, in der du ihnen schreibst. |
| **Sprache › Diktat** | Die Sprache, in der du ins Mikrofon sprichst: **Wie die App**, **Deutsch** oder **English**. Siehe [Diktieren](dictation-and-attachments.md#recognition). |
| **Sprache › Apples Server erlauben** | Anfangs aus. Nur wenn dieser Mac die Sprache nicht selbst erkennt: Dann gehen die Aufnahme und die Namen deiner Agenten und Squads an Apples Spracherkennung. Aus bleibt das Diktat auf dem Mac oder sagt dir, warum es nicht starten kann. |
| **Hilfe › Tour** | **Noch einmal zeigen** startet die Tour. |

## Abos & Programme {#plans-and-programs}

| Einstellung | Was sie bewirkt |
|---|---|
| **Agent-Programme** | Claude Code und Codex: ob sie installiert sind, ob du angemeldet bist und welche Version installiert ist, mit **Installieren**, **Anmelden** oder **Anleitung**. Mehr dazu unter [Agent-Programme](#agent-programs) und [Anmelden](sign-in.md). |
| **Weitere Abos** | Zusätzliche Claude- und ChatGPT-Abos, jedes mit eigener Anmeldung. Schreib einen Namen in **Name, z. B. Arbeit** und klick auf **Abo hinzufügen**, dann auf **Anmelden**. Der Papierkorb entfernt ein Abo nach einer Rückfrage: Seine Anmeldung und alle Chat-Verläufe dieses Abos werden von diesem Mac gelöscht, und Agenten, die es nutzen, arbeiten danach mit dem Haupt-Abo. Beim Agenten wählst du, mit welchem Abo er arbeitet. Mehr dazu unter [Mehrere Abos](chatgpt-plans.md). |
| **Wenn ein Abo am Limit ist › Dann** | **Fragen**, **Selbst wechseln** oder **Warten**. Mehr dazu unter [Wenn ein Abo aufgebraucht ist](chatgpt-plans.md#go-on-when-a-plan-is-used-up). |

### Agent-Programme {#agent-programs}

Jedes Programm hat eine Zeile mit seinem Zustand und, sobald es installiert ist, seiner Version, zum Beispiel *mit deinem Claude-Abo angemeldet · 2.1.332*. Ein Programm, das mit einem API-Schlüssel angemeldet ist, sagt das: *mit API-Schlüssel angemeldet (Abrechnung nach Verbrauch, nicht über dein Abo)*. Fehlt ein Programm, steht dort *noch nicht installiert · ein Klick* mit **Installieren**; das startet den offiziellen Installer ohne Admin-Passwort, und die Anmeldung folgt gleich danach.

Ist die installierte Version zu alt für das Modell eines deiner Agenten, erscheint unter der Zeile eine Karte: *Claude Code ist veraltet (…). Für dieses Modell braucht es mindestens …* mit **Jetzt aktualisieren**. Das Update läuft erst nach deinem Klick, und nach einem erfolgreichen Update startet die App die Sitzungen der Agenten neu. Mehr dazu und was hilft, wenn es nicht klappt: [Claude Code / Codex ist veraltet](troubleshooting.md#client-out-of-date).

## Handy & Messenger {#phone-and-messengers}

Schreib deinem Koordinator vom Handy aus; die Antworten kommen dort an.

| Einstellung | Was sie bewirkt |
|---|---|
| **Mochi-App fürs iPhone** | Verbinde die iPhone-App mit **Einrichten**, später **Verwalten**. Die Zeile sagt, ob sie verbunden ist und ob sie im selben WLAN ist. Mehr dazu unter [iPhone-App](iphone-app.md). |
| **Telegram**, **WhatsApp** | **Einrichten** oder **Verwalten** für jeden Messenger. Mehr dazu unter [Telegram und WhatsApp](messengers.md). |
| **Squad-Chat von** | Ist einer davon eingerichtet und hast du mehr als einen Squad: mit welchem Squad-Chat dein Handy spricht. |

## Dieser Mac {#this-mac}

| Einstellung | Was sie bewirkt |
|---|---|
| **Diesen Mac wach halten, solange Mochi Squad offen ist** | Für einen Mac, der rund um die Uhr für dich arbeitet. Mehr dazu unter [Den Mac wach halten](keep-awake.md). |
| **Diesen Mac für Routinen aufwecken** | Wacht kurz vor jeder Routine auf und schläft danach weiter. Beim ersten Mal fragt macOS nach deinem Admin-Passwort. Mehr dazu unter [Für Routinen aufwecken](keep-awake.md#wake-for-routines). |
| **Mochi schaut von selbst nach dem Squad** | Prüft alle 15 Minuten und schlägt nur vor; ohne dich passiert nichts. Mehr dazu unter [Der Koordinator](coordinator.md#mochi-looks-after-your-squads). |

## Daten {#data}

| Einstellung | Was sie bewirkt |
|---|---|
| **Im Dock behalten** | **Behalten** legt Mochi Squad in dein Dock. Ist es schon dort, ist der Knopf ausgegraut. |
| **Deine Daten** | Zeigt, wo die App ihre Daten ablegt; **Im Finder zeigen** öffnet den Ordner. Mehr dazu unter [Wo deine Daten liegen](data.md). |

## Einstellungen an anderer Stelle {#settings-elsewhere}

Manches stellst du dort ein, wo du es benutzt, und nicht auf dieser Seite:

- **Squads**: im Squad-Menü oben in der Chatliste. Mehr dazu unter [Squads](first-project.md).
- **Agenten**: in **Agent bearbeiten**, und Modell, Rechte und Bildschirm im Tab **Aktivität** der rechten Spalte. Mehr dazu unter [Agenten](agents.md).
- **Ordner für Mochi Memory und Obsidian**: **…** › **Ordner & Obsidian …** auf der Gedächtnis-Seite. Mehr dazu unter [Mochi Memory](memory.md#notes-on-your-mac-and-obsidian).
- **Skills**: **Werkzeuge › Skills**. Mehr dazu unter [Skills](skills.md).
- **Verbundene Dienste**: **Werkzeuge › Verbundene Dienste**. Mehr dazu unter [Verbundene Dienste](connectors.md).
- **Beobachter**: **Werkzeuge › Beobachter**. Mehr dazu unter [Beobachter](watchers.md).
- **Updates**: **Nach Updates suchen …** im App-Menü. Mehr dazu unter [Updates](updates.md).

Dein Koordinator kann dir auch vorschlagen, manche Einstellungen zu ändern; du siehst, was sich ändert, und entscheidest mit **Übernehmen** oder **Nein**. Mehr dazu unter [Der Koordinator](coordinator.md#suggested-settings).
