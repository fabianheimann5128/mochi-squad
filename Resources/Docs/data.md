---
title: Where your data is
summary: Mochi Squad keeps everything on your Mac and runs no server of its own. Here is what is stored where, what leaves your Mac, and how to reset.
app: 0.3.2
---

## What leaves your Mac

- **Your tasks and the files your agents read** go to Anthropic or OpenAI, through Claude Code or Codex, exactly as when you use those programs directly.
- **Dictation** on macOS 26 and newer is recognised on the Mac itself (Apple's SpeechAnalyzer); the audio stays on the Mac. On macOS 14 and 15, and for languages SpeechAnalyzer does not offer, the older recogniser also runs on the Mac. The audio goes to Apple's servers only if you switch on **Allow Apple's servers** in [Settings](settings.md). The recogniser gets the names of your squad's agents and squads and a few fixed terms, nothing else. See [Dictation](dictation-and-attachments.md#recognition).
- **Messengers**, if you connect them: what you write and what your squad answers there travels through Telegram or WhatsApp. Voice messages you send there are turned into text on your Mac.
- **Show me once**, if you use it: the pictures and steps you keep go to the agent's AI (Anthropic or OpenAI) after you have seen each one. See [Show me once](show-me.md).

- **The iPhone app**, if you pair it: the iPhone talks to your Mac directly in the same Wi-Fi, end-to-end encrypted, with no Mochi Squad server in between. A copy you build yourself has no iCloud connection, so it works only in the same network. The iPhone keeps the recent conversation, the squad overview and your answers' receipts on the device. See [iPhone app](iphone-app.md).
- **Another plan**, if an agent switches plans when one is used up: its latest conversation goes word for word to the company of the plan that takes over, which can be the other provider. A switch to the other provider is always asked first. See [When a plan is used up](chatgpt-plans.md#go-on-when-a-plan-is-used-up).

## Where it is stored

| What | Where |
|---|---|
| Settings, agents, routines, squad chat | `~/Library/Application Support/Mochi Squad/` |
| Chat histories of the agents | with Claude Code (`~/.claude`) or Codex (`~/.codex`) |
| Sign-in and histories of **extra** Claude and ChatGPT plans | `~/Library/Application Support/Mochi Squad/accounts/` |
| Sign-in of your main subscriptions | in the respective program; Mochi Squad stores no credentials of them |
| Mochi Memory | `~/Mochi Memory/` or the folder you chose, as Markdown notes |
| Earlier versions of the memory notes | `~/Library/Application Support/Mochi Squad/memory-history/` |
| Whiteboards | in the squad's folder, under `Whiteboards` |
| Skills you added | `~/Library/Application Support/Mochi Squad/skills/`, with a copy for the agents in `~/Library/Caches/dev.mochisquad.app/skills/` |
| Telegram bot token | in your macOS keychain |
| WhatsApp session | `~/Library/Application Support/Mochi Squad/messengers/` |
| Files you attach to a message | in the project, under `.mochi-squad/attachments` |
| Schedules of the routines | `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist` |

In [Settings](settings.md) under **Data**, **Show in Finder** next to **Your data** opens the first folder. Every file is listed in [Files the app writes](files.md).

## Resetting

1. Unlink WhatsApp in Settings first, so the device disappears from your account. Remove Telegram there too, so its token leaves the keychain.
2. Quit Mochi Squad.
3. Delete the folder `~/Library/Application Support/Mochi Squad`.
4. If you created routines, delete the files `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist`.

This removes settings, agents, routines and the squad chat. It also removes the sign-ins **and chat histories of extra ChatGPT plans** and the WhatsApp session, because they live in that folder.

What stays: the histories of your main Claude and ChatGPT sign-ins, the files you attached in your projects, the whiteboards in your squad folders, and your Mochi Memory notes (their earlier versions are deleted with the folder).
