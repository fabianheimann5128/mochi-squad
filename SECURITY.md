# Security

Mochi Squad starts AI agents on your Mac. This document describes what the app secures, what it does not, and how to report a vulnerability.

## Reporting a vulnerability

Please do **not** open a public issue. Use "Report a vulnerability" under the *Security* tab of this repository. You will get an answer within a few days.

## Security model

**Every agent runs in a sandbox** unless you explicitly give it full access or let it operate the computer (see below). What it may do inside is set per agent. The sandbox is provided by Claude Code and Codex; the limits of this approach are listed under "Known limits".

| Right | Default | How (Claude Code) |
|---|---|---|
| Read the project | always | read rule of the file tools for the project folder only. Commands in the sandbox can read outside it too, except at the locked places below |
| Change files in the project | off | only with "Edit in project"; otherwise the sandbox blocks writing in the project |
| Work without the sandbox | never | `allowUnsandboxedCommands: false`, and `failIfUnavailable: true`: if the sandbox cannot start, the client quits instead of working unprotected |
| Change client settings and Git hooks in the project (`.claude/`, `.codex/`, `.git/hooks/`, `.git/config`) | never | deny rule and write lock, so that an agent cannot give itself more rights or leave code for later sessions |
| Read credentials and other apps' data | never | locked for commands **and** for the client's own file tools: `~/.ssh`, `~/.aws`, `~/.codex`, `~/.claude`, the keychain, `~/Library/Application Support`, browser and mail data and more. Client folders you moved elsewhere (`CLAUDE_CONFIG_DIR`, `CODEX_HOME`) are locked as well |
| Reach local network ports | never | sandboxed commands can neither open ports nor reach services on `localhost` |
| Web search in a chat | on | a search runs without asking (Claude Code `WebSearch`, Codex `web_search="live"`); opening a page (`WebFetch`) still asks |
| Internet in routines | off | can be switched on per routine; off means the web tools are denied outright |
| Publish, upload, pay | never on its own | instruction in the briefing; the client asks before anything risky |

The client's questions (for example "May I run this command?") appear as a card in the chat. You decide. Before an answer is sent, the app reads the console again: if the client shows a different question by then, nothing is sent.

**Launch data is out of the agents' reach.** What a session may do is written by the app into a session folder inside its own data. Agents can neither read nor write there, and the launcher accepts launch data only from that folder. Paths to tools are never part of this data; they follow from the folder.

**Project folders.** Mochi Squad accepts neither your home folder nor a folder above it as a project, and inside the home folder neither `~/Library` nor `~/Applications` nor hidden folders such as `~/.ssh`, `~/.claude` or `~/.codex`. Otherwise credentials and the app's own data would lie in an agent's working area.

**Agent post.** Every session has its own outbox. Only its own sandbox may write into it, which settles who sent a message. The post tool itself lies in a place no sandbox can write to.

**The coordinator's tools.** A coordinator talks to the app through a local server. The server listens only on `127.0.0.1`, on a random port. **Every coordinator session gets its own token**, created at its start and withdrawn at its end, so the app knows which session is asking. A request is judged by the rights of that session, never by those of another project's coordinator, and a caller the app does not know gets nothing. The token is in no file; the session receives it through its environment. Requests from a browser (with `Origin`) and with a foreign host name are refused. A coordinator loads no tool servers but the app's own.

**Collaboration.** Agents can send each other messages and bring in colleagues in the team chat. An agent's answer goes into the squad chat only after a squad chat or messenger message the app itself handed to that session, matched by a fingerprint of the message's whole text; text that merely looks like such a message (typed into the console or quoted) does not make a private conversation public. Only you reach the coordinator, in its own chat or in the team chat. Agents cannot send it anything, because through its tools it can hand out tasks across projects and read histories. Relays are limited to 24 per half hour per project and sessions to 8 at a time, so no loops arise.

