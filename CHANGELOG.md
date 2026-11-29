# What's new

## Next version

- **Go on when a plan is used up.** When an agent's plan reaches its limit, it can continue with another plan of yours: another plan of the same program first, then the other program. The plan that takes over gets the latest chat word for word (at most about 60,000 characters), summarises it, and the chat goes on there; once its own plan starts over, the agent comes back. In Settings you choose: ask each time, switch on its own, or wait. Switching on its own happens only within the same program and only when the usage numbers confirm the limit; a switch to the other program is always asked first, on a card that names the plan, the company and the model. Routines stay on the agent's own plan.
- **Mochi on your iPhone.** Pair with a QR code, talk to your coordinator, answer your agents' questions, save a task as a routine and see your squad in a widget and a Live Activity.
- **Hold to talk.** Hold the microphone like a voice message, let go to send, slide to cancel or up to keep talking.
- **Questions in plain words.** When an agent's program asks something (trust this folder, full access, a command), you read it in simple words with clear buttons, on the Mac and on the phone; the phone offers buttons only when the whole question reached it.
- **Mochi looks after your squads.** Switch it on in Settings: Mochi notices a failed routine, a stuck agent or a waiting question and suggests what to do; nothing happens until you say yes.
- **Agents from the chat.** Ask your coordinator for a new agent with a name, role and model; it creates it, and the newcomer introduces itself in the squad chat.
- **Several Claude plans.** Like ChatGPT plans, further Claude plans can be added and chosen per agent; the usage gauge shows each plan.
- **Your language.** Until you pick one, the app follows your Mac: German for any German, English for everything else.
- **Wake for routines.** Optionally the Mac wakes a minute before a routine.
- **Squads.** A team of agents with its folder is now called a squad everywhere, and the team chat the squad chat.
- **Right-click an agent.** New chat, edit, schedule as routine, put it in a group, pass its knowledge to a colleague, stop it, or archive it. Each step explains in one sheet what happens.
- **Groups inside a squad.** Put agents into a group such as "Facebook"; members know what the others worked on last, and `@Facebook` in the squad chat reaches all of them.
- **Archive.** An archived agent leaves the list, the squad chat and the coordinator's reach, and its routines pause. Bring it back at any time, or delete its chats (to the Trash) or the agent from the archive symbol at the top of the list.
- **Mochi Memory in Obsidian.** "Connect to Obsidian" finds your vault by itself and moves the memory into a folder "Mochi Memory" there. A switch lets restricted agents read your other notes in that vault, read only, never write; it is off until you turn it on.
- **Full access means no start-up questions.** The app answers the start-up and permission questions for agents you gave full access, in Claude Code and Codex alike; real choices still reach you. The agent is told to ask you before anything that costs money; that is an instruction to the model, not a lock. The coordinator can ask for full access for a new agent; you confirm it with one click.
- **ChatGPT models right after sign-in.** A freshly signed-in Codex offers its models at once.
- **Sturdier phone link.** The Mac confirms a message from the iPhone only once it is saved on disk, and keeps it until it is handled. A message handed to a program is not handed on a second time by itself, also after a restart. "Read" means the coordinator's history holds that message; "Not passed on" means the Mac has it but could not hand it on, and you can send it again. A current iPhone sends nothing until it knows the squad, and the Mac does not pass on a message written for another squad (older iPhones name no squad; theirs go to the squad the Mac talks with).
- **Requests, questions, usage.** Full-access requests of the coordinator wait under Requests in the bar on the left while the app runs: one per agent, at most 20 (the oldest give way), gone when the app quits; questions on the iPhone come in the phone's language; Claude plans used only by routines show their usage too.
- **New icon.** The coordinator Mochi on navy, for Mac and iPhone; `tools/make-icon.sh` derives the Mac icon from the iPhone icon.
- **Fixed after the review of 29 November:**
  - A line on the screen alone no longer switches plans; a stand-in on a removed plan ends and never falls back to the main sign-in; an agent you stopped comes back without a paid run.
  - Messages that arrive during a switch go to the new session; full-access requests are tied to the program, model and plan in use.
  - Summaries get the chat on standard input instead of the command line; passing knowledge summarises with the plan that wrote the chat.
  - Folder questions and questions whose start is not visible are not answered from the lock screen; folder questions are decided in the app, the others on the Mac.
  - The routine form keeps the squad it was opened for; pairing with another Mac clears everything of the previous one; "Send again" counts from the new try.
  - Claude routines are read line by line and keep the reason when they fail; Pulse no longer skips commits after a Git error; a failed fetch of the model list keeps the earlier list; an invalid Codex configuration is left untouched.
  - The retry button works again after a second failed start; deleting an agent waits until its chat list is saved; "Delete chats" recognises one file under two paths.
