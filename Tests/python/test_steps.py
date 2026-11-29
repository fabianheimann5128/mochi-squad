import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import history  # noqa: E402

FIXTURES = Path(__file__).resolve().parent / "fixtures"


def labels(steps):
    return [(s["kind"], s["tool"], s["detail"]) for s in steps]


class StepTests(unittest.TestCase):
    """The live steps of a turn ("Working …" in the chat), read from both clients' histories."""

    def test_claude_steps_follow_the_turns(self):
        page = history.read(str(FIXTURES / "claude-steps.jsonl"), "claude", 0, 40)
        steps = labels(page["steps"])
        self.assertEqual(steps[0][:2], ("turn", ""))
        self.assertIn(("thought", "thought", "Planning the research"), steps)
        self.assertIn(("tool", "read", "BRIEFING.md"), steps)
        self.assertIn(("tool", "web", "Bundestag Haushalt 2027"), steps)
        self.assertIn(("tool", "open", "www.tagesschau.de"), steps)
        self.assertIn(("tool", "write", "storyboard.md"), steps)
        self.assertIn(("tool", "other", "start named agent"), steps)
        # A side chain's steps are not the agent's own; answer text stays in the chat bubbles, not in the steps.
        self.assertNotIn("side.md", str(steps))
        self.assertNotIn("Verstanden", str(steps))
        # The message sent while she worked opens a new turn with the id of its chat line.
        turns = [s["id"] for s in page["steps"] if s["kind"] == "turn"]
        users = [str(m["id"]) for m in page["messages"] if m["role"] == "user"]
        self.assertEqual(turns, users)

    def test_secrets_never_reach_the_steps(self):
        page = history.read(str(FIXTURES / "claude-steps.jsonl"), "claude", 0, 40)
        command = next(s["detail"] for s in page["steps"] if s["tool"] == "run")
        self.assertNotIn("abcdef1234567890XYZ", command)
        self.assertNotIn("SECRETVALUE123", command)
        codex = history.read(str(FIXTURES / "codex-steps.jsonl"), "codex", 0, 40)
        self.assertNotIn("ghp_", str(codex["steps"]))
        for raw in ("sk-ant-api03-abcdefghijklmnop", "password=hunter2", "--token abc123def", "AKIAABCDEFGHIJKLMNOP",
                    "x" * 3 + "4f9a8b7c6d5e4f3a2b1c0d9e8f7a6b5c4d3e"):
            with self.subTest(raw=raw):
                self.assertIn("•••", history.short("run " + raw))
        self.assertEqual(history.short("ls -la notes"), "ls -la notes")

    def test_long_commands_and_paths_are_shortened(self):
        home = os.path.expanduser("~")
        line = history.short(f"python3 {home}/Projects/demo/tools/build/render.py " + "--flag " * 30)
        self.assertLessEqual(len(line), 90)
        self.assertIn("…/render.py", line)
        self.assertNotIn(home, line)

    def test_codex_finished_items_count_once(self):
        steps = labels(history.read(str(FIXTURES / "codex-steps.jsonl"), "codex", 0, 40)["steps"])
        self.assertEqual([s[:2] for s in steps], [("turn", ""), ("thought", "thought"), ("tool", "read"),
                                                   ("tool", "run"), ("tool", "edit")])
        self.assertIn(("tool", "read", "skript.md"), steps)
        self.assertIn(("tool", "edit", "skript.md"), steps)

    def test_older_codex_items(self):
        steps = labels(history.read(str(FIXTURES / "codex-legacy-steps.jsonl"), "codex", 0, 40)["steps"])
        self.assertEqual(steps[1:], [("thought", "thought", "Summarizing notes"), ("tool", "run", "ls -la"),
                                     ("tool", "edit", "summary.md"), ("tool", "web", "EU AI Act")])

    def test_incremental_reads_bring_only_new_steps(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "rollout-test.jsonl"
            lines = (FIXTURES / "codex-steps.jsonl").read_bytes().splitlines(keepends=True)
            path.write_bytes(b"".join(lines[:4]))
            first = history.read(str(path), "codex", 0, 40)
            with path.open("ab") as f:
                f.write(b"".join(lines[4:]))
            later = history.read(str(path), "codex", first["position"], 4000)
            # The finished items were known from the file's start, so the raw call is not counted twice.
            self.assertEqual([s["tool"] for s in later["steps"]], ["read", "run", "edit"])
            ids = {s["id"] for s in first["steps"]}
            self.assertFalse(ids & {s["id"] for s in later["steps"]})


if __name__ == "__main__":
    unittest.main()
