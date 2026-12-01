---
title: Settings
summary: Every setting, in the order the Settings page shows them: General, Plans & programs, Phone & messengers, This Mac and Data.
app: 0.3.2
---

Open Settings with the gear at the bottom of the bar on the left (**Settings: language, subscriptions, messengers**). Settings open as a page of their own, in place of the chat list and the chat. On the left you choose one of five parts; the setting itself is on the right. Switches and choices apply at once; what you type is kept when you change to another part or leave the page. The **×** at the top right (**Close the settings**), <kbd>esc</kbd> or the Mochi in the bar on the left takes you back to your chats.

Where a row has a short explanation with more behind it, the info note beside it gives the details.

## General {#general}

| Setting | What it does |
|---|---|
| **You › Your name** | Your first name. Agents use it when they talk about you. |
| **You › Coordinator** | The name of your coordinators, in all squads. Default: Mochi. If the name cannot be used in every squad, a line below says why, and the old name stays until then. |
| **Language › App** | **English** or **Deutsch** for the interface. Until you choose, the app follows your Mac: German for any German, English for everything else. Agents answer in whatever language you write to them. |
| **Language › Dictation** | The language you speak into the microphone: **Like the app**, **Deutsch** or **English**. See [Dictation](dictation-and-attachments.md#recognition). |
| **Language › Allow Apple's servers** | Off by default. Only when this Mac cannot recognise the language itself: then the recording and the names of your agents and squads go to Apple's speech recognition. Off, dictation stays on the Mac or tells you why it cannot start. |
| **Help › Tour** | **Show again** starts the tour. |

## Plans & programs {#plans-and-programs}

| Setting | What it does |
|---|---|
| **Agent programs** | Claude Code and Codex: installed or not, signed in or not, the installed version, with **Install**, **Sign in** or **Guide**. See [Agent programs](#agent-programs) and [Signing in](sign-in.md). |
| **More plans** | Extra Claude and ChatGPT plans, each with its own sign-in. Type a name in **Name, e.g. Work** and click **Add plan**; then **Sign in**. The bin removes a plan after a question: its sign-in and all chat histories of this plan are deleted from this Mac, and agents that used it work with the main plan. You choose per agent which plan it works with. See [Several plans](chatgpt-plans.md). |
| **When a plan reaches its limit › Then** | **Ask me**, **Switch on its own** or **Wait**. See [When a plan is used up](chatgpt-plans.md#go-on-when-a-plan-is-used-up). |

### Agent programs {#agent-programs}

Each program has a row with its state and, once it is installed, its version, for example *signed in with your Claude plan · 2.1.332*. A program signed in with an API key says so: *signed in with an API key (billed per use, not your plan)*. A missing program shows *not installed yet · one click* with **Install**, which runs the official installer without an admin password; the sign-in follows right away.

If the installed version is too old for one of your agents' models, a card appears under the row: *Claude Code is out of date (…). This model needs at least …* with **Update now**. The update runs only when you click, and after a good update the app starts the agents' sessions again. More, and what to do when it does not work: [Claude Code or Codex is out of date](troubleshooting.md#client-out-of-date).

## Phone & messengers {#phone-and-messengers}

Write to your coordinator from your phone; the answers come back there.

| Setting | What it does |
|---|---|
| **Mochi app for iPhone** | Pair the iPhone app with **Set up**, later **Manage**. The row says whether it is connected and whether it is in the same Wi-Fi. See [iPhone app](iphone-app.md). |
| **Telegram**, **WhatsApp** | **Set up** or **Manage** each messenger. See [Telegram and WhatsApp](messengers.md). |
| **Squad chat of** | With one of them set up and more than one squad: which squad's chat your phone talks to. |

## This Mac {#this-mac}

| Setting | What it does |
|---|---|
| **Keep this Mac awake while Mochi Squad is open** | For a Mac that runs your agents around the clock. See [Keeping the Mac awake](keep-awake.md). |
| **Wake this Mac for routines** | Wakes a minute before each routine, then sleeps again. The first time, macOS asks for your admin password. See [Wake for routines](keep-awake.md#wake-for-routines). |
| **Mochi looks after the squad on its own** | Checks every 15 minutes and only suggests; nothing happens without you. See [The coordinator](coordinator.md#mochi-looks-after-your-squads). |

## Data {#data}

| Setting | What it does |
|---|---|
| **Keep in the Dock** | **Keep** adds Mochi Squad to your Dock. Greyed out when it is already there. |
| **Your data** | Shows where the app keeps its data; **Show in Finder** opens the folder. See [Where your data is](data.md). |

## Settings elsewhere

Some things are set where you use them, not on this page:

- **Squads**: in the squad menu at the top of the chat list. See [Squads](first-project.md).
- **Agents**: in **Edit agent**, and model, rights and the screen in the **Activity** tab of the right column. See [Agents](agents.md).
- **Mochi Memory folder and Obsidian**: **…** › **Folder & Obsidian …** on the memory page. See [Mochi Memory](memory.md#notes-on-your-mac-and-obsidian).
- **Skills**: **Tools › Skills**. See [Skills](skills.md).
- **Connected services**: **Tools › Connected services**. See [Connected services](connectors.md).
- **Watchers**: **Tools › Watchers**. See [Watchers](watchers.md).
- **Updates**: **Check for Updates…** in the app menu. See [Updates](updates.md).

Your coordinator can also suggest a change of some settings; you see what changes and decide with **Apply** or **No**. See [The coordinator](coordinator.md#suggested-settings).