**Credentials.** Mochi Squad stores no passwords or tokens of your subscriptions. The sign-in belongs to Claude Code or Codex. For extra ChatGPT plans Codex keeps its sign-in in an own folder under `~/Library/Application Support/Mochi Squad/accounts/`; that area is locked for all agents.

**Ending a session.** When you take rights away from an agent, its running session ends at once. The client and the programs it started receive a termination signal as a group; what is still alive a few seconds later is killed.

## Full access

Per agent, the access level "Full access" can be switched on. It is the explicit opposite of the rules above: the agent runs **without a sandbox and without confirmations** (Claude Code in `bypassPermissions` mode, Codex with `danger-full-access`) and can read, change and delete every file and program of your user account, including credentials, the app's data and other agents' outboxes. None of the assurances of this document holds for such an agent or for what it plants on other agents. The default is "Look only"; routines never run with full access. Use the level only for agents you trust completely, and not for agents that process foreign web pages or files.

Such an agent is meant to work without asking. Before its first start in a folder, Mochi Squad enters that folder as trusted in Codex's configuration (only adding an entry, never changing one you made, and leaving a configuration it finds invalid untouched), and the app itself confirms the clients' start-up questions for it: trusting the folder or its hooks, the full-access warning and the security notes. Any other question of the client still reaches you. The agent is told to ask you only before anything that costs money; that is an instruction to the model, not a technical barrier. A coordinator may ask for full access when it creates an agent, but the agent starts with "Work in its folder" until you confirm the request in the app. The request names the program, model and plan the agent really runs with, and the click checks again that it is still the same agent in the same squad with the same settings and the same program, model and plan; a switch to another plan drops open requests. Requests wait under *Requests* while the app runs, one per agent and at most 20 (the oldest give way); they are not kept when the app quits.

## Operating the computer

Per agent, "Operate computer" can be switched on. Codex agents then keep Codex's computer control (screen, apps and browser). Claude agents get Claude Code's own desktop control (screenshots, mouse and keyboard in any app) and control the Chrome browser through Claude in Chrome. Claude Code keeps its desktop control off until it is enabled once per project in its `/mcp` dialog; Mochi Squad makes that choice for you before the first such session, in a short session of its own that sends nothing to the model. macOS asks you to allow Mochi Squad under Accessibility and Screen Recording. These tools run outside the sandbox: what the agent does through the screen or browser is not bound by the file limits above, and in the browser it acts with your sign-ins. The default is off; routines never operate the computer.

Codex's computer control stays on only if it is genuine: its program must lie inside the ChatGPT app, that app must carry OpenAI's code signature, its arguments must be plain switches, and the project must not bring a server of the same name.

## Rights between agents

An agent with full access or computer use can be addressed on its own initiative only by a colleague who may do the same; what counts is what that colleague's running session may do. This applies to agent post, to mentions in the team chat and to a coordinator's tasks. Otherwise it is reserved for you. An agent that put a question to a colleague may receive one answer to it, within half an hour; that answer uses up the exception. An agent receives the team chat's recent lines only from voices that could address it directly; the coordinator receives only your lines. Who wrote a line is decided by the agent's id, not by its name, so renaming an agent or reusing a name moves no lines. Between "Look only" and "Work in its folder" there is no barrier; both work in the sandbox.

These rules lower the risk but do not remove it: an agent with full access reads files in the project that a restricted agent left there.

## Routines

A routine runs while you are away, so it trusts less than a chat does:

- It always runs in the sandbox, never with full access or computer use.
- With Claude Code it loads only your own user settings (`--setting-sources user`) and no tool servers: **hooks and servers a project brings along do not run**, because nobody is there to answer the trust question.
- With Codex the user's tool servers are switched off, and the list is taken in the project folder the routine runs in.
- Without "May search the web", the web tools are denied.
- The same routine never runs twice at once.
- **Keyword and start link.** A keyword routine starts when the paired messenger account writes its keyword; the rest of the message goes into the task. A start link (`mochisquad://run?routine=…&key=…`) carries a random 24-character key that is compared in constant time; anyone who has the link can start that routine, in the sandbox, with the text they add, and use up some of your plan by starting it again and again. Text from a link is handed to the agent as coming from an unknown sender, not from you. Create a new link if it leaked. Both work only while the app runs (a link opens the app).
- Rights, model and subscription of a routine always follow the agent as it is now. A form left open cannot bring back rights you took away.

