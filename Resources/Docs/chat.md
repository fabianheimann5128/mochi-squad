---
title: Chat and console
summary: Talk to an agent, answer its questions with a click, and look at the real program behind the chat when you want to.
app: 0.3.2
---

## Write to an agent

Click an agent in the chat list, type in **Message …** and press <kbd>⌘↩</kbd> or the send button. If no session is open, your message starts one; the agent continues its last chat.

Your message appears in the chat at once. Below it you see how far it got:

- *Waiting until … is free*: the agent's program cannot take input right now, for example while it starts. Mochi Squad tries again every second and keeps the order of your messages.
- *Delivered*: the message is in the session.
- *Not delivered: the session ended*, with **Send again** and **Remove** next to it.

On a new task the agent first confirms in one sentence what it will do, and on longer work it gives short updates. Routines stay quiet.

## Watch the agent work {#live-steps}

While an agent works, a block *… is working …* stands in the chat instead of the three dots. It shows its last three steps in plain words, such as *reads BRIEFING.md*, *searches the web: …* or *runs a command: …*. **All steps (N)** opens the full list. Keys, tokens and passwords in a step are shown as •••.

When the answer is there, a folded *N steps* summary stays below it; click it to see what the agent did. New answers appear about a tenth of a second after the program writes them.

The chat list shows *typing …* under the agent's name and a dot on its Mochi while it works.

## Answering questions {#answering-questions}

Claude Code and Codex sometimes ask before they act. Mochi Squad shows the question as a card in the chat:

- ***… needs your permission***: read what is planned, then click **Allow** or **Deny**. Some questions offer more, such as **Allow and don't ask again** or **Always allow for this session**. The program's own wording is shown small below.
- ***… has a question***: choose one of the answers.
- ***…'s program shows a notice***: click **Continue**.

With the [console](#the-console) switched on, **Console** shows the question in the real program. Before an answer is sent, Mochi Squad checks that the program still shows the same question; if it changed, nothing is sent.

In the chat list, an agent that waits for you shows *✋ needs your answer*.

## The console

Every session runs in the real Claude Code or Codex program. You do not need to see it to work: sign-in, questions and errors all show up in the chat. If you want to look anyway, choose **View › Show console** in the menu bar. Then the chat header gets a switch between **Chat** and **Console**, and question cards get a **Console** link. You can type in the console too. The setting is off until you turn it on.

When a program waits for you to sign in, Mochi Squad opens it in a window of its own; see [Sign in](sign-in.md).

## End a session

Click **×** in the chat header (**End session**). The chat history is kept. The agent wakes up again with your next message.

All open sessions of all projects are listed under **Processes** in the icon bar. At most 8 sessions run at the same time.

## Earlier chats

- **Load earlier messages** at the top of a chat shows older messages.
- **More chats** at the bottom of the chat list holds older conversations: chats you [tidied up](tidy-up.md), older chats of an agent (each agent keeps its last 8 in its own chat), chats of removed agents, and chats you held in Claude Code or Codex outside Mochi Squad. Those can only be read here.
- The magnifying glass at the top of the chat list searches agents and chats.

## Quitting with open sessions

When you quit while sessions are open, Mochi Squad asks:

- **Keep running in the background**: the app stays open and is only hidden. Open sessions keep working, including those with full access. Click the Dock icon to bring it back.
- **Quit**: the sessions close; the chat histories are kept.
