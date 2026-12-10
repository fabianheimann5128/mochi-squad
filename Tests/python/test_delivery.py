"""Routines and watchers deliver reliably and calmly: a result wakes the closed app in the background, a failure is
told once, a watcher does not report the same situation twice, and a folder macOS keeps closed is said, not hidden.
No client runs and no app starts."""
import datetime
import json
import os
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import pulse  # noqa: E402
import routine  # noqa: E402

WATCH = {"id": "w1", "task": "Look at the shop page.", "quiet": True,
         "watch": {"condition": "The price of the lamp is below 200 €", "minutes": 120, "cooldown": 6, "night": True}}


def run_once(data, code, output, manual=False):
    """One run of the watcher with a made-up client answer; the app is never started."""
    with mock.patch.object(routine.common, "DATA", data), \
            mock.patch.object(routine, "build_spec", return_value={"provider": "claude", "account": ""}), \
            mock.patch.object(routine.common, "find_client", return_value="/bin/true"), \
            mock.patch.object(routine, "execute", return_value=(code, output, None)), \
            mock.patch.object(routine, "wake_app"):
        routine.run("w1", dict(WATCH, project="/tmp/p", agent={"id": "a"}), object(), manual, "", "messenger")
    return json.loads((data / "routine-runs.jsonl").read_text().splitlines()[-1])


DAY = datetime.datetime(2026, 12, 1, 14, 0)
NIGHT = datetime.datetime(2026, 12, 1, 23, 30)
WOKEN = ["/usr/bin/open", "-g", "-j", "-b", "com.example.squad", "--args", "--background-wake"]


class WakeTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.data = Path(folder.name)

    def wake(self, record, env, running=False, when=DAY):
        calls = []
        started = routine.wake_app(record, env, running=lambda bundle: running, opener=lambda args, **kw: calls.append(args),
                                   when=when, data=self.data)
        return started, calls

    def morning(self, when, running=False):
        calls = []
        started = routine.morning_wake({"MOCHI_APP_BUNDLE": "com.example.squad"}, running=lambda bundle: running,
                                       opener=lambda args, **kw: calls.append(args), when=when, data=self.data)
        return started, calls

    def test_a_result_starts_the_closed_app_in_the_background(self):
        started, calls = self.wake({"code": 0, "output": "Price 189 €"}, {"MOCHI_APP_BUNDLE": "com.example.squad"})
        self.assertTrue(started)
        # The app learns that it was woken, so it quits again once the result is told.
        self.assertEqual(calls, [WOKEN])
        self.assertFalse((self.data / routine.MORNING_MARKER).exists())

    def test_at_night_the_app_stays_closed_and_the_morning_job_starts_it(self):
        env = {"MOCHI_APP_BUNDLE": "com.example.squad"}
        # The app would only hold the result until 7: it is not started, the morning is noted instead.
        self.assertEqual(self.wake({"code": 0, "output": "Price 189 €"}, env, when=NIGHT), (False, []))
        self.assertTrue((self.data / routine.MORNING_MARKER).exists())
        # Still night: the morning job waits and keeps the note.
        self.assertEqual(self.morning(datetime.datetime(2026, 12, 2, 6, 59)), (False, []))
        self.assertTrue((self.data / routine.MORNING_MARKER).exists())
        # At 7 the closed app is started in the background, once.
        self.assertEqual(self.morning(datetime.datetime(2026, 12, 2, 7, 0)), (True, [WOKEN]))
        self.assertFalse((self.data / routine.MORNING_MARKER).exists())
        self.assertEqual(self.morning(datetime.datetime(2026, 12, 2, 7, 15)), (False, []))

    def test_the_morning_job_leaves_a_running_app_alone(self):
        (self.data / routine.MORNING_MARKER).touch()
        # The app's own timer tells what waited; opening it again would bring its window to the front.
        self.assertEqual(self.morning(datetime.datetime(2026, 12, 2, 7, 0), running=True), (False, []))
        self.assertFalse((self.data / routine.MORNING_MARKER).exists())

    def test_the_morning_note_stays_when_the_app_could_not_be_started(self):
        (self.data / routine.MORNING_MARKER).touch()

        def failing(args, **kw):
            raise OSError("open failed")
        started = routine.morning_wake({"MOCHI_APP_BUNDLE": "com.example.squad"}, running=lambda bundle: False,
                                       opener=failing, when=datetime.datetime(2026, 12, 2, 7, 0), data=self.data)
        self.assertFalse(started)
        # Not lost: the next launch of the app or the next morning still tells what waited.
        self.assertTrue((self.data / routine.MORNING_MARKER).exists())

    def test_nothing_worth_telling_leaves_no_morning_note(self):
        env = {"MOCHI_APP_BUNDLE": "com.example.squad"}
        self.assertEqual(self.wake({"code": 0, "silent": True}, env, when=NIGHT), (False, []))
        self.assertEqual(self.wake({"code": 0, "manual": True}, env, when=NIGHT), (False, []))
        self.assertFalse((self.data / routine.MORNING_MARKER).exists())

    def test_main_runs_the_morning_job(self):
        with mock.patch.object(routine, "morning_wake") as morning, mock.patch.object(routine, "find_routine") as find:
            routine.main(["--morning"])
        morning.assert_called_once()
        find.assert_not_called()

    def test_nothing_starts_without_news_a_bundle_or_a_closed_app(self):
        env = {"MOCHI_APP_BUNDLE": "com.example.squad"}
        self.assertEqual(self.wake({"code": 0, "silent": True}, env), (False, []))
        self.assertEqual(self.wake({"code": 1, "repeated": True}, env), (False, []))
        self.assertEqual(self.wake({"code": 75}, env), (False, []))
        # A run the user stopped under "Running tasks" is no news either.
        self.assertEqual(self.wake({"code": 143, "stopped": True}, env), (False, []))
        self.assertEqual(self.wake({"code": 0, "manual": True}, env), (False, []))
        self.assertEqual(self.wake({"code": 0}, {}), (False, []))
        self.assertEqual(self.wake({"code": 0}, env, running=True), (False, []))
        # Working again after a failure is news, even when there is nothing new otherwise.
        self.assertTrue(self.wake({"code": 0, "silent": True, "recovered": True}, env)[0])

    def test_a_finished_run_wakes_the_app(self):
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            with mock.patch.object(routine.common, "DATA", data), \
                    mock.patch.object(routine, "build_spec", return_value={"provider": "claude", "account": ""}), \
                    mock.patch.object(routine.common, "find_client", return_value="/bin/true"), \
                    mock.patch.object(routine, "execute", return_value=(0, "All done.", None)), \
                    mock.patch.object(routine, "wake_app") as wake:
                routine.run("r1", {"project": "/tmp/p", "agent": {"id": "a"}}, object(), False, "", "messenger")
            record = json.loads((data / "routine-runs.jsonl").read_text().splitlines()[-1])
            wake.assert_called_once()
            self.assertEqual(wake.call_args[0][0]["run"], record["run"])


