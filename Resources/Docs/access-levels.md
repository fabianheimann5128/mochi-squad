---
title: Access levels and the sandbox
summary: Decide per agent what it may touch. Two levels run in a sandbox; full access is something you switch on deliberately.
app: 0.3.2
---

## The three levels

| Level | What the agent may do |
|---|---|
| **Read only** | Reads in the project and asks you in the chat when it needs more. A blank new agent starts here. |
| **Edit in the folder** | Works in a sandbox that may only write inside the project. |
| **Full access** | No sandbox and no confirmations: it can read, change and delete every file and app on this Mac. |

The templates of the new-agent wizard bring their own level: **Developer**, **Researcher** and **Writer** start with **Edit in the folder**, **Reviewer** with **Read only**. You can change it before you create the agent.

Within its level an agent does not ask: reading, and with **Edit in the folder** also writing inside the project, happen without a question.

Set the level when you create the agent, in **Edit agent** under **Rights**, or in the [Computer tab](context-and-computer.md) under **Access**.

## What the sandbox locks

With **Read only** and **Edit in the folder**, the agent runs in the sandbox of Claude Code or Codex. Mochi Squad sets it up so that:

- it cannot write outside the project, and with **Read only** not inside it either,
- it cannot change the program settings and Git hooks in the project (`.claude/`, `.codex/`, `.git/hooks/`, `.git/config`), so it cannot give itself more rights,
- it cannot read your credentials and other apps' data: `~/.ssh`, `~/.aws`, `~/.claude`, `~/.codex`, the keychain, `~/Library/Application Support`, browser and mail data and more,
- it cannot reach services on `localhost` or open ports,
- it cannot read your Mochi Memory folder directly,
- if the sandbox cannot start, the program quits instead of working unprotected.

When the program wants to do something that needs your OK, a card appears in the chat. See [Chat and console](chat.md#answering-questions).

## What the sandbox gets in the way of

These limits are on purpose, but they block some everyday things:

- **Git setup.** `git init` or `git remote add` fail, because they change `.git/config`. Run them yourself.
- **Local servers and tests that open a port.** A sandboxed agent cannot start a development server. Do that yourself, or give the agent full access for it.
- **Reading outside the project.** File tools only read the project. Commands in the sandbox can read outside it, except at the locked places.

## Full access

Full access turns all of the above off. Claude Code runs in `bypassPermissions` mode, Codex with `danger-full-access`. The agent can then read your credentials, change the app's data and plant things for other agents.

> [!WARNING]
> Use full access only for agents you trust completely, and not for agents that read foreign web pages or files. Routines never run with full access.

### Full access without questions {#full-access-without-questions}

An agent with full access works on its own, in Claude Code and Codex alike. It is not asked to trust its folder, and the app answers the programs' start-up and permission questions for it. Real choices the program asks you, for example between two options, still reach you. The agent is told to ask you before anything that costs money; that is an instruction to the model, not a lock on your bill (see [What it costs](pricing.md)).

Your coordinator can ask for full access when it [creates an agent](coordinator.md#creating-agents) for you. The agent starts with **Edit in the folder** until you click **Give full access** in the app. Open requests wait under **Requests** in the bar on the left while the app runs: one per agent, at most 20 (the oldest give way), gone when the app quits.

## Rights between agents

An agent with full access or computer use takes work only from you, or from a colleague who may do the same. A restricted agent cannot hand it a task, mention it into the squad chat or send it agent post. An answer to someone who wrote within the last half hour is always possible.

Between **Read only** and **Edit in the folder** there is no such barrier.

## Web access

- In a chat, a Claude agent asks you before it searches the web or opens a page. A Codex agent has no web search unless it has full access.
- A routine may use the web only if you tick **May search the web and read pages**. See [Routines](routines.md).

The full model is in [Security](security.md).
