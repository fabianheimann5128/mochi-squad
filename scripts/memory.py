"""Mochi Memory: what the agents remember, as plain Markdown notes that Obsidian can open.

The folder holds one note about the user ("mochi: profile" in its properties) and one note per project
("mochi: project" and "project: <path>"). Every list line ("- ", "* " or "+ ") below the properties is an entry; the app
adds them as "- <text> · <agent> · <date> %%mochi:1 …%%" (the comment says who saved it and with which rights, see
parse_mark), the user may write them any way. The app writes; agents read what the
launcher puts into their briefing and ask the app to remember more through their post tool.
"""
import hashlib
import os
import re
import stat
from pathlib import Path

import common

DEFAULT_FOLDER = "Mochi Memory"
ENTRY = re.compile(r"^\s*[-*+]\s+(?!\[\[)(.+?)\s*$")
DAY = re.compile(r"^\d{4}-\d{2}-\d{2}$")
MARK = "%%mochi"
MARK_PREFIX = "%%mochi:1"
UUID_TEXT = re.compile(r"^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$")
HEX16 = re.compile(r"^[0-9a-fA-F]{16}$")
MAX_LINES = 60
MAX_CHARS = 6000
MAX_ENTRY = 400
MAX_NOTE = 512 * 1024

# What looks like a password, key or token: the same rules as the app's (Core/Memory.swift, SecretFilter); both must
# stay alike. Only the secret part of a line counts: file paths, web addresses and long names made of words are no
# secrets. Lines with a secret never reach a briefing.
_BETWEEN = (r"(?:\s+(?:für|fuer|fürs|von|vom|bei|beim|zu|zum|zur|des|der|die|das|dem|den|im|in|for|of|at|on|to|from|auf)"
            r"(?:\s+[^\s:=]+){0,3}?)?")
_ORDINARY = ("zu|nicht|not|too|falsch|wrong|abgelaufen|expired|korrekt|correct|richtig|geändert|changed|gespeichert|stored|saved"
             "|sicher|safe|secure|unsicher|insecure|weak|schwach|stark|strong|neu|new|leer|empty|jetzt|now|noch|still|a|an|the|ein|eine|einen"
             "|der|die|das|dein|deine|mein|meine|my|your|da|there|hier|here|bekannt|unbekannt|vergessen|forgotten|ungültig|invalid|gültig|valid"
             "|required|erforderlich|nötig|needed|im|in|on|auf|siehe|see|bitte|please|steht|liegt|und|and|oder|or|per|via|wie|like"
             "|zurückgesetzt|reset|gesperrt|locked|geheim|secret|privat|private|is|ist|was|war|nur|only|immer|always|also|auch|wird|will"
             "|muss|must|should|soll|sollte|kann|can|ändern|change|vergeben|set|gesetzt|missing|fehlt|unknown|unklar|unclear|optional|gleich|same")
_VALUE = r"(?![‹·*_])(?!(?:" + _ORDINARY + r")(?!\w))(\S+)"
SECRET_VALUES = [re.compile(p) for p in (
    r"(?i)\b(?:password|passwort|kennwort|passwd|pwd|pw|pin(?:-?code)?|api[_ -]?key|secret|geheimnis|token|zugangsdaten|zugangscode)\b[*_]*"
    + _BETWEEN + r"[*_]*\s*[:=][\s*_]*" + _VALUE,
    r"(?i)\b(?:password|passwort|kennwort|passwd|pin(?:-?code)?|api[_ -]?key|token|zugangscode)\b[*_]*"
    + _BETWEEN + r"\s+(?:is|ist|lautet|heißt|heisst|was|war)(?:\s*[:=]|\s)[\s*_]*" + _VALUE)]
SECRET_FORMATS = [re.compile(p) for p in (
    r"-----BEGIN [A-Z ]*(?:PRIVATE KEY|CERTIFICATE)-----",
    r"\bgh[pousr]_[A-Za-z0-9]{20,}", r"\bgithub_pat_[A-Za-z0-9_]{20,}", r"\bAKIA[0-9A-Z]{16}\b",
    r"\bxox[abposr]-[A-Za-z0-9-]{10,}", r"\bAIza[0-9A-Za-z_-]{30,}", r"\b\d{8,10}:AA[A-Za-z0-9_-]{30,}",
    r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}",
    r"\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}")]
