<p align="center">
  <img src="docs/icon.png" width="128" alt="Mochi Squad">
</p>

<h1 align="center">Mochi Squad</h1>

<p align="center">
  <b>One AI assistant for everything, on your Mac.</b><br>
  You talk to one Mochi. It does the work on Claude Code or Codex, gets helpers for the bigger things and learns new skills with a click.<br>
  With your existing Claude or ChatGPT subscription, no API keys.
</p>

<p align="center">
  <b><a href="https://github.com/fabianheimann5128/mochi-squad/releases/latest">Download for Mac (free)</a></b> · macOS 14 or newer
</p>

<p align="center">
  <a href="https://github.com/fabianheimann5128/mochi-squad/actions/workflows/ci.yml"><img src="https://github.com/fabianheimann5128/mochi-squad/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-black" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6.0%2B-orange" alt="Swift 6.0+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="Apache-2.0"></a>
</p>

![Mochi Squad](docs/screenshot.png)

## What it does

- **One Mochi for everything.** You talk to one assistant. It does small things itself and starts helpers for the bigger ones, each with the model that fits, on Claude Code or Codex. While helpers work, each shows as a line under the chat; their reports come back to your Mochi, it checks them and tells you the result. You never have to pick, create or address an agent.
- **Apps and skills from the Mochi Store.** Three free apps give your Mochi a page of its own in the window, with their data on your Mac: **Job applications**, **Finance** and **Shopping** (details [below](#apps-from-the-mochi-store)). One click teaches your Mochi a skill; for now there is one, the **Website Studio**, and more will follow.
- **From your phone.** Connect Telegram or WhatsApp and write, talk or send a photo to your Mochi from anywhere; its answers come back to your phone. There is also a Mochi app for iPhone. It is not in the App Store yet: you build it yourself with Xcode, and it reaches your Mac only in the same Wi-Fi. On the go, use Telegram or WhatsApp.
- **Routines and watchers.** Tasks at fixed times, or a watcher such as "Tell me when the price of … falls below 200 €". Results reach you even when the app is closed: it opens in the background, tells you on the Mac and your phone, and closes again. A failure is reported once, and a watcher reports a situation once.
- **Mochi Memory.** Your Mochi keeps what matters in notes on your Mac: plain Markdown in folders, with links, tags and earlier versions of every note.
- **Clear rights.** Three levels: look only, work in its folder, or full access. Your Mochi starts with "Work in its folder": it changes files in its folder, reads your Downloads, Documents and Desktop, and opens web pages without asking. Choose "Look only" if you want it to ask first. Mochi is told never to buy and to ask before anything that costs money; that is an instruction, not a lock. Details in [SECURITY.md](SECURITY.md).
- **Your own subscription.** Mochi works with the Claude or ChatGPT plan you already have (Claude Pro, Max or Ultra, or ChatGPT Plus or Pro; a Team, Enterprise or Business seat works too). No API keys, no account with us, no server of ours: see [Where is my data?](#where-is-my-data)

## More in the app

### Apps from the Mochi Store

- **Job applications:** every application with company, posting, contact and every reply. Mochi can send applications on a schedule you set: sending starts only after your click on the Mac, at most 30 a day, never twice to the same company and role, and a new plan sends Monday to Friday from 8:00 to 18:00. With a Gmail app password, replies are matched the moment they arrive.
- **Finance:** income, spending and subscriptions. Connect your bank read only (through Enable Banking, with your own free key) or import a CSV statement; drop receipts and Mochi files them. An overview, not financial advice.
- **Shopping:** Mochi compares offers, reads the final price on the merchant's page and watches prices for you. No affiliate links. Mochi is told never to buy; you buy at the merchant yourself.

Store apps send data only to your Claude or ChatGPT plan, to your bank (read only) and to employers you apply to; see [Where is my data?](#where-is-my-data)

### Everything else

- **Chat instead of terminal.** Every session runs in the real client. You see it as a chat; if the client needs a sign-in, its window opens by itself. You answer the client's questions with a click, attach images and files, and dictate through the microphone.
- **Skills from the Mochi Store.** One click teaches your Mochi a kind of work: no folder to choose, no agents to set up. Mochi then says what it can do and asks only what it cannot find out. The Website Studio builds a website around one idea, with your choice of direction before the build.
- **Your Mac works while you are away.** From Telegram or WhatsApp (or the iPhone app in the same Wi-Fi) you write, talk or send a photo: "Send me the newest PDF from Downloads", "What does this error on my heating mean?" Voice messages are turned into text on your Mac. The phone shows where the task stands (arrived, working, needs you), approvals come with Allow and No, and a file the answer names comes to your phone with one tap. What you write from the phone also appears in Mochi's chat on your Mac. Agents that operate the screen leave a screenshot as proof. More in [Build the iPhone app](#build-the-iphone-app).
- **Mochi sees what you see.** Send a photo or a file from Telegram or WhatsApp; in the iPhone app, the "+" also scans a document into a PDF. It lands in the squad's folder and your Mochi works with it.
- **Watchers in detail.** Your Mochi proposes a watcher in one sentence, you press Start. It checks at its interval (15 minutes at the shortest) and speaks up only when something changes; at night it stays quiet. All watchers are under Tools › Watchers with their last check, to pause or remove.
- **Routines in detail.** At fixed times, every few hours or when a folder changes (through the macOS scheduler), when you send a keyword such as `#report` from your phone, or from a start link you open in Shortcuts, Raycast or a script. Results arrive as a notification and on your phone; quiet routines speak up only when there is something new. Results from the night wait until 7 in the morning.
- **Whiteboard.** Say "let's do whiteboard mode" or press the display button: while you talk, your Mochi draws along beside the chat, as a mind map, rings, a flow, steps, columns or a dashboard with charts. With the board open, the microphone turns into a conversation: each sentence goes out after a pause. Pages, documents, pictures and tables it makes open beside the chat too.
- **Activity and Library.** Beside each chat, "Activity" shows live what your Mochi is working on; "Library" lists every file it made, a click opens it.
- **Show me once.** Do a task once on your Mac while your Mochi watches; it writes the steps down as a skill and can do it alone afterwards. You see every picture before anything leaves the Mac; password fields, private windows and password apps are left out. A trial run in front of you asks before every step; only after a trial that worked does it become a routine.
- **Desk taps.** On a MacBook, the desk beside it becomes four buttons (Settings › Desk taps): a tap talks to Mochi, shows Mochi your screen, opens the whiteboard, or starts a routine, an app, a website or a shortcut. It is off until you switch it on; it listens through the built-in microphone, recognises taps on the Mac and records nothing.
- **Operate the computer.** If you allow it, your Mochi takes over screen, mouse and keyboard: Codex through its computer control, Claude through its desktop control and the Chrome extension.
- **Mochi Memory in detail.** Notes in folders (inbox, daily notes, one folder per squad, processes, archive), `[[links]]` with suggestions, properties, tags, a net of all notes, ⌘O to jump to any note. Your Mochi reads the squad's overview first and writes what it did into the daily note. Every note keeps its earlier versions, the part of a line that looks like a password is taken out (paths and links stay), and a change made in Obsidian while you type is never overwritten. The notes live in `~/Mochi Memory`; "Connect to Obsidian" moves the whole memory, every note and folder, into your vault.
- **Plan usage.** A gauge shows how much of your Claude and ChatGPT plans is used and warns at 80 % and 95 %.
- **One chat that never fills up.** Your Mochi's chat sums itself up when it gets long and goes on fresh; what matters for longer is in Mochi Memory. The earlier chat stays readable.
- **Your own skills.** Teach your Mochi how you want a kind of work done. Every skill you have in Claude Code or Codex is linked automatically and stays up to date; drop a skill folder or .zip into the app for more, or leave one out. A skill works for Claude and Codex alike and is for Mochi and all helpers unless you narrow it down.
- **Helpers never get more rights than your Mochi.** A look-only Mochi gets look-only helpers; give it full access only if its helpers should have it too.
- **Help inside the app.** Help › Documentation explains every part of the app step by step; "What's new" shows each change in one sentence, with more on a click.
- **English and German.** The interface comes in both languages. Your Mochi answers in whatever language you write to it.

## Requirements

- macOS 14 (Sonoma) or newer
- Apple's command line tools (installed by the app if missing; to build from source you need their Swift 6 or newer)
- At least one of these programs with a subscription; one is enough, every agent can run on either:
  - [Claude Code](https://docs.claude.com/claude-code) with Claude Pro, Max or Ultra, or a Claude Team or Enterprise seat
  - [Codex CLI](https://developers.openai.com/codex/cli) with ChatGPT Plus or Pro, or a ChatGPT Business, Enterprise or Edu seat (also included in the ChatGPT app for Mac)
- Optional, only for the WhatsApp link: [Node.js](https://nodejs.org) 20 or newer

A Windows version is not available yet.

## Install

### Which version is which

| What | Where you get it | What it contains |
|---|---|---|
| Mac app 0.7.0 | [Download](https://github.com/fabianheimann5128/mochi-squad/releases/latest) | The version this README describes: the signed app that updates itself. It contains everything [CHANGELOG.md](CHANGELOG.md) lists up to 0.7.0, including 0.2.1, which never came as a download of its own. |
| Mac app from source | Build from source on `main` | 0.7.0, the same as the download, but a copy you build yourself without a Developer ID signature does not update itself. |
| iPhone app 0.3.3 | Build from source on `main` with Xcode | The iPhone app and its widget. It is not in the App Store yet and reaches the Mac only in the same Wi-Fi; see [Build the iPhone app](#build-the-iphone-app). |

**[Download Mochi Squad](https://github.com/fabianheimann5128/mochi-squad/releases/latest)** (free, macOS 14 or newer, Apple silicon and Intel). Open the disk image, drag Mochi Squad to Applications and start it. The app updates itself: a small button with a "1" in the left rail says when a new version is there, and one "Yes" installs it. "Check for Updates…" is in the app menu too.

On first launch the app checks for Apple's command line tools (its helpers run on their Python) and installs them with one click if they are missing.

### Build from source

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git     # main: 0.7.0
cd mochi-squad
./setup.sh
```

`setup.sh` checks the requirements, builds the Mac app, puts it into `~/Applications/Mochi Squad.app` and opens it. The first build takes a few minutes. To update, quit the app, pull, and run `./setup.sh` again. A copy you built yourself without a Developer ID signature does not update itself.

### Build the iPhone app

The iPhone app is not in the App Store yet. For now you build it with Xcode from `Mobile/MochiPhone.xcodeproj` in the same checkout of `main` as the Mac app.

- **Simulator:** open the project in Xcode, choose the scheme `MochiPhone` and an iPhone simulator, and run. No Apple team is needed.
- **Your own iPhone:** device builds are signed with your own Apple developer team. The team ID is personal and stays out of the repository: put it into `Mobile/Signing.local.xcconfig`, which git ignores, once per checkout:

  ```bash
  echo 'DEVELOPMENT_TEAM = <your team ID>' > Mobile/Signing.local.xcconfig
  ```

  The shared `Mobile/Signing.xcconfig` includes that file. Instead of the file you can also add `DEVELOPMENT_TEAM=<your team ID>` to an `xcodebuild` command line. Never commit your team ID.
- **Connection:** the connection through iCloud works only with a Mac app signed with Mochi Squad's iCloud entitlement. A copy you build yourself has none, and no download so far (0.7.0 included) is signed with it, so the phone reaches the Mac only in the same local network. To reach your Mochi on the go, connect Telegram or WhatsApp. The app says which applies: under Settings › Phone & messengers › Mochi app for iPhone it shows whether this copy can use iCloud.

## First steps

On first launch Mochi Squad asks for two things:

1. **You and the folder.** English or German, your first name, and the folder your Mochi works in (`~/Mochi Squad` is suggested; you can choose any other).
2. **Sign in.** One click opens the sign-in of Claude Code or Codex with your subscription.

A short tour shows the window, then your Mochi asks what you work on. You can rename your Mochi in Settings.

### Telegram and WhatsApp

Both are set up in Settings under **Phone & messengers** and connect your phone with your Mochi. You talk to your Mochi only; it gets helpers for you.

- **Telegram** uses a bot you create yourself in @BotFather. You paste its token, press Start on your phone and confirm your account. Only that account can write to the bot afterwards. This is Telegram's official bot interface.
- **WhatsApp** links this Mac as a device of your own account, like WhatsApp Web, and uses only your "Message yourself" chat. There is no official way to do this for private accounts: the link uses the unofficial [Baileys](https://github.com/WhiskeySockets/Baileys) library, WhatsApp's terms do not allow it, and there is a small risk that WhatsApp blocks a number for it. It needs Node.js.

## Is this allowed with my subscription?

Mochi Squad never sees your sign-in. It starts the official, unmodified Claude Code and Codex programs on your own Mac, and you sign in there yourself, with your own account. Anthropic states that its rules for third-party apps do not prevent you from signing in to the unmodified Claude Code with your own subscription ([Claude Code legal and compliance](https://code.claude.com/docs/en/legal-and-compliance)); what third-party apps may not do is handle the sign-in or the tokens themselves, which Mochi Squad does not. OpenAI's Codex supports signing in with ChatGPT ([Codex authentication](https://learn.chatgpt.com/docs/auth)).

Your use remains subject to the terms of Anthropic ([Consumer Terms](https://www.anthropic.com/legal/consumer-terms)) and OpenAI ([Terms of Use](https://openai.com/policies/terms-of-use/)), including their usage limits and their rules on automated use. The plans assume ordinary, individual use: scheduled routines and many agents in parallel are your own judgement, so keep them proportionate, never share your account with others, and check the current terms yourself. Mochi Squad is not affiliated with or endorsed by Anthropic or OpenAI. This is not legal advice.

## Where is my data?

Mochi Squad stores everything it keeps on your Mac and runs no server of its own. What leaves your Mac:

- **Your tasks and the files your agents read** go to Anthropic or OpenAI, through Claude Code or Codex, exactly as when you use those programs directly.
- **Dictation** is recognised on the Mac itself: from macOS 26 on with Apple's SpeechAnalyzer (the language model is downloaded once), otherwise, and for languages the analyzer does not offer, with the system's on-device recognition. Apple's speech recognition servers are used only if you switch on "Allow Apple's servers for dictation" in Settings; then the recording and the names of your agents and squads (as hints for the recogniser) go to Apple. With the switch off, which is the default, dictation that cannot run on the Mac does not start and tells you why. The dictation language can be set apart from the interface language in Settings.
- **Messengers**, if you connect them: what you write and what your squad answers there travels through Telegram or WhatsApp.
- **Another plan**, if an agent switches plans: its latest conversation goes word for word to the company of the plan that takes over, which can be the other provider. See [Switching plans and tidying up](#switching-plans-and-tidying-up).
- **"Show me"**, if you use it: the steps you showed (what you clicked and typed, file and page names, what you said) and the pictures of the windows you worked in go to the agent's AI, Anthropic or OpenAI, like attachments in a chat. You see every picture before anything leaves the Mac and can take any of them out; password fields, password apps, the keychain and Mochi Squad itself are never recorded.
- **The iPhone app**, if you pair it: in the same Wi-Fi the iPhone talks to your Mac directly. Through your own private iCloud it would work only with a Mac app signed with the iCloud entitlement, which no download so far (0.7.0 included) has (see [Build the iPhone app](#build-the-iphone-app)). Messages between the two are end-to-end encrypted, and Mochi Squad runs no server for it. The iPhone keeps the recent conversation, the squad overview and your answers' receipts on the device; dictation there is recognised on the iPhone itself.
- **Job applications**, if you use the app: applications Mochi sends go through your connected mail service to the employers, with what you gave Mochi for them (CV, letter). Finding postings uses the web. With instant replies, the Mac keeps a read-only connection to your Gmail inbox (`imap.gmail.com`) with the app password you made.
- **Finance**, if you use the app: receipts are read by your Claude or ChatGPT plan, unless you choose "Read on this Mac only"; when you ask about your money, the bookings needed for the answer go to your plan as well. A bank connection goes through Enable Banking (`api.enablebanking.com`) to your bank, read only; after you sign in at the bank, your browser comes back through `mochi-squad.com/bank/`, which passes the code on to the app (you can also paste the address yourself). The code is of no use without your private key, which stays in your keychain.
- **Shopping**, if you use the app: your plan searches price comparison sites and shops on the web for you; price alerts open the merchants' pages every few hours while they are on.
- **Updates and logos.** The app reads the update feed from this repository's GitHub releases. A logo that is not built in is loaded once from `cdn.jsdelivr.net`.
- **Desk taps** send nothing: taps are recognised on the Mac. Only the tap "show my screen" attaches a screenshot to your message; once you send it, it goes to your plan like any attachment.

| What | Where |
|---|---|
| Settings, agents, routines, squad chat | `~/Library/Application Support/Mochi Squad/` |
| Chat histories of the agents | with Claude Code (`~/.claude`) or Codex (`~/.codex`) |
| Histories of **extra** Claude and ChatGPT plans, and the sign-in of extra ChatGPT plans | `~/Library/Application Support/Mochi Squad/accounts/` (Claude Code keeps the sign-in of an extra Claude plan in your keychain itself) |
| Sign-in of your main subscriptions | in the respective program; Mochi Squad stores no credentials of them |
| Mochi Memory | `~/Mochi Memory/` or the folder you chose, as Markdown notes |
| Earlier versions of memory notes | `~/Library/Application Support/Mochi Squad/memory-history/`, readable by you only (the newest 30 per note, and the last-seen text the password check compares with) |
| Skills you added | `~/Library/Application Support/Mochi Squad/skills/`, with a copy for the agents in `~/Library/Caches/dev.mochisquad.app/skills/` |
| Telegram bot token, Gmail app password (instant replies), keys of the iPhone pairing | in your macOS keychain, as entries of `dev.mochisquad.app.messengers` |
| Your Enable Banking key (Finance) | in your macOS keychain, as `dev.mochisquad.finance.enablebanking.dev.mochisquad.app` |
| Store apps: applications, bookings, receipts, subscriptions, watchlist and searches | `~/Library/Application Support/Mochi Squad/apps/`; what Mochi hands over waits briefly in the squad's folder under `.mochi/apps/` |
| WhatsApp session | `~/Library/Application Support/Mochi Squad/messengers/` |
| Files you attach to a message | in the squad's folder, under `.mochi-squad/attachments` |
| "Show me" recordings | `~/Library/Application Support/Mochi Squad/demos/` until the skill is written, then deleted (unless you keep them); the copy for the agent lies in the squad's `.mochi-squad/attachments` only while it reads |
| Schedules of the routines | `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist` |
| "Mochi looks after the squad on its own" (if switched on) | `~/Library/LaunchAgents/dev.mochisquad.app.pulse.plist` |
| Waking the Mac for routines (if you switched it on; installed with your admin password) | `/Library/LaunchDaemons/dev.mochisquad.wake.plist` and `/Library/Application Support/Mochi Squad/` |
| Post tool, outboxes, skill copies for agents, logo cache | `~/Library/Caches/dev.mochisquad.app/` |

### Resetting and uninstalling

First, in the app: unlink WhatsApp (so the device disappears from your account), remove Telegram and the iPhone in Settings › Phone & messengers, disconnect instant replies in Job applications, remove the bank key in Finance, and switch off waking the Mac for routines. That also takes their entries out of your keychain.

Then quit the app and delete:

- the folder `~/Library/Application Support/Mochi Squad` and the folder `~/Library/Caches/dev.mochisquad.app`;
- the files `~/Library/LaunchAgents/dev.mochisquad.app.*.plist` (routines and the look-after job). They stop for good after the next log-in, or at once with `launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/<file>` before you delete them;
- if you switched on waking the Mac: the wake helper, with your admin password:

  ```bash
  sudo launchctl bootout system/dev.mochisquad.wake
  sudo rm /Library/LaunchDaemons/dev.mochisquad.wake.plist
  sudo rm -rf "/Library/Application Support/Mochi Squad"
  ```

- keychain entries that are left: open Keychain Access and search for `mochisquad`;
- the app itself.

This removes settings, agents, routines, the squad chat and the data of the Store apps. It also removes the **chat histories of extra Claude and ChatGPT plans** and the sign-ins of extra ChatGPT plans and the WhatsApp session, because they live in that folder. The histories of your main Claude and ChatGPT sign-ins, Mochi Memory, and the files in your squads' folders (attachments in `.mochi-squad/`, Store-app hand-overs in `.mochi/`) stay where they are.

## For advanced use

You do not need any of this to start. It is under Tools and in Settings.

- **Permanent agents.** Set up agents of your own that stay (name, job, tasks, character, provider, model, reasoning depth); your Mochi gives them the work their role fits. A permanent agent starts with "Look only", and you choose its level when you create it. Once you have permanent agents, a squad chat appears where `@name` reaches one of them.
- **Groups and archive.** Right-click an agent to put it into a group inside the squad (`@group` in the squad chat reaches all members), pass its knowledge to a colleague, start a new chat, or archive it: archived agents and their routines rest until you bring them back. For an agent's long chat, one click sums it up and starts fresh.
- **Several Claude and ChatGPT plans.** Add more of your own plans in Settings and choose per agent which one it works with.
- **Go on when a plan is used up.** An agent whose plan reaches its limit can continue with another plan of yours and comes back once its own plan starts over. It switches on its own only to another plan of the same program, and only when that program's usage numbers confirm the limit; a switch to the other program, and so to another company, is always asked first. Routines stay on the agent's own plan. What goes where is described just below.

### Switching plans and tidying up

Both send an agent's latest conversation to a model to be summarised, and the chat goes on in a fresh session that knows only the summary. The old chat stays readable on your Mac under *More chats*, but a detail the summary left out is no longer in the agent's context. The conversation reaches the summarising program on its standard input, never on the command line.

**Tidying up** ("Summarise and start fresh") uses the agent's own program and the plan it is working with right now. Nothing goes to another plan.

**Switching plans**. Example: Nora works with your company's Claude plan and reaches its limit, and your private ChatGPT plan is signed in too. A card in Nora's chat names the plan, its company (here OpenAI) and the model, and says that Nora's latest chat goes there word for word. Only when you agree is the newest part of Nora's conversation, at most about 60,000 characters, sent once to OpenAI under that private ChatGPT account. That plan writes the summary (it is asked for at most 250 words and is cut at 6,000 characters; a chat too short to summarise goes over as it is), and Nora continues there.

- **In Settings** you choose *Ask me* (the default), *Switch on its own* or *Wait*. *Switch on its own* covers only another plan of the same program, and only when that program's own usage numbers confirm the limit; a line on the screen alone is not enough. Everything else is asked first, a switch to the other program and so to another company always. The box "From now on … without asking" appears only for a switch within one program, applies to all squads, and is kept only once the switch has worked.
- **Coming back.** Once its own plan starts over and the agent is not in the middle of an answer, it switches back the same way: the chat it wrote on the other plan goes to its own plan to be summarised. An agent you stopped comes back without any run; its next start is on its own plan with a new chat.
- **Routines** always stay on the agent's own plan; nothing unattended goes to another plan.
- **Removing a plan** ends every switch to it. An agent never falls back to your main sign-in silently.
- **Passing knowledge** to a colleague is summarised with the plan that wrote the chat, never with another one.

## Messages from the iPhone

Under your messages the iPhone shows what really happened:

- **Delivered:** the Mac has saved the message on its disk. It confirms only after that; if it cannot save it, it does not confirm, and the phone sends again by itself for up to 30 minutes, then shows it as not sent so you can send it again.
- **Read:** the history of your Mochi's program holds exactly this message (for a keyword such as `#report`: the routine has started). Without that proof the message stays *Delivered*.
- **Not passed on · again:** the Mac has the message but could not hand it on, for example because it found no session to take it, the routine did not start, or it was too old after a restart of the Mac. *Again* sends it as a new message. A message once handed to a program is never handed on a second time by itself, also not after a restart.
- **The right squad.** After pairing, the phone sends nothing until it knows the Mac's squad, and the Mac does not pass on a message written for another squad.
- **The lock screen** answers only questions whose whole text reached the phone. A question about a folder shows the full path in the notification and is decided in the app. A question whose start is not visible is answered on the Mac only; the Mac refuses an answer from the phone.

## Development

```bash
swift build             # build
./tools/test.sh         # all four test suites: Mac, Python, MochiLink, iPhone (see CONTRIBUTING.md)
./install.sh            # install to ~/Applications
./tools/make-dmg.sh     # disk image for download (see the script for signing and notarization)
./tools/release.sh      # signed release with update feed (maintainers)
./tools/make-icon.sh    # Mac icon and docs/icon.png, derived from the iPhone icon as the one master
```

| Path | Content |
|---|---|
| `Sources/MochiSquad/Core` | Data model, storage, language |
| `Sources/MochiSquad/Sessions` | Sessions, agent post, squad chat, routines, tool server, messengers |
| `Sources/MochiSquad/UI` | Interface and Mochi avatars |
| `scripts/` | Python helpers (standard library only): starting the clients, rights, histories, routines, Telegram |
| `scripts/whatsapp/` | Node helper for the optional WhatsApp link |
| `Packages/MochiLink` | The link between Mac and iPhone, shared by both apps |
| `Mobile/` | The iPhone app and its widget |
| `Tests/` | Swift and Python tests |

More in [CONTRIBUTING.md](CONTRIBUTING.md).

## License and thanks

Apache License 2.0, see [LICENSE](LICENSE). Free for everyone, at work and in companies too, with no per-seat fee, and it stays that way: contributions come in under the same license without a copyright assignment (see [CONTRIBUTING.md](CONTRIBUTING.md)). The colour scheme of the interface is modelled on [Rakazo](https://github.com/elie222/rakazo) (Apache-2.0); the Mochis are characters of their own; the terminal comes from [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) (MIT), updates from [Sparkle](https://sparkle-project.org) (MIT) and tap detection from [Holo](https://github.com/JustinGamer191/Holo) (MIT). The way messengers are connected follows [Nod](https://github.com/n8n-io/nod). Details in [NOTICE](NOTICE).

Mochi Squad is an independent project and not a product of Anthropic, OpenAI, Telegram, Meta or Rakazo. "Claude", "ChatGPT", "Telegram" and "WhatsApp" are trademarks of their owners.
