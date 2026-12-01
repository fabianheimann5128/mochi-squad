---
title: The coordinator and its tools
summary: What the coordinator can see and do through its built-in tools, how it suggests settings and explains the app, and where its limits are.
app: 0.3.2
---

## Its tools

The coordinator talks to Mochi Squad through a small tool server on your Mac. It has thirteen tools:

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
| `show_in_app` | Opens a place in the app while it explains it: Settings, Skills, Mochi Memory, Watchers, Connected services, Marketplace, Running tasks, the glossary or the tour. It changes nothing by itself. |
| `open_whiteboard` | Opens a new whiteboard beside the chat and draws on it while you talk. See [Whiteboard](whiteboard.md). |
| `propose_setting` | Suggests a change of a setting as a card. See [Suggested settings](#suggested-settings). |
| `propose_watcher` | Suggests a watcher as a card. See [Watchers](watchers.md). |

A coordinator loads no other tool servers than this one.

## What you can ask it

- *What is everyone working on?*
- *Ask Otto to update the README, then tell me when it is done.*
- *What did the morning routine find?*
- *Read yesterday's chat with Mira and summarise it.*
- *Where do I switch off dictation over Apple's servers?*

## Limits

- Hand-overs between agents (its tasks, agent post and the squad chat) pause after 40 within half an hour without a word from you. Every message of yours starts the count over. The squad chat then says *Short break: your agents passed 40 messages among themselves without hearing from you.*; write anything, or click **Let them go on**, and they continue.
- It cannot give a task to an agent with full access or computer use unless it may do the same itself. It asks you to write to that agent directly.
- What it may do in files follows its own [access level](access-levels.md). By default it only looks.

## Creating agents {#creating-agents}

Ask your coordinator for a new agent, for example *Create a copywriter called Lena who works with Sonnet.* It asks back for anything unclear (name, role, model), creates the agent, and the newcomer introduces itself in the squad chat: *👋 Lena joined the squad.*

- The new agent gets **Look only** or **Work in its folder**. If you ask for full access, the coordinator requests it, and the agent works with **Work in its folder** until you click **Give full access** in the app. See [Full access without questions](access-levels.md#full-access-without-questions).
- Operating the computer stays with you: switch it on yourself in **Edit agent**.

## Suggested settings {#suggested-settings}

Ask your coordinator to change a setting, or it suggests one when it would clearly help. A card *Suggested change* shows what changes, worded by the app (for example *Model of Nora: Opus 5.5 → Sonnet 5.5*), the coordinator's reason, and **Apply** and **No**. Nothing changes before **Apply**, and only if the setting still has the value the card showed; the squad chat notes what was changed or not.

| For the app | For one agent |
|---|---|
| App language, dictation language, dictation over Apple's servers, keeping the Mac awake while the app is open, what happens when a plan is used up, showing the program output | Provider, model, reasoning depth, rights (**Look only** or **Work in its folder**), job, tasks and character |

- Full access and operating the computer are never suggested; they stay your own decision.
- A new text for an agent's tasks shows in full, with **Previous text** to unfold.
- The card also reaches the [iPhone app](iphone-app.md), Telegram and WhatsApp. Changes of rights and provider, and new tasks, are decided in the app, not with a quick answer from the lock screen.

## Questions about Mochi Squad {#questions-about-mochi-squad}

Every agent can read a guide to the app. Ask where a setting is, how something works or what to try when something does not work, and it answers in plain words with the labels as the app shows them. It suggests; it does not claim to have changed a setting. The coordinator can open the right place for you while it explains (`show_in_app`).

## Mochi looks after your squads {#mochi-looks-after-your-squads}

In Settings under **This Mac**, turn on **Mochi looks after the squad on its own**. Every 15 minutes Mochi checks, without AI, whether something happened: a routine failed, an agent seems stuck, a question has been waiting for an hour, the squad's folder changed. Only then does the coordinator take a look, and it only suggests: a card *… has an idea* offers **Do it**, **Later** and **No**, in the app and on the [iPhone](iphone-app.md). Nothing happens until you say yes.

It stays quiet from 10 pm to 7 am, makes at most 3 suggestions a day and pauses from 80 % usage of your plan. As long as nothing changes, the check uses none of your plan.

## From your phone

A message from the [iPhone app](iphone-app.md), [Telegram or WhatsApp](messengers.md) reaches the coordinator of one project and nobody else, with the rights you gave it. Whoever has your unlocked phone can give it tasks, so choose its access level with that in mind.

## Security

Each coordinator session gets its own key for the tool server, made at its start and withdrawn at its end. The server only listens on your Mac and refuses requests from a browser. Details in [Security](security.md).
