"""Reads the histories of Claude Code and Codex for a project straight from their files, without copying them.

Output is JSON on stdout; the app calls the subcommands list, read, thread and activity.
"""
import json
import os
import re
import sqlite3
import stat
import sys
from collections import deque
from pathlib import Path

import common
from context import codex_record


SESSION_LINES = (common.SESSION_LINE,) + common.LEGACY_SESSION_LINES


def user_text(text):
    if not isinstance(text, str):
        return ""
    # Claude Code wraps multi-line pastes in <pasted_content>; only the content counts for the chat.
    text = re.sub(r"</?pasted_content[^>]*>", "", text).strip()
    # First prompt of Mochi Squad: the chat shows only the task, not the briefing.
    if text.startswith(SESSION_LINES) and "\n" in text and common.BRIEFING_MARK in text.split("\n", 2)[1]:
        text = text.split("\n", 1)[1]
    if text.startswith(common.BRIEFING_MARK):
        for mark in (common.TASK_MARK,) + common.LEGACY_TASK_MARKS:
            if mark in text:
                briefing, task = text.split(mark, 1)
                return routine_text(briefing, task.strip())
    if text.lstrip().startswith(("<local-command-", "<command-name>", "<system-reminder>", "<task-notification>", "<teammate-message", "<cross-session-message", "# AGENTS.md instructions")):
        return ""
    return text.strip()


ROUTINE_ID = re.compile(r"^" + re.escape(common.ROUTINE_MARK) + r" ([A-Za-z0-9_-]{1,60})$", re.M)
# The routine sentence starts a line of the briefing (launcher.build_prompt joins its parts by line breaks).
ROUTINE_LINES = re.compile(r"^(?:" + "|".join(re.escape(line) for line in (common.ROUTINE_LINE,) + common.LEGACY_ROUTINE_LINES) + r")",
                           re.M)


def routine_text(briefing, task):
    """The task of a routine or watcher run is not the user's message: the chat gets the routine mark, the routine's id
    (if the briefing names it; earlier versions did not) and the task, and shows one short line instead of it."""
    if not ROUTINE_LINES.search(briefing):
        return task
    found = ROUTINE_ID.search(briefing)
    return f"{common.ROUTINE_MARK} {found.group(1) if found else ''}".rstrip() + "\n" + task


def chat_title(text):
    """The title of a chat in the list from its first user message: a chat that began with a hand-over summary is named
    by the summary, without the app's mark in front."""
    text = text.strip()
    if text.startswith(common.COMPACT_MARK):
        text = text[len(common.COMPACT_MARK):].strip()
    elif text.startswith(common.ROUTINE_MARK):
        text = text.split("\n", 1)[1] if "\n" in text else ""
    return " ".join(text.split())


DIRECTIVE = re.compile(r"^[ \t]*::[a-z][a-z0-9-]*\{[^\n]*\}[ \t]*$\n?", re.M)


def agent_text(text):
    """Codex ends some turns with directives for its own app (`::browser-complete{title="..."}`). They are not
    meant for the reader."""
    return DIRECTIVE.sub("", text).strip() if isinstance(text, str) else ""


def codex_item(item):
    """(role, text) of a user or agent message from Codex's item_completed, otherwise ("", "")."""
    if not isinstance(item, dict) or item.get("type") not in ("UserMessage", "AgentMessage"):
        return "", ""
    parts = item.get("content") or []
    text = "\n\n".join(p.get("text", "") for p in parts if isinstance(p, dict) and isinstance(p.get("text"), str))
    if item["type"] == "UserMessage":
        return "user", user_text(text)
    return "assistant", agent_text(text)


# One history line is read at most this long; a longer one is skipped without being held in memory.
MAX_LINE = 4 * 1024 * 1024


def bounded_line(f, limit=MAX_LINE):
    """The next line, at most `limit` bytes. (line, complete): a longer line is consumed up to its end and given
    back as b"" with complete=True, so it is skipped; a line without its newline yet is not consumed (complete=False)."""
    start = f.tell()
    line = f.readline(limit + 1)
    if len(line) <= limit:
        if line.endswith(b"\n"):
            return line, True
        f.seek(start)
        return line, False
    while True:
        rest = f.readline(1024 * 1024)
        if not rest:
            f.seek(start)
            return b"", False
        if rest.endswith(b"\n"):
            return b"", True


