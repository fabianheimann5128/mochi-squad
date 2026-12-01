---
title: FAQ
summary: Short answers to the questions people ask most.
app: 0.3.2
---

## Does Mochi Squad cost anything?

No. The app is free and open source under the Apache License 2.0, at work and in companies too, with no per-seat fee. You need a Claude or ChatGPT plan for the agents to run on.

## Can I use it at work?

Yes, for free, as an employee, a freelancer or a company. See [Using Mochi Squad at work](work-and-license.md).

## Do I need an API key?

No. Mochi Squad uses Claude Code and Codex with the subscription you sign in with.

## Do I need both Claude and ChatGPT?

No. One is enough. Every agent, the coordinator included, can run on either.

## Is this allowed with my subscription?

See [Your subscription](subscriptions.md).

## Does Mochi Squad see my data?

No. It runs no server of its own, and your files are stored on your Mac. What your agents read and write goes to Anthropic or OpenAI through their own programs, as when you use them directly. Messengers and dictation add their own ways if you use them. See [Where your data is](data.md).

## Can agents break things on my Mac?

With **Look only** and **Work in its folder** they work in a protected work area, the sandbox of Claude Code or Codex: they cannot write outside the project or read your credentials. With **Full access** they can do anything your user account can. See [Access levels](access-levels.md).

## How many agents can I have?

As many as you like. At most 8 sessions run at the same time.

## Do routines run when the app is closed?

Routines at a time, every few hours or on a folder change do. Keyword routines need the app open; a start link opens it. The Mac must be awake. See [Routines](routines.md).

## Which version is the download?

| Version | Where you get it |
|---|---|
| 0.3.2 | The signed [download](install.md), and the source code on `main` |

The iPhone app is not part of the download. See the next question.

## Is there an iPhone app?

Yes, but not in the App Store. You build it yourself with Xcode from the source code and run it in the iOS Simulator or on your own iPhone. A copy you build yourself reaches the Mac only in the same Wi-Fi. See [iPhone app](iphone-app.md). Telegram and WhatsApp work without building anything: see [Telegram and WhatsApp](messengers.md).

## Does it work on Windows or Linux?

No. Mochi Squad is a Mac app for macOS 14 or newer.

## Which languages does it speak?

The interface comes in English and German; until you choose one, it follows your Mac. Agents answer in whatever language you write to them.

## Can I use it without internet?

No. The agents' models run at Anthropic or OpenAI.

## Can I see what an agent does?

Yes. While it works, the chat shows its steps live in plain words, and each answer keeps an *N steps* summary ([Watch the agent work](chat.md#live-steps)). The **Activity** tab of the [right column](context-and-computer.md) and the **Running tasks** page show what it is doing right now. To see the real program, turn on **View › Show program output** ([Chat](chat.md)).

## How do I update?

It updates itself, after asking: a round button with a **1** in the icon bar says a new version is out. See [Updates](updates.md).

## How do I remove everything?

See [Resetting](data.md#resetting).