# Keys like "sk-ant-…" outside paths and addresses, unless made of words; long runs only when they look random.
SECRET_KEYS = re.compile(r"\b(?:sk|pk|rk)-[A-Za-z0-9_-]{16,}")
SECRET_RUNS = re.compile(r"[A-Za-z0-9+/=_-]{40,}")
_PIECE = re.compile(r"[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+|[0-9]+")
_WORD = re.compile(r"(?:[A-Z]?[a-z]+|[A-Z]+|[0-9]+)")
_ALNUM = re.compile(r"[A-Za-z0-9]+")
_HEX = re.compile(r"[0-9A-Fa-f]{32,}")


def _in_address(text, start, end):
    """Part of a web address or a file path: the whole word around the run tells."""
    while start > 0 and not text[start - 1].isspace():
        start -= 1
    while end < len(text) and not text[end].isspace():
        end += 1
    word = text[start:end]
    if "://" in word:
        return True
    bare = word.lstrip("([{<\"'`*„“‚‘«»")
    return bare.startswith(("/", "~/", "./", "../")) or bare.lower().startswith("www.")


def made_of_words(run):
    """Four or more parts (between "/", "_", "-", …), at least half of them words or numbers: a name or a path."""
    parts = _ALNUM.findall(run)
    words = [part for part in parts if len(part) >= 2 and _WORD.fullmatch(part)]
    return len(parts) >= 4 and len(words) * 2 >= len(parts)


def looks_random(run):
    """Long hex, or letters and digits (or both cases) mixed in short pieces, not words."""
    if made_of_words(run):
        return False
    parts = _ALNUM.findall(run)
    letters = sum(c.isascii() and c.isalpha() for c in run)
    digits = sum(c.isascii() and c.isdigit() for c in run)
    if _HEX.fullmatch(run) and letters and digits:
        return True
    upper = any("A" <= c <= "Z" for c in run)
    lower = any("a" <= c <= "z" for c in run)
    if not ((upper and lower) or (letters and digits)):
        return False
    pieces = sum(len(_PIECE.findall(part)) for part in parts)
    return pieces > 0 and (letters + digits) / pieces < 3.5


def secret_spans(text):
    """The secret parts of a text as (start, end), in order, overlapping ones joined."""
    found = []
    for pattern in SECRET_VALUES:
        found += [m.span(1) for m in pattern.finditer(text)]
    for pattern in SECRET_FORMATS:
        found += [m.span() for m in pattern.finditer(text)]
    for pattern, test in ((SECRET_KEYS, lambda run: not made_of_words(run)), (SECRET_RUNS, looks_random)):
        found += [m.span() for m in pattern.finditer(text)
                  if not _in_address(text, m.start(), m.end()) and test(m.group())]
    merged = []
    for start, end in sorted(span for span in found if span[1] > span[0]):
        if merged and start <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], end))
        else:
            merged.append((start, end))
    return merged


def looks_secret(text):
    return bool(secret_spans(text))


def folder(settings=None, home=None):
    """The memory folder: the one chosen in Settings, otherwise ~/Mochi Memory."""
    settings = settings if isinstance(settings, dict) else common.read_json(common.DATA / "settings.json", {}) or {}
    chosen = settings.get("memoryFolder")
    if isinstance(chosen, str) and chosen.startswith("/"):
        return Path(chosen)
    return Path(home or common.HOME) / DEFAULT_FOLDER


def usable_vault(vault, home=None):
    """A real vault folder (a folder ".obsidian" in it), and not the home folder or anything above it: that would
    hand far too much to agents that may read the notes. The same rule as Obsidian.usable in the app."""
    vault = Path(os.path.realpath(vault))
    home = Path(os.path.realpath(home or common.HOME))
    return (vault / ".obsidian").is_dir() and vault != home and vault not in home.parents


def vault_of(path, home=None):
    """The vault a folder lies in, by its canonical path, or None (as Obsidian.vault(containing:) in the app). The
    nearest folder with ".obsidian" decides; if that one is not usable, there is none."""
    path = Path(os.path.realpath(path))
    for candidate in (path, *path.parents):
        if (candidate / ".obsidian").is_dir():
            return str(candidate) if usable_vault(candidate, home) else None
    return None


def connected_vault(settings=None, home=None):
    """The vault Mochi Memory lies in: the one the switch "Agents may read my other notes" is about. Its paths,
    canonical first, then the way the settings reach it if that differs (a link): rules name both."""
    settings = settings if isinstance(settings, dict) else common.read_json(common.DATA / "settings.json", {}) or {}
    memory_folder = folder(settings, home)
    vault = vault_of(memory_folder, home)
    if not vault:
        return []
    forms = [vault]
    for candidate in (memory_folder, *memory_folder.parents):
        if os.path.realpath(candidate) == vault:
            if str(candidate) != vault:
                forms.append(str(candidate))
            break
    return forms


