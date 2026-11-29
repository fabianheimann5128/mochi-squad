"""Mac findings of the audit of 29 Nov 2026 (M09, M14, M18, M20, M27, M28, M30, M31, M33) in the Python helpers.

Everything runs on scratch folders with stand-ins: no client, no model, no account, no git of the user.
"""
import json
import os
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import codex_models  # noqa: E402
import common  # noqa: E402
import compact  # noqa: E402
import launcher  # noqa: E402
import limits  # noqa: E402
import pulse  # noqa: E402
import routine  # noqa: E402
import toml_lite  # noqa: E402


def chat(folder, *texts):
    """A small Claude history with the given user messages."""
    journal = Path(folder) / "chat.jsonl"
    journal.write_text("".join(json.dumps({"type": "user", "message": {"content": text}}) + "\n" for text in texts))
    return journal


class CompactTests(unittest.TestCase):
    def test_m09_a_short_chat_goes_on_as_it_is_without_a_client(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(compact.subprocess, "run") as run:
            journal = chat(folder, "Hi, please look at the report.")
            result = compact.summarise("claude", "codex", str(journal), keep_short=True)
            self.assertEqual(result["summary"], "User: Hi, please look at the report.")
            self.assertEqual(result["revision"], compact.revision(journal))
            run.assert_not_called()
            # Tidying up still says there is nothing to do.
            self.assertIn("error", compact.summarise("claude", "claude", str(journal)))
            empty = Path(folder) / "empty.jsonl"
            empty.write_text("")
            self.assertTrue(compact.summarise("claude", "claude", str(empty), keep_short=True)["summary"])

    def test_m20_the_conversation_goes_on_standard_input_never_in_the_arguments(self):
        secret = "Private detail " + "x" * 300
        with tempfile.TemporaryDirectory() as folder:
            journal = chat(folder, secret)
            calls = []

            def fake_run(args, **kwargs):
                calls.append((args, kwargs))
                return subprocess.CompletedProcess(args, 0, "Summary", "")
            with mock.patch.object(compact.common, "find_client", return_value="/bin/claude"), \
                 mock.patch.object(compact.common, "use_account"), \
                 mock.patch.object(compact.subprocess, "run", side_effect=fake_run):
                result = compact.summarise("claude", "claude", str(journal))
        self.assertEqual(result["summary"], "Summary")
        args, kwargs = calls[0]
        self.assertFalse(any("Private detail" in str(arg) for arg in args))
        self.assertIn("Private detail", kwargs["input"])
        # Codex reads it from standard input when the prompt is "-".
        self.assertEqual(compact.codex_command("/bin/codex", "-", "/tmp/x", "/tmp/x/o.txt")[-1], "-")


class LimitRaceTests(unittest.TestCase):
    def test_m14_two_reports_at_once_keep_both_windows(self):
        later = int(time.time()) + 3600
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            real = common.read_json
            gate = threading.Barrier(2, timeout=5)

            def slow_read(path, default):
                # Both writers have read the old record before either writes: the race the lock must close.
                value = real(path, default)
                try:
                    gate.wait(timeout=0.5)
                except threading.BrokenBarrierError:
                    pass
                return value
            reports = [{"five_hour": {"used_percentage": 40, "resets_at": later}},
                       {"seven_day": {"used_percentage": 20, "resets_at": later + 99}}]
            with mock.patch.object(limits.common, "read_json", side_effect=slow_read):
                threads = [threading.Thread(target=limits.remember_claude, args=(rates, data), kwargs={"partial": True})
                           for rates in reports]
                for thread in threads:
                    thread.start()
                for thread in threads:
                    thread.join()
            stored = limits.claude(data)
        self.assertEqual((stored["five"]["percent"], stored["week"]["percent"]), (40.0, 20.0))


class StatusTests(unittest.TestCase):
    def test_m18_plans_of_two_programs_with_one_id_keep_their_own_state(self):
        with tempfile.TemporaryDirectory() as folder:
            homes = {"claude": [Path(folder) / "claude" / "work"], "codex": [Path(folder) / "codex" / "work"]}
            with mock.patch.object(launcher.common, "find_client", return_value="/bin/x"), \
                 mock.patch.object(launcher.common, "extra_homes", side_effect=lambda provider, *_: homes[provider]), \
                 mock.patch.object(launcher, "login_state", side_effect=lambda provider, *a, **k: (provider == "claude", "")):
                report = launcher.status()
        self.assertEqual(report["plans"], {"claude:work": True, "codex:work": False})


class PulseCursorTests(unittest.TestCase):
    def test_m27_a_git_failure_is_no_proof_that_the_commit_is_gone(self):
        answers = {"rev-parse": (0, "newtip\n"), "rev-list": (128, ""), "status": (0, "")}

        def fake(project, *args):
            if args[:2] == ("rev-parse", "--verify"):
                return verify
            return answers.get(args[0], (0, ""))
        for verify, rewritten in (((128, ""), False), (None, False), ((0, "old\n"), False), ((1, ""), True)):
            with mock.patch.object(pulse, "git_run", side_effect=fake):
                found, reached = pulse.project_changes("/nowhere", "old")
            commits = [s["id"] for s in found if s["kind"] == "commit"]
            if rewritten:
                self.assertEqual((commits, reached), (["commit:newtip"], "newtip"), verify)
            else:
                self.assertEqual((commits, reached), ([], "old"), verify)


class RoutineOutputTests(unittest.TestCase):
    def test_m28_an_error_without_result_text_keeps_its_reason(self):
        stream = "\n".join(json.dumps(e) for e in (
            {"type": "system", "subtype": "init"},
            {"type": "result", "subtype": "error_during_execution", "is_error": True, "errors": ["Credit balance is too low"]}))
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(common, "DATA", Path(folder)):
            self.assertEqual(routine.claude_answer(stream), "The run ended with an error: Credit balance is too low")
            # Without messages, the kind of error still says something; the raw event never appears.
            bare = json.dumps({"type": "result", "subtype": "error_max_turns", "is_error": True})
            self.assertEqual(routine.claude_answer(bare), "The run ended with an error: error max turns")
            # A normal answer stays as it is.
            self.assertEqual(routine.claude_answer(json.dumps({"type": "result", "subtype": "success", "result": "ok"})), "ok")

    def test_m33_a_long_output_is_read_line_by_line_and_kept_short(self):
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "long.py"
            script.write_text(
                "import json\n"
                "for i in range(20000):\n"
                "    print(json.dumps({'type': 'assistant', 'message': {'content': 'step %d ' % i + 'x' * 200}}))\n"
                "    print('plain line %d' % i)\n"
                "print(json.dumps({'type': 'result', 'result': 'Done.'}))\n")
            seen = []

            def read(lines):
                answer = routine.claude_answer(lines)
                seen.append(type(lines).__name__)
                return answer
            with mock.patch.object(common, "DATA", Path(folder)):
                code, output, errors = routine.stream_run([sys.executable, "-I", str(script)], folder, dict(os.environ), read)
            self.assertEqual((code, output, errors), (0, "Done.", ""))
            self.assertNotEqual(seen, ["str"])  # the lines came one by one, not as one text
            # Plain text alone is cut to the end that matters.
            plain = routine.claude_answer(("line %d" % i for i in range(100000)))
            self.assertLessEqual(len(plain), routine.KEEP)
            self.assertTrue(plain.endswith("line 99999"))

    def test_m33_a_run_that_takes_too_long_is_stopped(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(subprocess.TimeoutExpired):
                routine.stream_run([sys.executable, "-I", "-c", "import time; time.sleep(30)"], folder, dict(os.environ),
                                   lambda lines: "".join(lines), timeout=0.5)


class CodexModelsTests(unittest.TestCase):
    def test_m30_a_failed_fetch_puts_the_earlier_list_back(self):
        with tempfile.TemporaryDirectory() as root:
            home, bin_dir = Path(root) / "codex", Path(root) / "bin"
            home.mkdir(); bin_dir.mkdir()
            (home / "auth.json").write_text("{}")
            earlier = '{"models":[]}'
            (home / "models_cache.json").write_text(earlier)
            fake = bin_dir / "codex"
            fake.write_text('#!/bin/sh\necho "{}" > "$CODEX_HOME/models_cache.json"\n')
            fake.chmod(0o755)
            with mock.patch.object(codex_models.common, "codex_home", return_value=home), \
                 mock.patch.object(codex_models.common, "find_client", return_value=str(fake)):
                self.assertEqual(codex_models.fetch(), (False, "fetch"))
            self.assertEqual((home / "models_cache.json").read_text(), earlier)
            self.assertEqual((home / "models_cache.json.failed").read_text().strip(), "{}")
            self.assertFalse((home / "models_cache.json.unusable").exists())


class TomlTests(unittest.TestCase):
    def test_m31_an_invalid_value_is_refused_and_the_file_left_alone(self):
        with self.assertRaises(toml_lite.Error):
            toml_lite.parse("quiet = maybe\n")
        for valid in ("a = true", "a = 1_000", "a = 0xDEAD_beef", "a = 3.14", "a = 5e+22", "a = -inf",
                      "a = 1979-05-27T07:32:00Z", "a = 1979-05-27 07:32:00.5-07:00", "a = 07:32:00", "a = 1979-05-27"):
            toml_lite.parse(valid)
        for invalid in ("a = 01", "a = 1__0", "a = True", "a = 1.", "a = .5", "a = -0x1F"):
            with self.assertRaises(toml_lite.Error, msg=invalid):
                toml_lite.parse(invalid)
        with tempfile.TemporaryDirectory() as home:
            config = Path(home) / "config.toml"
            config.write_text("quiet = maybe\n")
            self.assertFalse(launcher.trust_codex_folder("/Users/x/Squad", home))
            self.assertEqual(config.read_text(), "quiet = maybe\n")


if __name__ == "__main__":
    unittest.main()