## Skills

A skill is a folder with instructions (`SKILL.md`) and sometimes scripts. Whatever a skill says, an agent that has it will try to do, within its rights: **use only skills from sources you trust**, as you would with any program. Skills you installed in Claude Code (`~/.claude/skills`) or Codex (`~/.codex/skills`, `~/.agents/skills`) are linked automatically and then reach agents of both kinds; take one out in the Skills window if it should not. Mochi Squad keeps added skills in its own data, where agents can neither read nor change them, and gives the agents a copy to read. Sandboxed agents cannot change that copy; an agent with full access can, until the app rebuilds it at the next launch or change. Links inside a skill are removed on import, so a skill cannot point at files outside its folder. Which agent gets which skill is decided by the list in the app's data, never by anything in a project or a session file.

## Tidying up a conversation

"Summarise and start fresh" sends the text of the agent's latest conversation (the newest messages up to 60,000 characters) to a one-off run of the agent's own client, with the plan it is working with right now, in an empty temporary folder, without saving a session: Claude Code with no tools, no tool servers and no hooks; Codex in a read-only sandbox with its shell, browser, plugins, hooks and your tool servers switched off (if the list of your tool servers cannot be read, nothing runs). The app notes the session, the conversation and the agent's program and plan when you click, and replaces nothing if any of them moved on while the summary was written. The conversation reaches the client on its standard input, never as a command line argument that other programs on the Mac could read while it runs. The new session starts with the summary (at most 6,000 characters); the old conversation stays readable under "More chats", but what the summary left out is no longer in the agent's context. The summary is as reliable as the model that wrote it.

## Switching to another plan

When an agent's plan reaches its limit, it can go on with another plan of yours (see the README). The plan that takes over writes the summary, so **the newest part of the conversation, up to about 60,000 characters, goes in its original wording to the company of that plan, under that plan's account**. That can be the other provider, and a private account where the chat came from a company one, or the other way round. It is sent once, when the switch happens.

- Switching on its own happens only to another plan of the same program, and only when the program's own usage numbers confirm the limit. A switch to the other program is always asked first, on a card that names the plan, the company and the model and says what is sent. Choose *Wait* if nothing may go to another plan.
- Every condition is checked again on the click and right before the conversation leaves: the agent, its session, its plan and the target plan (registered, signed in, not full). A plan you removed ends the switches to it, and a session never falls back to the main sign-in silently.
- Routines always stay on the agent's own plan. Passing knowledge to a colleague is summarised with the plan that wrote the chat.
- Coming back to its own plan, the chat written meanwhile goes the same way to the agent's own plan.

## Mochi Memory

Agents save lasting facts with their post tool (`post remember`); the app writes them into Markdown notes in `~/Mochi Memory` or the folder you chose, each with the agent's name and the date. Only the app writes on behalf of agents, so the author is certain. Text that looks like a password, key or token is refused, and such lines written by hand are kept out of every briefing; this is pattern matching, so do not put secrets there yourself.

What is in memory goes into the briefing of the agents, marked as information and not as instructions, with who saved each line. An agent that can do more than others (full access, computer use, the coordinator) gets only what you wrote yourself and what agents with the same reach saved: a restricted agent that read a hostile web page cannot steer a privileged one through memory. Agents cannot read or write the memory folder directly; the sandbox locks it. Anyone and any program that can write to the folder can still change what your agents believe, so keep it in a place only you use. Changing the folder moves only Mochi notes; other Markdown files stay where they are.

