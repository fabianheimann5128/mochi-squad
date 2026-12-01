---
title: Activity and Library
summary: The column on the right of a chat shows what an agent is doing right now, how it is set up, its routines, and every file it made.
app: 0.3.2
---

## Open the right column

The right column starts closed. Open it with the chip button at the top right of the chat (**Under the hood: the agent's computer, routines and load**). It has two tabs: **Activity** and **Library**. On a wide window it sits next to the chat, on a narrow one it opens over it. The **×** (**Hide column**) or the same button hides it again. While a [whiteboard](whiteboard.md) is open beside the chat, the column is not shown.

## Activity {#activity}

### Now

While the agent has a session open, the top line says *… is working*, *… is ready* or *… is waiting for you*, with a coloured dot. While it works, its latest three steps stand below in plain words. The full list of steps is in the chat; see [Watch the agent work](chat.md#live-steps).

### Settings {#settings}

| Row | What you can change |
|---|---|
| **Model** | The model the agent thinks with. The program (Claude Code or Codex) is shown small below. See [Agents](agents.md#models). |
| **Rights** | **Look only**, **Work in its folder** or **Full access**, with one sentence on what the choice means. See [Access levels](access-levels.md). |
| **Use the screen** | Whether the agent may operate the computer: *Apps, mouse, keyboard and Chrome* for Claude, *Apps and browser* for Codex. See [Operating the computer](computer-use.md). |

What an agent is set to is fixed when its session starts. If you change a row while a session runs, *Applies after a restart.* appears with **Restart**.

### Routines {#routines}

Below the settings are the agent's [routines](routines.md): create one, change it, start a **Test run** and read its **Run log**.

## Library {#library}

The **Library** lists every file the agent created or changed in the squad's folder, newest first, with its folder and when it changed. A click opens the file with its usual app; right-click for **Open** and **Show in Finder**. The list is read again whenever the agent finishes a step.

As long as the agent has made nothing, it says *Files … creates or changes show up here.*

## No numbers {#context}

The column shows no context ring and no processor or memory figures. When a chat gets long, a single line in the chat offers to sum it up; see [Tidying up long chats](tidy-up.md). How much of your plans is used is shown by the [plan gauge](plan-usage.md).
