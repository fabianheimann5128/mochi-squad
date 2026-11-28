#!/usr/bin/python3
"""Mochi's pulse: every few minutes a cheap look at what changed, and only when something did, the coordinator.

  pulse.py          one beat (launchd starts it every 15 minutes, also when the app is closed)
  pulse.py --now    one beat outside the quiet hours and the daily limit (a test from the app)

A beat costs nothing as long as nothing happens: the signals are gathered here without a model. Only new signals
wake the coordinator, which looks at them and either stays silent or makes at most three suggestions. It only
looks; doing anything is left to the user's "Do it" on the Mac or the iPhone. The app reads suggestions.jsonl.

Files in the app's data folder:
  pulse.json             set up by the app: project, coordinator, team, quiet hours, daily limit
  pulse-signals.json     written by the app while it runs: questions waiting long, agents busy for a long time
  pulse-state.json       this script's memory: signals already handled, suggestions made today
  suggestion-answers.json  the user's answers; "no" makes similar suggestions rarer
  suggestions.jsonl      the suggestions, one per line
  pulse-runs.jsonl       one line per beat, for checking what the pulse did
"""
import datetime
import hashlib
import json
import os
import subprocess
import sys
import uuid
from pathlib import Path

import common
import limits
import routine
from common import t

MAX_SUGGESTIONS = 3
USAGE_STOP = 80.0
SEEN_DAYS = 14
DECLINED_SHOWN = 15
# Each look costs usage: at most this many a day, however much changes.
MAX_LOOKS = 12


def utcnow():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp(moment):
    return moment.strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_stamp(text):
    try:
        return datetime.datetime.strptime(str(text), "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=datetime.timezone.utc)
    except ValueError:
        return None


def write_json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_name("." + path.name + "." + str(os.getpid()))
    temp.write_text(json.dumps(value, ensure_ascii=False), encoding="utf-8")
    os.replace(temp, path)


def append_line(path, record):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "a", encoding="utf-8") as log:
        log.write(json.dumps(record, ensure_ascii=False) + "\n")


def signal(ident, kind, text):
    return {"id": str(ident)[:200], "kind": kind, "text": str(text).strip()[:500]}


# MARK: Signals, all without a model

def failed_runs(data, since, project):
    """Routine runs of the project that failed after `since` (a skipped run is no failure)."""
    found = []
    try:
        lines = (Path(data) / "routine-runs.jsonl").read_text(encoding="utf-8", errors="replace").splitlines()[-400:]
    except OSError:
        return found
    for line in lines:
        try:
            run = json.loads(line)
        except ValueError:
            continue
        if not isinstance(run, dict) or run.get("project") != project or run.get("code") in (0, 75, None):
            continue
        end = parse_stamp(run.get("end") or run.get("start"))
        if end is None or (since and end <= since):
            continue
        output = " ".join(str(run.get("output") or "").split())[-240:]
        found.append(signal("run:" + str(run.get("run") or run.get("start")), "failed-routine",
                            t(f"The routine of {run.get('name') or '?'} failed (code {run.get('code')}): {output}",
                              f"Die Routine von {run.get('name') or '?'} ist fehlgeschlagen (Code {run.get('code')}): {output}")))
    return found


def app_signals(data):
    """What the app noticed while it ran: questions that wait long, agents that work for a long time."""
    raw = common.read_json(Path(data) / "pulse-signals.json", [])
    if not isinstance(raw, list):
        return []
    found = []
    for item in raw[:20]:
        if isinstance(item, dict) and isinstance(item.get("id"), str) and isinstance(item.get("text"), str):
            found.append(signal("app:" + item["id"], str(item.get("kind") or "app")[:40], item["text"]))
    return found


def git(project, *args):
    try:
        result = subprocess.run(["/usr/bin/git", "-C", project, *args], capture_output=True, text=True, timeout=20,
                                env=common.clean_child_env())
    except (OSError, subprocess.TimeoutExpired):
        return None
    return result.stdout if result.returncode == 0 else None


