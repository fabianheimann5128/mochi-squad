"""Parse times of history.py for large synthetic journals (about 50 MB each, Claude Code and Codex). Synthetic data
only; prints one JSON line per measurement. Usage: bench_history.py <folder for the journals>"""
import json
import os
import statistics
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import history  # noqa: E402

TARGET = 50 * 1024 * 1024


def claude_rows():
    n = 0
    while True:
        n += 1
        yield {"type": "user", "timestamp": "2026-11-30T08:00:00Z", "message": {"content": f"Bitte prüfe Abschnitt {n} und schreib `bericht-{n}.md`."}}
        yield {"type": "assistant", "timestamp": "2026-11-30T08:00:01Z", "message": {"model": "claude-x", "content": [
            {"type": "thinking", "thinking": "**Plan** lesen, dann schreiben"},
            {"type": "tool_use", "name": "Read", "input": {"file_path": f"/Users/x/Squad/kapitel-{n}.md"}},
        ], "usage": {"input_tokens": 1200, "cache_read_input_tokens": 9000, "output_tokens": 300}}}
        yield {"type": "assistant", "timestamp": "2026-11-30T08:00:02Z", "message": {"model": "claude-x", "content": [
            {"type": "text", "text": ("Erledigt. " + "Lorem ipsum dolor sit amet. " * 20)}]}}


def codex_rows():
    n = 0
    while True:
        n += 1
        yield {"type": "event_msg", "timestamp": "2026-11-30T08:00:00Z", "payload": {"type": "user_message", "message": f"Aufgabe {n}"}}
        yield {"type": "event_msg", "timestamp": "2026-11-30T08:00:01Z", "payload": {"type": "item_completed", "item": {
            "type": "CommandExecution", "command": ["bash", "-lc", f"cat kapitel-{n}.md"], "parsed_cmd": [{"type": "read", "path": f"kapitel-{n}.md"}]}}}
        yield {"type": "event_msg", "timestamp": "2026-11-30T08:00:02Z", "payload": {"type": "agent_message", "message": "Fertig. " + "Lorem ipsum. " * 40}}
        yield {"type": "event_msg", "timestamp": "2026-11-30T08:00:03Z", "payload": {"type": "token_count", "info": {"total_token_usage": {"input_tokens": 1000}}}}


def write(path, rows):
    if path.exists() and path.stat().st_size >= TARGET:
        return
    with path.open("w") as f:
        size = 0
        for row in rows:
            line = json.dumps(row, ensure_ascii=False) + "\n"
            f.write(line)
            size += len(line.encode())
            if size >= TARGET:
                break


def timed(fn, repeat=5):
    times = []
    for _ in range(repeat):
        start = time.perf_counter()
        fn()
        times.append((time.perf_counter() - start) * 1000)
    return round(statistics.median(times), 1)


def report(name, ms, **extra):
    print(json.dumps(dict(bench="history." + name, ms=ms, **extra)), flush=True)


def main(folder):
    folder = Path(folder)
    claude = folder / ".claude" / "projects" / "-bench" / "00000000-0000-0000-0000-000000000000.jsonl"
    codex = folder / ".codex" / "sessions" / "rollout-bench.jsonl"
    for path in (claude, codex):
        path.parent.mkdir(parents=True, exist_ok=True)
    write(claude, claude_rows())
    write(codex, codex_rows())
    for provider, path in (("claude", claude), ("codex", codex)):
        mb = round(path.stat().st_size / 1024 / 1024, 1)
        size = path.stat().st_size
        report(f"{provider}.first_page", timed(lambda: history.read(str(path), provider, 0, 40)), mb=mb)
        report(f"{provider}.append_100kb", timed(lambda: history.read(str(path), provider, size - 100_000, 4000)), mb=mb)
        report(f"{provider}.whole_file", timed(lambda: history.read(str(path), provider, 1, 4000), repeat=2), mb=mb)
        report(f"{provider}.activity", timed(lambda: history.activity(str(path), provider)), mb=mb)
        # The way the app calls it: a new interpreter per read (history.py read …), here on the last 100 KB.
        env = dict(os.environ, HOME=str(folder))
        command = ["/usr/bin/python3", "-B", str(ROOT / "scripts" / "history.py"), "read", str(path), provider, str(size - 100_000), "4000"]
        report(f"{provider}.cli_append", timed(lambda: subprocess.run(command, env=env, capture_output=True, check=True)), mb=mb)
        # The same read through the helper that stays running (history.py serve), as the app does now.
        server = subprocess.Popen(["/usr/bin/python3", "-B", str(ROOT / "scripts" / "history.py"), "serve"], env=env,
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        request = json.dumps({"args": command[3:]}) + "\n"

        def ask():
            server.stdin.write(request)
            server.stdin.flush()
            assert server.stdout.readline().startswith("OK ")
        ask()
        report(f"{provider}.served_append", timed(ask, repeat=20), mb=mb)
        server.stdin.close()
        server.wait()


if __name__ == "__main__":
    main(sys.argv[1])
