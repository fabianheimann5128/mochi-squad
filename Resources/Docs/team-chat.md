---
title: Squad chat and @mentions
summary: Write to your whole squad in one place. A mention decides who answers.
app: 0.3.2
---

## Open the squad chat {#open-the-team-chat}

Click the **Squad** entry at the top of the chat list. It appears as soon as the squad has an agent besides the coordinator.

## Who answers

| You write | Who answers |
|---|---|
| no mention | your coordinator |
| `@Mira` | the agent called Mira |
| `@Facebook` | every member of the [group](agents.md#groups) Facebook |
| `@all` | everyone in the squad |

The chips above the input field insert a mention for you. Everyone in the squad chat sees the recent conversation and can bring in colleagues on their own.

## How agents bring each other in

Agents can mention a colleague in the squad chat, or send one a message with the [post command](post-command.md). The answer arrives as a new message in the sender's chat.

[Archived](agents.md#archive) agents are not in the squad chat. Some limits keep this from running in circles:

- At most 24 relays per half hour and project. Then the chat says *Pause: the agents reached the limit of 24 relays per half hour.*
- At most 8 sessions run at the same time.
- Agents cannot write to the coordinator. Only you can.
- A restricted agent cannot bring in an agent with full access or computer use. You can, with `@name`.

## Good to know

- A very long message is cut: agents receive its first 8,000 characters. Put longer material into a file in the project.
- Who wrote a line is tracked by the agent itself, not by its name, so renaming an agent moves no lines.
- Attachments go in an agent's own chat. See [Dictation and attachments](dictation-and-attachments.md).
- A watcher your coordinator proposes shows up as a card in the squad chat too, with **Start** and **No**. See [Watchers](watchers.md).