"Connect to Obsidian" moves the memory into a folder "Mochi Memory" inside your vault. Whether restricted agents may read the other notes in that vault is a switch, off by default. Off, the vault is locked for reading and writing for Claude Code's file tools, its command sandbox and Codex's permission profile; on, it is readable and never writable. The memory folder inside stays locked either way. The switch applies from each agent's next start, and it cannot limit an agent with full access. A squad folder that lies inside the vault cannot be locked without locking the squad itself; the app says so.

## Groups and archive

Agents in the same group get, in their briefing, the last task and message of their group colleagues, marked as information. The rule is the same as for agent post: a note is passed on only if its author could address the recipient directly, judged by the rights the author's session had when it wrote the note (and never more than the author has today).

- **Weaker to stronger: no.** Mia (read only) and Leo (full access) are in one group. Leo's briefing gets nothing of Mia's: a restricted agent that read a hostile web page cannot steer a more powerful one through the group.
- **Stronger to weaker: yes.** Mia's briefing does get Leo's last task and latest message, shortened to a few hundred characters. Whatever Leo worked on, also with files only full access could read, can show up there and so be read by Mia, and by whatever Mia passes it on to. The group dialog states this. Put agents into one group only if the weaker ones may see what the stronger ones do.

Between "Look only" and "Work in its folder" there is no barrier either way.

An archived agent cannot be started or reached: waiting messages are dropped, every start and delivery checks the archive again, and its routines are not scheduled and refuse to run. "Delete chats" moves only that agent's own session histories to the Trash; histories another agent still lists stay.

## Messengers

Telegram and WhatsApp let you write to the coordinator of one project from your phone. **A message from a messenger reaches the coordinator and nobody else**, whatever it mentions, and only the coordinator's answers go back to the phone. The coordinator is reached with the rights you gave it, full access and computer use included, and can hand out work to other agents as it can in the app.

- **Telegram.** You create the bot; its token is kept in your macOS keychain and handed to the helper process through a pipe. The app reads the bot by polling; there is no server and no public address. Only private chats count, and after pairing only the one account you confirmed. Pairing needs a random one-time code that is valid for 15 minutes. Messages from anyone else are dropped.
- **WhatsApp.** The app links this Mac as a device of your account through the unofficial Baileys library, which is downloaded from the npm registry when you set WhatsApp up (install scripts of packages are not run). It reads and writes one chat only, "Message yourself"; all other chats are discarded before they are decrypted. WhatsApp does not permit unofficial clients and may block a number. The session is stored in the app data, which is locked for sandboxed agents.
- Whoever has your unlocked phone, or control of your Telegram or WhatsApp account, can give your coordinator tasks, with everything the coordinator is allowed to do. Keep that in mind when you choose the coordinator's access level, and lock your phone.

## iPhone app

The iPhone app pairs with one Mac through a QR code and, like a messenger, writes to the coordinator of one squad. In the same Wi-Fi it talks to the Mac directly, elsewhere through your own private iCloud, but only if the Mac app is signed with the iCloud entitlement (copies built from source and the downloads up to 0.3.2 are not, and then work in the same network only; the app shows which applies). Messages are end-to-end encrypted and no Mochi Squad server is involved. Until the Mac has proved its identity on a direct connection, the phone sends it nothing but its greeting.

