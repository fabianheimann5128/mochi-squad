"""Shared paths and helpers for the Python helpers of Mochi Squad (standard library only, Python 3.9+)."""
import json
import os
import re
import shutil
import stat
from pathlib import Path

APP_NAME = "Mochi Squad"
HOME = Path.home()
DATA = HOME / "Library" / "Application Support" / APP_NAME

# Area outside the app data: the post tool and one outbox per session. A session's sandbox may only write to its own
# outbox; the path has no spaces so that permission rules match unambiguously.
SHARED = HOME / "Library" / "Caches" / "dev.mochisquad.app"
POST_TOOL = SHARED / "bin" / "post"
OUTBOXES = SHARED / "outbox"
SESSIONS = DATA / "sessions"
# Where the app puts Codex when it downloads OpenAI's own release (no Homebrew or Node.js needed). Agents cannot write here.
CODEX_FOLDER = DATA / "programs" / "codex"

# Markers in the first prompt: the history reader shows only the actual task in the chat.
BRIEFING_MARK = "[Mochi Squad · Briefing]"
TASK_MARK = "\n[Task]\n"
# Written by earlier versions; still recognised so that old chats read correctly.
LEGACY_TASK_MARKS = ("\n[Auftrag]\n",)
# Start of the task the app opens a fresh session with after a hand-over (SessionManager.compactMark): a summary of
# the earlier chat, not words of the user.
COMPACT_MARK = "[Summary of our earlier conversation]"
# A run of a routine or watcher: the briefing names the routine on a line of its own, and the history reader hands the
# chat this mark with the routine's id instead of the internal task (RelayedMessage.routineMark in the app).
ROUTINE_MARK = "[Mochi Squad · Routine]"
# The sentence every routine briefing carries (launcher.build_prompt); earlier versions wrote no routine line, so their
# runs are known by it.
ROUTINE_LINE = "This is a scheduled routine;"
# The same sentence as versions before English became the main language wrote it.
LEGACY_ROUTINE_LINES = ("Dies ist eine geplante Routine;",)
# First line of a Codex prompt, by which the watcher finds the session's history file.
SESSION_LINE = "Session "
LEGACY_SESSION_LINES = ("Sitzung ",)

PROVIDERS = {"claude": "claude", "codex": "codex"}


def language():
    """Interface language of the app: "en" unless the user chose German. The app passes it in MOCHI_LANG;
    helpers started by launchd read it from the settings."""
    chosen = os.environ.get("MOCHI_LANG") or (read_json(DATA / "settings.json", {}) or {}).get("language")
    return "de" if chosen == "de" else "en"


def t(en, de):
    """The message in the interface language."""
    return de if language() == "de" else en


def node_paths():
    """Folders where Node.js is commonly installed, newest nvm version first."""
    return ([HOME / ".local/bin", Path("/opt/homebrew/bin"), Path("/usr/local/bin"), HOME / ".volta/bin"]
            + sorted((HOME / ".nvm/versions/node").glob("*/bin"), reverse=True)
            + sorted((HOME / ".local/opt").glob("node-*/bin"), reverse=True))


def claude_home():
    return Path(os.environ.get("CLAUDE_CONFIG_DIR") or HOME / ".claude")


def codex_home():
    return Path(os.environ.get("CODEX_HOME") or HOME / ".codex")


ACCOUNT_ID = re.compile(r"[a-z0-9][a-z0-9-]{0,39}")


HOME_VARIABLE = {"claude": "CLAUDE_CONFIG_DIR", "codex": "CODEX_HOME"}
# The client folders as this process found them, before a further plan points the environment elsewhere: they stay
# behind the sandbox's read lock either way (launcher.relocated_homes).
ORIGINAL_HOMES = (claude_home(), codex_home())


def account_home(account, root=None, provider="codex"):
    """Own client folder of an extra subscription (a further ChatGPT or Claude plan); None for the regular one.

    The folder lies in the app data and therefore behind the sandbox's read lock.
    """
    if not account:
        return None
    if not ACCOUNT_ID.fullmatch(account) or provider not in HOME_VARIABLE:
        raise ValueError(t("Invalid subscription.", "Ungültiges Abo."))
    return Path(root or DATA / "accounts") / provider / account


def checked_account_home(account, provider="codex", create=False, data=None):
    """The folder of an extra subscription, checked from the app data down. Every step below it (accounts, the
    program, the plan) must be a real folder, never a link: otherwise sign-in, model fetch or removal could land in
    another place, such as another program's credentials. Missing steps are created only with `create`, each one
    only after the steps above it passed. None when a step is wrong or missing; ValueError for an invalid id."""
    if account_home(account, provider=provider) is None:
        return None
    data = Path(data or DATA)
    if create:
        data.mkdir(parents=True, exist_ok=True)
    step = data
    for part in ("accounts", provider, account):
        step = step / part
        try:
            info = os.lstat(step)
        except FileNotFoundError:
            if not create:
                return None
            try:
                os.mkdir(step, 0o700)
            except FileExistsError:
                pass
            info = os.lstat(step)
        # lstat does not follow a link, so a link to a folder is no folder here.
        if not stat.S_ISDIR(info.st_mode):
            return None
    # Once more as a whole: the resolved folder is exactly the expected one.
    if os.path.realpath(step) != os.path.join(os.path.realpath(data), "accounts", provider, account):
        return None
    return step