def records(f):
    """(position, row) for each complete JSON object line. Lines that are too long, no JSON or no object are
    skipped; an unfinished last line is left for the next read."""
    while True:
        start = f.tell()
        line, complete = bounded_line(f)
        if not complete:
            break
        if not line:
            continue
        try:
            row = json.loads(line)
        except (ValueError, TypeError, RecursionError):
            continue
        if isinstance(row, dict):
            yield start, row


def open_history(path):
    """A history file opened for reading only if it is a regular file: opened without waiting (a pipe would block)
    and checked on the opened file itself, so an object swapped in meanwhile is not read."""
    descriptor = os.open(path, os.O_RDONLY | os.O_NONBLOCK | getattr(os, "O_CLOEXEC", 0))
    try:
        info = os.fstat(descriptor)
        if not stat.S_ISREG(info.st_mode):
            raise OSError(f"not a regular file: {path}")
        os.set_blocking(descriptor, True)
        return os.fdopen(descriptor, "rb")
    except BaseException:
        os.close(descriptor)
        raise


def claude_dir(project, home=None):
    return (home or common.claude_home()) / "projects" / common.project_key(project)


def claude_histories(project):
    """History files of the project in the standard Claude folder and in those of further Claude plans."""
    for home in common.claude_homes():
        yield from claude_dir(project, home).glob("*.jsonl")


def list_chats(project):
    items = []
    for path in claude_histories(project):
        try:
            with path.open("rb") as f:
                title, verified, first = "", False, ""
                for offset, row in records(f):
                    if row.get("cwd") and row.get("type") in ("user", "assistant"):
                        verified = os.path.realpath(row["cwd"]) == project
                        if not verified:
                            break
                    if row.get("type") == "user" and not row.get("isMeta"):
                        content = row.get("message", {}).get("content")
                        first = user_text(content)
                        if first and verified:
                            break
                    if offset > 4000000:
                        break
                if not verified:
                    continue
                f.seek(max(0, path.stat().st_size - 262144))
                if f.tell():
                    f.readline()
                for _, row in records(f):
                    if row.get("type") == "custom-title":
                        title = row.get("customTitle") or title
                items.append(dict(id=path.stem, path=str(path), provider="claude",
                                  title=title or chat_title(first)[:100] or "Claude session",
                                  modified=path.stat().st_mtime))
        except OSError:
            continue
    for index, home in enumerate(common.codex_homes()):
        items += codex_threads(Path(os.environ.get("CODEX_SQLITE_HOME", home)) if index == 0 else home, project)
    items += archived_chats(project, {item["path"] for item in items})
    return sorted(items, key=lambda x: -x["modified"])


def archived_chats(project, known, data=None):
    """Conversations the app moved out of an agent's chat in this project that no client index lists (a Codex
    history without a database entry, for example). Only history files of the two clients are taken."""
    agents = common.read_json(Path(data or common.DATA) / "agents.json", []) or []
    candidates = []
    for agent in agents if isinstance(agents, list) else []:
        if isinstance(agent, dict) and isinstance(agent.get("project"), str) and os.path.realpath(agent["project"]) == project:
            candidates += agent.get("archivedJournals") or []
    # Conversations of agents that were deleted: the app keeps their paths per squad, so they stay readable.
    kept = common.read_json(Path(data or common.DATA) / "kept-chats.json", []) or []
    for entry in kept if isinstance(kept, list) else []:
        if isinstance(entry, dict) and isinstance(entry.get("project"), str) and os.path.realpath(entry["project"]) == project:
            candidates.append(entry.get("path"))
    items = []
    for path in candidates:
        if not isinstance(path, str) or path in known or not path.endswith(".jsonl") or not os.path.isfile(path):
            continue
        provider = "codex" if Path(path).name.startswith("rollout-") else "claude"
        title = ""
        try:
            with open(path, "rb") as f:
                for message in messages(f, provider, {}, True):
                    if message["role"] == "user":
                        title = message["text"]
                        break
                    if f.tell() > 2 * 1024 * 1024:
                        break
        except OSError:
            continue
        known.add(path)
        items.append(dict(id=Path(path).stem, path=path, provider=provider,
                          title=chat_title(title)[:120] or ("Codex session" if provider == "codex" else "Claude session"),
                          modified=os.path.getmtime(path)))
    return items