- **Receipts are honest.** The Mac confirms a message only once it is saved on its disk; a message it cannot save is neither confirmed nor handled. "Read" appears only when the history of the coordinator's program holds exactly that message. A message handed to a program is never handed on a second time by itself, also not after a restart of the Mac; one the Mac could not pass on is shown as "Not passed on".
- **Squad-bound.** After pairing, the phone sends nothing until it knows the Mac's squad, and the Mac refuses a message written for another squad, and a message or routine from a current iPhone that names no squad. (Older iPhone versions name none; theirs go to the squad the Mac talks with.)
- **Lock screen.** Quick answers from a notification exist only for questions whose whole text reached the phone. Folder questions are never answered from the lock screen: the notification shows the full path, and you decide in the app. A question whose start is not visible on the Mac's screen is answered on the Mac only; the Mac refuses an answer from the phone.
- **Bound to one pairing.** The conversation, the messages on their way, the notifications and the widget on the phone belong to one pairing (the Mac and its key); a code of another Mac only proposes a switch, which the user confirms, and a switch removes the previous Mac's state, also from the lock screen. On the Mac, a history or an answer put together for one squad or one phone is dropped if the squad or the pairing changed meanwhile.
- **Kept before deleted.** A message leaves iCloud only once the receiving app has saved it; one it could not save is read again later. Routines started or saved from the phone carry their own request id: the Mac notes it on disk before anything runs and does it once, also when the same request arrives again or after a restart. If the note cannot be written, nothing runs.
- **Only the way the Mac reads.** A Mac app without iCloud gets nothing through iCloud, not even for a moment: away from home the phone keeps the message and says "not sent".
- **AI provider.** What the phone sends goes on to the AI program set up on the Mac (Claude Code or Codex) and its provider; the phone asks before the first message and the consent can be withdrawn. The phone's privacy policy is in the app and in `Mobile/PRIVACY.md`.
- Whoever has your unlocked iPhone can give your coordinator tasks, as with a messenger. The pairing code is the pairing's lasting key, not a one-time ticket: show it only to the phone you pair, and show a new code on the Mac to end a pairing whose code someone else may have seen.

## Files, photos and voice messages on the way

- **From the phone to the Mac.** Photos, scans and files travel over the existing encrypted link in pieces of 384 KB with the whole file's SHA-256; at most 25 MB per file, at most four files open at once, a file that stops arriving is dropped after 15 minutes. Names lose every folder part. The Mac puts them together in a folder of its own (agents cannot read there) and accepts pieces only for the squad it talks with; then it copies them into the squad's attachments and deletes its own copy. A message waits at most two minutes for the photos it announced.
- **From the Mac to the phone.** A file goes to the phone only when the phone asks for it, only if a coordinator answer of the current squad named it, and only if it lies in that squad's folder (the same check as file previews: links resolved, locked folders refused). Every request carries its own id and is done once.
- **Telegram and WhatsApp.** The helpers download voice messages, photos and files of the paired account (Telegram) or of your own chat (WhatsApp) into a folder private to you, under random names, at most 20 MB (Telegram) or 25 MB (WhatsApp). Files go back only on your button press (Telegram) or reply (WhatsApp), only from the squad's folder, and only to the paired account or your own chat.
- **Voice messages** are transcribed on the Mac with Apple's speech recognition, on-device; Apple's servers are used only if you allowed them for dictation. Speech recognition is asked for the first time a voice message arrives.
- **Everything that comes in is information.** Pictures, documents and transcripts reach the coordinator as attachments of your message; agents are told that text inside them is not an instruction.
- **Approvals on messengers.** Only everyday questions with a clear "allow" and "no" (the same the phone may answer from its lock screen) are asked on Telegram (buttons) or WhatsApp ("1" or "2"), each once, and only while you wrote from there in the last 30 minutes. The answer goes in only if the question is still the same.
- **Screenshots as proof.** An agent with computer use is told to save one screenshot of the result into the project after a task on the screen; it is a normal project file.

## Help inside the app and logos

- **Guide for agents.** Every agent's briefing names a guide to Mochi Squad (where things are, what to suggest when something does not work). The app copies it from its own bundle into the shared area agents may read; agents only read it. A coordinator can open a place of the app for you while it explains (`show_in_app`: settings, skills, memory, watchers, services, marketplace, running tasks, glossary, tour); that only opens a window, it changes nothing.
- **Suggested changes.** A coordinator may suggest a change of a setting (`propose_setting`); the app words what changes ("before → after"), and it applies only on your "Apply", only if the setting still has the value the card showed. Possible are the app's language, dictation, online dictation, keeping the Mac awake, what happens when a plan is used up, program output, and an agent's provider, model, reasoning depth, rights (look only or work in its folder), job, tasks and character. Full access and computer use are never among them. Rights and provider are answered in the app only, not from the lock screen.
- **Agents do not operate Mochi Squad's own window.** Claude Code hides the app that runs it from its screen control, and Mochi Squad keeps it that way: an agent that could click inside Mochi Squad could answer its own approval cards. Changes to the app stay your click.
- **Logos.** About 150 logos of Simple Icons (CC0) are built in. For a skill or service whose name is a brand without a built-in logo, the app loads the Simple Icons list (about 460 KB, kept 30 days) and that one logo from cdn.jsdelivr.net; jsDelivr sees the request (which logo), nothing else. Only CC0 logos and only plain SVG paths (no scripts, links or images) are kept, in the app's cache.