def use_account(account, env=None, provider="codex"):
    """Points the environment at the chosen subscription and creates its folder."""
    env = os.environ if env is None else env
    if account_home(account, provider=provider) is not None:
        home = checked_account_home(account, provider, create=True)
        if home is None:
            raise ValueError(t("Invalid subscription.", "Ungültiges Abo."))
        os.chmod(home, 0o700)
        env[HOME_VARIABLE[provider]] = str(home)
    return env


def extra_homes(provider, data=None):
    """The folders of a program's extra subscriptions that pass the same check as checked_account_home."""
    extra = Path(data or DATA) / "accounts" / provider
    try:
        names = sorted(os.listdir(extra)) if stat.S_ISDIR(os.lstat(extra.parent).st_mode) and stat.S_ISDIR(os.lstat(extra).st_mode) else []
    except OSError:
        return []
    return [home for name in names if ACCOUNT_ID.fullmatch(name)
            for home in [checked_account_home(name, provider, data=data)] if home is not None]


def codex_homes():
    """The standard Codex folder and the folders of all extra subscriptions."""
    return [codex_home()] + extra_homes("codex")


def claude_homes():
    """The standard Claude folder and the folders of all extra Claude subscriptions."""
    return [claude_home()] + extra_homes("claude")


def project_allowed(project, home=None):
    """A project lies inside the home folder or outside of it, but never above it and never in ~/Library.

    Otherwise credentials, startup scripts or the app's own data would sit in an agent's writable area.
    """
    home = Path(home or HOME).resolve()
    project = Path(project).resolve()
    if project == home or project in home.parents:
        return False
    # Inside the home folder, ~/Library, ~/Applications and hidden folders such as ~/.ssh, ~/.claude or ~/.codex are off limits.
    if home in project.parents:
        first = project.relative_to(home).parts[0]
        return first not in ("Library", "Applications") and not first.startswith(".")
    return True


def project_key(project):
    """How Claude Code names a project's folder under ~/.claude/projects."""
    return re.sub(r"[^a-zA-Z0-9]", "-", str(project))


def claude_journal(project, session_id):
    return claude_home() / "projects" / project_key(project) / (session_id.lower() + ".jsonl")


def client_locations(command):
    """The places the official installers put a client, in that order."""
    candidates = [HOME / ".local/bin", Path("/opt/homebrew/bin"), Path("/usr/local/bin"), HOME / ".npm-global/bin",
                  HOME / ".volta/bin", HOME / ".bun/bin"]
    try:
        candidates += sorted((HOME / ".nvm/versions/node").glob("*/bin"), reverse=True)
        # A Node.js unpacked by hand (node_paths): `npm install -g` puts programs next to it.
        candidates += sorted((HOME / ".local/opt").glob("node-*/bin"), reverse=True)
    except OSError:
        pass
    if command == "codex":
        # Codex as the app downloads it from OpenAI's releases (launcher.fetch_codex), then the one in the ChatGPT app.
        candidates.append(CODEX_FOLDER)
        candidates += [folder / "ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS"
                       for folder in (Path("/Applications"), HOME / "Applications")]
    return candidates


def find_client(provider):
    """Path of the installed client or None. The installers' own places come first, so a wrapper earlier on the PATH
    of whatever started the app does not win; the PATH is the fallback for an install elsewhere."""
    command = PROVIDERS.get(provider)
    if not command:
        return None
    for folder in client_locations(command):
        path = folder / command
        # A folder that cannot be read (permissions, a broken volume) is skipped; the search goes on in the next.
        try:
            if path.is_file() and os.access(path, os.X_OK):
                return str(path)
        except OSError:
            continue
    try:
        return shutil.which(command)
    except OSError:
        return None


def client_path_env(env=None):
    """PATH for clients started from the app or by launchd."""
    env = dict(os.environ if env is None else env)
    extra = [str(HOME / ".local/bin"), "/opt/homebrew/bin", "/usr/local/bin", "/usr/sbin", "/sbin"]
    env["PATH"] = ":".join([env.get("PATH") or "/usr/bin:/bin"] + extra)
    return env


def clean_child_env(env=None):
    """Removes markers of a parent Claude session so that the client uses its own sign-in."""
    env = dict(os.environ if env is None else env)
    for key in list(env):
        if key.startswith(("CLAUDE_CODE_", "CLAUDE_AGENT_SDK_", "CLAUDE_PREVIEW_")) or key in (
                "CLAUDECODE", "CLAUDE_PID", "CLAUDE_EFFORT", "ANTHROPIC_BASE_URL"):
            del env[key]
    return env


def write_private(path, text):
    """Writes a file only the user can read (0600), atomically. Also an older file with wider rights ends up 0600."""
    path = Path(path)
    temp = path.with_name(path.name + ".tmp")
    fd = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC | getattr(os, "O_NOFOLLOW", 0), 0o600)
    os.fchmod(fd, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(text)
    os.replace(temp, path)


def open_private_append(path):
    """A log opened for appending, readable by the user only: created as 0600, and an existing one (from an older
    version, or copied over with wider rights) is set to 0600 on the opened file itself."""
    fd = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        os.fchmod(fd, 0o600)
    except OSError:
        pass
    return os.fdopen(fd, "a", encoding="utf-8")


def read_json(path, default=None):
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return default
