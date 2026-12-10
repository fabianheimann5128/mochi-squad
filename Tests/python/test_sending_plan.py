"""The sending plan of the app "Job applications" (launch audit, wave 1): the routine stops at the daily limit in code,
and the chat tool can set the limit and tells the model that switching on waits for the user's click in the app."""
import datetime
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import bridge  # noqa: E402
import routine  # noqa: E402

PLAN = {"id": "app-applications", "task": "Send the next job application.",
        "pace": {"minutes": 20, "from": 5, "until": 21, "days": [], "limit": 3}}


class DailyLimitTests(unittest.TestCase):
    def test_no_run_after_the_daily_limit_until_the_next_day(self):
        with tempfile.TemporaryDirectory() as data:
            morning = datetime.datetime(2026, 12, 10, 9, 0)
            for minute in range(3):
                self.assertIsNone(routine.pace_rest("app-applications", PLAN, morning, data))
                routine.note_paced("app-applications", data, when=morning + datetime.timedelta(minutes=minute))
            self.assertEqual(routine.pace_rest("app-applications", PLAN, morning + datetime.timedelta(hours=3), data), "limit")
            tomorrow = morning + datetime.timedelta(days=1)
            self.assertIsNone(routine.pace_rest("app-applications", PLAN, tomorrow, data))


class PlanToolTests(unittest.TestCase):
    def test_the_tool_takes_a_daily_limit_and_says_switching_on_needs_the_app(self):
        tool = bridge.TOOLS["applications_plan"]
        self.assertIn("daily_limit", tool["inputSchema"]["properties"])
        self.assertIn("daily_limit", tool["inputSchema"]["required"])
        self.assertIn("click in the app", tool["description"])
        self.assertIn("never from a messenger", tool["description"])


if __name__ == "__main__":
    unittest.main()
