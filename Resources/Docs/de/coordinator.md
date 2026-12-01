---
title: Der Koordinator und seine Werkzeuge
summary: Was der Koordinator mit seinen eingebauten Werkzeugen sehen und tun kann, und wo seine Grenzen liegen.
app: 0.3.2
---

## Seine Werkzeuge {#its-tools}

Der Koordinator spricht über einen kleinen Tool-Server auf deinem Mac mit Mochi Squad. Er hat neun Werkzeuge:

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

Außer diesem lädt ein Koordinator keine weiteren Tool-Server.

## Was du ihn fragen kannst {#what-you-can-ask-it}

- *Woran arbeiten gerade alle?*
- *Bitte Otto, die README zu aktualisieren, und sag mir Bescheid, wenn er fertig ist.*
- *Was hat die Morgen-Routine gefunden?*
- *Lies den Chat von gestern mit Mira und fass ihn zusammen.*

## Grenzen {#limits}

- Er verteilt höchstens 24 Aufgaben pro halbe Stunde und Projekt, und dieses Kontingent teilt er sich mit den Nachrichten der Agenten selbst.
- Einem Agenten mit Vollzugriff oder Computerbedienung kann er nur dann eine Aufgabe geben, wenn er selbst dasselbe darf. Sonst bittet er dich, diesem Agenten direkt zu schreiben.
- Was er in Dateien tun darf, richtet sich nach seiner eigenen [Zugriffsstufe](access-levels.md). Standardmäßig liest er nur.

## Agenten anlegen {#creating-agents}

Bitte deinen Koordinator um einen neuen Agenten, zum Beispiel *Leg eine Texterin namens Lena an, die mit Sonnet arbeitet.* Was unklar ist (Name, Rolle, Modell), fragt er nach. Dann legt er den Agenten an, und der Neue stellt sich im Squad-Chat vor: *👋 Lena ist neu im Squad.*

- Der neue Agent bekommt **Nur lesen** oder **Im Ordner ändern**. Bittest du um Vollzugriff, beantragt der Koordinator ihn, und der Agent arbeitet mit **Im Ordner ändern**, bis du in der App auf **Vollzugriff geben** klickst. Mehr dazu unter [Vollzugriff ohne Rückfragen](access-levels.md#full-access-without-questions).
- Den Computer bedienen darf ein Agent nur, wenn du das selbst in **Agent bearbeiten** einschaltest.

## Mochi schaut nach deinen Squads {#mochi-looks-after-your-squads}

Schalte in den Einstellungen unter **Dieser Mac** die Option **Mochi schaut von selbst nach dem Squad** ein. Alle 15 Minuten prüft Mochi dann ohne KI, ob etwas passiert ist: Eine Routine ist fehlgeschlagen, ein Agent hängt, eine Frage wartet seit einer Stunde, im Ordner des Squads hat sich etwas geändert. Nur dann schaut der Koordinator hin, und er schlägt nur vor: Eine Karte *… hat eine Idee* bietet **Mach**, **Später** und **Nein**, in der App und auf dem [iPhone](iphone-app.md). Es passiert nichts, bis du Ja sagst.

Von 22 bis 7 Uhr ist Ruhe, es gibt höchstens 3 Vorschläge am Tag, und ab 80 % Abo-Verbrauch pausiert Mochi. Solange sich nichts ändert, verbraucht die Prüfung nichts von deinem Abo.

## Vom Handy aus {#from-your-phone}

Eine Nachricht aus der [iPhone-App](iphone-app.md), aus [Telegram oder WhatsApp](messengers.md) erreicht den Koordinator eines Projekts und sonst niemanden, und zwar mit den Rechten, die du ihm gegeben hast. Wer dein entsperrtes Handy hat, kann ihm Aufgaben geben, also wähl seine Zugriffsstufe mit Bedacht.

## Sicherheit {#security}

Jede Sitzung des Koordinators bekommt ihren eigenen Schlüssel für den Tool-Server. Er wird beim Start der Sitzung erzeugt und an ihrem Ende wieder entzogen. Der Server lauscht nur auf deinem Mac und lehnt Anfragen aus einem Browser ab. Einzelheiten findest du unter [Sicherheit](security.md).