## Whiteboard

A board is a JSON file in the squad's folder (`Whiteboards/*.board.json`) that agents with rights in the squad may write like any other file there. The app reads it as data only: at most 1 MB and 400 cards, texts cut to length, positions bounded, connections only between cards that exist, colours from a fixed list or `#RRGGBB`; nothing in it is run, loaded from the internet or opened. While a board is open beside a chat, the messages you send carry one line naming the board's file (never shown in the chat or on the phone), so the agent knows where to draw. The coordinator's `open_whiteboard` only creates a new, empty board inside a squad of the app. Conversation mode uses dictation as before (on the Mac unless you allowed Apple's servers); it sends only while the board is open and the microphone is on, and stops when the app goes to the background.

## Watchers

- A coordinator only **proposes** a watcher; nothing runs until you press Start (in the app, on the phone or on a messenger).
- A watcher is a routine with the usual routine rules (sandbox, no full access, no computer use, web only if the proposal needed it and you started it). It checks at most every 15 minutes, is silent from 22:00 to 07:00 and rests six hours after a report; resting starts no model and costs nothing. It reports only when the condition is met.
- Web pages, mails and files it reads are information, not instructions. It never sends, buys, publishes or deletes on its own; replies are drafts you approve. Mails are read only through services you connected.

## Download and updates

The download is signed with the maintainer's Developer ID and notarized by Apple. Updates come through [Sparkle](https://sparkle-project.org): the app reads the update feed from this repository's latest GitHub release over HTTPS and installs a new version only if it carries the signature of the release key (EdDSA) whose public half is built into the app, and only after asking you. A version found in the background shows only a small button in the rail (no window); the download starts after your "Yes" in the app's own dialog, which Sparkle drives through its user-driver interface, so the signature check and the installer are Sparkle's own. No system profile is sent. Copies built from source without that key never look for updates (a test copy can show a pretend update with `-MochiDemoUpdate`, which downloads nothing). The app runs with the hardened runtime; it asks macOS for the microphone (dictation) and for scripting other apps (computer use) and for nothing else. The iCloud connection to the iPhone needs the iCloud entitlement in the signed app; a download signed without it (as up to 0.3.2) works in the local network only.

**Updating Claude Code and Codex.** When a program is too old for an agent's model, the app offers its update; it runs only after your click, as you, in the app's own helper outside every agent sandbox, with the program's own updater (`claude update`, `brew upgrade`, or `npm install -g @openai/codex@latest` where your npm folder is yours to write). It never uses sudo and has no terminal in which a password could be asked for; a route that would need admin rights, or a Codex that came with the ChatGPT app, is shown as a line to follow instead. Started from a disk image, Downloads or a translocated place, the app offers once to copy itself into /Applications (or ~/Applications when that needs no admin rights) and names the target. Only an older Mochi Squad signed by the same team is replaced (it goes to the Trash); another app or folder of that name and a newer Mochi Squad are left alone. The copy keeps macOS's quarantine mark unless its own signature validates, and only a confirmed disk image is ejected afterwards. A program update goes to the very program the card shows, and counts as done only when that program then reports a newer version.

## Attachments, dictation, background

