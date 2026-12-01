---
title: Häufige Fragen
summary: Kurze Antworten auf die Fragen, die uns am häufigsten gestellt werden.
app: 0.3.2
---

## Kostet Mochi Squad etwas? {#does-mochi-squad-cost-anything}

Nein. Die App ist kostenlos und Open Source unter der Apache License 2.0. Das gilt auch für die Arbeit und für Unternehmen, und es fällt keine Gebühr pro Person an. Du brauchst nur ein Claude- oder ChatGPT-Abo, mit dem die Agenten arbeiten.

## Darf ich es bei der Arbeit nutzen? {#can-i-use-it-at-work}

Ja, und zwar kostenlos, egal ob du angestellt bist, als Freelancer arbeitest oder ein Unternehmen hast. Mehr dazu unter [Mochi Squad bei der Arbeit](work-and-license.md).

## Brauche ich einen API-Schlüssel? {#do-i-need-an-api-key}

Nein. Mochi Squad nutzt Claude Code und Codex mit dem Abo, mit dem du dich dort anmeldest.

## Brauche ich Claude und ChatGPT? {#do-i-need-both-claude-and-chatgpt}

Nein, eins von beiden reicht. Jeder Agent, auch der Koordinator, kann mit beiden arbeiten.

## Ist das mit meinem Abo erlaubt? {#is-this-allowed-with-my-subscription}

Das erklären wir unter [Dein Abo](subscriptions.md).

## Sieht Mochi Squad meine Daten? {#does-mochi-squad-see-my-data}

Nein, denn Mochi Squad betreibt keinen eigenen Server, und deine Dateien liegen auf deinem Mac. Was deine Agenten lesen und schreiben, geht über die Programme von Anthropic oder OpenAI an diese Anbieter, genauso wie wenn du die Programme direkt nutzt. Messenger und Diktat kommen als eigene Wege dazu, wenn du sie nutzt. Mehr dazu unter [Wo deine Daten liegen](data.md).

## Können Agenten auf meinem Mac etwas kaputt machen? {#can-agents-break-things-on-my-mac}

Mit **Nur anschauen** und **Im Squad-Ordner arbeiten** arbeiten sie in einem geschützten Arbeitsbereich, der Sandbox von Claude Code oder Codex. Dort können sie nichts außerhalb des Projekts schreiben und deine Zugangsdaten nicht lesen. Mit **Vollzugriff** dürfen sie dagegen alles, was auch dein Benutzerkonto darf. Mehr dazu unter [Zugriffsstufen](access-levels.md).

## Wie viele Agenten kann ich haben? {#how-many-agents-can-i-have}

So viele du willst. Gleichzeitig laufen aber höchstens 8 Sitzungen.

## Laufen Routinen, wenn die App geschlossen ist? {#do-routines-run-when-the-app-is-closed}

Routinen, die zu einer bestimmten Uhrzeit, alle paar Stunden oder bei einer Änderung im Ordner starten, laufen auch dann. Routinen mit Stichwort brauchen die geöffnete App, aber ein Start-Link öffnet sie für dich. In jedem Fall muss dein Mac wach sein. Mehr dazu unter [Routinen](routines.md).

## Welche Version ist der Download? {#which-version-is-the-download}

| Version | Wo du sie bekommst |
|---|---|
| 0.3.2 | Der signierte [Download](install.md) und der Quellcode auf `main` |

Die iPhone-App steckt nicht im Download. Siehe die nächste Frage.

## Gibt es eine iPhone-App? {#is-there-an-iphone-app}

Ja, aber nicht im App Store. Du baust sie selbst mit Xcode aus dem Quellcode und lässt sie im iOS-Simulator oder auf deinem eigenen iPhone laufen. Eine selbst gebaute Kopie erreicht den Mac nur im selben WLAN. Mehr dazu unter [iPhone-App](iphone-app.md). Telegram und WhatsApp funktionieren, ohne dass du etwas baust: siehe [Telegram und WhatsApp](messengers.md).

## Läuft es unter Windows oder Linux? {#does-it-work-on-windows-or-linux}

Nein. Mochi Squad ist eine Mac-App und braucht macOS 14 oder neuer.

## Welche Sprachen spricht es? {#which-languages-does-it-speak}

Die Oberfläche gibt es auf Deutsch und Englisch; solange du keine Sprache wählst, richtet sie sich nach deinem Mac. Deine Agenten antworten in der Sprache, in der du ihnen schreibst.

## Kann ich es ohne Internet nutzen? {#can-i-use-it-without-internet}

Nein, denn die Modelle der Agenten laufen bei Anthropic oder OpenAI.

## Kann ich sehen, was ein Agent gerade tut? {#can-i-see-what-an-agent-does}

Ja. Während er arbeitet, zeigt der Chat seine Schritte live in Klartext, und unter jeder Antwort bleibt eine Zusammenfassung *N Schritte* ([Dem Agenten bei der Arbeit zusehen](chat.md#live-steps)). Was er gerade tut, zeigen auch der Tab **Aktivität** der [rechten Spalte](context-and-computer.md) und die Seite **Laufende Aufgaben**. Das echte Programm siehst du, wenn du **Darstellung › Programmausgabe zeigen** einschaltest ([Chat](chat.md)).

## Wie bekomme ich Updates? {#how-do-i-update}

Die App aktualisiert sich selbst, fragt dich aber vorher: Ein runder Knopf mit einer **1** in der Symbolleiste sagt dir, dass eine neue Version da ist. Mehr dazu unter [Updates](updates.md).

## Wie entferne ich alles wieder? {#how-do-i-remove-everything}

Wie das geht, steht unter [Zurücksetzen](data.md#resetting).
