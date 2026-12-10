"""A running routine can be seen and stopped from the app (audit of 10 December 2026, finding 19).
Nothing here runs a client or launchd."""
import json
import os
import signal
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import pulse  # noqa: E402
import routine  # noqa: E402


class LockTests(unittest.TestCase):
    def test_the_lock_holds_the_process_id_of_the_run(self):
        with tempfile.TemporaryDirectory() as folder:
            lock = routine.single_run("r1", folder)
            self.assertEqual((Path(folder) / "r1.lock").read_text(), str(os.getpid()))
            # A second start that finds the routine busy leaves the id alone.
            self.assertIsNone(routine.single_run("r1", folder))
            self.assertEqual((Path(folder) / "r1.lock").read_text(), str(os.getpid()))
            lock.close()

    def test_an_old_longer_content_is_replaced(self):
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / "r1.lock").write_text("123456789012")
            lock = routine.single_run("r1", folder)
            self.assertEqual((Path(folder) / "r1.lock").read_text(), str(os.getpid()))
            lock.close()


class StopTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.data = Path(self.dir.name)
        routine.STOPPED.clear()
        self.addCleanup(routine.STOPPED.clear)
        self.addCleanup(self.dir.cleanup)

    def run_stopped(self, by_user=True):
        """One run whose client gets a SIGTERM halfway through: from the user (the app marks the stop first) or not."""
        if by_user:
            (self.data / "locks").mkdir(exist_ok=True)
            routine.stop_marker("r1", self.data / "locks").write_text("")

        def execute(spec, binary):
            os.kill(os.getpid(), signal.SIGTERM)
            raise AssertionError("the stop must end the run")
        before = routine.stoppable(False)
        self.addCleanup(signal.signal, signal.SIGTERM, before)
        records, woken = [], []
        with mock.patch.object(common, "DATA", self.data), \
                mock.patch.object(routine, "build_spec", return_value={"provider": "claude", "account": ""}), \
                mock.patch.object(common, "find_client", return_value="/bin/true"), \
                mock.patch.object(routine, "execute", side_effect=execute), \
                mock.patch.object(routine, "append_record", side_effect=records.append), \
                mock.patch.object(routine, "wake_app", side_effect=lambda record: woken.append(record)):
            routine.run("r1", {"project": self.dir.name, "agent": {"name": "Mira"}}, object(), False, "", "messenger")
        self.woken = woken
        return records

    def test_a_stopped_run_ends_in_the_log_as_stopped(self):
        records = self.run_stopped()
        self.assertEqual(len(records), 1)
        self.assertTrue(records[0]["stopped"])
        self.assertNotIn("interrupted", records[0])
        self.assertEqual(records[0]["code"], 143)
        self.assertIn("end", records[0])
        # The marker is used up.
        self.assertFalse(routine.stop_marker("r1", self.data / "locks").exists())
        self.assertFalse(routine.deliverable(records[0]))

    def test_a_sigterm_without_the_marker_is_an_interruption(self):
        # launchd reloading the job ends the run too: that is not the user's doing.
        with mock.patch.object(routine, "note_outcome") as outcome:
            records = self.run_stopped(by_user=False)
        self.assertEqual(len(records), 1)
        self.assertTrue(records[0]["interrupted"])
        self.assertNotIn("stopped", records[0])
        self.assertEqual(records[0]["code"], 143)
        self.assertNotIn("by you", records[0]["output"])
        # No failure to tell, no failure in a row, and the app is not woken for it.
        self.assertFalse(routine.deliverable(records[0]))
        outcome.assert_not_called()
        self.assertFalse(routine.wake_app(records[0], env={"MOCHI_APP_BUNDLE": "x.y"}, running=lambda _: False,
                                          opener=lambda *a, **k: self.fail("must not start the app")))

    def test_taking_the_lock_clears_an_old_stop_marker(self):
        locks = self.data / "locks"
        locks.mkdir()
        routine.stop_marker("r1", locks).write_text("")
        lock = routine.single_run("r1", locks)
        self.addCleanup(lock.close)
        self.assertFalse(routine.stopped_by_user("r1", locks))

    def test_main_puts_the_old_handler_back(self):
        rid = "s1"
        Path(self.data, "routines.json").write_text(json.dumps([{"id": rid, "active": True, "provider": "claude",
                                                                 "project": self.dir.name, "task": "t", "agent": {}}]))
        before = signal.getsignal(signal.SIGTERM)
        with mock.patch.object(common, "DATA", self.data), mock.patch.object(routine, "run"):
            routine.main([rid])
        self.assertIs(signal.getsignal(signal.SIGTERM), before)

    def test_a_stopped_run_is_no_failure_for_the_pulse(self):
        rows = [{"project": "/p", "code": 143, "stopped": True, "output": "Stopped by you.", "end": "2026-12-10T10:00:00Z"},
                {"project": "/p", "code": 143, "interrupted": True, "output": "Interrupted.", "end": "2026-12-10T10:00:00Z"},
                {"project": "/p", "code": 1, "output": "Broken", "end": "2026-12-10T10:00:00Z"}]
        (self.data / "routine-runs.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n")
        found = pulse.failed_runs(self.data, None, "/p")
        self.assertEqual(len(found), 1)
        self.assertIn("Broken", found[0]["text"])


if __name__ == "__main__":
    unittest.main()