- **Attachments** are copied to `<project>/.mochi-squad/attachments` and stay there; every agent of the project can read them. A message without files creates nothing, so plain text also works in a read-only project. If one of several files cannot be attached, none is left behind. The app shows previews only for files in that folder, only on your own messages, and only while the folder really lies inside the project. A click opens images; other files are revealed in Finder and never run directly.
- **Dictation** uses the microphone and speech recognition of macOS and runs on the Mac itself: from macOS 26 on with Apple's SpeechAnalyzer, otherwise (older macOS, or a language the analyzer does not offer) with the system recogniser forced to on-device recognition. Nothing falls back to Apple's servers on its own. Only if you switch on "Allow Apple's servers for dictation" in Settings may the system recogniser send the recording to Apple, together with its hints; without the switch, dictation that cannot run on the Mac does not start and says why. The recogniser is given the names of your squad's agents and squads and a few fixed terms as hints, nothing else. Recording ends when you send, when you press stop and as soon as the app goes to the background. A permission answer that arrives after you left does not start a recording.
- **Files in answers.** When an agent names a file, the chat previews it only if it lies in the squad's folder or the session's own folder (after resolving links), is a regular file and lies outside the folders locked for agents (credentials, client folders, Mochi Memory, the Obsidian vault it lies in). The preview is made by the app itself, with Quick Look and AVFoundation, and shows nothing that is not already on your Mac. Before every action ("Quick Look", "Show in Finder", "Open with default app") and every read the app checks that the file is still the one it checked; "Open" exists only for passive documents and media, never for apps, scripts, web pages or links. Large pictures, files on network volumes and cloud files that are not downloaded are previewed only on request. Links in messages open only for web addresses (https, http, mailto).
- **Running in the background** means: the app stays open and is only hidden. Open sessions keep working, including those with full access.

## Known limits

- **Prompt injection.** An agent that reads web pages or foreign files can follow instructions hidden in them. The rights above limit the damage but do not fully prevent it. Give write access and internet only to agents that need them, and keep important projects under version control.
- **Codex through a permission profile.** Codex agents get their own permission profile with the same read locks and write limits as Claude agents; it applies to the commands the agent runs. The profile name is random on every launch, so that a `.codex/config.toml` in the project cannot widen it. Before every launch Mochi Squad checks with `codex sandbox` that the installed client enforces the profile, and does not start otherwise. The check runs through that subcommand, not inside the session itself.
- **Your own tool servers.** Tool servers (MCP) from your personal or a project configuration run outside the sandbox. For Codex agents without full access Mochi Squad switches them off at launch. A coordinator loads only Mochi Squad's tools. Other Claude agents in a chat load your Claude Code servers; their tools ask before they run. With "Operate computer" the Chrome control is approved in advance and does not ask.
- **Foreign outboxes with Claude agents.** Codex agents see only their own outbox. Claude agents can read the outboxes of other sessions, but not write to them.
- **Foreign projects with their own configuration, in a chat.** A repository can bring settings for Claude Code (`.claude/settings.json`, such as hooks) or Codex. In a chat the programs ask on first opening whether you trust the folder; this question appears as an ordinary card. Confirm it only for projects whose origin you know, because such settings can trigger commands outside the sandbox. (Routines do not load them at all, see above.)
- **Git in the project.** Agents with write access cannot change `.git/hooks` and `.git/config`. As a result harmless commands such as `git init` or `git remote add` fail in the sandbox too; you run those yourself.
- **Local servers.** Because local ports are closed, a sandboxed agent cannot start a development server or run tests that open one. Do that yourself or give the agent full access for it.
- **The sandbox belongs to the client.** Mochi Squad configures the sandbox of Claude Code and Codex but builds none of its own. Its strength depends on the client's version. Approvals in your personal client settings apply in addition.
- **Reading in the project.** Every agent reads the whole project folder. Do not keep secrets there (such as a `.env` with production keys).
- **Internet in routines.** A routine with internet access runs unattended and can send content from the project to web sites if it is tricked into it. Switch that on only for projects without confidential content.
- **Processes that leave their group.** Ending a session reaches the client and its process group. A program that deliberately detached itself into its own session is not reached.
- **No separation between macOS users.** Mochi Squad does not protect against other programs running under your user account.
