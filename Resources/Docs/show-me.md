---
title: Show me once
summary: Do a task once while an agent watches. It writes the task down as a skill, you check every step, and after a trial run it can do the task alone, also as a routine.
app: 0.3.2
---

With **Show me** you do a task once, the way you always do it, while an agent watches. The agent then writes the task down as a [skill](skills.md) and can do it alone afterwards.

## Start {#start}

Click the eye at the top right of an agent's chat (**Show me: do a task once while … watches; afterwards … can do it alone**). A short message that only asks for it starts it too, for example *watch me*, *let me show you* or *I'll show you how*. A longer message that merely contains such words goes to the agent as written.

The eye is greyed out while a recording is open or the agent is still reading one.

While macOS still has to ask for its permissions, a card explains first what happens (**Show … how you do it**):

- **Pictures of your steps**: at each step a picture of the window you work in, what you click and type, and new files. No video, no key strokes.
- **Never your passwords**: password fields, password apps, the keychain and Mochi Squad itself stay out, and so does anything that looks like a key.
- **You decide what goes**: you see every picture before it goes to the agent's AI (Anthropic for Claude agents, OpenAI for ChatGPT agents).

macOS asks once for two permissions: **Screen Recording** (pictures of the window you work in) and **Accessibility** (what you click). Each shows whether it is granted, with **Open Settings** if not. With **Explain while you do it** switched on, dictation runs along and your sentences go with the steps (*Say why, not just what. It makes the skill better.*). **Start showing** (or **Allow and start**) begins; **Not now** closes the card.

Once the permissions are granted, the eye starts the recording at once, without the card.

## While you show it {#while-you-show-it}

A slim capsule floats at the top of the screen, above every app and on every Space; you can drag it aside. It shows the agent's Mochi with *… is watching*, the number of steps and the latest step, and three buttons:

- **Pause** stops the clock, the pictures and the microphone. Nothing is recorded while paused. **Go on** continues.
- **Cancel and delete** ends without keeping anything.
- **Done** ends the recording and takes a last picture of the window you worked in.

A recording takes up to 15 minutes of showing (pauses do not count), 150 pictures and 600 steps. Shortly before the time is up the capsule says *About a minute left*; at a limit, the recording ends as if you had pressed **Done**.

## What is never recorded {#what-is-never-recorded}

- Key strokes and video. A picture shows only the window you clicked in, never the whole screen and never a window of Mochi Squad.
- Password fields, and fields named like a password or a code (PIN, TAN, one-time code, security code, token and the like).
- Password managers (for example 1Password, Bitwarden, Apple's Passwords), the keychain, authenticator apps, Messages, and Mochi Squad itself.
- Browser pages that show saved passwords or sign-in settings, and the browsers' own settings pages.
- What looks like a key, password or token in a field is left out entirely; card numbers and IBANs are masked.
- The text of terminals and code editors.

A moment in a password field, a private app or a private page is counted as a *private moment left out*; nothing of it is kept.

## Check before it goes {#check-before-it-goes}

After **Done**, the agent's chat shows **This is what … saw**: every picture, numbered, with what happened at that step, and **Every step as text**. Take out any picture or step that should not go along. Chips show how many steps and pictures there are, *with your words* if you explained, and how many private moments were left out.

- **Keep pictures on this Mac**: off by default; the pictures are then deleted once the skill is written.
- **Discard** throws the recording away.
- **Give to …** sends it to the agent.

While the agent reads, a card shows an estimate of how far it is. If its program does not get going, or it answers without a skill the app can read, the card says so with **Send again**; **Stop waiting** gives up.

## The skill {#the-skill}

The agent answers with a skill. It is saved in your [skills](skills.md), for this agent, and shows in the chat as a card marked **LEARNED** with what it does, point by point. Each point says what it needs: **alone**, **needs the screen** or **asks you**. Right-click a point for **Ask … to change this**.

The **…** menu of the card has:

- **Read the whole skill**.
- **Change the detailed steps**: each step then has **Change step** and **Take step out**, which change the skill at once. **Hide the detailed steps** folds them away.
- **Discard skill** removes it again.

**Not quite** lets you tell the agent in the chat what to change; its corrected skill replaces this one.

If a step needs the screen, the card says the agent leaves it to you, or you let it [operate the computer](computer-use.md). If the agent may only look in this squad, the card says that it needs the right to change files to file things away (**Edit agent › Access**, see [Access levels](access-levels.md)).

## Trial run and routine {#trial-run-and-routine}

1. **Do it once, I'll watch** asks the agent to do the task once with its new skill; you see every step in the chat. It asks before it pays, sends, publishes or deletes anything.
2. The card then says *The trial run worked. Now it can run regularly.*, or *The trial run got stuck* with the reason. **Try again** runs it once more.
3. After a trial run that worked, **From now on, regularly** opens the agent's routine form with the task filled in. See [Routines](routines.md).

A recording that was neither sent nor kept (because the app quit while recording, say) is deleted at the next start.
