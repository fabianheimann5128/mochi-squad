---
title: Chat and program output
summary: Talk to an agent, see the files it names, answer its questions with a click, and look at the real program behind the chat when you want to.
app: 0.3.2
---

## Write to an agent

Click an agent in the chat list, type in **Message …** (with the agent's name) and press <kbd>⌘↩</kbd> or the send button. If no session is open, your message starts one; the agent continues its last chat.

Your message appears in the chat at once. Below it you see how far it got:

- *Waiting until … is free*: the agent's program cannot take input right now, for example while it starts. Mochi Squad tries again every second and keeps the order of your messages.
- *Handing over …*: the message is being typed into the session.
- *Delivered*: the message was really submitted to the session.
- *Not delivered: the session ended*, *Not delivered: Mochi Squad was quit first* or *Not delivered: … now runs another session, so it was not handed over there*, with **Send again** and **Remove** next to it. A message is never handed to another session than the one you typed it for.

Once the agent has read it, *Read at …* stands small under your message; *Queued at …* means the program only queued it while it was busy. What you typed but did not send, and attached files, stay when you open another chat.

On a new task the agent first confirms in one sentence what it will do, and on longer work it gives short updates. Routines stay quiet.

The agent's answers stand on the background like a page; only your own messages have a bubble. Markdown tables appear as real tables and scroll sideways when they are wide.

## Files in the chat {#files-in-the-chat}

When an answer names a file, the chat shows it under the message: pictures as thumbnails that open large, videos and audio with a player, the first page of a PDF, the first rows of a CSV, TSV or Excel table, and the first lines of text and code. Each file has **Quick Look** (also the space bar), **Show in Finder**, **Open on the whiteboard** (see [Whiteboard](whiteboard.md)) and, for ordinary documents and media, **Open with default app**.

- Only files that exist are shown, and only from the squad's folder or the agent's own session folder. Nothing from other squads, Mochi Memory, your Obsidian vault or protected folders such as `.ssh`, `.claude` or `.codex`.
- Large files, files on a network volume and cloud files that are not downloaded get **Load preview** instead of a preview of their own.
- Apps, scripts, web pages and links are never opened with a click.

## Watch the agent work {#live-steps}

While an agent works, a block *… is working …* stands in the chat instead of the three dots. It shows its last three steps in plain words, such as *reads BRIEFING.md*, *searches the web: …* or *runs a command: …*. **All · N** opens the full list. Keys, tokens and passwords in a step are shown as •••.

When the answer is there, a folded *N steps* summary stays below it; click it to see what the agent did. New answers appear about a tenth of a second after the program writes them.

The chat list shows *typing …* under the agent's name and a dot on its Mochi while it works.

## Answering questions {#answering-questions}

Claude Code and Codex sometimes ask before they act. Mochi Squad shows the question in the chat.

Everyday steps (reading, a command in the protected work area, a look on the web) ask in one quiet line with **Allow** and **No**; **Details** shows the program's own wording. Deleting files, administrator rights and changes outside the squad keep the full card:

- ***… needs your permission***: read what is planned, then click **Allow** or **Deny**. Some questions offer more, such as **Allow and don't ask again** or **Always allow for this session**. The program's own wording is shown small below.
- ***… has a question***: choose one of the answers.
- ***…'s program shows a notice***: click **Continue**.

With the [program output](#the-console) switched on, **Program output** shows the question in the real program. Before an answer is sent, Mochi Squad checks that the program still shows the same question; if it changed, nothing is sent.

In the chat list, an agent that waits for you shows *✋ needs your answer*.

## Program output {#the-console}

Every session runs in the real Claude Code or Codex program. You do not need to see it to work: sign-in, questions and errors all show up in the chat. If you want to look anyway, choose **View › Show program output** in the menu bar. Then the chat header gets a switch between **Chat** and **Program output**, and question cards get a **Program output** link. You can type in the program output too. The setting is off until you turn it on.

When a program waits for you to sign in, Mochi Squad opens it in a window of its own; see [Sign in](sign-in.md).

## Running tasks {#running-tasks}

**Running tasks** in the bar on the left (the pulse line, with the number of open sessions) opens a page with every open session of all squads: who works on what (*Getting started …*, the latest step, *Waits for your answer to a question*, *Finished*), how long it has been running, **Open chat** or **Answer**, and a stop button (**Stop …**). The chat history is kept when you stop a session; the agent wakes up again with your next message. A stopped session is taken off the list with **×** (**Remove from the list**). The page has no chat list beside it; the coordinator's Mochi in the bar on the left, or the **×** at the top (**Back to the chat**), takes you back to the chats.

At most 8 sessions run at the same time.

If you change an agent while its session runs, the chat says *You changed Mira. The running session still works with the old settings.* with **Restart agent**.

## Earlier chats

- **Load earlier messages** at the top of a chat shows older messages.
- **More chats** at the bottom of the chat list holds older conversations: chats you [tidied up](tidy-up.md), older chats of an agent (each agent keeps its last 8 in its own chat), chats of removed agents, and chats you held in Claude Code or Codex outside Mochi Squad. Those can only be read here.
- The magnifying glass at the top of the chat list searches agents and chats.

## Quitting with open sessions

When you quit while sessions are open, Mochi Squad asks:

- **Keep running in the background**: the app stays open and is only hidden. Open sessions keep working, including those with full access. Click the Dock icon to bring it back.
- **Quit**: the sessions close; the chat histories are kept.
