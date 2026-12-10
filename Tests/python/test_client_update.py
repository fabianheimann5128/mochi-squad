"""Version check and update of the agent programs (0.3.2): version parsing, the update route per install, and the
update itself with stand-in binaries. Nothing here runs the real `claude update`, brew or npm.
"""
import io
import os
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import launcher  # noqa: E402


def stub(folder, name, script):
    """A small executable that stands in for a client."""
    path = Path(folder) / name
    path.write_text("#!/bin/sh\n" + script)
    path.chmod(path.stat().st_mode | stat.S_IXUSR)
    return str(path)


class VersionTests(unittest.TestCase):
    def test_versions_of_both_clients_are_read(self):
        self.assertEqual(launcher.parse_version("2.1.131 (Claude Code)"), "2.1.131")
        self.assertEqual(launcher.parse_version("codex-cli 0.98.0\n"), "0.98.0")
        self.assertEqual(launcher.parse_version("codex-cli 0.098.00"), "0.98.0")
        self.assertEqual(launcher.parse_version("no version here"), "")
        self.assertEqual(launcher.parse_version(None), "")

    def test_the_stub_binary_reports_its_version(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "claude", 'echo "2.1.131 (Claude Code)"\n')
            self.assertEqual(launcher.client_version(binary), "2.1.131")

    def test_a_client_that_hangs_or_is_missing_has_no_version(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "claude", "sleep 5\n")
            self.assertEqual(launcher.client_version(binary, timeout=0.3), "")
        self.assertEqual(launcher.client_version("/nowhere/claude"), "")

    def test_status_carries_version_and_update_route(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "claude", 'echo "2.1.131 (Claude Code)"\n')
            with mock.patch.object(launcher.common, "find_client", side_effect=lambda p: binary if p == "claude" else None), \
                 mock.patch.object(launcher.common, "extra_homes", return_value=[]), \
                 mock.patch.object(launcher, "login_state", return_value=(True, "")), \
                 mock.patch.object(launcher, "standard_install", return_value=True):
                report = launcher.status()
        self.assertEqual(report["claude"]["version"], "2.1.131")
        self.assertEqual(report["claude"]["update"], {"how": "self", "automatic": True, "instruction": "claude update"})
        self.assertEqual(report["codex"]["version"], "")
        self.assertFalse(report["codex"]["update"]["automatic"])


class UpdatePlanTests(unittest.TestCase):
    def plan(self, provider, real, writable=True, brew="/opt/homebrew/bin/brew"):
        return launcher.update_plan(provider, "/some/bin/" + provider, realpath=lambda _: real,
                                    writable=lambda _: writable, brew=lambda: brew)

    def test_an_unknown_claude_wrapper_is_updated_by_hand(self):
        plan = self.plan("claude", "/Users/me/company/bin/claude-wrapper")
        self.assertEqual((plan["how"], plan["command"]), ("unknown", None))
        self.assertIn("claude-wrapper", plan["instruction"])
        self.assertEqual(self.plan("claude", "/Users/me/.npm-global/lib/node_modules/@anthropic-ai/claude-code/cli.js")["how"], "self")

    def test_claude_uses_its_own_updater(self):
        plan = self.plan("claude", "/Users/me/.local/share/claude/versions/2.1.131")
        self.assertEqual(plan["command"], ["/some/bin/claude", "update"])

    def test_brew_installs_are_updated_with_brew(self):
        self.assertEqual(self.plan("claude", "/opt/homebrew/Caskroom/claude-code/2.1.131/claude")["command"],
                         ["/opt/homebrew/bin/brew", "upgrade", "--cask", "claude-code"])
        self.assertEqual(self.plan("codex", "/opt/homebrew/Cellar/codex/0.98.0/bin/codex")["command"],
                         ["/opt/homebrew/bin/brew", "upgrade", "codex"])
        without = self.plan("codex", "/opt/homebrew/Cellar/codex/0.98.0/bin/codex", brew=None)
        self.assertIsNone(without["command"])
        self.assertEqual(without["instruction"], "brew upgrade codex")

    def test_the_codex_of_the_chatgpt_app_comes_with_that_app(self):
        plan = self.plan("codex", "/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex")
        self.assertEqual(plan["how"], "app")
        self.assertIsNone(plan["command"])
        self.assertIn("ChatGPT", plan["instruction"])

    def test_npm_only_where_the_user_may_write_never_with_sudo(self):
        with tempfile.TemporaryDirectory() as folder:
            npm = stub(folder, "npm", "exit 0\n")
            real = "/Users/me/.npm-global/lib/node_modules/@openai/codex/bin/codex.js"
            plan = launcher.update_plan("codex", os.path.join(folder, "codex"), realpath=lambda _: real, writable=lambda _: True)
            self.assertEqual(plan["command"], [npm, "install", "-g", "@openai/codex@latest"])
            locked = launcher.update_plan("codex", os.path.join(folder, "codex"), realpath=lambda _: real, writable=lambda _: False)
        self.assertIsNone(locked["command"])
        self.assertEqual(locked["instruction"], "npm install -g @openai/codex@latest")
        for plan in (plan, locked):
            self.assertNotIn("sudo", " ".join(plan["command"] or []) + plan["instruction"])

    def test_an_unknown_codex_install_gets_an_instruction(self):
        plan = self.plan("codex", "/Users/me/bin/codex")
        self.assertEqual((plan["how"], plan["command"]), ("manual", None))


