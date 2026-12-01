import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import launcher  # noqa: E402
from test_launcher import make_spec  # noqa: E402


class WorkRightsTests(unittest.TestCase):
    """Decided 01.12.2026: an agent that may work reads the user's own folders and uses the web without asking."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.project = str(Path(self.dir.name).resolve())

    def tearDown(self):
        self.dir.cleanup()

    def test_a_working_agent_reads_own_folders_and_opens_pages(self):
        allow = launcher.build_claude_settings(make_spec(self.project, canEdit=True), home="/Users/test")["permissions"]["allow"]
        for folder in ("Downloads", "Documents", "Desktop"):
            self.assertIn(f"Read(//Users/test/{folder}/**)", allow)
        self.assertIn("WebSearch", allow)
        self.assertIn("WebFetch", allow)

    def test_a_look_only_agent_still_asks(self):
        allow = launcher.build_claude_settings(make_spec(self.project), home="/Users/test")["permissions"]["allow"]
        self.assertFalse(any("Downloads" in rule for rule in allow))
        self.assertIn("WebSearch", allow)
        self.assertNotIn("WebFetch", allow)

    def test_locked_paths_stay_locked_and_nothing_outside_is_writable(self):
        settings = launcher.build_claude_settings(make_spec(self.project, canEdit=True), home="/Users/test")
        self.assertIn("Read(//Users/test/.ssh/**)", settings["permissions"]["deny"])
        self.assertFalse(any(rule.startswith("Edit(//Users/test/Downloads") for rule in settings["permissions"]["allow"]))

    def test_codex_commands_reach_the_web_in_a_chat_only(self):
        spec = make_spec(self.project, canEdit=True)
        self.assertTrue(launcher.build_codex_permissions(spec, home="/Users/test")["network"]["enabled"])
        spec["unattended"] = True
        self.assertFalse(launcher.build_codex_permissions(spec, home="/Users/test")["network"]["enabled"])
        self.assertFalse(launcher.build_codex_permissions(make_spec(self.project), home="/Users/test")["network"]["enabled"])


if __name__ == "__main__":
    unittest.main()