def codex_threads(db_root, project):
    """Chats of a Codex folder for a project, from the newest readable database."""
    for dbfile in sorted(db_root.glob("state_*.sqlite"), key=lambda p: p.stat().st_mtime, reverse=True):
        items = []
        try:
            with sqlite3.connect(dbfile.as_uri() + "?mode=ro", uri=True, timeout=1) as db:
                rows = db.execute("SELECT id, rollout_path, title, first_user_message, updated_at FROM threads WHERE cwd=? AND archived=0 ORDER BY updated_at DESC", (project,))
                for ident, path, title, first, updated in rows:
                    if not path or not Path(path).is_file():
                        continue
                    label = user_text(title) or user_text(first) or "Codex session"
                    if (first or "").startswith(SESSION_LINES):
                        label = user_text(first)
                    items.append(dict(id=ident, path=path, provider="codex", title=chat_title(label)[:120], modified=updated))
            return items
        except (OSError, sqlite3.Error):
            continue
    return []


# Steps of a turn (what the agent does between a message and its answer), for the live view in the chat.
# Only a kind and a short detail leave this file; the app words them in the user's language.
STEP_LIMIT = 600
SECRET = re.compile(
    r"(sk-[A-Za-z0-9_-]{12,}|gh[pousr]_[A-Za-z0-9]{16,}|github_pat_[A-Za-z0-9_]{16,}|xox[abprs]-[A-Za-z0-9-]{8,}"
    r"|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{20,}|eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]*)")
ASSIGNED = re.compile(r"(?i)\b([\w-]*(?:token|secret|passw(?:or)?d|pwd|api[_-]?key|apikey|auth\w*|credential\w*)[\w-]*)"
                      r"(\s*[=:]\s*|\s+(?=['\"]))(['\"]?)[^\s'\"]+\3?")
FLAGGED = re.compile(r"(?i)(--?(?:token|password|passwd|secret|api-key|key|auth)\b[= ]?\s*)(\S+)")
BEARER = re.compile(r"(?i)\b(bearer|basic)\s+[A-Za-z0-9._~+/=-]{6,}")
OPAQUE = re.compile(r"(?<![\w/.-])(?=[A-Za-z0-9+/_=-]*\d)(?=[A-Za-z0-9+/_=-]*[A-Za-z])[A-Za-z0-9+/_=-]{32,}")
LONG_PATH = re.compile(r"(?:~|\.\.?)?(?:/[^\s/'\"`]+){2,}/([^\s/'\"`]+)")


def hide_secrets(text):
    """Anything that looks like a key, token or password becomes •••; what stays is only what helps to follow along."""
    text = SECRET.sub("•••", text)
    text = BEARER.sub(lambda m: m.group(1) + " •••", text)
    text = FLAGGED.sub(lambda m: m.group(1) + "•••", text)
    text = ASSIGNED.sub(lambda m: m.group(1) + m.group(2) + "•••", text)
    return OPAQUE.sub("•••", text)


def short(text, limit=90):
    """One line, secrets hidden, the home folder as ~ and long paths cut to their last part."""
    if not isinstance(text, str):
        return ""
    line = " ".join(text.split())
    home = os.path.expanduser("~")
    if home and home != "/":
        line = line.replace(home, "~")
    line = LONG_PATH.sub(lambda m: "…/" + m.group(1), hide_secrets(line))
    return line if len(line) <= limit else line[:limit - 1].rstrip() + "…"


def file_name(path):
    return short(Path(path).name, 60) if isinstance(path, str) and path.strip() else ""


def thought(text):
    """The first line of a thinking summary, without Markdown emphasis."""
    if isinstance(text, list):
        text = " ".join(x.get("text", "") if isinstance(x, dict) else str(x) for x in text)
    if not isinstance(text, str):
        return ""
    first = next((line for line in text.replace("**", "").splitlines() if line.strip()), "")
    return short(first, 120)


def step(steps, ident, tool, detail=""):
    if tool == "thought" and not detail:
        return
    steps.append(dict(id=ident, kind="thought" if tool == "thought" else "tool", tool=tool, detail=detail))