class UpdateTests(unittest.TestCase):
    def test_update_runs_the_stub_updater_without_terminal_and_reports_the_new_version(self):
        with tempfile.TemporaryDirectory() as folder:
            marker = Path(folder) / "updated"
            binary = stub(folder, "claude", f'if [ "$1" = update ]; then touch "{marker}"; echo "Updated"; exit 0; fi\n'
                                            f'if [ -e "{marker}" ]; then echo "2.1.290 (Claude Code)"; else echo "2.1.131 (Claude Code)"; fi\n')
            calls = []

            def run(command, **options):
                calls.append(options)
                return subprocess.run(command, **options)
            with mock.patch.object(launcher.common, "find_client", return_value=binary):
                report = launcher.update("claude", run=run, euid=lambda: 501, standard=lambda *_: True)
        self.assertTrue(report["ok"])
        self.assertEqual((report["before"], report["version"]), ("2.1.131", "2.1.290"))
        self.assertTrue(calls[0]["start_new_session"])
        self.assertEqual(calls[0]["stdin"], subprocess.DEVNULL)
        self.assertNotIn("SUDO_ASKPASS", calls[0]["env"])

    def test_a_failed_update_says_so_and_keeps_the_old_version(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "claude", 'if [ "$1" = update ]; then echo "permission denied" >&2; exit 1; fi\necho "2.1.131"\n')
            with mock.patch.object(launcher.common, "find_client", return_value=binary):
                report = launcher.update("claude", euid=lambda: 501, standard=lambda *_: True)
        self.assertFalse(report["ok"])
        self.assertEqual(report["version"], "2.1.131")
        self.assertIn("permission denied", report["output"])

    def test_never_as_root_and_nothing_runs_for_a_manual_route(self):
        run = mock.Mock()
        self.assertFalse(launcher.update("claude", run=run, euid=lambda: 0)["ok"])
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "codex", 'echo "codex-cli 0.98.0"\n')
            with mock.patch.object(launcher.common, "find_client", return_value=binary):
                report = launcher.update("codex", run=run, euid=lambda: 501)
        run.assert_not_called()
        self.assertTrue(report["manual"])
        self.assertEqual(report["version"], "0.98.0")

    def test_an_update_that_installs_nothing_newer_is_not_a_success(self):
        with tempfile.TemporaryDirectory() as folder:
            binary = stub(folder, "claude", 'if [ "$1" = update ]; then echo "already up to date"; exit 0; fi\necho "2.1.131"\n')
            with mock.patch.object(launcher.common, "find_client", return_value=binary):
                report = launcher.update("claude", euid=lambda: 501, standard=lambda *_: True)
        self.assertFalse(report["ok"])
        self.assertTrue(report["unchanged"])
        self.assertEqual(report["version"], "2.1.131")

    def test_the_update_goes_to_the_program_shown_only(self):
        run = mock.Mock()
        with tempfile.TemporaryDirectory() as folder:
            shown = stub(folder, "claude", 'echo "2.1.131"\n')
            other = stub(folder, "other-claude", 'echo "2.1.131"\n')
            with mock.patch.object(launcher.common, "find_client", return_value=other):
                report = launcher.update("claude", run=run, euid=lambda: 501, path=shown, standard=lambda *_: True)
        run.assert_not_called()
        self.assertFalse(report["ok"])
        self.assertTrue(report["changed"])