def project_changes(project):
    """New commits and the set of changed files in the project, each as its own signal (git only)."""
    found = []
    head = (git(project, "rev-parse", "HEAD") or "").strip()
    if head:
        subject = (git(project, "log", "-1", "--format=%s") or "").strip()[:160]
        found.append(signal("head:" + head, "commit", t(f"Newest commit in the project: “{subject}”",
                                                        f"Neuester Commit im Projekt: „{subject}“")))
    status = git(project, "status", "--porcelain")
    if status:
        files = [line[3:] for line in status.splitlines() if len(line) > 3]
        digest = hashlib.sha256(status.encode("utf-8", "surrogateescape")).hexdigest()[:16]
        shown = ", ".join(files[:8]) + (" …" if len(files) > 8 else "")
        found.append(signal("dirty:" + digest, "changes", t(f"{len(files)} files changed and not committed: {shown}",
                                                            f"{len(files)} Dateien geändert und nicht committet: {shown}")))
    return found


def gather(config, data, since):
    project = str(config.get("project") or "")
    signals = failed_runs(data, since, project) + app_signals(data)
    if project and Path(project).is_dir():
        signals += project_changes(project)
    return signals


# MARK: Gates

def quiet_now(config, now_local):
    """Inside the quiet hours (by default 22:00 to 07:00)."""
    start, end = config.get("quietFrom", 22), config.get("quietTo", 7)
    if not all(isinstance(x, int) and 0 <= x <= 23 for x in (start, end)) or start == end:
        return False
    hour = now_local.hour
    return start <= hour < end if start < end else hour >= start or hour < end


def usage_high(provider, account="", data=None):
    """True if a usage window of the coordinator's subscription is at 80 % or more."""
    ident = "claude" if provider != "codex" else ("codex:" + account if account else "codex")
    for entry in limits.collect(data):
        if entry.get("id") != ident:
            continue
        for window in (entry.get("five"), entry.get("week")):
            if isinstance(window, dict) and float(window.get("percent") or 0) >= USAGE_STOP:
                return True
    return False


def fresh(signals, seen):
    return [s for s in signals if s["id"] not in seen]


# MARK: The coordinator's look

def declined(data):
    """The latest suggestions the user said no to."""
    answers = common.read_json(Path(data) / "suggestion-answers.json", {})
    if not isinstance(answers, dict):
        return []
    noes = [a for a in answers.values() if isinstance(a, dict) and a.get("answer") == "no" and isinstance(a.get("text"), str)]
    noes.sort(key=lambda a: str(a.get("time") or ""))
    return [a["text"][:200] for a in noes[-DECLINED_SHOWN:]]


def pulse_task(config, signals, refused, owner):
    team = [m for m in config.get("team") or [] if isinstance(m, dict) and m.get("name")]
    lines = [f"You are looking after {owner}'s project on your own. Nobody asked you anything: this is a regular look at "
             "what changed. You only look, you change nothing and start nothing.",
             "What changed since your last look:\n" + "\n".join(f"- [{s['kind']}] {s['text']}" for s in signals)]
    if team:
        lines.append("Your team: " + "; ".join(f"{m['name']} ({m.get('job') or 'agent'})" for m in team))
    if refused:
        lines.append(f"{owner} said no to these earlier suggestions. Do not suggest them or anything like them again:\n"
                     + "\n".join(f"- {r}" for r in refused))
    lines.append(
        f"Decide whether something here is worth {owner}'s attention: a problem to fix, work that was left half done, "
        f"a clear next step. Most of the time nothing is. Only suggest what {owner} would be glad to hear about.\n"
        f"If nothing is worth it, answer with exactly {routine.NOTHING_NEW}.\n"
        f"Otherwise answer with only a JSON array of at most {MAX_SUGGESTIONS} suggestions, each "
        '{"text": "one or two short sentences to ' + owner + ', ending with the question whether to do it", '
        '"agent": "the team member who should do it, or your own name", '
        '"task": "the complete task that person gets if ' + owner + ' says yes"}. '
        f"Write text and task in the language {owner} uses (language code: {config.get('language') or 'en'}).")
    return "\n\n".join(lines)


def parse_suggestions(output, config):
    """The suggestions in the coordinator's answer: a JSON array, checked and cut to size. [] for anything else."""
    text = str(output or "").strip()
    if routine.silent(text):
        return []
    start, end = text.find("["), text.rfind("]")
    if start < 0 or end <= start:
        return []
    try:
        raw = json.loads(text[start:end + 1])
    except ValueError:
        return []
    if not isinstance(raw, list):
        return []
    coordinator = config.get("agent") or {}
    team = {str(m.get("name")).lower(): m for m in config.get("team") or [] if isinstance(m, dict) and m.get("name")}
    result = []
    for item in raw:
        if not isinstance(item, dict) or not isinstance(item.get("text"), str) or not isinstance(item.get("task"), str):
            continue
        words, task = " ".join(item["text"].split())[:400], item["task"].strip()[:2000]
        if not words or not task:
            continue
        member = team.get(str(item.get("agent") or "").strip().lstrip("@").lower())
        who = member or {"id": coordinator.get("id"), "name": coordinator.get("name")}
        result.append({"text": words, "task": task, "agent": str(who.get("id") or ""), "agentName": str(who.get("name") or "")})
        if len(result) == MAX_SUGGESTIONS:
            break
    return result