def claude_steps(steps, pos, row):
    for i, block in enumerate((row.get("message") or {}).get("content") or []):
        if not isinstance(block, dict):
            continue
        ident = f"{pos}.{i}"
        if block.get("type") == "thinking":
            step(steps, ident, "thought", thought(block.get("thinking")))
            continue
        if block.get("type") != "tool_use":
            continue
        name, args = block.get("name") or "", block.get("input") or {}
        if not isinstance(args, dict):
            args = {}
        path = args.get("file_path") or args.get("notebook_path") or args.get("path")
        if name == "Read":
            step(steps, ident, "read", file_name(path))
        elif name == "Write":
            step(steps, ident, "write", file_name(path))
        elif name in ("Edit", "MultiEdit", "NotebookEdit"):
            step(steps, ident, "edit", file_name(path))
        elif name in ("Bash", "BashOutput", "PowerShell"):
            step(steps, ident, "run", short(args.get("description") or args.get("command")))
        elif name == "Grep":
            step(steps, ident, "search", short(args.get("pattern"), 60))
        elif name in ("Glob", "LS"):
            step(steps, ident, "files", short(args.get("pattern") or path, 60))
        elif name == "WebSearch":
            step(steps, ident, "web", short(args.get("query"), 80))
        elif name == "WebFetch":
            url = args.get("url") if isinstance(args.get("url"), str) else ""
            step(steps, ident, "open", short(re.sub(r"^https?://([^/?#]+).*$", r"\1", url), 60))
        elif name in ("Task", "Agent"):
            step(steps, ident, "delegate", short(args.get("description"), 60))
        elif name in ("TodoWrite", "TaskCreate", "TaskUpdate", "ExitPlanMode"):
            step(steps, ident, "plan")
        elif name == "Skill":
            step(steps, ident, "skill", short(args.get("skill") or args.get("command"), 60))
        else:
            # A tool of a server ("mcp__server__tool") is named by its last part.
            step(steps, ident, "other", short(name.split("__")[-1].replace("_", " "), 40))


def patch_files(text):
    if not isinstance(text, str):
        return ""
    names = re.findall(r"^\*\*\* (?:Add|Update|Delete) File: (.+)$", text, re.M)
    return ", ".join(dict.fromkeys(file_name(n) for n in names))[:90]


def codex_command(steps, ident, item):
    parsed = item.get("parsed_cmd") if isinstance(item.get("parsed_cmd"), list) else []
    first = parsed[0] if parsed and isinstance(parsed[0], dict) else {}
    command = item.get("command")
    whole = command[-1] if isinstance(command, list) and command else command
    kind = first.get("type")
    if kind == "read":
        step(steps, ident, "read", file_name(first.get("path") or first.get("name")))
    elif kind == "search":
        step(steps, ident, "search", short(first.get("query") or first.get("cmd"), 60))
    elif kind == "list_files":
        step(steps, ident, "files", short(first.get("path") or ".", 60))
    else:
        step(steps, ident, "run", short(whole if isinstance(whole, str) else first.get("cmd")))


def codex_steps(steps, pos, row, modern):
    payload = row.get("payload") or {}
    kind, ident = payload.get("type"), f"{pos}.0"
    if row.get("type") == "event_msg" and kind == "item_completed":
        item = payload.get("item") or {}
        what = item.get("type")
        if what == "CommandExecution":
            codex_command(steps, ident, item)
        elif what == "FileChange":
            changes = item.get("changes")
            paths = list(changes) if isinstance(changes, dict) else [c.get("path") for c in changes or [] if isinstance(c, dict)]
            step(steps, ident, "edit", ", ".join(dict.fromkeys(file_name(p) for p in paths if isinstance(p, str)))[:90])
        elif what == "McpToolCall":
            step(steps, ident, "other", short(str(item.get("tool") or item.get("server") or "").replace("_", " "), 40))
        elif what == "Extension" and item.get("query"):
            step(steps, ident, "web", short(item.get("query"), 80))
        elif what in ("SubAgentActivity", "CollabAgentToolCall"):
            step(steps, ident, "delegate")
        elif what == "ImageView":
            step(steps, ident, "image", file_name(item.get("path")))
        elif what == "Reasoning":
            step(steps, ident, "thought", thought(item.get("summary_text")))
        return
    if row.get("type") != "response_item" or modern:
        return
    # Older Codex versions write only the model's own items.
    if kind == "reasoning":
        step(steps, ident, "thought", thought(payload.get("summary")))
    elif kind in ("function_call", "custom_tool_call", "local_shell_call"):
        name = payload.get("name") or ""
        raw = payload.get("arguments") if kind == "function_call" else payload.get("input")
        try:
            args = json.loads(raw) if kind == "function_call" and isinstance(raw, str) else {}
        except ValueError:
            args = {}
        if kind == "local_shell_call":
            args = (payload.get("action") or {})
        if name == "apply_patch" or (isinstance(raw, str) and raw.startswith("*** Begin Patch")):
            step(steps, ident, "edit", patch_files(raw if isinstance(raw, str) else args.get("input")))
        elif name in ("shell", "exec_command", "container.exec", "local_shell") or kind == "local_shell_call":
            command = args.get("command") if isinstance(args, dict) else None
            command = args.get("cmd") if isinstance(args, dict) and command is None else command
            step(steps, ident, "run", short(command[-1] if isinstance(command, list) and command else command))
        elif name == "update_plan":
            step(steps, ident, "plan")
        elif name:
            step(steps, ident, "other", short(name.replace("_", " "), 40))
    elif kind == "web_search_call":
        step(steps, ident, "web", short((payload.get("action") or {}).get("query"), 80))


