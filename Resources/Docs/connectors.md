---
title: Connected services
summary: Connected services (connectors, MCP servers) are services your agents may use. You see and add them in Mochi Squad; they live in Claude Code or Codex.
app: 0.3.2
---

## Open the list

In the bar on the left, click **Tools** (**Tools: services, skills and memory of your agents**), then **Connected services**. The list opens in a window of its own; **Done** closes it. Switch between **Claude Code** and **Codex** above the list.

Each service shows its logo, its name (long names in two lines, the whole name on hover) and its state: *connected*, *sign-in needed* (with **Sign in**), *switched off*, *status unknown* or *not reachable*. A service you set up on claude.ai is marked *from claude.ai*.

## Add a service {#add-a-connector}

Unfold **Add your own service (for experts)**, enter a **Name** and the address in **Address (https://…)**, then click **Add**. Only HTTPS addresses, or local HTTP addresses without credentials, are accepted.

These services are set up in the program itself, so they also apply when you use Claude Code or Codex outside Mochi Squad.

## Who can use them

- **Claude agents** can use your Claude Code services in a chat. Their tools ask before they run.
- **Codex agents** get your Codex services only with full access.
- **The coordinator** uses only Mochi Squad's own tools.
- **Routines** load no connected services.

> [!WARNING]
> Connected services run outside the protected work area. Add only services you trust.
