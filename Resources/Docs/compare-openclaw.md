---
title: Mochi Squad and OpenClaw
summary: A factual comparison with OpenClaw (formerly Clawdbot and Moltbot), the open-source personal agent you reach through messengers. As of 29 November 2026.
app: 0.3.2
---

OpenClaw, earlier called **Clawdbot** and then **Moltbot**, is a free, open-source personal agent that runs on your own hardware and that you reach through messengers. Statements about OpenClaw come from its [README](https://github.com/openclaw/openclaw) and its documentation on [several agents](https://docs.openclaw.ai/concepts/multi-agent) and the [Mac app](https://docs.openclaw.ai/platforms/mac/bun) as of **29 November 2026**.

## At a glance

| | Mochi Squad | OpenClaw |
|---|---|---|
| Made for | A squad of named agents for your projects, in a Mac app | Personal agents you write to in your messengers; several isolated agents, each with its own workspace, can run in one gateway |
| License and cost | Apache-2.0, free | MIT, free |
| Where it runs | Your Mac | Your computer or server: macOS, Linux, Windows (WSL2) |
| Models | Claude Code and Codex, the official programs on your own plan | Many hosted and local models, Claude and Codex among them |
| What an agent may do by default | Sandbox (look only, or work in its folder). Full access only if you switch it on | Tools run directly on the computer for the main session unless you set up a sandbox |
| How you use it | Native Mac app with chat, whiteboard and squad chat; iPhone app you build yourself with Xcode; Telegram and WhatsApp | Messengers (WhatsApp, Telegram, iMessage, Signal, Slack, Discord and more), plus companion apps |
| Setup | Install the app, choose a folder | An installer on the command line (macOS, Linux, WSL2); on the Mac also an app that sets up a local configuration without Terminal |

## Where OpenClaw is ahead

- **Many more messengers and models,** local models included.
- **More platforms,** including Linux and Windows.
- **Several agents too,** each with its own workspace, routed from your messengers.
- **A very large community** and many add-ons.

## Where Mochi Squad is different

- **Safe by default.** New agents start in the sandbox of Claude Code or Codex. You turn on full access per agent, on purpose. See [Access levels](access-levels.md) and the [Security model](security.md).
- **A squad you can see.** Several agents with their own jobs, a coordinator, one squad chat everyone shares and a live view of what each one does. See [Computer view](context-and-computer.md).
- **A signed Mac app** that updates itself after asking.
- **The official clients.** Your agents are the unmodified Claude Code and Codex, signed in with your own plan.

> [!NOTE]
> Mochi Squad is an independent project, not affiliated with OpenClaw or its foundation. "CloudBot" is a frequent mishearing of the old name Clawdbot. Spotted a mistake? [Tell us](feedback.md).