# For the first page of a long history only the end of the file is read; enough for a few dozen messages.
TAIL_BYTES = 4 * 1024 * 1024


def messages(f, provider, stats, from_start, steps=None, modern=False):
    """Yields the messages of a history from the file's current position on, as dicts (id, role, text, timestamp),
    and collects model and usage numbers in `stats`. `from_start`: the reading began at the session's start, so the
    first usage seen is what the session started with (its base).

    With a list as `steps`, the agent's steps are collected there as well, each user message as a "turn" that starts
    a new group (its id is the message's). `modern`: the Codex history reports finished items (item_completed), so
    its raw model items are not counted a second time."""
    for pos, row in records(f):
        try:
            found = message_of(pos, row, provider, stats, from_start, steps, modern)
        except (AttributeError, TypeError, KeyError, ValueError):
            # A line of unexpected shape is skipped instead of stopping the whole chat from loading.
            continue
        if found:
            yield found


def message_of(pos, row, provider, stats, from_start, steps, modern):
    """The message one history line holds, or None; steps and usage numbers are collected on the way."""
    synthetic = False
    kind = row.get("type")
    role, text = "", ""
    if steps is not None and not row.get("isSidechain"):
        if provider == "claude" and kind == "assistant":
            claude_steps(steps, pos, row)
        elif provider != "claude":
            codex_steps(steps, pos, row, modern)
    if provider == "claude":
        if kind == "attachment" and (row.get("attachment") or {}).get("type") == "queued_command" and not row.get("isSidechain"):
            # Message delivered while the agent worked: counts like a user line.
            queued = user_text((row.get("attachment") or {}).get("prompt"))
            if queued:
                if steps is not None:
                    steps.append(dict(id=str(pos), kind="turn", tool="", detail=queued[:160]))
                # Only queued so far: its time is when it was queued, not when the agent read it.
                return dict(id=pos, role="user", text=queued, timestamp=row.get("timestamp") or "", queued=True)
            return None
        if kind == "attachment":
            attachment = row.get("attachment") or {}
            if attachment.get("type") == "skill_listing" and attachment.get("skillCount") is not None:
                stats["skills"] = attachment["skillCount"]
        if kind == "api-request-shape":
            tools = (row.get("shape") or {}).get("tools")
            if isinstance(tools, list):
                stats["tools"] = len(tools)
        if kind not in ("assistant", "user") or row.get("isMeta") or row.get("isSidechain"):
            return None
        msg = row.get("message") or {}
        body = msg.get("content")
        if isinstance(body, list):
            body = "\n\n".join(x.get("text", "") for x in body if isinstance(x, dict) and x.get("type") == "text")
        if kind == "assistant":
            used = claude_usage(row)
            if msg.get("model") != "<synthetic>":
                stats["model"] = msg.get("model") or stats.get("model")
            if used is not None:
                usage = msg["usage"]
                stats["fresh"] = usage["input_tokens"]
                stats["cacheWrite"] = usage.get("cache_creation_input_tokens", 0)
                stats["cached"] = usage.get("cache_read_input_tokens", 0)
                stats["used"] = used
                if from_start and "base" not in stats:
                    stats["base"] = used
                stats["output"] = usage.get("output_tokens")
            text = body or ""
            # Claude Code's own error notes (an API error, for example) are written as answers of a "<synthetic>" model.
            synthetic = msg.get("model") == "<synthetic>"
        else:
            text = user_text(body)
        role = kind
    else:
        had_base = "base" in stats
        codex_record(stats, row)
        if not from_start and not had_base:
            stats.pop("base", None)
        payload = row.get("payload") or {}
        if kind == "event_msg" and payload.get("type") in ("agent_message", "user_message"):
            role = "assistant" if payload["type"] == "agent_message" else "user"
            text = payload.get("message", "")
            text = user_text(text) if role == "user" else agent_text(text)
        elif kind == "event_msg" and payload.get("type") == "item_completed":
            # Newer Codex versions report messages as completed items.
            role, text = codex_item(payload.get("item"))
    if isinstance(text, str) and text.strip():
        if steps is not None and role == "user":
            steps.append(dict(id=str(pos), kind="turn", tool="", detail=text.strip()[:160]))
        found = dict(id=pos, role=role, text=text.strip(), timestamp=row.get("timestamp") or "")
        if provider == "claude" and role == "assistant" and synthetic:
            found["synthetic"] = True
        return found
    return None


