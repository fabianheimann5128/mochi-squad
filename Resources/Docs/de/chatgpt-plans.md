---
title: Mehrere Abos
summary: Füg ein zweites oder drittes Claude- oder ChatGPT-Abo hinzu, wähl pro Agent, mit welchem er arbeitet, und leg fest, was passiert, wenn ein Abo aufgebraucht ist.
app: 0.3.2
---

## Ein Abo hinzufügen {#add-a-plan}

1. Öffne [Einstellungen](settings.md) › **Abos & Programme**.
2. Gib unter **Weitere Abos**, im Teil für Claude oder für ChatGPT, einen Namen in **Name, z. B. Arbeit** ein.
3. Klick auf **Abo hinzufügen**. Die Anmeldung öffnet sich sofort; melde dich dort mit dem Konto dieses Abos an.

Bei jedem Abo steht dann *angemeldet* oder *noch nicht angemeldet*.

## Ein Abo pro Agent wählen {#choose-a-plan-per-agent}

Das Abo wählst du in **Agent bearbeiten** (oder im Assistenten): **Claude-Abo** bei einem Claude-Code-Agenten, **ChatGPT-Abo** bei einem Codex-Agenten. **Haupt-Abo** ist das Abo, mit dem du dich unter **Agent-Programme** angemeldet hast. Die Auswahl erscheint erst, wenn du für dieses Programm ein Abo hinzugefügt hast.

Die Anzeige für den [Abo-Verbrauch](plan-usage.md) zeigt jedes Abo einzeln.

## Ein Abo entfernen {#remove-a-plan}

Klick daneben auf das Papierkorb-Symbol und bestätige mit **Abo und seine Verläufe entfernen**. Zuerst werden seine laufenden Sitzungen beendet. Danach werden die Anmeldung und alle Chatverläufe dieses Abos von diesem Mac gelöscht. Agenten, die es genutzt haben, arbeiten ab dann mit dem Haupt-Abo.

## Wenn ein Abo aufgebraucht ist {#go-on-when-a-plan-is-used-up}

Wenn das Abo eines Agenten an sein Limit kommt, kann er mit einem anderen Abo von dir weitermachen, statt stehen zu bleiben:

- **Welches Abo:** zuerst ein anderes Abo desselben Programms (dann behält der Agent sein Modell), danach das jeweils andere Programm, Claude oder ChatGPT. Infrage kommen nur Abos, bei denen du angemeldet bist und die nach dem zuletzt bekannten Stand unter 95 % liegen.
- **Der Chat geht weiter** mit der offenen Aufgabe; die eigenen Einstellungen des Agenten bleiben, wie sie sind.
- **Deine Inhalte gehen an das andere Abo.** Um die Zusammenfassung zu schreiben, bekommt das übernehmende Abo den jüngsten Teil des Gesprächs im Wortlaut, bis zu etwa 60.000 Zeichen, einmal, beim Wechsel. Gehört dieses Abo zum anderen Anbieter, gehen deine Inhalte an OpenAI statt an Anthropic oder umgekehrt, und zwar unter dem Konto dieses Abos, das auch ein privates sein kann. Die Zusammenfassung hat höchstens 6.000 Zeichen (ein Chat, der zu kurz zum Zusammenfassen ist, geht unverändert mit); der alte Chat bleibt auf deinem Mac lesbar, aber was die Zusammenfassung weglässt, kennt der Agent nicht mehr.
- **Die Karte sagt es.** Vor einem Wechsel, der gefragt wird, nennt eine Karte im Chat das Abo, seine Firma und das Modell und sagt, dass der Chat im Wortlaut dorthin geht.
- **Du entscheidest.** In den Einstellungen unter **Abos & Programme** wählst du bei **Wenn ein Abo am Limit ist**: **Fragen** (voreingestellt), **Selbst wechseln** oder **Warten** (der Agent pausiert, bis sein eigenes Abo wieder von vorn beginnt, und nichts geht an ein anderes Abo). **Selbst wechseln** wechselt ohne Klick nur zu einem anderen Abo desselben Programms, und nur, wenn die Verbrauchszahlen dieses Programms das Limit bestätigen; eine Zeile auf dem Bildschirm allein reicht nicht. Ein Wechsel zum anderen Programm und damit zu einer anderen Firma wird immer vorher gefragt. Das Häkchen „Ab jetzt ohne Nachfrage …“ gibt es nur bei einem Wechsel innerhalb eines Programms, und es gilt für alle Squads. Für vertrauliche Arbeit, oder wenn Firmen- und Privatabos nebeneinander angemeldet sind, wählst du besser **Warten** oder **Fragen**.
- **Zurück von selbst.** Sobald sein eigenes Abo wieder von vorn beginnt, wechselt der Agent auf dieselbe Weise zurück, sofern er nicht gerade mitten in einer Antwort steckt: Der Chat, den er inzwischen geschrieben hat, geht zum Zusammenfassen an sein eigenes Abo. Bis dahin steht im Chat, mit welchem Abo er arbeitet, und daneben **Jetzt zurück**. Ein gestoppter Agent kehrt ohne Lauf zurück; sein nächster Start läuft mit dem eigenen Abo in einem neuen Chat.
- **Entfernte Abos.** Entfernst du ein Abo, enden alle Wechsel dorthin; der Agent fällt nie still auf deine Hauptanmeldung zurück.

Routinen bleiben immer beim eigenen Abo des Agenten, unbeaufsichtigt geht also nichts an ein anderes Abo. Wissen weitergeben fasst mit dem Abo zusammen, das den Chat geschrieben hat. Die Frage erscheint nur auf dem Mac.

## Gut zu wissen {#good-to-know}

- Jedes weitere Abo bewahrt seine Anmeldung und seine Verläufe in einem eigenen Ordner unter `~/Library/Application Support/Mochi Squad/accounts/` auf. Kein Agent kann ihn lesen.
- Nutze nur Abos, die dir gehören. Mehr dazu unter [Dein Abo](subscriptions.md).