def readable_vault(settings=None, home=None):
    """The vault whose other notes agents may read, if the user allowed it (settings "obsidianNotes"). Checked here
    again, whatever the settings say: only the usable vault Mochi Memory lies in counts."""
    settings = settings if isinstance(settings, dict) else common.read_json(common.DATA / "settings.json", {}) or {}
    chosen = settings.get("obsidianNotes")
    if not isinstance(chosen, str) or not chosen.startswith("/"):
        return None
    vault = connected_vault(settings, home)
    return vault[0] if vault and os.path.realpath(chosen) == vault[0] else None


def unquoted(raw):
    """A property value: one pair of outer quotes removed, the escapes the app writes undone (as in Core/Memory.swift)."""
    value = raw.strip()
    if len(value) < 2 or value[0] != value[-1] or value[0] not in "\"'":
        return value
    inner = value[1:-1]
    if value[0] == "'":
        return inner.replace("''", "'")
    out, i = [], 0
    simple = {"n": "\n", "r": "\r", "t": "\t", "0": "\0"}
    while i < len(inner):
        char = inner[i]
        if char != "\\" or i + 1 == len(inner):
            out.append(char)
            i += 1
            continue
        code = inner[i + 1]
        if code in simple:
            out.append(simple[code])
            i += 2
        elif code in "ux":
            width = 4 if code == "u" else 2
            digits = inner[i + 2:i + 2 + width]
            try:
                out.append(chr(int(digits, 16)) if len(digits) == width else digits)
            except ValueError:
                out.append(digits)
            i += 2 + width
        else:
            out.append(code)
            i += 2
    return "".join(out)


def project_key(path):
    """The short, stable key of a project folder: the same as MemorySource.key in the app."""
    return hashlib.sha256(os.path.realpath(str(path)).encode("utf-8")).hexdigest()[:16]


def parse_mark(text):
    """The app's marker as a dict, or None when it is not exactly in the app's form."""
    if not (text.startswith(MARK_PREFIX + " ") and text.endswith("%%")) or len(text) <= len(MARK_PREFIX) + 3:
        return None
    mark, seen = {"user": False, "agent": None, "reach": "", "from": None, "ok": False}, set()
    for token in text[len(MARK_PREFIX) + 1:-2].split(" "):
        key, _, value = token.partition("=")
        if not token or key in seen:
            return None
        seen.add(key)
        if token in ("user", "ok"):
            mark[token] = True
        elif key == "agent" and UUID_TEXT.match(value):
            mark["agent"] = value.upper()
        elif key == "reach" and (value == "-" or (value and len(set(value)) == len(value) and set(value) <= set("fcx"))):
            mark["reach"] = "" if value == "-" else value
        elif key == "from" and HEX16.match(value):
            mark["from"] = value.lower()
        else:
            return None
    if mark["user"] == (mark["agent"] is not None) or (mark["agent"] and "reach" not in seen):
        return None
    return mark


def parse_entry(body):
    """(text, author, mark, broken) of one list line's text, the same way the app reads it."""
    mark, broken = None, False
    if body.endswith("%%") and MARK in body:
        start = body.rindex(MARK)
        mark = parse_mark(body[start:])
        broken = mark is None
        body = body[:start].strip()
    if not body or body.startswith("[["):
        return None
    parts = body.split(" · ")
    if len(parts) >= 3 and DAY.match(parts[-1]):
        author = parts[-2].strip()
        return (" · ".join(parts[:-2]), author or None, mark, broken or not author)
    return (body, None, mark, broken)


def split(text):
    """(properties, body lines) of a note; the body starts after the closing "---"."""
    lines = text.replace("\r\n", "\n").split("\n")
    if not lines or lines[0].strip() != "---":
        return {}, lines
    props = {}
    for index, line in enumerate(lines[1:], start=1):
        if line.strip() == "---":
            return props, lines[index + 1:]
        key, colon, value = line.partition(":")
        if colon and key.strip() and not line.startswith((" ", "\t", "-")):
            props[key.strip().lower()] = unquoted(value)
    return {}, lines


def properties(text):
    return split(text)[0]


