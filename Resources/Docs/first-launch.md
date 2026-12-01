---
title: First launch
summary: The first time you open Mochi Squad, it sets itself up in three short steps. Here is what each one asks.
app: 0.3.2
---

## Started from the disk image?

If you open Mochi Squad straight from the disk image or from Downloads, it first asks whether to move itself into the Applications folder. Click **Move**: updates only work from there. See [Move to Applications](install.md#move-to-applications).

## Apple's command line tools

Mochi Squad's helpers run on the Python that comes with Apple's free command line tools. If your Mac does not have them, the first screen says so.

1. Click **Install command line tools**.
2. Follow the installer that macOS opens. It usually takes a few minutes.
3. Mochi Squad continues by itself once the tools are there.

If you closed Apple's window by mistake, click **Open the installer again**.

## Step 1: language and names

- Choose **English** or **Deutsch** at the top. You can change it later in [Settings](settings.md).
- **What is your name?** Your first name. Your agents use it when they talk about you. It is filled in from your Mac account.
- **What should your coordinator be called?** The default is Mochi.

Click **Continue**.

## Step 2: your first squad {#step-2-your-first-project}

Every squad works in a folder: code, a collection of texts, whatever you like. You can add more squads later. Mochi Squad suggests `~/Mochi Squad` and creates it for you. Click the folder to choose another one.

Some folders are not allowed, such as your whole home folder or `~/Library`. See [Squads](first-project.md#which-folders-are-allowed).

Click **Continue**.

## Step 3: sign in with your subscription

You see one row for **Claude Code** and one for **Codex**. Each row shows its state:

| State | What to do |
|---|---|
| not installed | Click **Guide** to open the install page of that program. |
| installed · sign in with your … plan | Click **Sign in**. See [Signing in](sign-in.md). |
| signed in | Nothing. It is ready. |

Next to the state you see the installed version, for example *signed in · 2.1.332*. If that version is too old for the model of your first agent, a card under the row says so and offers **Update now** before the first agent starts. See [Claude Code or Codex is out of date](troubleshooting.md#client-out-of-date).

One program is enough. While this step is open, Mochi Squad checks every few seconds, so a program you install or sign in to now shows up by itself. If only Codex is installed, your coordinator runs with Codex.

Leave **Keep Mochi Squad in the Dock** ticked if you want the icon to stay in your Dock. Then click **Continue**.

## Step 4: Mochi on your phone

This step offers the [iPhone app](iphone-app.md) (which you build yourself with Xcode), Telegram and WhatsApp. You can also set them up later in [Settings](settings.md) under **Phone & messengers**. Click **Let's go**.

## What you see next

The main window opens with your coordinator selected. From left to right:

- **The icon bar**: at the top **+** for a new agent, the **Marketplace**, **Running tasks** and **Tools** (connected services, skills, Mochi Memory and watchers); at the bottom your plan usage, **Help** (the speech bubble with a question mark) and the gear for [Settings](settings.md). See [The icon bar](#the-icon-bar).
- **The chat list**: the squad menu and the archive symbol at the top, the squad chat, your agents and **More chats**.
- **The chat** with the selected agent.
- **The right column** with the tabs **Activity** and **Library**. It starts closed; the chip button at the top right of the chat (**Under the hood**) opens it.

## The icon bar {#the-icon-bar}

The narrow bar on the far left holds round buttons. Hover over one to see what it does.

At the top:

- **+** (<kbd>⌘N</kbd>): a new agent. See [Your first agent](first-agent.md).
- **Marketplace**: a page of its own for ready-made squads. They are not there yet: the page says *Coming soon* and offers **Create an agent** until then.
- **Running tasks**: a page with the sessions of all squads, those waiting for you first, each with what it is doing, its task, **Open chat** or **Answer**, and a button to stop it. A small number on the button counts the running sessions.
- **Requests**: appears only while your coordinator waits for your word on full access for an agent.
- **Tools**: a small menu with **Connected services** ([Connectors](connectors.md)), **Skills** ([Skills](skills.md)), **Mochi Memory** ([Mochi Memory](memory.md)) and **Watchers** ([Watchers](watchers.md)).

Settings, Mochi Memory, the marketplace and running tasks open as pages that fill the window. While one of them is open, or while the chat list is folded away, your coordinator's Mochi sits in the bar: a click takes you back to its chat.

At the bottom:

- A round button with a **1** when a new version of Mochi Squad is out. See [Updates](updates.md).
- The plan gauge. See [Plan usage](plan-usage.md).
- **Help** (the speech bubble with a question mark): **What's new?**, **Glossary & docs** (a page with two views: **Simply explained** says every word of Mochi Squad in one or two plain sentences, sorted into groups, and **Read more** next to a word opens its page in **Documentation**, these docs inside the app; <kbd>⌘F</kbd> searches), **Show the tour again**, **Suggest a feature** and **Report a bug**. See [Feedback](feedback.md).
- The gear: [Settings](settings.md).

The tour points at your coordinator, the **+** for new agents, the tools and the settings, then your coordinator asks what you are working on. **Skip tour** ends it early; **Show the tour again** (also in Settings under **General**) starts it anew.

Next: [Meet your coordinator](meet-the-coordinator.md) or [create your first agent](first-agent.md).
