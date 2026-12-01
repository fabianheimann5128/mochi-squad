---
title: Squads
summary: A squad is a folder with its own coordinator and agents. Add more, switch between them, or remove one.
app: 0.3.2
---

## What a squad is {#what-a-project-is}

Every squad works in a folder on your Mac and has its own coordinator, its own agents and its own squad chat. Agents may read everything inside their squad's folder. Only agents you allow may write there. See [Access levels](access-levels.md).

## Switch, add or remove a squad {#switch-add-or-remove-a-project}

Click the squad name at the top of the chat list. The menu shows:

- your squads, with a tick next to the open one,
- **Add squad …** to choose another folder,
- **Show in Finder** to open the current folder,
- **Remove squad from Mochi Squad …**, when you have more than one squad.

A new squad gets its own coordinator as soon as you open it.

Removing a squad removes its agents and their routines from Mochi Squad. The folder and the chat histories stay on your Mac.

## Which folders are allowed

Mochi Squad refuses folders where agents could reach your credentials or system files:

- your home folder itself, or any folder above it,
- `~/Library` and `~/Applications`,
- hidden folders in your home folder, such as `~/.ssh`, `~/.claude` or `~/.codex`.

Choose a folder inside your home folder instead, such as `~/Mochi Squad` or `~/Documents/My Project`.

> [!WARNING]
> Every agent can read the whole project folder. Do not keep secrets there, such as a `.env` file with production keys.
