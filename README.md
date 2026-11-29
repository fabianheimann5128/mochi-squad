<p align="center">
  <img src="docs/icon.png" width="128" alt="Mochi Squad">
</p>

<h1 align="center">Mochi Squad</h1>

<p align="center">
  <b>Your team of AI agents on the Mac.</b><br>
  Claude Code and Codex as named agents that work for you, talk to each other and run on a schedule.<br>
  With your existing Claude or ChatGPT subscription, no API keys.
</p>

<p align="center">
  <a href="https://github.com/fabianheimann5128/mochi-squad/actions/workflows/ci.yml"><img src="https://github.com/fabianheimann5128/mochi-squad/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-black" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6.0%2B-orange" alt="Swift 6.0+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="Apache-2.0"></a>
</p>

![Mochi Squad](docs/screenshot.png)

## What it does

- **Agents the way you want them.** You choose name, job, tasks, character, provider (Claude Code or Codex), model and reasoning depth. Every agent gets its own Mochi.
- **A coordinator.** Through built-in tools it knows the state of all squads and agents and hands out work for you. It runs with Claude Code or Codex.
- **Chat instead of terminal.** Every session runs in the real client. You see it as a chat and can switch to the console at any time. You answer the client's questions with a click, attach images and files, and dictate through the microphone.
- **Squad chat.** Just write: without a mention your coordinator answers, with `@name` you bring in a specific agent, with `@all` everyone. Agents can bring in colleagues themselves.
- **From your phone.** The Mochi app for iPhone pairs with your Mac through a QR code: write or talk to your coordinator, answer your agents' questions, start routines and see your squad in a widget. Or connect Telegram or WhatsApp. Your coordinator knows what every agent is doing and hands out work; its answers come back to your phone.
- **Computer view.** Watch live what an agent is working on and which files it touched last.
- **Operate the computer.** If you allow it, an agent takes over screen, mouse and keyboard: Codex through its computer control, Claude through its desktop control and the Chrome extension.
- **Mochi Memory.** Agents remember lasting facts about you and your squads and know them from their next start. The notes are plain Markdown in `~/Mochi Memory`; "Connect to Obsidian" moves them into your vault. You correct or delete anything in the app or in Obsidian, and you decide whether restricted agents may read your other notes there (read only).
- **Groups and archive.** Right-click an agent to put it into a group inside the squad (`@group` in the squad chat reaches all members), pass its knowledge to a colleague, start a new chat, or archive it: archived agents and their routines rest until you bring them back.
- **Plan usage.** A gauge shows how much of your Claude and ChatGPT plans is used and warns at 80 % and 95 %.
- **Go on when a plan is used up.** An agent whose plan reaches its limit can continue with another plan of yours, Claude or ChatGPT, with its chat summarised, and comes back once its own plan starts over. You choose whether the app asks first.
- **Tidy up long chats.** One click summarises a long conversation and continues in a fresh chat: faster answers, less usage, nothing lost.
- **Skills.** Teach your agents how you want a kind of work done. Every skill you have in Claude Code or Codex is linked automatically and stays up to date; drop a skill folder or .zip into the app for more, or leave one out. A skill works for Claude and Codex agents alike and is for all agents unless you narrow it down.
- **Several Claude and ChatGPT plans.** Add more of your own plans in Settings and choose per agent which one it works with.
- **Routines.** Tasks at fixed times, every few hours or when a folder changes (through the macOS scheduler, even when the app is closed), when you send a keyword such as `#report` from your phone, or from a start link you open in Shortcuts, Raycast or a script. Results arrive as a notification and on your phone; quiet routines speak up only when there is something new.
- **Clear rights.** Three levels per agent: read only, edit in the folder, or full access. In the first two the agent runs in a sandbox with locked credentials; full access is something you switch on deliberately, and such an agent then works without asking (except before anything that costs money). Details in [SECURITY.md](SECURITY.md).
- **English and German.** The interface comes in both languages. Agents answer in whatever language you write to them.

