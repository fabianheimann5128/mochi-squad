"""Remaining points of the review of 28 Nov 2026: plan limits from routine runs and the Codex vault boundary.

Everything runs on scratch folders. The Codex check at the end runs the real `codex sandbox` (no model, no
account) and only when MOCHI_CODEX_SANDBOX is set to the client's path.
"""
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import launcher  # noqa: E402
import limits  # noqa: E402
import routine  # noqa: E402


def rate_event(**info):
    return {"type": "rate_limit_event", "rate_limit_info": dict(status="allowed", **info), "session_id": "s"}


class RoutineLimitTests(unittest.TestCase):
    """Old point 29: a Claude plan used only by routines reports its limits too."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.data = Path(self.dir.name)
        self.later = int(time.time()) + 3600

    def tearDown(self):
        self.dir.cleanup()

    def test_routines_ask_claude_for_the_stream_that_carries_the_limits(self):
        project = self.dir.name
        spec = launcher.validate_spec({"provider": "claude", "project": project, "task": "x", "sessionId": str(uuid.uuid4()),
                                       "agent": {"name": "Mira", "canEdit": False, "isCoordinator": False}})
        args = launcher.claude_args(spec, interactive=False)
        self.assertEqual(args[args.index("--output-format") + 1], "stream-json")
        self.assertIn("--verbose", args, "Claude refuses stream-json in -p without --verbose")
        self.assertNotIn("--output-format", launcher.claude_args(spec), "chats keep their status line")

    def test_windows_are_read_as_fractions_per_window_or_for_the_named_one(self):
        unified = rate_event(unifiedWindows={"five_hour": {"utilization": 0.42, "resetsAt": self.later},
                                             "seven_day": {"utilization": 0.1, "resetsAt": self.later + 9}})
        self.assertEqual(limits.rates_from_stream([unified]),
                         {"five_hour": {"used_percentage": 42.0, "resets_at": self.later},
                          "seven_day": {"used_percentage": 10.0, "resets_at": self.later + 9}})
        named = rate_event(rateLimitType="seven_day", utilization=0.5, resetsAt=self.later)
        self.assertEqual(limits.rates_from_stream([named]), {"seven_day": {"used_percentage": 50.0, "resets_at": self.later}})

    def test_nothing_is_made_up(self):
        for event in (rate_event(), rate_event(rateLimitType="overage", utilization=0.9),
                      rate_event(rateLimitType="five_hour", utilization=True),
                      rate_event(unifiedWindows={"five_hour": {"resetsAt": self.later}}),
                      {"type": "assistant", "rate_limit_info": {"utilization": 0.3, "rateLimitType": "five_hour"}},
                      "rate_limit_event", None):
            self.assertEqual(limits.rates_from_stream([event]), {}, event)

    def test_the_latest_report_wins(self):
        events = [rate_event(rateLimitType="five_hour", utilization=0.2), rate_event(rateLimitType="five_hour", utilization=0.3)]
        self.assertAlmostEqual(limits.rates_from_stream(events)["five_hour"]["used_percentage"], 30.0)

    def test_a_run_stores_the_limits_of_its_plan_and_returns_only_the_answer(self):
        stream = "\n".join(json.dumps(e) for e in (
            {"type": "system", "subtype": "init"},
            rate_event(unifiedWindows={"five_hour": {"utilization": 0.25, "resetsAt": self.later}}),
            {"type": "assistant", "message": {"content": [{"type": "text", "text": "thinking aloud"}]}},
            {"type": "result", "subtype": "success", "result": "All three links work."}))
        with mock.patch.object(common, "DATA", self.data):
            self.assertEqual(routine.claude_answer(stream, "team-9f9f"), "All three links work.")
            stored = limits.claude(self.data, "team-9f9f")
        self.assertEqual(stored["id"], "claude:team-9f9f")
        self.assertEqual(stored["five"], {"percent": 25.0, "resets": self.later})
        self.assertFalse((self.data / limits.CLAUDE_FILE).exists(), "the main plan's file stays untouched")

    def test_a_run_without_numbers_or_json_changes_nothing(self):
        with mock.patch.object(common, "DATA", self.data):
            self.assertEqual(routine.claude_answer("Error: not logged in\n", "team-9f9f"), "Error: not logged in")
            self.assertEqual(routine.claude_answer(json.dumps({"type": "result", "result": "ok"})), "ok")
        self.assertEqual(list(self.data.iterdir()), [])

    def test_a_run_naming_one_window_keeps_the_other_while_it_lasts(self):
        limits.remember_claude({"five_hour": {"used_percentage": 60, "resets_at": self.later},
                                "seven_day": {"used_percentage": 30, "resets_at": self.later + 99}}, self.data)
        limits.remember_claude({"five_hour": {"used_percentage": 70, "resets_at": self.later}}, self.data, partial=True)
        stored = limits.claude(self.data)
        self.assertEqual((stored["five"]["percent"], stored["week"]["percent"]), (70.0, 30.0))
        # A window whose period ended is not carried over as if it were current.
        limits.remember_claude({"five_hour": {"used_percentage": 60, "resets_at": self.later},
                                "seven_day": {"used_percentage": 30, "resets_at": int(time.time()) - 5}}, self.data)
        limits.remember_claude({"five_hour": {"used_percentage": 71, "resets_at": self.later}}, self.data, partial=True)
        self.assertIsNone(limits.claude(self.data)["week"])
        # A chat's full report never mixes in old values.
        limits.remember_claude({"five_hour": {"used_percentage": 1, "resets_at": self.later},
                                "seven_day": {"used_percentage": 2, "resets_at": self.later + 99}}, self.data)
        limits.remember_claude({"five_hour": {"used_percentage": 5, "resets_at": self.later}}, self.data)
        self.assertIsNone(limits.claude(self.data)["week"])


CODEX = os.environ.get("MOCHI_CODEX_SANDBOX", "")


@unittest.skipUnless(CODEX and Path(CODEX).is_file(), "set MOCHI_CODEX_SANDBOX to the codex client to run its sandbox")
class CodexVaultSandboxTests(unittest.TestCase):
    """The launcher's profile in the real Codex sandbox with fake files: a rule for the vault wins over
    ":root" = read and ":project_roots" = write. No model is asked and no account is needed."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        base = Path(os.path.realpath(self.dir.name))
        self.home, self.codex_home, self.tmp = base / "home", base / "codex", base / "tmp"
        for folder in (self.home / ".ssh", self.codex_home, self.tmp):
            folder.mkdir(parents=True)
        self.base = base
        self.env = dict(os.environ, CODEX_HOME=str(self.codex_home), TMPDIR=str(self.tmp), HOME=str(self.home))

    def tearDown(self):
        self.dir.cleanup()

    def allowed(self, spec, *command):
        profile = launcher.build_codex_permissions(spec, self.home)
        args = ["-c", 'default_permissions="probe"', "-c", "permissions.probe=" + launcher._toml(profile)]
        return subprocess.run([CODEX, "sandbox", *args, "--", *command], cwd=spec["project"], env=self.env,
                              stdin=subprocess.DEVNULL, capture_output=True, timeout=60).returncode == 0

    def squad(self, inside, readable, edit=True):
        project = self.base / ("in" if inside else "out") / str(readable) / str(edit) / "squad"
        vault = project / "vault" if inside else project.parent / "vault"
        project.mkdir(parents=True, exist_ok=True)
        (vault / ".obsidian").mkdir(parents=True)
        (vault / "Mochi Memory").mkdir()
        (vault / "note.md").write_text("private")
        (vault / "Mochi Memory" / "m.md").write_text("memory")
        spec = {"project": str(project), "agent": {"canEdit": edit}, "obsidianVault": [str(vault)]}
        if readable:
            spec["notesVault"] = str(vault)
        return spec, vault

    def test_the_switch_holds_in_the_sandbox(self):
        for inside in (False, True):
            for readable in (False, True):
                for edit in (True, False):
                    spec, vault = self.squad(inside, readable, edit)
                    with mock.patch.object(launcher, "memory_lock", lambda *a, v=vault: str(v / "Mochi Memory")):
                        case = f"inside={inside} readable={readable} edit={edit}"
                        self.assertTrue(self.allowed(spec, "/usr/bin/true"), case)
                        self.assertEqual(self.allowed(spec, "/bin/cat", str(vault / "note.md")), readable, case)
                        self.assertFalse(self.allowed(spec, "/usr/bin/touch", str(vault / "new.md")), case)
                        self.assertFalse(self.allowed(spec, "/bin/cat", str(vault / "Mochi Memory" / "m.md")), case)
                        self.assertEqual(self.allowed(spec, "/usr/bin/touch", str(Path(spec["project"]) / "ok")), edit, case)


if __name__ == "__main__":
    unittest.main()