def entries(text):
    """The entries of a note, below the properties only, as dicts: text, author, mark (the app's marker or None)
    and broken (a marker or byline the app did not write in its form)."""
    found = []
    for line in split(text)[1]:
        match = ENTRY.match(line)
        parsed = parse_entry(match.group(1).strip()) if match else None
        if parsed and parsed[0]:
            found.append({"text": parsed[0], "author": parsed[1], "mark": parsed[2], "broken": parsed[3]})
    return found


def by_user(entry):
    """The user's own: typed in the app, or written by hand without a byline or marker."""
    mark = entry.get("mark")
    return bool(mark and mark["user"]) or (mark is None and not entry.get("broken") and entry.get("author") is None)


def may_get(entry, reach, project, profile):
    """Whether an agent whose session can do `reach` (letters f, c, x) in `project` may get this entry.

    The user's own entries and the ones the user confirmed reach everyone. An agent's entry reaches an agent only
    if its author could do at least as much (so a restricted agent cannot steer a privileged one), and, for facts
    about the user, only agents of the author's own project. Entries of unknown origin are treated like the most
    restricted agent's of no project.
    """
    if by_user(entry):
        return True
    mark = entry.get("mark") or {}
    if mark.get("ok"):
        return True
    if not set(reach) <= set(mark.get("reach", "")):
        return False
    return not profile or mark.get("from") == project_key(project)


