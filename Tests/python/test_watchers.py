"""Watchers (0.3.4): routines that check a condition and report only when it is met; quiet at night and after a
report, so they cost nothing then. No client runs."""
import datetime
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import routine  # noqa: E402

WATCH = {"id": "w1", "task": "Look at the shop page.", "quiet": True,
         "watch": {"condition": "The price of the lamp is below 200 €", "minutes": 120, "cooldown": 6, "night": True}}


class WatcherTests(unittest.TestCase):
    def test_the_task_names_the_condition_as_information_and_ends_with_nothing_new(self):
        text = routine.routine_task(WATCH, "Alex", previous="Price 229 €")
        self.assertIn("The price of the lamp is below 200 €", text)
        self.assertIn("information", text)
        self.assertIn("NOTHING_NEW alone on the last line", text)
        self.assertIn("Price 229 €", text)
        self.assertIn("never send, buy, publish or delete", text)

    def test_nights_and_the_rest_after_a_report_cost_nothing(self):
        with tempfile.TemporaryDirectory() as data:
            night = datetime.datetime(2026, 12, 1, 23, 30)
            day = datetime.datetime(2026, 12, 1, 14, 0)
            self.assertEqual(routine.watch_rest("w1", WATCH, night, data), "night")
            self.assertIsNone(routine.watch_rest("w1", WATCH, day, data))
            awake = dict(WATCH, watch=dict(WATCH["watch"], night=False))
            self.assertIsNone(routine.watch_rest("w1", awake, night, data))
            routine.note_fired("w1", data, when=day)
            self.assertEqual(routine.watch_rest("w1", WATCH, day + datetime.timedelta(hours=2), data), "cooldown")
            self.assertIsNone(routine.watch_rest("w1", WATCH, day + datetime.timedelta(hours=7), data))
            # An ordinary routine never rests.
            self.assertIsNone(routine.watch_rest("r1", {"id": "r1", "task": "x"}, night, data))

    def test_what_it_saw_is_kept_short_and_silent_stays_silent(self):
        output = "The lamp costs 229 € today.\nNOTHING_NEW"
        self.assertTrue(routine.silent(output))
        self.assertEqual(routine.seen_line(output), "The lamp costs 229 € today.")
        self.assertEqual(routine.seen_line("NOTHING_NEW"), "")
        self.assertFalse(routine.silent("The price fell to 189 €! NOTHING_NEW was not the case."))


if __name__ == "__main__":
    unittest.main()
