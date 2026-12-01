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

This step offers the [iPhone app](iphone-app.md) (which you build yourself with Xcode), Telegram and WhatsApp. You can also set them up later in Settings under **Your phone**. Click **Let's go**.

## What you see next

The main window opens with your coordinator selected. From left to right:

- **The icon bar**: new agent, processes, connectors, skills, Mochi Memory, and at the bottom your plan usage, what's new, feedback and your initial for Settings.
- **The chat list**: the squad menu and the archive symbol at the top, the squad chat, your agents and **More chats**.
- **The chat** with the selected agent.
- **The right column** with the tabs **Computer**, **Routines** and **Context**. It starts closed; the screen button at the top right of the chat opens it.

Next: [Meet your coordinator](meet-the-coordinator.md) or [create your first agent](first-agent.md).