class FailureTests(unittest.TestCase):
    def test_a_failure_is_told_once_then_daily_and_its_end_once(self):
        with tempfile.TemporaryDirectory() as data:
            start = datetime.datetime(2026, 12, 1, 9, 0)
            self.assertIsNone(routine.note_outcome("w1", 0, data, start))
            self.assertEqual(routine.note_outcome("w1", 1, data, start), "first")
            for minutes in (15, 30, 600):
                self.assertEqual(routine.note_outcome("w1", 1, data, start + datetime.timedelta(minutes=minutes)), "quiet")
            # Skipped runs change nothing.
            self.assertIsNone(routine.note_outcome("w1", 75, data, start))
            # Another kind of failure is told.
            self.assertEqual(routine.note_outcome("w1", 127, data, start + datetime.timedelta(hours=11)), "first")
            self.assertEqual(routine.note_outcome("w1", 127, data, start + datetime.timedelta(hours=36)), "again")
            self.assertEqual(routine.note_outcome("w1", 127, data, start + datetime.timedelta(hours=37)), "quiet")
            self.assertEqual(routine.note_outcome("w1", 0, data, start + datetime.timedelta(hours=38)), "recovered")
            self.assertIsNone(routine.note_outcome("w1", 0, data, start + datetime.timedelta(hours=39)))

    def test_a_failing_watcher_reports_once_not_every_quarter_hour(self):
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            first = run_once(data, 1, "No connection.")
            self.assertEqual(first.get("failure"), "first")
            self.assertTrue(routine.deliverable(first))
            again = run_once(data, 1, "No connection.")
            self.assertTrue(again.get("repeated"))
            self.assertFalse(routine.deliverable(again))
            # A test run the user starts always answers.
            mine = run_once(data, 1, "No connection.", manual=True)
            self.assertTrue(routine.deliverable(mine))
            back = run_once(data, 0, "Price 229 €.\nNOTHING_NEW")
            self.assertTrue(back.get("silent") and back.get("recovered"))
            self.assertTrue(routine.deliverable(back))
            # The pulse does not look at a failure the user already knows about.
            since = datetime.datetime(2000, 1, 1, tzinfo=datetime.timezone.utc)
            found = pulse.failed_runs(data, since, "/tmp/p")
            self.assertEqual(len(found), 2)