## Requirements

- macOS 14 (Sonoma) or newer
- Apple's command line tools (installed by the app if missing; to build from source you need their Swift 6 or newer)
- At least one of these programs with a subscription; one is enough, every agent can run on either:
  - [Claude Code](https://docs.claude.com/claude-code) with Claude Pro or Max
  - [Codex CLI](https://developers.openai.com/codex/cli) with ChatGPT Plus or Pro (also included in the ChatGPT app for Mac)
- Optional, only for the WhatsApp link: [Node.js](https://nodejs.org) 20 or newer

## Install

**[Download Mochi Squad](https://github.com/fabianheimann5128/mochi-squad/releases/latest)** (free, macOS 14 or newer, Apple silicon and Intel). Open the disk image, drag Mochi Squad to Applications and start it. The app updates itself; "Check for Updates…" is in the app menu.

On first launch the app checks for Apple's command line tools (its helpers run on their Python) and installs them with one click if they are missing.

### Build from source

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git
cd mochi-squad
./setup.sh
```

`setup.sh` checks the requirements, builds the app, puts it into `~/Applications/Mochi Squad.app` and opens it. The first build takes a few minutes. To update, quit the app, pull, and run `./setup.sh` again.

## First steps

On first launch Mochi Squad guides you through setup in three steps:

1. **Language and name.** English or German, what you are called and what your coordinator should be called.
2. **Squad.** A squad is a team of agents with its own folder they work in. `~/Mochi Squad` is suggested; you can choose any other.
3. **Sign in.** One click opens the sign-in of Claude Code or Codex with your subscription.

After that your coordinator is waiting. You add more agents with **+**, one question per page. In the squad chat you address them with `@name`.

### Telegram and WhatsApp

Both are set up in Settings under **Messengers** and connect your phone with the coordinator of one squad. You talk to the coordinator only; it reaches the other agents for you.

- **Telegram** uses a bot you create yourself in @BotFather. You paste its token, press Start on your phone and confirm your account. Only that account can write to the bot afterwards. This is Telegram's official bot interface.
- **WhatsApp** links this Mac as a device of your own account, like WhatsApp Web, and uses only your "Message yourself" chat. There is no official way to do this for private accounts: the link uses the unofficial [Baileys](https://github.com/WhiskeySockets/Baileys) library, WhatsApp's terms do not allow it, and there is a small risk that WhatsApp blocks a number for it. It needs Node.js.

## Is this allowed with my subscription?

Mochi Squad never sees your sign-in. It starts the official, unmodified Claude Code and Codex programs on your own Mac, and you sign in there yourself, with your own account. Anthropic states that its rules for third-party apps do not prevent you from signing in to the unmodified Claude Code with your own subscription ([Claude Code legal and compliance](https://code.claude.com/docs/en/legal-and-compliance)); what third-party apps may not do is handle the sign-in or the tokens themselves, which Mochi Squad does not. OpenAI's Codex supports signing in with ChatGPT ([Codex authentication](https://learn.chatgpt.com/docs/auth)).

Your use remains subject to the terms of Anthropic ([Consumer Terms](https://www.anthropic.com/legal/consumer-terms)) and OpenAI ([Terms of Use](https://openai.com/policies/terms-of-use/)), including their usage limits and their rules on automated use. The plans assume ordinary, individual use: scheduled routines and many agents in parallel are your own judgement, so keep them proportionate, never share your account with others, and check the current terms yourself. Mochi Squad is not affiliated with or endorsed by Anthropic or OpenAI. This is not legal advice.

## Where is my data?

Mochi Squad stores everything it keeps on your Mac and runs no server of its own. What leaves your Mac:

- **Your tasks and the files your agents read** go to Anthropic or OpenAI, through Claude Code or Codex, exactly as when you use those programs directly.
- **Dictation** stays on the Mac where macOS offers on-device recognition; otherwise Apple processes the audio.
- **Messengers**, if you connect them: what you write and what your squad answers there travels through Telegram or WhatsApp.
- **The iPhone app**, if you pair it: in the same Wi-Fi the iPhone talks to your Mac directly; elsewhere, with iCloud switched on, through your own private iCloud. Messages between the two are end-to-end encrypted, and Mochi Squad runs no server for it. The iPhone keeps the recent conversation, the squad overview and your answers' receipts on the device; dictation there is recognised on the iPhone itself.

| What | Where |
|---|---|
| Settings, agents, routines, squad chat | `~/Library/Application Support/Mochi Squad/` |
| Chat histories of the agents | with Claude Code (`~/.claude`) or Codex (`~/.codex`) |
| Histories of **extra** Claude and ChatGPT plans, and the sign-in of extra ChatGPT plans | `~/Library/Application Support/Mochi Squad/accounts/` (Claude Code keeps the sign-in of an extra Claude plan in your keychain itself) |
| Sign-in of your main subscriptions | in the respective program; Mochi Squad stores no credentials of them |
| Mochi Memory | `~/Mochi Memory/` or the folder you chose, as Markdown notes |
| Skills you added | `~/Library/Application Support/Mochi Squad/skills/`, with a copy for the agents in `~/Library/Caches/dev.mochisquad.app/skills/` |
| Telegram bot token | in your macOS keychain |
| WhatsApp session | `~/Library/Application Support/Mochi Squad/messengers/` |
| Files you attach to a message | in the squad's folder, under `.mochi-squad/attachments` |
| Schedules of the routines | `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist` |

### Resetting

Quit the app, delete the folder `~/Library/Application Support/Mochi Squad` and, if you created routines, the files `~/Library/LaunchAgents/dev.mochisquad.app.routine.*.plist`.

This removes settings, agents, routines and the squad chat. It also removes the **chat histories of extra Claude and ChatGPT plans** and the sign-ins of extra ChatGPT plans and the WhatsApp session, because they live in that folder. The histories of your main Claude and ChatGPT sign-ins and the files you attached in your squads' folders stay where they are. Unlink WhatsApp in Settings first so the device disappears from your account; a Telegram token stays in the keychain until you remove Telegram in Settings.

## Development

```bash
swift build             # build
./tools/test.sh         # all tests (Swift and Python)
./install.sh            # install to ~/Applications
./tools/make-dmg.sh     # disk image for download (see the script for signing and notarization)
./tools/release.sh      # signed release with update feed (maintainers)
```

| Path | Content |
|---|---|
| `Sources/MochiSquad/Core` | Data model, storage, language |
| `Sources/MochiSquad/Sessions` | Sessions, agent post, squad chat, routines, tool server, messengers |
| `Sources/MochiSquad/UI` | Interface and Mochi avatars |
| `scripts/` | Python helpers (standard library only): starting the clients, rights, histories, routines, Telegram |
| `scripts/whatsapp/` | Node helper for the optional WhatsApp link |
| `Tests/` | Swift and Python tests |

More in [CONTRIBUTING.md](CONTRIBUTING.md).

## License and thanks

Apache License 2.0, see [LICENSE](LICENSE). Free for everyone, at work and in companies too, with no per-seat fee, and it stays that way: contributions come in under the same license without a copyright assignment (see [CONTRIBUTING.md](CONTRIBUTING.md)). The colour scheme of the interface is modelled on [Rakazo](https://github.com/elie222/rakazo) (Apache-2.0); the Mochis are characters of their own; the terminal comes from [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) (MIT). The way messengers are connected follows [Nod](https://github.com/n8n-io/nod). Details in [NOTICE](NOTICE).

Mochi Squad is an independent project and not a product of Anthropic, OpenAI, Telegram, Meta or Rakazo. "Claude", "ChatGPT", "Telegram" and "WhatsApp" are trademarks of their owners.
