---
title: The coordinator and its tools
summary: What the coordinator can see and do through its built-in tools, and where its limits are.
app: 0.3.2
---

## Its tools

The coordinator talks to Mochi Squad through a small tool server on your Mac. It has nine tools:

| Tool | What it does |
|---|---|
| `list_projects` | Lists the project folders in Mochi Squad. |
| `overview` | Shows every project: agents, what they work on, open sessions, routines and the last routine runs. Read only. |
| `list_agents` | Lists the agents of one project. |
| `start_named_agent` | Gives a named agent a task. It continues the agent's open session or starts a new one. |
| `list_models` | Lists the models a new agent can run on, per program. |
| `create_agent` | Creates a new agent with name, role, tasks, model and access level, when you ask for one. |
| `list_jobs` | Lists running sessions of all projects and their state. |
| `list_chats` | Lists the saved chats of a project. |
| `read_chat` | Reads the recent messages of a saved chat. |

A coordinator loads no other tool servers than this one.

## What you can ask it

- *What is everyone working on?*
- *Ask Otto to update the README, then tell me when it is done.*
- *What did the morning routine find?*
- *Read yesterday's chat with Mira and summarise it.*

## Limits

- It hands out at most 24 tasks per half hour and project, shared with the agents' own messages.
- It cannot give a task to an agent with full access or computer use unless it may do the same itself. It asks you to write to that agent directly.
- What it may do in files follows its own [access level](access-levels.md). By default it only reads.

## Creating agents {#creating-agents}

Ask your coordinator for a new agent, for example *Create a copywriter called Lena who works with Sonnet.* It asks back for anything unclear (name, role, model), creates the agent, and the newcomer introduces itself in the squad chat: *👋 Lena joined the squad.*

- The new agent gets **Read only** or **Edit in the folder**. If you ask for full access, the coordinator requests it, and the agent works with **Edit in the folder** until you click **Give full access** in the app. See [Full access without questions](access-levels.md#full-access-without-questions).
- Operating the computer stays with you: switch it on yourself in **Edit agent**.

## Mochi looks after your squads {#mochi-looks-after-your-squads}

In Settings under **This Mac**, turn on **Mochi looks after the squad on its own**. Every 15 minutes Mochi checks, without AI, whether something happened: a routine failed, an agent seems stuck, a question has been waiting for an hour, the squad's folder changed. Only then does the coordinator take a look, and it only suggests: a card *… has an idea* offers **Do it**, **Later** and **No**, in the app and on the [iPhone](iphone-app.md). Nothing happens until you say yes.

It stays quiet from 10 pm to 7 am, makes at most 3 suggestions a day and pauses from 80 % usage of your plan. As long as nothing changes, the check uses none of your plan.

## From your phone

A message from the [iPhone app](iphone-app.md), [Telegram or WhatsApp](messengers.md) reaches the coordinator of one project and nobody else, with the rights you gave it. Whoever has your unlocked phone can give it tasks, so choose its access level with that in mind.

## Security

Each coordinator session gets its own key for the tool server, made at its start and withdrawn at its end. The server only listens on your Mac and refuses requests from a browser. Details in [Security](security.md).