def read_note(path):
    """The text of a note, or None. Only a plain file is read, never through a link and never more than MAX_NOTE."""
    try:
        handle = os.open(str(path), os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    except OSError:
        return None
    try:
        info = os.fstat(handle)
        if not stat.S_ISREG(info.st_mode) or info.st_size > MAX_NOTE:
            return None
        data = os.read(handle, MAX_NOTE + 1)
    except OSError:
        return None
    finally:
        os.close(handle)
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return None


# The vault's layout (the app's VaultLayout writes the same names): what each folder is for, in English and German. A
# new memory gets the names of the interface language; one that has its folders keeps them, in either language.
INBOX = ("00 Inbox", "00 Eingang")
DAILY = ("01 Daily notes", "01 Tagesnotizen")
SQUADS = "02 Squads"
PROCESSES = ("03 Processes", "03 Abläufe")
ARCHIVE = ("09 Archive", "09 Archiv")
MAX_NOTES = 5000


def _is_folder(path):
    try:
        return stat.S_ISDIR(os.lstat(path).st_mode)
    except OSError:
        return False


def layout_name(root, names):
    """The name of a layout folder (english, german) in this vault: the one that is there, else the one the vault's
    other folders use, else the one of the interface language."""
    root = Path(root)
    english, german = names
    if _is_folder(root / german):
        return german
    if _is_folder(root / english):
        return english
    pairs = (INBOX, DAILY, PROCESSES, ARCHIVE)
    if any(_is_folder(root / pair[1]) for pair in pairs):
        return german
    if any(_is_folder(root / pair[0]) for pair in pairs):
        return english
    return german if common.language() == "de" else english


def vault_notes(root):
    """Every note in the vault, in subfolders too: not in hidden folders (.obsidian, .trash) nor in the archive, links
    not followed, at most MAX_NOTES."""
    root = Path(root)
    found = []
    if not root.is_dir():
        return found
    for folder, dirs, files in os.walk(root, followlinks=False):
        dirs[:] = sorted(d for d in dirs if not d.startswith(".") and not (Path(folder) == root and d in ARCHIVE))
        for name in sorted(files):
            if name.endswith(".md") and not name.startswith("."):
                found.append(Path(folder) / name)
                if len(found) >= MAX_NOTES:
                    return found
    return found


def notes(root):
    """(profile entries, {project path: entries}) of all notes in the vault."""
    profile, projects = [], {}
    root = Path(root)
    if not root.is_dir():
        return profile, projects
    for note in vault_notes(root):
        text = read_note(note)
        if text is None:
            continue
        props = properties(text)
        if props.get("mochi") == "profile":
            profile += entries(text)
        elif props.get("mochi") == "project" and props.get("project"):
            projects.setdefault(props["project"], []).extend(entries(text))
    return profile, projects


def plain(text, author):
    return text


def clip(items, render=plain):
    """The newest entries that fit: at most MAX_LINES, MAX_CHARS in all as the briefing shows them (rendered,
    with "- " and the line break), each fact at most MAX_ENTRY characters. Chosen from the newest backwards, shown
    oldest first. Lines that look like secrets are left out. Returns the rendered lines."""
    kept, size = [], 0
    for entry in reversed(items):
        text, author = entry["text"], entry.get("author")
        if looks_secret(text):
            continue
        if len(text) > MAX_ENTRY:
            text = text[:MAX_ENTRY - 1].rstrip() + "…"
        line = render(text, author)
        if len(kept) >= MAX_LINES or size + len(line) + 3 > MAX_CHARS:
            break
        kept.append(line)
        size += len(line) + 3
    return list(reversed(kept))


DOCS_FOLDER = "Unterlagen"
DOC_CHARS = 12000
DOCS_CHARS = 40000


def documents(root):
    """(profile documents, {project path: documents}) under "<memory>/Unterlagen/*/": notes the app wrote from files the
    user dropped in (properties "mochi: document", "source", "project" for a squad). Each document is {"name", "text"}."""
    profile, projects = [], {}
    base = Path(root) / DOCS_FOLDER
    if not base.is_dir() or base.is_symlink():
        return profile, projects
    for topic in sorted(base.iterdir()):
        if topic.is_symlink() or not topic.is_dir():
            continue
        for note in sorted(topic.glob("*.md")):
            text = read_note(note)
            if text is None:
                continue
            props = properties(text)
            if props.get("mochi") != "document":
                continue
            _, body = split(text)
            doc = {"name": props.get("source") or note.stem, "text": "\n".join(body).strip()}
            if props.get("project"):
                projects.setdefault(props["project"], []).append(doc)
            else:
                profile.append(doc)
    return profile, projects


def clip_documents(docs, budget=DOCS_CHARS, each=DOC_CHARS):
    """What of the documents fits into a briefing: each at most `each` characters, all together `budget`. Lines that
    look like secrets are left out. Returns [{"name", "text", "cut"}]."""
    kept = []
    for doc in docs:
        if budget <= 200:
            break
        lines = [line for line in doc["text"].splitlines() if not looks_secret(line)]
        text = "\n".join(lines).strip()
        room = min(each, budget)
        cut = len(text) > room
        text = text[:room].rstrip()
        if not text:
            continue
        kept.append({"name": doc["name"][:120], "text": text, "cut": cut})
        budget -= len(text)
    return kept


def documents_for(project, settings=None, home=None):
    """The user's own documents first, then this project's, within the briefing's budget."""
    profile, projects = documents(folder(settings, home))
    try:
        key = str(Path(project).resolve())
    except OSError:
        key = str(project)
    own = projects.get(str(project)) or projects.get(key) or []
    return clip_documents(profile + own)


def vault_paths(project, settings=None, home=None, today=None):
    """Where an agent of `project` finds its way in the vault, relative to the vault: the note about the user, the squad's
    overview note (its project note, wherever it lies; else where the app will put it), today's daily note and the
    folder of processes."""
    import datetime
    root = folder(settings, home)
    profile, overview = None, None
    try:
        key = str(Path(project).resolve())
    except OSError:
        key = str(project)
    for note in vault_notes(root):
        text = read_note(note)
        if text is None:
            continue
        props = properties(text)
        relative = str(note.relative_to(root))
        if props.get("mochi") == "profile" and profile is None:
            profile = relative
        elif props.get("mochi") == "project" and props.get("project") in (str(project), key) and overview is None:
            overview = relative
    name = Path(project).name or "Squad"
    day = today or datetime.date.today()
    return {
        "root": str(root),
        "profile": profile,
        "overview": overview or f"{SQUADS}/{name}/{name}.md",
        "daily": f"{layout_name(root, DAILY)}/{day:%Y-%m}/{day:%Y-%m-%d}.md",
        "processes": layout_name(root, PROCESSES),
    }


def inside_locked_vault(settings=None, home=None):
    """True when the memory lies in an Obsidian vault whose other notes agents may not read: a rule that locks the vault
    would lock the memory too (deny rules win), so agents keep the old way through the app there."""
    return bool(connected_vault(settings, home)) and not readable_vault(settings, home)


def for_project(project, settings=None, home=None, reach="", render=plain):
    """What an agent in `project` whose session can do `reach` should know: (folder, lines about the user, lines
    about the project), each list within the briefing's budget."""
    root = folder(settings, home)
    profile, projects = notes(root)
    try:
        key = str(Path(project).resolve())
    except OSError:
        key = str(project)
    own = projects.get(str(project)) or projects.get(key) or []
    profile = [entry for entry in profile if may_get(entry, reach, project, True)]
    own = [entry for entry in own if may_get(entry, reach, project, False)]
    return root, clip(profile, render), clip(own, render)
