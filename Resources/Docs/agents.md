---
title: Agents
summary: Change what an agent is, what it does and which model it thinks with. Or remove it.
app: 0.3.2
---

## Edit an agent

Open the agent's chat and click its name at the top (**Edit agent**). You can change:

| Field | What it means |
|---|---|
| **Name** | How you address it in the squad chat. Must be unique in the project. |
| **Job** | Its job title, shown next to the name. The coordinator's job is fixed. |
| **Tasks** | What it should do and what it should watch out for. |
| **Character** | Optional keywords on tone and way of working. |
| **Provider** | **Claude** (runs in Claude Code) or **ChatGPT** (runs in Codex). |
| **Model** | The model and the reasoning depth. |
| **Claude plan** or **ChatGPT plan** | Which of your plans the agent works with, when you added [more plans](chatgpt-plans.md) for its program. |
| **Rights** | **Look only**, **Work in its folder** (marked *Recommended*) or **Full access**, each with one sentence on what it means. See [Access levels](access-levels.md). |
| **Computer** | Whether it may operate the computer. See [Operating the computer](computer-use.md). |

Click **Save**.

Name, job, tasks and character go into the agent's briefing each time its program starts.

## Models {#models}

**Claude Code agents** can use:

- **Fable 5.2**, the most capable,
- **Opus 5.5**, a strong all-rounder,
- **Sonnet 5.5** and **Haiku 5.5**, faster and lighter on your plan,
- **Opus**, **Sonnet** or **Haiku** "always the newest", which follow the newest model of that family.

**Codex agents** show the models your Codex installation reports, under their real names. If Codex does not know its models yet (right after installing it), the agent uses Codex's own default.

### Reasoning depth

Next to the model you choose how hard the agent thinks. **Reasoning depth: automatic** leaves it to the program.

- Claude models offer **low**, **medium**, **high**, **xhigh** and **max**. Haiku has no choice.
- Codex models offer the levels the model reports.

Deeper thinking is slower and uses more of your plan.

## The look

In **Edit agent**, the dice button (**Shuffle look**) gives the Mochi a random look. **Customise look** opens a small studio, **Dress up your Mochi**, with the tabs **Shape**, **Head**, **Eyes**, **Extra** and **Colour**; each choice shows on the Mochi right away, and **Surprise me** picks a random combination.

## Changes while a session runs

What an agent is set to is fixed when its session starts. If you change it while a session runs, the chat says *You changed Mira. The running session still works with the old settings.* Click **Restart agent** to apply the change. Codex starts a new chat on restart.

Taking rights away is the exception: the running session ends at once, so the lower rights apply immediately.

You can also switch the model, the rights and **Use the screen** right in the [Activity tab](context-and-computer.md#activity) of the right column.

## Remove an agent

In **Edit agent**, click the trash icon and confirm **Remove agent**. Its routines are removed with it. Its chat histories stay under **More chats**. The coordinator cannot be removed.

To put an agent aside without removing it, [archive](#archive) it instead.

## Right-click an agent {#right-click-an-agent}

Right-click an agent in the list:

- **New chat …** starts fresh without the old conversation. It makes the agent faster and uses less of your plan; name, role, rights and memory stay, and the old chat stays under **More chats**.
- **Edit …** opens **Edit agent**; **Schedule as routine …** opens a new [routine](routines.md) for it.
- **Group** puts the agent into a group: **New group …**, an existing group, or **Take out of the group** (see below).
- **Pass knowledge to** sends a short summary of the agent's latest chat to a colleague. Colleagues with more rights (full access, operating the computer) are greyed out.
- **Stop** appears while the agent is working.
- **Archive …** at the bottom.

Each of these steps first shows one sheet that says what will happen.

## Groups inside a squad {#groups}

Group agents that work together, for example *Facebook* with a researcher, a reviewer and a writer.

- An agent is in at most one group. The coordinator is in none; it serves the whole squad.
- In the list a group is a heading you can fold. Right-click it for **Rename group …** or **Dissolve group**.
- Members learn at their start what their group colleagues worked on last. A colleague with more rights shares with weaker members; text never flows the other way to a more powerful one.
- In the [squad chat](team-chat.md), `@Facebook` reaches every member of the group. A group name cannot be the same as an agent's name or a word like *all*.

## Archive {#archive}

An archived agent rests: it leaves the list, the squad chat and the coordinator's reach, its session ends and its routines pause. Nothing is deleted.

Open the archive with the archive symbol at the top of the list. Click an archived agent to:

- **Bring back** the agent with its chats and settings.
- **Delete chats …** moves the agent's own chat histories to the Trash, where you can still get them back until you empty it.
- **Delete agent …** removes the agent and its routines for good. Its chats stay readable under **More chats**.
