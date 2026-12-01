---
title: Several plans
summary: Add a second or third Claude or ChatGPT plan, choose per agent which one it works with, and decide what happens when a plan is used up.
app: 0.3.2
---

## Add a plan

1. Open [Settings](settings.md) › **Plans & programs**.
2. Under **More plans**, in the Claude or the ChatGPT part, type a name into **Name, e.g. Work**.
3. Click **Add plan**. The sign-in opens at once; sign in with that plan's account.

Each plan shows *signed in* or *not signed in yet*.

## Choose a plan per agent

Choose the plan in **Edit agent** (or in the wizard): **Claude plan** for a Claude Code agent, **ChatGPT plan** for a Codex agent. **Main plan** is the one you signed in to under **Agent programs**. The choice appears only once you added a plan for that program.

The [plan usage](plan-usage.md) gauge shows each plan on its own.

## Remove a plan

Click the trash icon next to it and confirm **Remove plan and its chat histories**. Its running sessions are closed first. The sign-in and all chat histories of this plan are deleted from this Mac. Agents that used it then work with the main plan.

## When a plan is used up {#go-on-when-a-plan-is-used-up}

When an agent's plan reaches its limit, it can continue with another plan of yours instead of stopping:

- **Which plan:** first another plan of the same program (the agent keeps its model), then the other program, Claude or ChatGPT. Only plans that are signed in and, by their last known usage, below 95 %.
- **The chat goes on** with the open task; the agent's own settings stay as they are.
- **Your content goes to the other plan.** To write the summary, the plan that takes over receives the newest part of the conversation word for word, up to about 60,000 characters, once, when the switch happens. If that plan belongs to the other provider, your content goes to OpenAI instead of Anthropic or the other way round, under the account of that plan, which may be a private one. The summary is at most 6,000 characters (a chat too short to summarise goes over as it is); the old chat stays readable on your Mac, but what the summary left out is no longer in the agent's context.
- **The card says so.** Before a switch that is asked, a card in the chat names the plan, its company and the model, and says that the chat goes there word for word.
- **Your choice.** In Settings › **Plans & programs**, under **When a plan reaches its limit**: **Ask me** (the default), **Switch on its own** or **Wait** (the agent pauses until its own plan starts over, and nothing goes to another plan). **Switch on its own** switches without a click only to another plan of the same program, and only when that program's usage numbers confirm the limit; a line on the screen alone is not enough. A switch to the other program, and so to another company, is always asked first. The box "From now on … without asking" appears only for a switch within one program and applies to all squads. For confidential work, or when company and private plans are signed in side by side, choose **Wait** or **Ask me**.
- **Back on its own.** Once its own plan starts over, the agent switches back the same way, when it is not in the middle of an answer: the chat it wrote meanwhile goes to its own plan to be summarised. Until then the chat says which plan it is working with, with **Back now** beside it. An agent you stopped comes back without any run; its next start is on its own plan with a new chat.
- **Removed plans.** Removing a plan ends every switch to it; the agent never falls back to your main sign-in silently.

Routines always stay on the agent's own plan, so nothing unattended goes to another plan. Passing knowledge to a colleague is summarised with the plan that wrote the chat. The question appears on the Mac only.

## Good to know

- Each extra plan keeps its sign-in and histories in its own folder under `~/Library/Application Support/Mochi Squad/accounts/`. No agent can read it.
- Use plans that are yours. See [Your subscription](subscriptions.md).
