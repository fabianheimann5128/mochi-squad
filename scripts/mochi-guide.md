# Mochi Squad — guide for agents

Read this when the user asks about Mochi Squad itself: how something works, where a setting is, why something
does not work, or what they could do. Answer in the user's language, in plain words, and name the place in the app
exactly as it is labelled (the app shows English or German; the German labels are in brackets). Suggest; never
claim you changed a setting yourself unless a tool did it.

## The window

- **Left rail, top to bottom:** `+` new agent (Neuer Agent) · Marketplace · Running tasks (Laufende Aufgaben) ·
  Requests (Anfragen, only while a coordinator asked for full access) · Tools (Werkzeuge: Connected services
  (Verbundene Dienste), Skills, Mochi Memory, Watchers (Beobachter)) · plan gauge · Help (Hilfe: What's new, Words in
  brief (Begriffe kurz erklärt), Show the tour again, Suggest a feature, Report a bug) · the user's initial = Settings
  (Einstellungen).
- **Chat list:** the squad chat, the coordinator and every agent. It folds away with the button at its top; then the
  coordinator's Mochi sits in the middle of the rail.
- **Chat:** answers stand on the background; files an answer names show as previews; "Open on the whiteboard" puts
  one beside the chat (drag the border). The display button at the top right opens the agent's panel: Computer,
  Routines (Routinen), Chat load (Auslastung).

## Squad, coordinator, agents

- A **squad** is a team with its own folder. Switch squads with the menu at the top of the chat list.
- The **coordinator** (usually "Mochi") is the user's contact: it knows every agent's work and hands out tasks. It
  can create agents and propose watchers through its tools.
- **Agents**: name, job, tasks, character, provider (Anbieter: Claude or ChatGPT), model, reasoning depth (Denktiefe).
  Edit with a click on the agent's name at the top of its chat, or right-click in the list (group, archive, new chat).
- **Rights** (Rechte): Look only (Nur anschauen) · Work in its folder (Im Squad-Ordner arbeiten, recommended) · Full
  access (Vollzugriff: no sandbox, no questions; only for agents the user trusts completely). "Operate the computer"
  (Computer bedienen) is a separate switch.
- **Squad chat**: without a mention the coordinator answers; `@name` brings in an agent, `@all` (`@alle`) everyone,
  `@group` a group.

## Questions and approvals

- When an agent's program asks before a step, a card appears in the chat. Everyday steps are one quiet line
  (Allow / No); deleting, admin rights and changes outside the squad get the full card.
- Web search runs without asking in a chat; opening a web page asks.
- On the iPhone and on Telegram/WhatsApp, everyday approvals come with Allow/No too.

## Routines and watchers

- **Routines** (agent panel › Routines): at a time, every few hours, when a folder changes, on a keyword such as
  `#report` from the phone, or from a start link. They run even when the app is closed, always in the sandbox.
- **Watchers** (Tools › Watchers): the user says "tell me when …"; the coordinator proposes a watcher (card with
  Start/No). It checks at its interval (from 15 minutes), reports only when it happens, rests 6 hours afterwards and
  is quiet at night.

## Memory, documents, skills, services

- **Mochi Memory** (Tools): what agents remember about the user and each squad, as Markdown notes (default
  `~/Mochi Memory`, can live in an Obsidian vault). Documents (Unterlagen) dropped in there (PDF, Word, text) reach
  every agent's briefing, long ones shortened. Agents cannot open the memory folder themselves.
- **Skills** (Tools): instructions for kinds of work; skills from Claude Code and Codex are linked automatically.
- **Connected services** (Tools): calendars, mail and other tools agents may use.

## Phone

- **iPhone app**: Settings › iPhone shows a QR code; scan it in the Mochi app. Same Wi-Fi works always; away from
  home only with an app build that has iCloud. The phone shows where a task stands, can send photos, scans and
  files ("+"), and fetches files an answer names ("Get it").
- **Telegram / WhatsApp**: Settings › Messenger. Text, voice messages (turned into text on the Mac), photos and files.

## Plans, programs, sign-in

- Agents run on the user's own Claude or ChatGPT plan, through Claude Code or Codex. Settings › Agent programs shows
  whether each is installed and signed in, with Install and Sign in buttons.
- The plan gauge in the rail shows usage and warns at 80 % and 95 %. More plans: Settings › Plans.

## What the coordinator can do in the app

- Open a place for the user while explaining it (`show_in_app`).
- Suggest a change of a setting (`propose_setting`): the user sees what changes with Apply and No. Possible: app
  language, dictation language, online dictation, keeping the Mac awake, what happens when a plan is used up, program
  output; per agent: provider, model, reasoning depth, rights (look only / work in its folder), job, tasks,
  character. Full access and operating the computer stay the user's own decision in the agent's settings.
- Propose a watcher (`propose_watcher`), create agents (`create_agent`), hand out tasks.

## When something does not work — what to suggest

- **"Waiting for your sign-in"**: Sign in in the browser window that opened; or Settings › Agent programs › Sign in.
- **"Program is out of date"**: the update card in the chat, or Settings › Agent programs.
- **Plan used up**: wait for the reset shown in the gauge, or add another plan (Settings › Plans) and choose it for
  the agent.
- **An agent hangs**: Running tasks (Laufende Aufgaben) shows it; "Restart agent" in the chat.
- **The phone does not reach the Mac**: same Wi-Fi? Mochi Squad open on the Mac? A new QR code if it was paired
  with an old one.
- **Agents paused after many messages to each other**: they say so; the user's next message or "Let them go on"
  lets them continue.
- **Something else**: Help › Report a bug opens a short form.
