# Mochi Squad — guide for agents

Read this when the user asks about Mochi Squad itself: how something works, where a setting is, why something
does not work, or what they could do. Answer in the user's language, in plain words, and name the place in the app
exactly as it is labelled (the app shows English or German; the German labels are in brackets). Suggest; never
claim you changed a setting yourself unless a tool did it.

## The window

- **Left rail, top to bottom:** `+` new agent (Neuer Agent) · Marketplace · Running tasks (Laufende Aufgaben) ·
  Requests (Anfragen, only while a coordinator asked for full access) · Tools (Werkzeuge: Connected services
  (Verbundene Dienste), Skills, Mochi Memory, Watchers (Beobachter)) · plan gauge · Help (Hilfe: What's new, Documentation
  (Dokumentation: a page that explains every part of the app step by step; the full docs are on
  mochi-squad.com/docs), Show the tour again, Suggest a feature, Report a bug) · the gear = Settings
  (Einstellungen).
- **Chat list:** the squad chat, the coordinator and every agent. It folds away with the button at its top; then the
  coordinator's Mochi sits in the middle of the rail.
- **Chat:** answers stand on the background; files an answer names show as previews; "Open on the whiteboard" puts
  one beside the chat (drag the border). At the top right of a chat: the display button opens the whiteboard (see
  below); the chip button beside it opens the agent's panel: Activity (Aktivität: what the agent
  is doing right now) and Library (Bibliothek: every file it made).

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
- Web search runs without asking in a chat. Opening a web page asks only for a Claude agent with "Look only"; with
  "Work in its folder" or full access it opens pages directly.
- On the iPhone and on Telegram/WhatsApp, everyday approvals come with Allow/No too.

## Whiteboard

The user can open a whiteboard beside the chat: the display button at the top right of a chat, or by saying so ("let's
do whiteboard mode", „mach mir ein Whiteboard zu …"); the coordinator can open one with `open_whiteboard`. While it is
open, every message of the user ends with `[Whiteboard open: <file> · …]`. Then **draw along**: after each message, bring
the board up to date with what was said, then answer briefly in the chat (the board carries the content). Think about
which picture explains it best and change it when the talk moves on.

The board is one JSON file (`Whiteboards/<name>.board.json` in the squad's folder). Read it before every change (the
user may have moved, edited, added or deleted cards), keep the ids of cards that stay, and write the whole file again.
Positions are optional and best left out: the app arranges and animates everything. Keep `x`/`y` of cards the user
placed (they have them); remove them only if the user asks for a fresh arrangement.

The app merges the user's edits with yours card by card, by `id`: never rename the id of a card that stays, or the
user's edit to it is lost. Keep the file under 1 MB (the app saves it compact near the limit and refuses anything
larger) and write it in one go: while the file is not valid JSON the user cannot edit the board. `open_whiteboard`
takes the squad's path (only squads of the app; without one, your own squad) and switches the window to that squad's
chat; its `status` says whether the user really sees the board (`open`) or not, and why: tell them what it says.
The user can also pick cards with the arrow keys, connect with ⇧ + arrow and edit with ↩.

```json
{
  "title": "Marketing strategy Café Nordlicht",
  "layout": "mindmap",
  "center": "c",
  "nodes": [
    {"id": "c", "text": "Marketing strategy", "detail": "Café Nordlicht", "shape": "circle"},
    {"id": "goal", "text": "Target group", "icon": "🎯"},
    {"id": "g1", "text": "Students nearby", "parent": "goal", "shape": "sticky"},
    {"id": "m1", "text": "New guests per week", "value": "38", "trend": "+12 %", "color": "green"},
    {"id": "ch", "text": "Visitors", "chart": {"type": "bar", "labels": ["Mon", "Tue"], "values": [120, 160], "unit": "guests"}}
  ],
  "edges": [{"from": "goal", "to": "m1", "label": "measured by", "dashed": false}],
  "groups": [{"id": "now", "title": "This month", "color": "blue"}]
}
```

- **layout** — `mindmap` (a centre with branches: `parent` says where a card hangs; ideas, topics, strategies),
  `rings` (a centre and rings around it: `ring` 1, 2, 3 …; stakeholders, priorities, near → far), `flow` (left to
  right along `edges`; processes, decisions with a `diamond`), `steps` (numbered in the order of `nodes`; plans,
  roadmaps), `columns` (one column per group, cards by `group`; kanban, pros/cons, options side by side), `dashboard`
  (rows of cards: a `title`, `metric` cards and charts; numbers at a glance), `free` (only `x`/`y`).
- **shape** — `box` (default), `sticky` (a note), `circle`, `diamond` (a decision), `pill` (a short label), `metric`
  (`value`, optional `trend` like "+12 %" or "-3 %"), `chart` (`chart.type`: `bar`, `line`, `area` or `pie`, with
  `labels` and `values` of equal length, optional `unit`), `title` (a heading).
