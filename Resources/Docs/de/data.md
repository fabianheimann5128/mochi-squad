---
title: Wo deine Daten liegen
summary: Mochi Squad speichert alles auf deinem Mac und betreibt keinen eigenen Server. Hier steht, was wo liegt, was deinen Mac verlässt und wie du alles zurücksetzt.
app: 0.3.2
---

## Was deinen Mac verlässt {#what-leaves-your-mac}

- **Deine Aufträge und die Dateien, die deine Agenten lesen**, gehen über Claude Code oder Codex an Anthropic oder OpenAI, genauso wie wenn du diese Programme direkt nutzt.
- **Diktate** werden ab macOS 26 auf dem Mac selbst erkannt (Apples SpeechAnalyzer); der Ton bleibt auf dem Mac. Unter macOS 14 und 15 und bei Sprachen, die der SpeechAnalyzer nicht anbietet, läuft auch die ältere Erkennung auf dem Mac. An Apples Server geht der Ton nur, wenn du in den [Einstellungen](settings.md) **Apples Server erlauben** einschaltest. Die Erkennung bekommt die Namen deiner Agenten und Squads und ein paar feste Begriffe, sonst nichts. Siehe [Diktieren](dictation-and-attachments.md#recognition).
- **Messenger**, falls du sie verbindest: Was du dort schreibst und was dein Squad dort antwortet, läuft über Telegram oder WhatsApp. Sprachnachrichten, die du dort schickst, werden auf deinem Mac zu Text.
- **Einmal vormachen**, falls du es nutzt: Die Bilder und Schritte, die du behältst, gehen an die KI des Agenten (Anthropic oder OpenAI), nachdem du jedes davon gesehen hast. Mehr dazu unter [Einmal vormachen](show-me.md).

- **Die iPhone-App**, falls du sie koppelst: Im selben WLAN spricht das iPhone direkt mit deinem Mac, Ende-zu-Ende-verschlüsselt und ohne Server von Mochi Squad dazwischen. Eine selbst gebaute Kopie hat keine iCloud-Verbindung und funktioniert deshalb nur im selben Netz. Das iPhone speichert das letzte Gespräch, den Überblick über den Squad und die Belege zu deinen Antworten auf dem Gerät. Mehr dazu unter [iPhone-App](iphone-app.md).
- **Ein anderes Abo**, falls ein Agent wechselt, wenn ein Abo aufgebraucht ist: Sein jüngstes Gespräch geht im Wortlaut an die Firma des übernehmenden Abos, und das kann der andere Anbieter sein. Ein Wechsel zum anderen Anbieter wird immer vorher gefragt. Mehr dazu unter [Wenn ein Abo aufgebraucht ist](chatgpt-plans.md#go-on-when-a-plan-is-used-up).

## Wo was gespeichert ist {#where-it-is-stored}

| Was | Wo |
|---|---|
| Einstellungen, Agenten, Routinen, Squad-Chat | `~/Library/Application Support/Mochi Squad/` |
| Chatverläufe der Agenten | bei Claude Code (`~/.claude`) oder Codex (`~/.codex`) |
| Anmeldung und Verläufe **weiterer** ChatGPT-Abos | `~/Library/Application Support/Mochi Squad/accounts/` |
| Anmeldung deiner Haupt-Abos | im jeweiligen Programm; Mochi Squad speichert davon keine Zugangsdaten |
| Mochi Memory | `~/Mochi Memory/` oder der Ordner, den du gewählt hast, als Markdown-Notizen |
| Frühere Versionen der Gedächtnis-Notizen | `~/Library/Application Support/Mochi Squad/memory-history/` |
| Whiteboards | im Ordner des Squads, unter `Whiteboards` |
| Skills, die du hinzugefügt hast | `~/Library/Application Support/Mochi Squad/skills/`, mit einer Kopie für die Agenten in `~/Library/Caches/dev.mochisquad.app/skills/` |
| Telegram-Bot-Token | in deinem macOS-Schlüsselbund |
| WhatsApp-Sitzung | `~/Library/Application Support/Mochi Squad/messengers/` |
| Dateien, die du an eine Nachricht hängst | im Projekt, unter `.mochi-squad/attachments` |
| Zeitpläne der Routinen | `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist` |

In den [Einstellungen](settings.md) unter **Daten** öffnet **Im Finder zeigen** neben **Deine Daten** den ersten Ordner. Jede einzelne Datei steht unter [Dateien, die die App schreibt](files.md).

## Zurücksetzen {#resetting}

1. Trenn zuerst WhatsApp in den Einstellungen, damit das Gerät aus deinem Konto verschwindet. Entfern dort auch Telegram, damit sein Token aus dem Schlüsselbund gelöscht wird.
2. Beende Mochi Squad.
3. Lösch den Ordner `~/Library/Application Support/Mochi Squad`.
4. Falls du Routinen angelegt hast, lösch auch die Dateien `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist`.

Damit sind Einstellungen, Agenten, Routinen und der Squad-Chat weg. Weil sie in diesem Ordner liegen, verschwinden auch die Anmeldungen **und Chatverläufe weiterer ChatGPT-Abos** sowie die WhatsApp-Sitzung.

Erhalten bleiben die Verläufe deiner Haupt-Anmeldungen bei Claude und ChatGPT, die Dateien, die du in deinen Projekten angehängt hast, die Whiteboards in deinen Squad-Ordnern und deine Notizen in Mochi Memory (ihre früheren Versionen werden mit dem Ordner gelöscht).