- Mochi no longer reads answers aloud; dictation stays.

## 0.2.1

- **Tidy up long chats.** “Summarise and start fresh” in the context tab writes a short summary and continues in a fresh chat; suggested once the context fills up.
- **Start routines from your phone or a link.** Send a keyword such as #report on Telegram or WhatsApp, or open a routine's start link from Shortcuts, Raycast or a script; text you add goes along as the task.
- **Clear words on subscriptions.** The README explains what Anthropic and OpenAI say about using your own plan with Mochi Squad.
- **Mochi Memory.** Your agents remember lasting facts about you and your projects and know them from their next start. Plain notes you can correct in the app or open in Obsidian.
- **Plan usage at a glance.** A gauge in the left bar shows how much of your Claude and ChatGPT plans is used; at 80 % and 95 % you get a warning, also on your phone.
- **Routines that only speak up when it matters.** Run every few hours or when a folder changes, report as a notification and on Telegram or WhatsApp, and stay silent when nothing is new.
- **The Mac stays awake** while agents work; a setting keeps it awake all the time for a Mac that runs your team.
- **Context and Mac at a glance.** A ring chart shows what fills an agent's context; the computer tab shows processor, memory and temperature live.
- **Skills link themselves.** Every skill you have in Claude Code or Codex is there from the first launch and stays current; a new or changed skill shows up on its own.
- **Skills window, tidied.** Search, filter by where a skill comes from, one line per skill, and a menu to show it in Finder or leave it out.
- **Exact models.** Claude agents can use Fable 5.2, Opus 5.5, Sonnet 5.5 or Haiku 5.5; Codex models show their real names.
- **Long dictation.** Talking for a long time no longer loses the first sentences.
- **Cleaner chat list.** Times no longer wrap, and a job that repeats the name is left out.

## 0.2.0

- **Download and go.** Mochi Squad comes as a signed disk image for Apple silicon and Intel Macs; drag it to Applications and open it.
- **Updates built in.** The app looks for new versions once a day and installs them after asking; "Check for Updates…" is in the app menu.
- **Setup without Terminal.** If Apple's command line tools are missing, one click installs them and setup continues by itself.
- **English first.** English is now the main language; German can be chosen during setup and in Settings.
- **Agents speak your language.** They answer in the language you write to them, whatever the interface is set to.
- **Telegram.** Talk to your coordinator from your phone through your own bot.
- **WhatsApp.** Talk to your coordinator through the "Message yourself" chat (unofficial link, see the note in setup).
- **New icon bar.** New agent, processes, connectors, what's new, feedback and settings sit in one bar on the left.
- **Chats read better.** Lists with clean indentation, highlighted file names, shorter lines.
- **Skills.** Teach your agents how you want things done: add skills already on your Mac with one click or drop in a folder or .zip. They work for Claude and Codex agents.
- **The whole computer.** With "Operate computer", Claude agents now take over the screen in any app, not only Chrome; one-time notices of the client no longer leave a session waiting.
- **Coordinator with Codex.** The coordinator can run with Codex too, so one subscription is enough.
- **Routines you can rely on.** Schedule problems are shown, a routine never runs twice at once, and Codex runs appear in the agent's chat.
- **Fixes from an independent review.** Many corrections to rights, data safety and reliability (see SECURITY.md).

## 0.1.0

- Guided creation of agents: name, job, task, behaviour, provider and model, access
- Own Mochi characters with ears, hats, eyes and extras
- Three access levels per agent: read only, edit in project, full access
- Operate the computer: Codex controls apps and the browser, Claude the Chrome browser
- Several ChatGPT plans, selectable per agent
- Attach images and files, with a preview in the chat
- Dictate messages, with a level display
- Team chat: without a mention the coordinator answers, @all addresses everyone
- Change model and access right in the info column, restart the session with one click
- When closing, agents can keep running in the background
- Routines with test run and run log