def claude_usage(row):
    """Tokens a Claude answer read, or None. Claude Code's own error notes ("<synthetic>") have no usage that counts."""
    msg = row.get("message") or {}
    usage = msg.get("usage") or {}
    if row.get("type") != "assistant" or msg.get("model") == "<synthetic>" or row.get("isMeta") or row.get("isSidechain"):
        return None
    if not isinstance(usage.get("input_tokens"), int):
        return None
    return usage["input_tokens"] + int(usage.get("cache_read_input_tokens") or 0) + int(usage.get("cache_creation_input_tokens") or 0)


def reports_items(f, provider, end, limit=1024 * 1024):
    """True if a Codex history reports finished items: its first turn, near the start, already has one. Only a real
    event counts (an event_msg of type item_completed), not the word inside a message someone wrote."""
    if provider == "claude":
        return False
    here = f.tell()
    try:
        f.seek(0)
        while f.tell() < min(end, limit):
            line, complete = bounded_line(f, limit)
            if not complete:
                return False
            if b"item_completed" not in line:
                continue
            try:
                row = json.loads(line)
            except (ValueError, TypeError, RecursionError):
                continue
            if isinstance(row, dict) and row.get("type") == "event_msg" and isinstance(row.get("payload"), dict) \
                    and row["payload"].get("type") == "item_completed":
                return True
        return False
    finally:
        f.seek(here)


class StepWindow:
    """The last STEP_LIMIT steps, and the round they belong to: when a long round has more steps than are kept,
    the "turn" that opened it is kept in front, so the app still knows whose round (personal or squad) it is."""

    def __init__(self, limit=STEP_LIMIT):
        self.steps = deque(maxlen=limit)
        self.turn = None
        self.dropped = 0

    def append(self, item):
        if len(self.steps) == self.steps.maxlen:
            first = self.steps[0]
            if first.get("kind") == "turn":
                self.turn = first
            self.dropped += 1
        self.steps.append(item)

    def list(self):
        steps = list(self.steps)
        if self.dropped and steps and steps[0].get("kind") != "turn" and self.turn is not None:
            # The window starts inside a round: the turn that opened it leads the window.
            steps.insert(0, self.turn)
        return steps


# Where the command line keeps the detected Codex format per file, so a growing history is not scanned again on
# every small update. Outside the app data; holds only paths, inode, size and one flag.
MODE_CACHE = Path.home() / "Library" / "Caches" / "dev.mochisquad.app" / "history-modes.json"
MODE_LIMIT = 1024 * 1024


