---
title: Abo-Verbrauch
summary: Sieh nach, wie viel deine Agenten von deinen Claude- und ChatGPT-Abos verbraucht haben, und lass dich warnen, bevor dich ein Limit überrascht.
app: 0.3.2
---

## Die Anzeige {#the-gauge}

Die runde Anzeige unten in der Symbolleiste zeigt den höchsten Verbrauch über alle deine Abos. Ab 80 % wechselt sie die Farbe, ab 95 % noch einmal.

Ein Klick darauf öffnet **Abo-Verbrauch**. Für jedes Abo (Claude, ChatGPT und jedes weitere Claude- oder ChatGPT-Abo, auch eines, das nur Routinen nutzen) siehst du zwei Balken, jeweils mit der Zeit, zu der er wieder bei null beginnt:

- **5 Stunden**: das Fünf-Stunden-Limit,
- **Woche**: das Wochenlimit.

## Warnungen {#warnings}

Bei 80 % und noch einmal bei 95 % eines Limits bekommst du in der App einen Hinweis, zum Beispiel *Claude hat 80 % des 5-Stunden-Limits verbraucht. Es beginnt heute um 14:00 neu.* Ist [Telegram oder WhatsApp](messengers.md) verbunden, geht derselbe Text auch an dein Handy. Jede Warnung kommt pro Limit-Zeitraum nur einmal.

## Woher die Zahlen kommen {#where-the-numbers-come-from}

Mochi Squad liest, was Claude Code und Codex mit ihren Antworten mitliefern. Einen Server fragt es dafür nicht.

- Die Zahlen erscheinen, sobald deine Agenten zum ersten Mal geantwortet haben.
- Sie sind immer nur so aktuell wie die letzte Antwort mit diesem Abo. Steht dort *Inzwischen neu gestartet; neue Zahlen kommen mit der nächsten Antwort*, ist der Zeitraum nach der letzten Meldung abgelaufen.

Auch der [Tab Kontext](context-and-computer.md) jedes Agenten zeigt das 5-Stunden- und das Wochenlimit seines Abos.

## Weniger verbrauchen {#using-less}

- Gib einfachen Agenten ein leichteres Modell (Sonnet oder Haiku). Mehr dazu unter [Agenten](agents.md#models).
- [Räum lange Chats auf](tidy-up.md).
- Verteil Agenten auf [mehrere Abos](chatgpt-plans.md) und leg fest, was passiert, [wenn ein Abo aufgebraucht ist](chatgpt-plans.md#go-on-when-a-plan-is-used-up).
