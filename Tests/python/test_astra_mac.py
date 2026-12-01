"""Findings of the external audit (Astra), helper side: the program search survives an unreadable folder, the status
says how a program is signed in, and the agent guide promises only what the app does. Stand-in binaries only."""
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import launcher  # noqa: E402


class ProgramSearchTests(unittest.TestCase):
    def test_an_unreadable_folder_is_skipped_and_the_search_goes_on(self):
        """B66: a search folder that raises PermissionError does not stop the search for either program."""
        with tempfile.TemporaryDirectory() as folder:
            locked, good = Path(folder) / "locked", Path(folder) / "good"
            locked.mkdir()
            good.mkdir()
            binary = good / "claude"
            binary.write_text("#!/bin/sh\n")
            binary.chmod(binary.stat().st_mode | stat.S_IXUSR)
            real_is_file = Path.is_file

            def is_file(path):
                if path.parent == locked:
                    raise PermissionError(13, "Permission denied", str(path))
                return real_is_file(path)

            with mock.patch.object(common, "client_locations", return_value=[locked, good]), \
                    mock.patch.object(Path, "is_file", is_file):
                self.assertEqual(common.find_client("claude"), str(binary))

    def test_a_failing_program_is_reported_alone(self):
        """B66: one program whose check fails gets a problem line; the other is checked all the same."""
        def find(provider):
            if provider == "claude":
                raise PermissionError(13, "Permission denied", "/locked")
            return None

        with mock.patch.object(launcher.common, "find_client", side_effect=find), \
                mock.patch.object(launcher.common, "extra_homes", return_value=[]):
            report = launcher.status()
        self.assertIn("Permission denied", report["claude"]["problem"])
        self.assertFalse(report["claude"]["installed"])
        self.assertNotIn("problem", report["codex"])
        self.assertFalse(report["codex"]["installed"])


class SignInMethodTests(unittest.TestCase):
    def test_plan_and_api_key_are_told_apart(self):
        """B78: the status names how a program is signed in."""
        self.assertEqual(launcher.login_method("claude", "claude.ai"), "subscription")
        self.assertEqual(launcher.login_method("claude", "oauth_token"), "subscription")
        self.assertEqual(launcher.login_method("claude", "api_key"), "api")
        self.assertEqual(launcher.login_method("codex", "Logged in using ChatGPT"), "subscription")
        self.assertEqual(launcher.login_method("codex", "Logged in using an API key - sk-proj-***"), "api")
        self.assertEqual(launcher.login_method("codex", ""), "")

    def test_the_status_carries_the_method(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = Path(folder) / "claude"
            binary.write_text('#!/bin/sh\necho "2.1.131 (Claude Code)"\n')
            binary.chmod(binary.stat().st_mode | stat.S_IXUSR)
            with mock.patch.object(launcher.common, "find_client", side_effect=lambda p: str(binary) if p == "claude" else None), \
                    mock.patch.object(launcher.common, "extra_homes", return_value=[]), \
                    mock.patch.object(launcher, "login_state", return_value=(True, "api_key")), \
                    mock.patch.object(launcher, "standard_install", return_value=True):
                report = launcher.status()
        self.assertEqual(report["claude"]["method"], "api")
        self.assertEqual(report["codex"]["method"], "")


class GuidePromiseTests(unittest.TestCase):
    def setUp(self):
        self.text = launcher.GUIDE.read_text(encoding="utf-8")

    def test_documents_are_described_by_who_gets_them(self):
        """B92: personal documents reach every agent, squad documents only that squad."""
        self.assertNotIn("reach\n  every agent's briefing", self.text)
        self.assertIn("reach only that squad's agents", self.text)

    def test_a_hanging_agent_is_stopped_in_running_tasks(self):
        """B93: the advice names the control that is there for a hanging agent."""
        self.assertIn('"Stop <name>"', self.text)
        self.assertIn("only after\n  the agent's settings were changed", self.text)

    def test_api_key_sign_in_is_explained(self):
        """B78: the guide says that an API key counts as signed in and how to use the plan instead."""
        self.assertIn("signed in with an API key", self.text)


if __name__ == "__main__":
    unittest.main()