def look(config, signals, data, owner):
    """Wakes the coordinator with the signals. (exit code, suggestions)."""
    agent = dict(config.get("agent") or {})
    # On a pulse the coordinator only looks: no writing, whatever rights it has in the app.
    agent.update(canEdit=False)
    fake = {"provider": config.get("provider"), "project": config.get("project"), "agent": agent, "quiet": False,
            "task": pulse_task(config, signals, declined(data), owner or "the user")}
    spec = routine.build_spec(fake, owner, str(uuid.uuid4()), common.language())
    binary = common.find_client(spec["provider"])
    if not binary:
        return 127, []
    code, output, _ = routine.execute(spec, binary)
    return code, parse_suggestions(output, config) if code == 0 else []


# MARK: One beat

def beat(data=None, manual=False, now=None, looker=None, usage=None):
    """One look. Returns the record written to pulse-runs.jsonl."""
    data = Path(data or common.DATA)
    now = now or utcnow()
    config = common.read_json(data / "pulse.json", None)
    record = {"time": stamp(now), "manual": manual}
    if not isinstance(config, dict) or config.get("enabled") is not True or not config.get("project"):
        record["skipped"] = "off"
        return record
    state = common.read_json(data / "pulse-state.json", {})
    state = state if isinstance(state, dict) else {}
    seen = state.get("seen") if isinstance(state.get("seen"), dict) else {}
    last = parse_stamp(state.get("last"))
    first = last is None
    signals = gather(config, data, last)
    new = fresh(signals, seen)
    record["signals"] = len(new)
    today = now.astimezone().date().isoformat()
    made = state.get("made", 0) if state.get("day") == today else 0
    looks = state.get("looks", 0) if state.get("day") == today else 0
    limit = config.get("maxPerDay") if isinstance(config.get("maxPerDay"), int) else MAX_SUGGESTIONS
    skip = None
    if first:
        # The first beat only notes what is there: the pulse reports changes, not the state it found.
        skip = "first"
    elif not new:
        skip = "nothing"
    elif not manual and quiet_now(config, now.astimezone()):
        skip = "quiet"
    elif not manual and (made >= limit or looks >= MAX_LOOKS):
        skip = "limit"
    elif (usage or usage_high)(str(config.get("provider") or "claude"), str((config.get("agent") or {}).get("account") or ""), data):
        skip = "usage"
    if skip in ("quiet", "limit", "usage"):
        # Kept for later: the state stays as it is, so these signals are looked at once the gate opens.
        record["skipped"] = skip
        return record
    if skip is None:
        code, suggestions = (looker or look)(config, new, data, str(config.get("owner") or ""))
        record.update(code=code, suggestions=len(suggestions))
        looks += 1
        room = max(0, limit - made) if not manual else MAX_SUGGESTIONS
        for item in suggestions[:room]:
            append_line(data / "suggestions.jsonl", dict(item, id="idea-" + uuid.uuid4().hex[:12], time=stamp(now),
                                                         project=config.get("project"), signals=[s["id"] for s in new]))
            made += 1
    else:
        record["skipped"] = skip
    keep = now - datetime.timedelta(days=SEEN_DAYS)
    seen = {k: v for k, v in seen.items() if (parse_stamp(v) or now) > keep}
    seen.update({s["id"]: stamp(now) for s in signals})
    write_json(data / "pulse-state.json", {"last": stamp(now), "seen": seen, "day": today, "made": made, "looks": looks})
    return record


def main(argv):
    lock = routine.single_run("pulse")
    if lock is None:
        return
    try:
        record = beat(manual="--now" in argv)
    except Exception as error:  # noqa: BLE001 – a beat that failed is noted, the next one tries again
        record = {"time": stamp(utcnow()), "error": str(error)[:300]}
    finally:
        lock.close()
    append_line(common.DATA / "pulse-runs.jsonl", record)


if __name__ == "__main__":
    main(sys.argv[1:])