if __name__ == "__main__":
    unittest.main()


class InstallTests(unittest.TestCase):
    """Installing a missing client (0.3.4): the route per Mac and the install run, with stand-ins only."""

    def test_claude_uses_the_official_installer_over_https_without_sudo(self):
        plan = launcher.install_plan("claude")
        self.assertEqual(plan["how"], "official")
        script = " ".join(plan["command"])
        self.assertIn(launcher.CLAUDE_INSTALLER, script)
        self.assertIn('--proto "=https"', script)
        self.assertNotIn("sudo", script)

    def test_codex_prefers_homebrew_then_npm_then_openais_release(self):
        self.assertEqual(launcher.install_plan("codex", brew=lambda: "/opt/homebrew/bin/brew", npm=lambda: "/x/npm")["command"],
                         ["/opt/homebrew/bin/brew", "install", "--cask", "codex"])
        # With Node.js: OpenAI's own npm package, as its guide installs it, with the release kept as the fallback.
        npm = launcher.install_plan("codex", brew=lambda: None, npm=lambda: "/usr/local/bin/npm")
        self.assertEqual(npm["how"], "npm")
        self.assertEqual(npm["command"], ["/usr/local/bin/npm", "install", "-g", "@openai/codex"])
        self.assertNotIn("sudo", " ".join(npm["command"]))
        self.assertEqual(npm["fallback"]["command"][-1], "fetch-codex")
        # A normal Mac has neither Homebrew nor Node.js: Codex still installs with one click, from OpenAI's release.
        release = launcher.install_plan("codex", brew=lambda: None, npm=lambda: None)
        self.assertEqual(release["how"], "release")
        self.assertEqual(release["command"][-1], "fetch-codex")
        self.assertNotIn("sudo", " ".join(release["command"]))
        self.assertIn(launcher.CODEX_GUIDE, release["instruction"])

    def test_npm_is_found_in_its_usual_folders_or_on_the_path(self):
        with tempfile.TemporaryDirectory() as folder:
            npm = Path(folder) / "npm"
            npm.write_text("#!/bin/sh\n")
            npm.chmod(0o755)
            with mock.patch.object(common, "node_paths", return_value=[Path(folder) / "missing", Path(folder)]):
                self.assertEqual(launcher.find_npm(which=lambda name: None), str(npm))
            with mock.patch.object(common, "node_paths", return_value=[]):
                self.assertEqual(launcher.find_npm(which=lambda name: "/on/path/npm"), "/on/path/npm")
                self.assertIsNone(launcher.find_npm(which=lambda name: None))

    def test_a_global_npm_folder_that_needs_admin_rights_or_lies_elsewhere_is_told_apart(self):
        with tempfile.TemporaryDirectory() as folder:
            prefix = Path(folder)
            (prefix / "lib" / "node_modules").mkdir(parents=True)
            known = [prefix / "bin"]
            answer = lambda command, **kwargs: subprocess.CompletedProcess(command, 0, stdout=f"{prefix}\n", stderr="")
            check = lambda writable, known=known: launcher.npm_global_problem("/x/npm", run=answer, writable=writable,
                                                                             known=known)
            self.assertEqual(check(lambda path: True), "")
            locked = str(prefix / "lib" / "node_modules")
            self.assertEqual(check(lambda path: path != locked), "admin")
            # No bin folder yet: the folder above it decides.
            self.assertEqual(check(lambda path: path != str(prefix)), "admin")
            # Writable, but its programs land where the app never looks (a prefix such as ~/.node-global).
            self.assertEqual(check(lambda path: True, known=[Path(folder) / "other"]), "elsewhere")
        # npm that does not answer: just try, npm itself will say.
        failed = lambda command, **kwargs: subprocess.CompletedProcess(command, 1, stdout="", stderr="boom")
        self.assertEqual(launcher.npm_global_problem("/x/npm", run=failed, writable=lambda path: False, known=[]), "")

    def test_the_npm_folders_the_app_looks_in_count_as_known(self):
        with tempfile.TemporaryDirectory() as home:
            prefix = Path(home) / ".npm-global"
            answer = lambda command, **kwargs: subprocess.CompletedProcess(command, 0, stdout=f"{prefix}\n", stderr="")
            with mock.patch.object(common, "HOME", Path(home)):
                self.assertEqual(launcher.npm_global_problem("/x/npm", run=answer, writable=lambda path: True), "")

    def npm_plan(self):
        return {"how": "npm", "command": ["/n/bin/npm", "install", "-g", "@openai/codex"], "instruction": "npm",
                "fallback": {"how": "release", "command": ["/py", "launcher.py", "fetch-codex"], "instruction": "guide"}}

    def test_npm_installs_codex_as_the_user(self):
        ran = []

        def run(command, **kwargs):
            ran.append((command, kwargs))
            return subprocess.CompletedProcess(command, 0, stdout="added 1 package", stderr="")
        with mock.patch("sys.stdout", io.StringIO()) as out:
            code = launcher.install("codex", run=run, euid=lambda: 501, plan=self.npm_plan(),
                                    find=lambda p: "/x/codex" if ran else None, check_npm=lambda npm, **k: "")
        self.assertEqual(code, 0)
        self.assertEqual([command for command, _ in ran], [["/n/bin/npm", "install", "-g", "@openai/codex"]])
        self.assertTrue(ran[0][1]["env"]["PATH"].startswith("/n/bin:"))
        self.assertIn("added 1 package", out.getvalue())

    def test_npm_that_needs_admin_rights_falls_back_to_the_download_without_sudo(self):
        for needs, npm_answer in (("admin", None), ("elsewhere", None), ("", "npm ERR! code EACCES")):
            ran = []

            def run(command, **kwargs):
                ran.append(command)
                if command[-1] == "@openai/codex":
                    return subprocess.CompletedProcess(command, 243, stdout="", stderr=npm_answer)
                return subprocess.CompletedProcess(command, 0)
            with mock.patch("sys.stdout", io.StringIO()) as out:
                code = launcher.install("codex", run=run, euid=lambda: 501, plan=self.npm_plan(),
                                        find=lambda p: "/x/codex" if ran and ran[-1][-1] == "fetch-codex" else None,
                                        check_npm=lambda npm, **k: needs)
            self.assertEqual(code, 0)
            self.assertEqual(ran[-1][-1], "fetch-codex")
            self.assertEqual(len(ran), 1 if needs else 2)
            self.assertNotIn("sudo", " ".join(" ".join(command) for command in ran))
            self.assertIn("OpenAI", out.getvalue())

    def test_npm_failing_for_another_reason_does_not_switch_routes(self):
        ran = []

        def run(command, **kwargs):
            ran.append(command)
            return subprocess.CompletedProcess(command, 1, stdout="", stderr="npm ERR! network")
        with mock.patch("sys.stdout", io.StringIO()):
            code = launcher.install("codex", run=run, euid=lambda: 501, plan=self.npm_plan(), find=lambda p: None,
                                    check_npm=lambda npm, **k: "")
        self.assertEqual(code, 1)
        self.assertEqual(len(ran), 1)

    def test_install_runs_the_plan_and_checks_the_result(self):
        found = []
        ran = []

        def run(command, **kwargs):
            ran.append((command, kwargs))
            found.append(True)
            return subprocess.CompletedProcess(command, 0)

        plan = {"how": "brew", "command": ["/bin/true"], "instruction": "x"}
        code = launcher.install("codex", run=run, euid=lambda: 501, plan=plan, find=lambda provider: "/x/codex" if found else None)
        self.assertEqual(code, 0)
        self.assertEqual(len(ran), 1)
        # Nothing can stop to wait for a password: no stdin, no askpass helpers.
        self.assertEqual(ran[0][1]["stdin"], subprocess.DEVNULL)
        self.assertNotIn("SUDO_ASKPASS", ran[0][1]["env"])

    def test_install_refuses_root_skips_present_and_reports_failure(self):
        plan = {"how": "brew", "command": ["/bin/false"], "instruction": "x"}
        never = mock.Mock()
        self.assertEqual(launcher.install("codex", run=never, euid=lambda: 0, plan=plan, find=lambda p: None), 1)
        self.assertEqual(launcher.install("codex", run=never, euid=lambda: 501, plan=plan, find=lambda p: "/x/codex"), 0)
        never.assert_not_called()
        failed = launcher.install("codex", run=lambda c, **k: subprocess.CompletedProcess(c, 1), euid=lambda: 501, plan=plan,
                                  find=lambda p: None)
        self.assertEqual(failed, 1)
        manual = {"how": "manual", "command": None, "instruction": "guide"}
        self.assertEqual(launcher.install("codex", run=never, euid=lambda: 501, plan=manual, find=lambda p: None), 2)