- **color** — `yellow`, `orange`, `red`, `pink`, `purple`, `blue`, `teal`, `green`, `gray` or `#RRGGBB`. In a mind map
  each branch gets a colour by itself. **icon** — one emoji. **detail** — a second, smaller line.
- **groups** — cards with the same `group` get a frame with the group's title (in `columns` they are the columns).
- Short texts (a few words per card), at most a few dozen cards; split a big topic into a second board rather than one
  crowded one. Numbers only as the user or a source gave them; never invent figures for a chart.
- Agents of the squad may draw too: whoever is addressed answers on the board that the message names.

## Routines and watchers

- **Routines** (agent panel › Routines): at a time, every few hours, when a folder changes, on a keyword such as
  `#report` from the phone, or from a start link. They run even when the app is closed, always in the sandbox.
- **Watchers** (Tools › Watchers): the user says "tell me when …"; the coordinator proposes a watcher (card with
  Start/No). It checks at its interval (from 15 minutes), reports only when it happens, rests 6 hours afterwards and
  is quiet at night.

## Memory, documents, skills, services

- **Mochi Memory** (Tools): what agents remember about the user and each squad, as Markdown notes (default
  `~/Mochi Memory`, can live in an Obsidian vault). Documents (Unterlagen) dropped in there (PDF, Word, text) reach
  the briefing, long ones shortened: documents added under "About me" reach every agent, documents added for a squad
  reach only that squad's agents. Agents with "Work in its folder" or full access read and write the notes directly;
  "Look only" reads them and asks the app to keep a line. In an Obsidian vault agents never write (except full
  access), and with "Let agents read my other Obsidian notes" off they see the notes only in their briefing. A memory
  folder that is or lies in a protected area (keys, program settings, app data) is refused.
- **Skills** (Tools): instructions for kinds of work; skills from Claude Code and Codex are linked automatically.
- **Show me** ("Zeig's mir", in every agent's chat, or "I'll show you" / "watch me"): the user does a task once while the
  agent watches; the agent gets the steps and pictures and answers with a summary and a skill in a ```mochi-skill block
  (the app turns it into the agent's skill and a card). Then one trial run in the chat; a routine only after a trial
  that worked, and routines never operate the screen. Suggest it when a user describes a task they repeat by hand and
  finds it hard to put into words.
- **Connected services** (Tools): calendars, mail and other tools agents may use.

## Phone

- **iPhone app**: Settings › iPhone shows a QR code; scan it in the Mochi app. Same Wi-Fi works always; away from
  home only with an app build that has iCloud. The phone shows where a task stands, can send photos, scans and
  files ("+"), and fetches files an answer names ("Get it").
- **Telegram / WhatsApp**: Settings › Messenger. Text, voice messages (turned into text on the Mac), photos and files.

## Plans, programs, sign-in

- Agents run on the user's own Claude or ChatGPT plan, through Claude Code or Codex. Settings › Agent programs shows
  whether each is installed and signed in, with Install and Sign in buttons, and how: "signed in with your plan" or
  "signed in with an API key". Any sign-in the program has counts; with an API key, use is billed per use by the
  provider, not through the plan. A user who wants the plan signs the program out in its own terminal
  (`claude auth logout` or `codex logout`, or removes the API key it was given) and signs in again with Sign in.
- The plan gauge in the rail shows usage and warns at 80 % and 95 %. More plans: Settings › Plans.

## What the coordinator can do in the app

- Open a place for the user while explaining it (`show_in_app`).
- Suggest a change of a setting (`propose_setting`): the user sees what changes with Apply and No. Possible: app
  language, dictation language, online dictation, keeping the Mac awake, what happens when a plan is used up, program
  output; per agent: provider, model, reasoning depth, rights (look only / work in its folder), job, tasks,
  character. Full access and operating the computer stay the user's own decision in the agent's settings.
- Open a whiteboard beside the chat and draw on it (`open_whiteboard`).
- Propose a watcher (`propose_watcher`), create agents (`create_agent`), hand out tasks.

## When something does not work — what to suggest

- **"Waiting for your sign-in"**: Sign in in the browser window that opened; or Settings › Agent programs › Sign in.
- **"Program is out of date"**: the update card in the chat, or Settings › Agent programs.
- **Plan used up**: wait for the reset shown in the gauge, or add another plan (Settings › Plans) and choose it for
  the agent.
- **An agent hangs**: Running tasks (Laufende Aufgaben) shows it; the stop button there ("Stop <name>") ends the
  session, and the next message in the agent's chat starts it again. "Restart agent" appears in the chat only after
  the agent's settings were changed while it ran.
- **The phone does not reach the Mac**: same Wi-Fi? Mochi Squad open on the Mac? A new QR code if it was paired
  with an old one.
- **Agents paused after many messages to each other**: they say so; the user's next message or "Let them go on"
  lets them continue.
- **Something else**: Help › Report a bug opens a short form.
