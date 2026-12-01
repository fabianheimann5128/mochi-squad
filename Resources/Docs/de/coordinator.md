---
title: Der Koordinator und seine Werkzeuge
summary: Was der Koordinator mit seinen eingebauten Werkzeugen sehen und tun kann, wie er Einstellungen vorschlägt und die App erklärt, und wo seine Grenzen liegen.
app: 0.3.2
---

## Seine Werkzeuge {#its-tools}

Der Koordinator spricht über einen kleinen Tool-Server auf deinem Mac mit Mochi Squad. Er hat dreizehn Werkzeuge:

| Werkzeug | Was es tut |
|---|---|
| `list_projects` | Listet die Projektordner in Mochi Squad auf. |
| `overview` | Zeigt jedes Projekt: Agenten, woran sie arbeiten, offene Sitzungen, Routinen und die letzten Läufe der Routinen. Nur lesend. |
| `list_agents` | Listet die Agenten eines Projekts auf. |
| `start_named_agent` | Gibt einem bestimmten Agenten eine Aufgabe. Dabei setzt es die offene Sitzung des Agenten fort oder startet eine neue. |
| `list_models` | Listet die Modelle auf, mit denen ein neuer Agent laufen kann, je Programm. |
| `create_agent` | Legt einen neuen Agenten mit Name, Rolle, Aufgaben, Modell und Zugriffsstufe an, wenn du darum bittest. |
| `list_jobs` | Listet die laufenden Sitzungen aller Projekte und ihren Zustand auf. |
| `list_chats` | Listet die gespeicherten Chats eines Projekts auf. |
| `read_chat` | Liest die letzten Nachrichten eines gespeicherten Chats. |
| `show_in_app` | Öffnet eine Stelle in der App, während er sie erklärt: Einstellungen, Skills, Mochi Memory, Beobachter, Verbundene Dienste, Marketplace, Laufende Aufgaben, das Glossar oder die Tour. Es ändert selbst nichts. |
| `open_whiteboard` | Öffnet neben dem Chat ein neues Whiteboard und zeichnet darauf, während ihr redet. Mehr dazu unter [Whiteboard](whiteboard.md). |
| `propose_setting` | Schlägt eine Änderung an einer Einstellung als Karte vor. Mehr dazu unter [Vorgeschlagene Einstellungen](#suggested-settings). |
| `propose_watcher` | Schlägt einen Beobachter als Karte vor. Mehr dazu unter [Beobachter](watchers.md). |

Außer diesem lädt ein Koordinator keine weiteren Tool-Server.

## Was du ihn fragen kannst {#what-you-can-ask-it}

- *Woran arbeiten gerade alle?*
- *Bitte Otto, die README zu aktualisieren, und sag mir Bescheid, wenn er fertig ist.*
- *Was hat die Morgen-Routine gefunden?*
- *Lies den Chat von gestern mit Mira und fass ihn zusammen.*
- *Wo schalte ich das Diktat über Apples Server aus?*

## Grenzen {#limits}

- Übergaben zwischen Agenten (seine Aufträge, Agenten-Post und der Squad-Chat) pausieren nach 40 innerhalb einer halben Stunde, ohne dass du etwas geschrieben hast. Jede Nachricht von dir startet die Zählung neu. Im Squad-Chat steht dann *Kurze Pause: Deine Agenten haben sich 40 Nachrichten hin- und hergeschickt, ohne von dir zu hören.*; schreib irgendetwas oder klick auf **Weiterarbeiten lassen**, und es geht weiter.
- Einem Agenten mit Vollzugriff oder Computerbedienung kann er nur dann eine Aufgabe geben, wenn er selbst dasselbe darf. Sonst bittet er dich, diesem Agenten direkt zu schreiben.
- Was er in Dateien tun darf, richtet sich nach seiner eigenen [Zugriffsstufe](access-levels.md). Standardmäßig schaut er nur an.

## Agenten anlegen {#creating-agents}

Bitte deinen Koordinator um einen neuen Agenten, zum Beispiel *Leg eine Texterin namens Lena an, die mit Sonnet arbeitet.* Was unklar ist (Name, Rolle, Modell), fragt er nach. Dann legt er den Agenten an, und der Neue stellt sich im Squad-Chat vor: *👋 Lena ist neu im Squad.*

- Der neue Agent bekommt **Nur anschauen** oder **Im Squad-Ordner arbeiten**. Bittest du um Vollzugriff, beantragt der Koordinator ihn, und der Agent arbeitet mit **Im Squad-Ordner arbeiten**, bis du in der App auf **Vollzugriff geben** klickst. Mehr dazu unter [Vollzugriff ohne Rückfragen](access-levels.md#full-access-without-questions).
- Den Computer bedienen darf ein Agent nur, wenn du das selbst in **Agent bearbeiten** einschaltest.

## Vorgeschlagene Einstellungen {#suggested-settings}

Bitte deinen Koordinator, eine Einstellung zu ändern, oder er schlägt selbst eine vor, wenn sie klar hilft. Eine Karte *Vorschlag: Einstellung ändern* zeigt, was sich ändert, formuliert von der App (zum Beispiel *Modell von Nora: Opus 5.5 → Sonnet 5.5*), die Begründung des Koordinators und **Übernehmen** und **Nein**. Vor **Übernehmen** ändert sich nichts, und auch dann nur, wenn die Einstellung noch den Wert hat, den die Karte zeigte; im Squad-Chat steht, was geändert wurde oder nicht.

| Für die App | Für einen Agenten |
|---|---|
| Sprache der App, Sprache fürs Diktat, Diktat über Apples Server, den Mac wach halten, solange die App offen ist, was passiert, wenn ein Abo aufgebraucht ist, die Programmausgabe zeigen | Anbieter, Modell, Denktiefe, Rechte (**Nur anschauen** oder **Im Squad-Ordner arbeiten**), Job, Aufgaben und Charakter |

- Vollzugriff und Computer bedienen schlägt er nie vor; das bleibt deine eigene Entscheidung.
- Ein neuer Text für die Aufgaben eines Agenten steht vollständig da, **Bisheriger Text** klappst du auf.
- Die Karte erreicht auch die [iPhone-App](iphone-app.md), Telegram und WhatsApp. Über Rechte, Anbieter und neue Aufgaben entscheidest du in der App, nicht mit einer schnellen Antwort vom Sperrbildschirm.

## Fragen zu Mochi Squad {#questions-about-mochi-squad}

Jeder Agent kann eine Anleitung zur App lesen. Frag ihn, wo eine Einstellung ist, wie etwas funktioniert oder was du versuchen kannst, wenn etwas nicht klappt, und er antwortet in einfachen Worten mit den Bezeichnungen, die die App zeigt. Er schlägt vor; er behauptet nicht, eine Einstellung geändert zu haben. Der Koordinator kann dir die passende Stelle öffnen, während er sie erklärt (`show_in_app`).

## Mochi schaut nach deinen Squads {#mochi-looks-after-your-squads}

Schalte in den Einstellungen unter **Dieser Mac** die Option **Mochi schaut von selbst nach dem Squad** ein. Alle 15 Minuten prüft Mochi dann ohne KI, ob etwas passiert ist: Eine Routine ist fehlgeschlagen, ein Agent hängt, eine Frage wartet seit einer Stunde, im Ordner des Squads hat sich etwas geändert. Nur dann schaut der Koordinator hin, und er schlägt nur vor: Eine Karte *… hat eine Idee* bietet **Mach**, **Später** und **Nein**, in der App und auf dem [iPhone](iphone-app.md). Es passiert nichts, bis du Ja sagst.

Von 22 bis 7 Uhr ist Ruhe, es gibt höchstens 3 Vorschläge am Tag, und ab 80 % Abo-Verbrauch pausiert Mochi. Solange sich nichts ändert, verbraucht die Prüfung nichts von deinem Abo.

## Vom Handy aus {#from-your-phone}

Eine Nachricht aus der [iPhone-App](iphone-app.md), aus [Telegram oder WhatsApp](messengers.md) erreicht den Koordinator eines Projekts und sonst niemanden, und zwar mit den Rechten, die du ihm gegeben hast. Wer dein entsperrtes Handy hat, kann ihm Aufgaben geben, also wähl seine Zugriffsstufe mit Bedacht.

## Sicherheit {#security}

Jede Sitzung des Koordinators bekommt ihren eigenen Schlüssel für den Tool-Server. Er wird beim Start der Sitzung erzeugt und an ihrem Ende wieder entzogen. Der Server lauscht nur auf deinem Mac und lehnt Anfragen aus einem Browser ab. Einzelheiten findest du unter [Sicherheit](security.md).