def cached_mode(path, provider, cache=None):
    """reports_items for `path`, remembered per path, inode and size. A True stays true while the same file grows;
    a False stays false once the first MODE_LIMIT bytes were all there, or while the size is unchanged."""
    if provider == "claude":
        return False
    cache = Path(cache or MODE_CACHE)
    try:
        info = os.stat(path)
    except OSError:
        return None
    known = common.read_json(cache, {}) or {}
    entry = known.get(path) if isinstance(known, dict) else None
    if isinstance(entry, list) and len(entry) == 3 and entry[0] == info.st_ino:
        inode, size, modern = entry
        if info.st_size >= size and (modern or size >= MODE_LIMIT or info.st_size == size):
            return bool(modern)
    with open_history(path) as f:
        modern = reports_items(f, provider, os.fstat(f.fileno()).st_size, MODE_LIMIT)
    known = known if isinstance(known, dict) else {}
    if len(known) > 400:
        known = {}
    known[path] = [info.st_ino, info.st_size, modern]
    try:
        cache.parent.mkdir(parents=True, exist_ok=True)
        common.write_private(cache, json.dumps(known))
    except OSError:
        pass
    return modern


def read(path, provider, offset, count, modern=None):
    """Messages from `offset` on, at most the last `count`. A first read (offset 0) of a long file starts near
    its end instead of parsing everything for one page; `older` then says that more exists.

    The base (what the session started with) always comes from the session's first usage: from this read if it
    began at the start, otherwise from a look at the file's beginning, the same way for both clients."""
    result = deque(maxlen=count)
    total, stats, steps = 0, {}, StepWindow()
    with open_history(path) as f:
        size = os.fstat(f.fileno()).st_size
        if modern is None:
            modern = reports_items(f, provider, size)
        skipped = offset == 0 and size > TAIL_BYTES and count * 40_000 <= TAIL_BYTES
        f.seek(size - TAIL_BYTES if skipped else offset)
        if skipped:
            f.readline()
        from_start = offset == 0 and not skipped
        for message in messages(f, provider, stats, from_start, steps, modern):
            result.append(message)
            total += 1
        if not from_start and stats.get("used") is not None and "base" not in stats:
            base = first_base(f, provider)
            if base is not None:
                stats["base"] = base
        # Claude reports the context without the answer just written; Codex counts the answer in. The display needs to know.
        stats["answerInside"] = provider == "codex"
        return dict(messages=list(result), position=f.tell(), older=total > count or skipped, usage=stats, steps=steps.list())


def first_base(f, provider, limit=2 * 1024 * 1024):
    """Tokens of the first usage in a history: what the session started with. Read from the file's start, at most
    `limit` bytes, with the same rules as a full read (no side chains, no meta lines, no synthetic answers)."""
    end = f.tell()
    try:
        f.seek(0)
        read_bytes = 0
        while read_bytes < limit:
            before = f.tell()
            line, complete = bounded_line(f, limit - read_bytes)
            if not complete:
                break
            read_bytes += f.tell() - before
            marker = b'"input_tokens"' if provider == "claude" else b'"token_count"'
            if marker not in line:
                continue
            try:
                row = json.loads(line)
            except ValueError:
                continue
            if not isinstance(row, dict):
                continue
            if provider == "claude":
                used = claude_usage(row)
            else:
                probe = {}
                codex_record(probe, row)
                used = probe.get("base")
            if used is not None:
                return used
        return None
    finally:
        f.seek(end)



def activity(path, provider):
    """Recent public updates and tool names. Read a bounded tail even for long-running jobs."""
    events = deque(maxlen=14)
    modern = False  # Codex with item_completed: commands come from there
    with open_history(path) as f:
        f.seek(max(0, os.fstat(f.fileno()).st_size - 512 * 1024))
        if f.tell():
            bounded_line(f)
        for pos, row in records(f):
            # Side rounds (helpers of the agent) stay out, as in the chat.
            if row.get("isSidechain"):
                continue
            stamp = row.get("timestamp") or ""
            def add(index, label, file=None):
                if not label:
                    return
                events.append(dict(id=f"{pos}.{index}", stamp=stamp, text=label[:450], file=file))
            if provider == "claude" and row.get("type") == "assistant":
                blocks = row.get("message", {}).get("content") or []
                for i, block in enumerate(blocks):
                    if not isinstance(block, dict):
                        continue
                    if block.get("type") == "text" and isinstance(block.get("text"), str) and block["text"]:
                        add(i, block["text"])
                    elif block.get("type") == "tool_use":
                        args = block.get("input") if isinstance(block.get("input"), dict) else {}
                        filename = args.get("file_path") or args.get("path")
                        name = short(str(block.get("name") or "tool").split("__")[-1], 40)
                        add(i, name + (" · " + file_name(filename) if isinstance(filename, str) else ""), filename if isinstance(filename, str) else None)
            elif provider == "codex":
                item = row.get("payload") or {}
                if row.get("type") == "event_msg" and item.get("type") == "agent_message":
                    add(0, agent_text(item.get("message")))
                elif row.get("type") == "event_msg" and item.get("type") == "item_completed":
                    modern = True
                    done = item.get("item") or {}
                    if done.get("type") == "AgentMessage":
                        add(0, codex_item(done)[1])
                    elif done.get("type") == "CommandExecution":
                        # The same short, filtered wording as the steps: secrets hidden, long paths cut.
                        found = []
                        codex_command(found, "0", done)
                        add(0, "$ " + (found[0]["detail"] if found and found[0]["detail"] else "…"))
                elif row.get("type") == "response_item" and item.get("type") in ("function_call","custom_tool_call") and not modern:
                    add(0, short(str(item.get("name") or "tool"), 40))
    return list(events)