class OnceTests(unittest.TestCase):
    def test_the_watcher_knows_its_last_report_and_what_it_saw_since(self):
        text = routine.routine_task(WATCH, "Alex", previous="The lamp costs 189 €.", seen="The lamp costs 229 €.")
        self.assertIn("What you last reported to Alex", text)
        self.assertIn("The lamp costs 189 €.", text)
        self.assertIn("The lamp costs 229 €.", text)
        self.assertIn("same as in your last report", text)
        # Without an earlier report there is nothing to compare with.
        self.assertNotIn("same as in your last report", routine.routine_task(WATCH, "Alex"))

    def test_the_same_report_again_stays_silent(self):
        self.assertTrue(routine.same_report("The lamp  costs 189 €.\n", "the lamp costs 189 €."))
        self.assertFalse(routine.same_report("The lamp costs 179 €.", "The lamp costs 189 €."))
        self.assertFalse(routine.same_report("The lamp costs 189 €.", ""))
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            first = run_once(data, 0, "The lamp costs 189 €.")
            self.assertFalse(first.get("silent"))
            self.assertEqual(routine.previous_output("w1", data=data), "The lamp costs 189 €.")
            # After its rest the condition still holds and nothing changed: no second report.
            routine.last_file("w1", data, ".fired").unlink()
            second = run_once(data, 0, "The lamp costs 189 €.")
            self.assertTrue(second.get("silent"))
            self.assertFalse(routine.deliverable(second))

    def test_what_a_check_saw_is_kept_until_the_next_report(self):
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            run_once(data, 0, "The lamp costs 189 €.")
            run_once(data, 0, "The lamp costs 229 €.\nNOTHING_NEW")
            self.assertEqual(routine.last_seen("w1", data), "The lamp costs 229 €.")
            run_once(data, 0, "The lamp costs 179 €.")
            self.assertEqual(routine.last_seen("w1", data), "")


class FolderTests(unittest.TestCase):
    def test_an_unreadable_folder_is_no_empty_folder(self):
        with tempfile.TemporaryDirectory() as data, tempfile.TemporaryDirectory() as watched:
            closed = Path(watched) / "closed"
            closed.mkdir()
            (closed / "a.txt").write_text("x")
            os.chmod(closed, 0)
            try:
                if os.access(closed, os.R_OK):
                    self.skipTest("running with rights that read any folder")
                self.assertIsNone(routine.folder_state(closed))
                self.assertIsNone(routine.folder_changed("w1", closed, data))
            finally:
                os.chmod(closed, 0o700)

    def test_new_files_in_subfolders_count(self):
        with tempfile.TemporaryDirectory() as data, tempfile.TemporaryDirectory() as watched:
            inner = Path(watched) / "Invoices" / "2026"
            inner.mkdir(parents=True)
            routine.baseline("w1", watched, data)
            (inner / "bill.pdf").write_text("x")
            self.assertTrue(routine.folder_changed("w1", watched, data))

    def test_a_closed_folder_is_said_once_with_how_to_allow_it(self):
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            item = {"id": "f1", "folder": "/Users/x/Downloads", "project": "/tmp/p", "agent": {"id": "a", "name": "Mochi"}}
            with mock.patch.object(routine, "wake_app") as wake, mock.patch.object(routine, "t", lambda en, de: en):
                when = datetime.datetime(2026, 12, 1, 9, 0)
                self.assertTrue(routine.no_access("f1", item, data, when))
                self.assertFalse(routine.no_access("f1", item, data, when + datetime.timedelta(minutes=15)))
                self.assertFalse(routine.no_access("f1", item, data, when + datetime.timedelta(days=3)))
            lines = (data / "routine-runs.jsonl").read_text().splitlines()
            self.assertEqual(len(lines), 1)
            record = json.loads(lines[0])
            self.assertEqual(record["code"], routine.NO_ACCESS)
            self.assertIn("Downloads", record["output"])
            self.assertIn("Privacy & Security", record["output"])
            self.assertTrue(routine.deliverable(record))
            wake.assert_called_once()

    def test_main_reports_a_closed_folder_instead_of_staying_silent(self):
        with tempfile.TemporaryDirectory() as data, tempfile.TemporaryDirectory() as watched:
            rid = str(uuid.uuid4())[:8]
            Path(data, "routines.json").write_text(json.dumps([{"id": rid, "active": True, "trigger": "folder", "folder": watched,
                                                                "provider": "claude", "project": watched, "task": "t", "agent": {}}]))
            with mock.patch.object(common, "DATA", Path(data)), mock.patch.object(routine, "run") as run, \
                    mock.patch.object(routine, "folder_state", return_value=None), \
                    mock.patch.object(routine, "no_access") as told:
                routine.main([rid])
            run.assert_not_called()
            told.assert_called_once()

    def test_a_folder_that_is_gone_is_told_once_not_every_quarter_hour(self):
        with tempfile.TemporaryDirectory() as data:
            rid = str(uuid.uuid4())[:8]
            gone = str(Path(data) / "gone")
            Path(data, "routines.json").write_text(json.dumps([{"id": rid, "active": True, "trigger": "folder", "folder": gone,
                                                                "provider": "claude", "project": data, "task": "t", "agent": {}}]))
            with mock.patch.object(common, "DATA", Path(data)), mock.patch.object(routine, "wake_app"):
                for _ in range(3):
                    routine.main([rid])
            lines = [json.loads(line) for line in Path(data, "routine-runs.jsonl").read_text().splitlines()]
            self.assertEqual(len(lines), 1)
            self.assertEqual(lines[0]["code"], routine.FOLDER_GONE)
            self.assertEqual(lines[0]["failure"], "first")
            # After a day it is said once more.
            later = datetime.datetime.now() + datetime.timedelta(days=1, minutes=1)
            self.assertFalse(routine.failing_quietly(rid, routine.FOLDER_GONE, data, later))


if __name__ == "__main__":
    unittest.main()
