---
title: Skills
summary: Bring deinen Agenten bei, wie du eine bestimmte Art von Arbeit erledigt haben willst. Skills, die du schon hast, werden automatisch verknüpft.
app: 0.3.2
---

## Was ein Skill ist {#what-a-skill-is}

Ein Skill ist ein Ordner mit einer Datei `SKILL.md`: Darin stehen Anweisungen, manchmal auch Skripte, für eine bestimmte Art von Arbeit. Deine Agenten nutzen einen Skill von selbst, wenn eine Aufgabe dazu passt. Ein Skill funktioniert für Claude- und Codex-Agenten gleichermaßen.

Die Liste öffnest du in der Symbolleiste mit **Werkzeuge › Skills**.

Ein Skill, den ein Agent geschrieben hat, nachdem du ihm eine Aufgabe vorgemacht hast, liegt auch hier, nur für diesen Agenten. Mehr dazu unter [Einmal vormachen](show-me.md).

## Skills aus Claude Code und Codex {#skills-from-claude-code-and-codex}

Jeder Skill aus diesen Ordnern erscheint von selbst und bleibt aktuell:

- `~/.claude/skills` (angezeigt als **Claude Code**)
- `~/.codex/skills` und `~/.agents/skills` (angezeigt als **Codex**)

Mochi Squad sieht dort erneut nach, wenn die App startet, wenn du zur App zurückkehrst (höchstens einmal pro Minute) und wenn du das Skills-Fenster öffnest. Hast du dort einen Skill geändert, wird er neu kopiert; hast du ihn dort gelöscht, verschwindet er auch hier.

## Eigene Skills hinzufügen {#add-your-own}

Zieh einen Skill-Ordner oder eine `.zip` auf das Skills-Fenster oder klick auf **Skill hinzufügen …**. Eine einzelne Datei `SKILL.md` oder ein `.skill`-Archiv funktioniert auch.

- `SKILL.md` muss mit einem Namen und einer Beschreibung beginnen.
- Ein Skill darf bis zu 50 MB groß sein und bis zu 2.000 Dateien enthalten.
- Fügst du einen Skill mit demselben Namen hinzu, ersetzt er den alten, und es bleibt erhalten, wer ihn nutzen darf. So aktualisierst du einen Skill.

## Festlegen, welche Agenten ihn bekommen {#choose-which-agents-get-it}

Jeder Skill hat ein Menü, das **Alle Agenten**, den Namen eines Agenten oder die Zahl der Agenten anzeigt, die ihn haben. Neue Skills bekommen alle Agenten. Hak die Agenten an, die ihn haben sollen; nimmst du überall den Haken weg, steht dort **Kein Agent**.

## Einen Skill ausblenden oder entfernen {#hide-or-remove-a-skill}

Klick neben einem Skill auf **…**:

- Bei einem verknüpften Skill: **Im Finder zeigen** oder **In Mochi Squad nicht nutzen**. Ausgeblendete Skills bleiben ausgeblendet, bis du unten im Fenster auf **… ausgeblendete zurückholen** klickst.
- Bei einem Skill, den du selbst hinzugefügt hast: **Entfernen**. Er wird sofort und ohne Rückfrage gelöscht.

## Einen Skill finden {#find-a-skill}

Tipp etwas in **Skills suchen** ein. Kommen deine Skills aus mehreren Quellen, kannst du nach **Alle**, **Claude Code**, **Codex** oder **Von dir** filtern.

## Gut zu wissen {#good-to-know}

- Im Briefing eines Agenten stehen bis zu 150 Skills.
- Die Skills, die du hinzugefügt hast, können Agenten nicht ändern, denn sie lesen eine Kopie. Ein Agent mit Vollzugriff könnte diese Kopie ändern, bis die App sie neu aufbaut.
- Links in einem Skill, die aus seinem Ordner hinauszeigen, werden weggelassen.

> [!WARNING]
> Was auch immer in einem Skill steht: Ein Agent, der ihn hat, wird versuchen, es im Rahmen seiner Rechte zu tun. Nutze nur Skills aus Quellen, denen du vertraust.
