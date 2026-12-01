---
title: Signing in
summary: Connect Claude Code or Codex to your own Claude or ChatGPT plan. Mochi Squad never sees your password or tokens.
app: 0.3.2
---

## How it works

Mochi Squad starts the official Claude Code and Codex programs on your Mac. You sign in inside those programs, with your own account. The sign-in stays with the program; Mochi Squad stores no credentials.

## Sign in

1. Click **Sign in** next to Claude Code or Codex. You find the button during setup and in [Settings](settings.md) under **Agent programs**.
2. A window **Sign in in your browser** opens with *Waiting for your sign-in …*, and your browser opens a moment later. If it did not, click **Open the browser again**.
3. Confirm the sign-in with your subscription in the browser.
4. If the browser shows a code, click **The browser shows a code**, paste it into **Paste the code here** and click **Send**.

The window closes by itself once the sign-in worked. **Show program output** shows what the program itself writes; **Close** cancels.

If a program is missing, its row says *not installed yet · one click*: **Install** runs the program's official installer in a small window, without an admin password, and **Continue to sign-in** follows once it is done. Where that is not possible, **Guide** opens the install page.

## Installed versions {#installed-versions}

In [Settings](settings.md#agent-programs) under **Agent programs**, each row also shows the installed version of the program, for example *signed in · 2.1.332*. If it is too old for one of your agents' models, **Update now** appears right there. See [Claude Code or Codex is out of date](troubleshooting.md#client-out-of-date).

## Signing in later

You can skip a program during setup and sign in later. If an agent starts with a program that is not signed in yet, Mochi Squad opens the program in a window of its own and your browser opens. Sign in there with your subscription; if the program asks something in the window, answer it there. Click **Done** when you are finished. If you closed the window too early, the chat shows a card *… is waiting for your sign-in*; **Show sign-in** opens the window again.

## Which plan do I need?

- **Claude Code:** Claude Pro, Max or Ultra, or a Team or Enterprise seat that includes Claude Code.
- **Codex:** ChatGPT Plus or Pro, or a Business, Enterprise or Edu seat. Free and Go include Codex with tight limits.
- Which plan includes what, with sources: [What it costs](pricing.md#your-plan-what-you-may-already-pay).

One is enough. Every agent, the coordinator included, can run on either. With Codex you can also use [several ChatGPT plans](chatgpt-plans.md).

Is this allowed? See [Your subscription](subscriptions.md).