def thread(paths, count):
    """Earlier sessions of an agent as one history: in time order, copies from continuations only once."""
    # A line counts as a copy only with the same role, time and whole text; and only as often as one file has it, so
    # two different messages of one second with the same opening both stay (they are not copies of each other).
    merged, seen, older = [], {}, False
    for path in paths:
        provider = "codex" if path.startswith(str(common.codex_home())) or "/rollout-" in path else "claude"
        try:
            page = read(path, provider, 0, count)
        except OSError:
            continue
        older = older or page["older"]
        here = {}
        for line in page["messages"]:
            key = (line["role"], line["timestamp"], line["text"])
            here[key] = here.get(key, 0) + 1
            if here[key] > seen.get(key, 0):
                seen[key] = here[key]
                merged.append(line)
    merged.sort(key=lambda line: line["timestamp"] or "~")
    older = older or len(merged) > count
    merged = merged[-count:]
    for index, line in enumerate(merged):
        line["id"] = -(1000 + index)  # own numbers so that they do not collide with file positions
    return dict(messages=merged, position=0, older=older, usage={})


def journal_roots():
    """Where the clients keep histories: Claude's project folders and the Codex folders, of the standard client
    folders and of every extra plan (like AgentSession.isJournal in the app)."""
    roots = [home / "projects" for home in common.claude_homes()] + list(common.codex_homes())
    return [os.path.realpath(root) for root in roots]


def allowed_journal(path, roots=None):
    """A history the app may ask this helper to read: a .jsonl file inside a client's history folder, links
    resolved. Anything else (a path from a damaged import, a file swapped for another) is not read."""
    real = os.path.realpath(path)
    return real.endswith(".jsonl") and any(real.startswith(root.rstrip("/") + "/") for root in (roots or journal_roots()))


def checked(path):
    if not allowed_journal(path):
        raise SystemExit(f"not a client history: {path}")
    return path


def dispatch(argv):
    """One command of the app: list, read, thread or activity, as JSON-ready data."""
    if argv[0] == "activity":
        return activity(checked(argv[1]), argv[2])
    if argv[0] == "thread":
        return thread([p for p in argv[2:] if allowed_journal(p)], int(argv[1]))
    if argv[0] == "list":
        return list_chats(os.path.realpath(argv[1]))
    path = checked(argv[1])
    return read(path, argv[2], int(argv[3]), int(argv[4]), modern=cached_mode(path, argv[2]))


def serve(stdin=None, stdout=None):
    """Stays running for the app and answers one command per line ({"args": [...]}) with one line: "OK <json>" or
    "ERR <reason>". Starting Python for every read of an open chat took about a tenth of a second each time."""
    stdin, stdout = stdin or sys.stdin, stdout or sys.stdout
    for raw in stdin:
        try:
            request = json.loads(raw)
            args = request.get("args") if isinstance(request, dict) else None
            if not isinstance(args, list) or not args or not all(isinstance(a, str) for a in args) or args[0] == "serve":
                raise ValueError("bad request")
            answer = "OK " + json.dumps(dispatch(args))
        except BaseException as error:  # noqa: BLE001 – one bad request must not end the helper
            if isinstance(error, KeyboardInterrupt):
                raise
            answer = "ERR " + " ".join(str(error).split())[:200]
        stdout.write(answer + "\n")
        stdout.flush()


if __name__ == "__main__":
    if sys.argv[1] == "serve":
        serve()
    else:
        print(json.dumps(dispatch(sys.argv[1:])))
