"""C14: a "Show me" trial run gets approvals the client enforces, whatever rights the agent has otherwise."""
import json
import re
import sys
import tempfile
import unittest
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

import launcher  # noqa: E402


def spec(project, task="Check the sources.", provider="claude", unattended=False, **agent):
    base = {"name": "Mira", "job": "assistant", "instructions": "", "persona": "", "model": "", "effort": "",
            "canEdit": True, "isCoordinator": False, "fullAccess": False, "computerUse": False}
    base.update(agent)
    return launcher.validate_spec({"provider": provider, "project": project, "task": task, "unattended": unattended,
                                   "sessionId": str(uuid.uuid4()).upper(), "owner": "Alex", "agent": base})


def trial_task():
    return "Mochi Squad · " + launcher.TRIAL_MARK + ' Alex pressed "Do it once, I\'ll watch" for your skill "Rechnung".'


class TrialRunTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()

    def tearDown(self):
        self.dir.cleanup()

    def settings(self, args):
        return json.loads(args[args.index("--settings") + 1])

    def test_mark_matches_the_app(self):
        source = (ROOT / "Sources/MochiSquad/Sessions/Demonstration.swift").read_text(encoding="utf-8")
        found = re.search(r'static let trialGuard = "([^"]+)"', source)
        self.assertIsNotNone(found)
        self.assertEqual(found.group(1), launcher.TRIAL_MARK)

    def test_full_access_agent_gets_no_full_access_in_a_trial_run(self):
        trial = spec(self.dir.name, task=trial_task(), fullAccess=True, computerUse=True)
        self.assertTrue(trial["trial"])
        self.assertFalse(trial["agent"]["fullAccess"])
        args = launcher.claude_args(trial)
        self.assertEqual(args[args.index("--permission-mode") + 1], "default")
        settings = self.settings(args)
        self.assertIn("sandbox", settings)
        self.assertNotIn("skipDangerousModePermissionPrompt", settings)

    def test_claude_asks_before_every_change_command_page_and_screen_action(self):
        settings = self.settings(launcher.claude_args(spec(self.dir.name, task=trial_task(), computerUse=True)))
        allow, ask = settings["permissions"]["allow"], settings["permissions"]["ask"]
        self.assertTrue(allow and all(rule.startswith("Read(") for rule in allow), allow)
        for tool in ("Edit", "Write", "Bash", "WebFetch", "mcp__computer-use", "mcp__claude-in-chrome"):
            self.assertIn(tool, ask)
        self.assertFalse(settings["sandbox"]["autoAllowBashIfSandboxed"])
        # The locks stay: deny rules are untouched.
        normal = launcher.build_claude_settings(spec(self.dir.name, computerUse=True))
        self.assertEqual(settings["permissions"]["deny"], normal["permissions"]["deny"])

    def test_codex_asks_for_everything_and_leaves_the_screen_alone(self):
        trial = spec(self.dir.name, task=trial_task(), provider="codex", fullAccess=True, computerUse=True)
        self.assertFalse(trial["agent"]["fullAccess"])
        self.assertFalse(trial["agent"]["computerUse"])
        args = launcher.codex_args(trial, servers=[("computer-use", True, "/x/computer", [])])
        self.assertEqual(args[args.index("--ask-for-approval") + 1], "untrusted")
        self.assertNotIn("danger-full-access", args)
        self.assertIn("mcp_servers.computer-use.enabled=false", args)

    def test_a_normal_session_is_unchanged(self):
        normal = spec(self.dir.name, fullAccess=True)
        self.assertFalse(normal["trial"])
        self.assertTrue(normal["agent"]["fullAccess"])
        args = launcher.claude_args(normal)
        self.assertEqual(args[args.index("--permission-mode") + 1], "bypassPermissions")
        self.assertNotIn("ask", self.settings(args)["permissions"])
        codex = launcher.codex_args(spec(self.dir.name, provider="codex"))
        self.assertEqual(codex[codex.index("--ask-for-approval") + 1], "on-request")

    def test_a_routine_is_no_trial_and_stays_in_the_sandbox(self):
        routine = spec(self.dir.name, task=trial_task(), unattended=True, fullAccess=True)
        self.assertFalse(routine["trial"])
        self.assertFalse(routine["agent"]["fullAccess"])


if __name__ == "__main__":
    unittest.main()
