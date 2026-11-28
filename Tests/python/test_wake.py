"""scripts/wake.sh: schedules and cancels only its own wakes, from a list that holds nothing but times."""
import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "scripts" / "wake.sh"


class WakeTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        root = Path(self.dir.name)
        self.times, self.state, self.log = root / "wake-times", root / "wake-state", root / "pmset.log"
        self.pmset = root / "pmset"
        self.pmset.write_text(f'#!/bin/sh\necho "$@" >> "{self.log}"\n')
        self.pmset.chmod(0o755)

    def tearDown(self):
        self.dir.cleanup()

    def run_helper(self):
        env = dict(os.environ, MOCHI_PMSET=str(self.pmset))
        subprocess.run(["/bin/sh", str(SCRIPT), str(self.times), str(self.state)], env=env, check=True, timeout=20)
        calls = self.log.read_text().splitlines() if self.log.exists() else []
        self.log.unlink(missing_ok=True)
        return calls

    def test_schedules_new_and_cancels_dropped_wakes(self):
        now = int(time.time())
        soon, later, far, past = now + 3600, now + 7200, now + 30 * 86400, now - 60
        self.times.write_text(f"{soon}\n{later}\n{far}\n{past}\nrm -rf /\n12345\n{soon}\n")
        calls = self.run_helper()
        self.assertEqual(len(calls), 2)
        self.assertTrue(all(c.startswith("schedule wake ") and c.endswith(" MochiSquad") for c in calls))
        self.assertEqual(self.state.read_text().split(), [str(soon), str(later)])
        # Unchanged list: nothing new is scheduled.
        self.assertEqual(self.run_helper(), [])
        # One time dropped: only that wake is cancelled.
        self.times.write_text(f"{soon}\n")
        calls = self.run_helper()
        self.assertEqual(len(calls), 1)
        self.assertTrue(calls[0].startswith("schedule cancel wake "))
        self.assertEqual(self.state.read_text().split(), [str(soon)])

    def test_a_wake_that_could_not_be_cancelled_is_tried_again(self):
        soon = int(time.time()) + 3600
        self.times.write_text(f"{soon}\n")
        self.run_helper()
        self.times.write_text("")
        self.pmset.write_text(f'#!/bin/sh\necho "$@" >> "{self.log}"\n[ "$2" = cancel ] && exit 1\nexit 0\n')
        self.assertEqual(len(self.run_helper()), 1)
        self.assertEqual(self.state.read_text().split(), [str(soon)])
        self.pmset.write_text(f'#!/bin/sh\necho "$@" >> "{self.log}"\n')
        self.assertEqual(len(self.run_helper()), 1)
        self.assertEqual(self.state.read_text(), "")

    def test_symlinked_or_missing_list_means_no_wakes(self):
        secret = Path(self.dir.name) / "secret"
        secret.write_text(f"{int(time.time()) + 3600}\n")
        self.times.symlink_to(secret)
        self.assertEqual(self.run_helper(), [])
        self.times.unlink()
        self.assertEqual(self.run_helper(), [])
        self.assertEqual(self.state.read_text(), "")


if __name__ == "__main__":
    unittest.main()
