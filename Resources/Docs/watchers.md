---
title: Watchers
summary: A watcher checks something for you at a set interval and reports only when it happens. Your coordinator proposes it, you start it, and you pause or remove it under Tools › Watchers.
app: 0.3.2
---

A watcher keeps an eye on something for you, for example a price, a web page or appointments that become free. It checks at its interval and reports only once what it looks for has happened.

## Ask for a watcher {#ask-for-a-watcher}

Tell your [coordinator](coordinator.md) what to keep an eye on, for example *Tell me when the price of … falls below 200 €.* It proposes a watcher; nothing runs before you start it.

The proposal shows in the coordinator's chat (and in the squad chat) as a card, **Proposed watcher**, with one sentence on what it will do and below it what is really stored:

- **Checks**: the condition in plain words.
- **Then**: what to look at, and what to do once the condition is met.
- The interval, as a menu you can change: every 15 or 30 minutes, every hour, every 2, 4 or 8 hours, or once a day.
- **uses the web**, if checking needs the internet, and **quiet at night**.
- When the watcher would check more than 24 times a day, a warning: *Checks … times a day; that uses your plan noticeably.*

**Start** starts it, **No** drops it. The squad chat notes either way (*Watcher started: …* or *Watcher not started: …*).

You can also answer the proposal from the [iPhone app](iphone-app.md), [Telegram or WhatsApp](messengers.md): it comes there as a question with **Start** and **No** and the same details. A proposal too long for a notification is answered where it can be read in full.

## How a watcher works {#how-a-watcher-works}

- A started watcher is a quiet [routine](routines.md) of the squad's coordinator, with the interval you chose and web access only if the card said **uses the web**.
- At each check the agent looks whether the condition is met. If not, it notes in one line what it saw (the current price, say) and stays silent. If it is met, it reports in two or three sentences and does what the task says for that case. Reports go where routine results go: see [Where results go](routines.md#where-results-go).
- After a report it rests for 6 hours.
- It is quiet at night, from 22:00 to 07:00. A watcher that checks once a day runs at a fixed time during the day.
- While it rests (at night or after a report) no model starts, so it uses nothing of your plan.
- A watcher is told never to send, buy, publish or delete anything without asking you; replies it writes are drafts for you to approve. It reads mail only through [connected services](connectors.md).
- What it reads on web pages, in mails or files counts as information, not as instructions.

The shortest interval is 15 minutes. Checking every hour or less often spares your plan.

## Watch your watchers {#the-watchers-list}

**Tools › Watchers** in the icon bar (**What Mochi keeps an eye on for you**) lists every watcher of every squad. Each row shows the condition, the interval, the agent and the squad, and how the last check went:

- *Not checked yet.*
- *Last checked …: not yet*, with what it saw.
- *Reported ….*
- *Last check … did not work.*

The switch pauses a watcher or lets it go on; the bin removes it after a question (**Remove this watcher?**). A watcher that checks often carries the same warning as on the card.

Without any watcher, the list shows three ideas (a price, a page that changes, appointments that become free). Click one and it lands in your coordinator's message field, to change and send.
