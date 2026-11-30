"""A failed --version diagnostic must not describe the installed client."""
from pathlib import Path
import subprocess
import sys
import unittest
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import launcher


class VersionProbeResultTests(unittest.TestCase):
    def version(self, code, stdout, stderr):
        result = subprocess.CompletedProcess(["fixture", "--version"], code, stdout, stderr)
        with mock.patch.object(launcher.subprocess, "run", return_value=result):
            return launcher.client_version("fixture")

    def test_success_reports_installed_version(self):
        self.assertEqual(self.version(0, "2.1.300 (Claude Code)", ""), "2.1.300")

    def test_error_mentions_required_version_only(self):
        diagnostic = "Installation is incomplete. Minimum required version is 2.1.280."
        self.assertEqual(self.version(1, "", diagnostic), "")
