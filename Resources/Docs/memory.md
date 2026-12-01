---
title: Mochi Memory
summary: Your agents remember lasting facts about you and your projects. You see every line, and you can correct or forget it.
app: 0.3.2
---

## How it works

1. An agent learns something while it works with you, for example how you like your answers or a decision in the project.
2. It saves that as a line in a note.
3. Every agent of the project knows it from its next start.

Open the memory with the brain in the icon bar (**Mochi Memory: what your agents remember**).

## What is in it

- **About you**: facts about you. Every agent in every project gets them.
- **Squads**: one note per squad. Only that squad's agents get it.

Each line shows who saved it and when: *Learned by Mira* or *Added by you*. Lines saved today are marked **new**.

## Add something yourself

Choose **About you** or a squad, type in the field and click **Remember** (or press Return). One entry is one short sentence of up to 400 characters.

## Correct or forget

Click **…** next to a line:

- **Correct** lets you edit it. Click **Save**. The original author and date stay.
- **Forget** deletes the line at once, without asking.

Agents notice the change at their next start.

## Notes on your Mac, and Obsidian

The notes are plain Markdown files in `~/Mochi Memory`: one called *About me* and one per squad. You can open and edit them in any editor. **Change folder …** at the bottom of the memory window moves them to another folder. Only Mochi notes move; your other files stay where they are.

### Connect to Obsidian {#connect-to-obsidian}

When Obsidian is installed, **Connect to Obsidian** (next to the folder at the bottom) finds the vaults Obsidian knows on your Mac (a vault is an Obsidian notes folder). With several, you choose one. The memory then moves into a folder **Mochi Memory** inside the vault, and **View in Obsidian** opens it there.

A switch, off by default, decides whether agents may read your other notes in that vault (**Agents may read my other notes in …**):

- **Off:** agents that are not on full access can neither read nor change the vault.
- **On:** they can read it, never change it.
- The memory folder itself stays locked either way; agents save through the app.
- A change applies from each agent's next start. An agent with full access is not limited by the switch.

Each line in a note looks like `- text · author · 2026-11-27`.

## What agents receive

- Memory goes into an agent's briefing when its session starts, marked as information and not as instructions, with who saved each line.
- An agent that can do more than others (full access, computer use, or the coordinator) gets only what you wrote and what agents with the same reach saved. That way a restricted agent that read a hostile web page cannot steer a privileged one through memory.
- Per note, the newest 60 lines (up to 6,000 characters) go into the briefing.
- Sandboxed agents cannot read or write the memory folder directly. They save through the app.

## Secrets

Text that looks like a password, key or token is refused. A line like that written by hand stays in the note, is marked **not given to agents** and never goes into a briefing. This is pattern matching and does not catch everything, so do not put secrets there yourself.

> [!WARNING]
> Anyone and any program that can write to the memory folder can change what your agents believe. Keep it in a place only you use.

There is no switch to turn Mochi Memory off. Agents are told to save only what will still matter in a week, and never passwords, keys or private details of other people.
