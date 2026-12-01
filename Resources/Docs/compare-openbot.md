---
title: Mochi Squad and OpenBot
summary: A factual comparison with OpenBot by Synthetify Labs, another app for running several CLI agents. Where each is different, and where OpenBot is ahead. As of 29 November 2026.
app: 0.3.2
---

OpenBot ([github.com/nightly-labs/openbot](https://github.com/nightly-labs/openbot)) also runs Codex and Claude Code as a group of persistent agents with your existing plans. If you are choosing between the two, these are the differences. All statements about OpenBot come from its own README, [license file](https://github.com/nightly-labs/openbot/blob/main/LICENSE) and [pricing page](https://openbot.run/pricing) as of **29 November 2026**; it changes often, so check there.

## At a glance

| | Mochi Squad | OpenBot |
|---|---|---|
| License | Apache-2.0 | PolyForm Noncommercial 1.0.0 since 20 August 2026; Apache-2.0 before |
| Use at work | Free, no per-seat fee | Free for personal use and for noncommercial organisations such as charities and schools. Commercial use needs a paid license: €10 a month for one person, €25 a month for a team of two, with extra seats, yearly billing and hosted servers priced separately on the pricing page |
| What an agent may do by default | In a sandbox (read only, or edit in the project). Full access only if you switch it on for an agent | Full access without asking (`danger-full-access`, approval `never`) after a consent at first launch |
| App | Native Mac app (Swift) | Electron app |
| Computers | Mac (macOS 14 or newer) | macOS, Windows, Linux, server and Docker |
| Phone | iPhone app you build yourself with Xcode (not in the App Store); Telegram and WhatsApp | iPhone and Android apps, browser |
| Agent programs | Claude Code and Codex | Codex, Claude Code, Grok, Gemini and about ten more |
| Account with the maker | None. Mochi Squad runs no server | Optional, for remote access and hosted servers |
| Releases | When a version is ready and reviewed | Almost every day |

## Where OpenBot is ahead

To be fair about it:

- **More platforms.** Windows, Linux, Android and the browser are not there yet in Mochi Squad.
- **More agent programs.** Mochi Squad runs Claude Code and Codex only.
- **Always-on servers.** OpenBot can run on a home server or in Docker. Mochi Squad needs your Mac awake (see [Keep awake](keep-awake.md)).

## Where Mochi Squad is different

- **Free for work, for good.** See [Using Mochi Squad at work](work-and-license.md).
- **Safe by default.** New agents start in the sandbox of Claude Code or Codex. Full access is a choice you make per agent. See [Access levels](access-levels.md).
- **Light.** A native Mac app instead of a browser engine.
- **Confirmed delivery** ([iPhone app](iphone-app.md#receipts)). The Mac confirms each message from your phone only once it is saved on its disk, and keeps it until it is handled; "Read" appears only when the coordinator's history holds the message. Without a confirmation the phone sends again for up to 30 minutes, then marks the message as not delivered so you can send it again.

## Moving over

Your Claude Code and Codex sign-ins, skills and project folders stay where they are. Install Mochi Squad ([Install](install.md)), open the same folders as squads and create your agents ([Your first agent](first-agent.md)).

> [!NOTE]
> Mochi Squad is an independent project, not affiliated with Synthetify Labs or OpenBot. "OpenBot" is the name of their product. Spotted a mistake on this page? [Tell us](feedback.md) and we fix it.
