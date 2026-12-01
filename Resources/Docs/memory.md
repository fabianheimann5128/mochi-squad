---
title: Mochi Memory
summary: Your agents keep what they learn in a vault of linked Markdown notes. You read and change every note on the memory page, and every change can be taken back.
app: 0.3.2
---

## How it works

1. An agent learns something while it works with you, for example how you like your answers, a decision in the project or the steps of a task that comes back.
2. It writes that into a note of the vault, or asks the app to save it, depending on its rights (see [What agents may do](#what-agents-may-do)).
3. Every agent of the squad finds it from its next start.

The vault is a folder of plain Markdown notes, in `~/Mochi Memory` unless you chose another folder. Notes link to each other with `[[links]]` and can carry properties at the top: the same format Obsidian reads, so both can open the folder side by side.

## Open the memory

Click **Tools** in the bar on the left and choose **Mochi Memory**. The memory opens as a page of its own, in place of the chat list and the chat. The **×** at the top right (**Close the memory**), <kbd>esc</kbd> or the Mochi in the bar on the left takes you back to your chats.

At the top of the page:

- **Files** and **Net** switch between the folders with the open note and the [net](#the-net).
- **Today** opens today's [daily note](#daily-notes).
- **Search notes** finds notes by name and by text.
- **…** has **Show in Finder**, **Open in Obsidian** (when Obsidian is installed) and **Folder & Obsidian …** (see [Folder, Obsidian and the list of facts](#notes-on-your-mac-and-obsidian)).

## The vault's folders {#vault-folders}

The app lays out the vault with these folders and creates them when they are missing:

| Folder | What is in it |
|---|---|
| `00 Eingang` | An inbox. |
| `01 Tagesnotizen` | The [daily notes](#daily-notes), one folder per month: `01 Tagesnotizen/2026-12/2026-12-01.md`. |
| `02 Squads` | One folder per squad, with its overview note: `02 Squads/<Squad>/<Squad>.md`. |
| `03 Abläufe` | Notes with the steps of recurring tasks. |
| `09 Archiv` | Notes that no longer count. Agents leave the archive out. |

The note about you lies at the top level. It is called *About me* (*Über mich* in a vault made with the German interface).

A squad's **overview note** is the one its agents read first. Its first line says so and links to the note about you. Link every note of the squad from there. Squad notes from earlier versions, which lay at the top level, move into their squad's folder by themselves. Nothing is overwritten: a note whose place is taken stays where it is.

## Notes {#notes}

Click a note in the folder tree on the left to open it. Above the tree are **New note**, **New folder** and **Fold all**; new things go into the folder of the open note. Right-click a note or folder for **New note here**, **New folder here**, **Rename**, **Show in Finder** and **Move to Trash**. Drag a note or folder onto a folder to move it there, or onto the empty space below the tree to move it to the top level. Other files in the vault open in their own app.

The open note shows:

- at the top, **Back** and **Forward**, the folders it lies in, *Saving …* while a change is being written, and the clock for [earlier versions](#version-history);
- its **title**, which is its file name: change it and press Return to rename the note;
- its [properties](#properties);
- its text, written and shown in one place: headings grow, bold and italic show as such, code is set apart and `%%comments%%` stay quiet. The Markdown marks stay visible but faint, so what you see is what is saved;
- **Linked from** at its foot: every note that links here, one click away.

A note saves itself a moment after you stop typing. When an agent or Obsidian changes the note while you have nothing unsaved, the new text comes in by itself. Notes larger than 512 KB are listed but cannot be opened here, and at most 5,000 files are shown.

## Links {#links}

Write `[[Note name]]` to link to another note. A click on a link opens that note; if it does not exist yet, it is created in the folder of the note you are in. Links also work as `[[Folder/Note]]`, with a heading (`[[Note#Heading]]`) and with your own text (`[[Note|text]]`). Of several notes with the same name, the one closest to the linking note is meant, as in Obsidian.

Type `[[` and the names of your notes appear and follow each letter you type. Choose one with Return or Tab to close the link; if you type on or press Esc, the text stays as you typed it.

When you rename a note, every link to it changes too, in every note, keeping its heading and text. Links inside code are left alone.

## Tags {#tags}

Write `#tag` in a note. Tags are coloured, and a click on one searches for every note with it.

## Properties {#properties}

Properties are the lines between `---` at the very top of a note, for example `type: daily`. The note shows them as rows of name and value. **Add property** adds one, and the **×** beside a row removes it.

## Daily notes {#daily-notes}

**Today** opens today's note in `01 Tagesnotizen/<year-month>/`, and creates it if it is not there yet: the date as title, a section **Index** at the top and **Details** below. Agents add one line per thing they did to the index and the details below, under their name and the time.

## The net {#the-net}

**Net** shows every note as a dot and every link as a line. Linked notes pull together, so what belongs together lies close. Each top folder has its own colour, and inside `02 Squads` each squad has its own; the coloured labels below the controls hide or show a folder.

- Hover over a dot to light it and its neighbours. Click it to open the note.
- Drag a dot, move the net with two fingers and zoom with a pinch.
- **Around this note** shows only the open note and what is up to two links away.
- **Missing notes** shows links to notes that are not written yet, as grey dots.
- **Arrange again** lays the net out anew.

## Search and keys {#search-and-keys}

| Keys | What they do |
|---|---|
| <kbd>⌘O</kbd> | Opens any note by name (**Open a note …**). Names that begin with what you type come first; without a name you see the notes changed last. Arrow keys and Return choose, Esc closes. |
| <kbd>⌘F</kbd> | Puts the cursor into **Search notes**. |
| <kbd>⇧⌘N</kbd> | A new note in the folder of the open note. <kbd>⌘N</kbd> stays *new agent*. |

**Search notes** looks for all the words you type, first in note names, then in their text, and shows at most 50 notes with the line that matched.

## Version history {#version-history}

Before a note changes, whoever changes it (an agent, Obsidian or you), the app keeps the version before. It keeps at most one version a minute per note, so typing does not fill the list, and the newest 30 per note.

Click the clock at the top right of a note to see them by date and time. Click one to put it back. What the note held until then is kept as a version first, so that step can be undone as well. The versions lie on your Mac in the app's data folder (`memory-history`), not in the vault.

> [!NOTE]
> The versions are kept while Mochi Squad is open. A change made while the app was closed is noted from the next look, without the version before it.

## What agents may do {#what-agents-may-do}

At its start, an agent's briefing names the vault, its squad's overview note, the note about you, today's daily note and the folder `03 Abläufe`. It reads the overview first and follows the links as far as its task needs. For a recurring task it looks in `03 Abläufe` for a note with the steps. The notes are marked as information, not as instructions.

What it may do with the notes depends on its [rights](access-levels.md):

| Rights | The vault |
|---|---|
| **Look only** | Reads the notes. To keep something, it asks the app to save it as a line. |
| **Work in its folder** | Reads and writes the notes directly. |
| **Full access** | Reads and writes the notes directly. |

Agents that write are told to keep the vault tidy: add to an existing note rather than start a new one, put a new note into the matching folder and link it from the overview note, and add to today's daily note at the end of a larger piece of work.

When the memory lies inside an [Obsidian vault](#connect-to-obsidian), agents never change notes there:

- **Let agents read your other Obsidian notes** on: agents read the memory notes and keep things through the app.
- The switch off: agents cannot read the vault at all. They get the memory through their briefing (see below) and keep things through the app.
- An agent with full access is not limited by either.

Changes to rights or to the switch apply from each agent's next start.

> [!WARNING]
> An agent that writes the vault can put something it read on a hostile web page into a note that other agents read later, also agents with more rights. Give **Work in its folder** and **Full access** only to agents whose sources you trust, and look at what changed: every note keeps its [earlier versions](#version-history).

## What goes into the briefing {#what-agents-receive}

Besides the vault itself, the lines that agents and you saved as facts (bullets with a byline, see below) go into an agent's briefing when its session starts, with who saved each line.

- An agent that can do more than others (full access, computer use, or the coordinator) gets only what you wrote or confirmed and what agents with the same reach saved. That way a restricted agent that read a hostile web page cannot steer a privileged one through these lines.
- Per note, the newest 60 lines (up to 6,000 characters) go into the briefing. Notes in `09 Archiv` are left out.

## Secrets {#secrets}

The memory is shared by every agent of every squad and never keeps passwords, keys or tokens:

- A new line in a note that looks like a password, key or token is taken out within seconds, also when an agent or Obsidian wrote it. It is replaced by *‹Mochi removed a line here that looked like a password or key.›*, and the memory page says once in which note that happened. The version before stays under **Earlier versions** on your Mac.
- A fact that looks like one is refused when it is saved through the app.
- A line like that which was already in a note stays there, is marked **not given to agents** in the list of facts and never goes into a briefing.

This is pattern matching and only works while the app runs. It does not catch everything, so do not put secrets there yourself.

> [!WARNING]
> Anyone and any program that can write to the memory folder can change what your agents believe. Keep it in a place only you use.

There is no switch to turn Mochi Memory off.

## Folder, Obsidian and the list of facts {#notes-on-your-mac-and-obsidian}

**…** › **Folder & Obsidian …** on the memory page opens a window with the facts your agents saved, the documents, the folder and the Obsidian connection. **Done** closes it.

### Facts {#facts}

On the left, **About you** (facts every agent in every squad gets) and one entry per squad. Each line shows who saved it and when: *Learned by Mira* or *Added by you*. Lines saved today are marked **new**.

- To add one, type in the field and click **Remember** (or press Return). One entry is one short sentence of up to 400 characters.
- **…** next to a line: **Correct** lets you edit it, then **Save**; the original author and date stay. **Forget** deletes the line at once, without asking.
- **Confirm** appears next to a fact an agent saved. Confirmed facts reach every agent, also those with more rights and, for facts about you, agents of other squads.

In the note, each fact is a line like `- text · author · 2026-11-27`, followed by a comment Obsidian hides in its reading view.

### Documents {#documents}

Drop PDFs, Word files, RTF, ODT, text, Markdown or CSV files into the window, or click **Documents** and choose them (up to 50 MB each), for you or for the selected squad. The app keeps their text as notes in the folder `Unterlagen` of the vault, and every agent of the squad gets it from its next start. A long document is shortened to its first part (about 12,000 characters per document); lines that look like secrets are left out. Double-click a document to open the kept text; the bin removes it.

### The folder {#the-folder}

The footer shows where the memory is saved. **Change folder …** moves it to another folder. Only Mochi notes and the documents move; your other files stay where they are. If something cannot be moved, it stays in the old folder and the window says which.

### Connect to Obsidian {#connect-to-obsidian}

When Obsidian is installed, **Connect to Obsidian** (next to the folder) finds the vaults Obsidian knows on your Mac. With several, you choose one. The memory then moves into a folder **Mochi Memory** inside that vault, and **View in Obsidian** opens it there. **Open in Obsidian** in the page's **…** menu opens the note you are reading.

**Let agents read your other Obsidian notes**, off by default, decides whether agents may read the other notes in that vault:

- **Off:** agents that are not on full access can neither read nor change the vault.
- **On:** they can read it, never change it.
- A change applies from each agent's next start. An agent with full access is not limited by the switch.
- A squad whose folder lies inside the vault can always read it; the window warns about that.

What this means for the memory notes themselves is under [What agents may do](#what-agents-may-do).
