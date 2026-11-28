"""scripts/pulse.py: a beat wakes the coordinator only for new signals, within quiet hours, limits and usage."""
import datetime
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import pulse  # noqa: E402

NOON = datetime.datetime(2026, 11, 28, 12, 0, tzinfo=datetime.timezone.utc)


class PulseTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.data = Path(self.dir.name) / "data"
        self.project = Path(self.dir.name) / "shop"
        self.data.mkdir()
        self.project.mkdir()
        self.looks = []
        self.config({})

    def tearDown(self):
        self.dir.cleanup()

    def config(self, extra):
        base = {"enabled": True, "project": str(self.project), "provider": "claude", "owner": "Alex",
                "agent": {"id": "c1", "name": "Mochi", "isCoordinator": True},
                "team": [{"id": "o1", "name": "Otto", "job": "Developer"}], "quietFrom": 22, "quietTo": 7}
        (self.data / "pulse.json").write_text(json.dumps(dict(base, **extra)))

    def looker(self, answer):
        def look(config, signals, data, owner):
            self.looks.append([s["id"] for s in signals])
            return 0, answer
        return look

    def beat(self, when=NOON, answer=(), manual=False, usage=False):
        return pulse.beat(self.data, manual=manual, now=when, looker=self.looker(list(answer)), usage=lambda *_: usage)

    def fail_run(self, ident, end):
        with open(self.data / "routine-runs.jsonl", "a") as log:
            log.write(json.dumps({"run": ident, "routine": "r1", "project": str(self.project), "name": "Otto",
                                  "start": end, "end": end, "code": 1, "output": "tests failed"}) + "\n")

    def suggestions(self):
        path = self.data / "suggestions.jsonl"
        return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []

    def test_first_beat_only_notes_and_nothing_new_stays_silent(self):
        self.fail_run("old", "2026-11-28T11:00:00Z")
        self.assertEqual(self.beat()["skipped"], "first")
        self.assertEqual(self.beat(NOON + datetime.timedelta(minutes=15))["skipped"], "nothing")
        self.assertEqual(self.looks, [])

    def test_a_new_failure_wakes_the_coordinator_once(self):
        self.beat()
        self.fail_run("r-2", "2026-11-28T12:05:00Z")
        suggestion = {"text": "Die Tests sind rot. Soll Otto sie reparieren?", "task": "Repair the tests", "agent": "Otto",
                      "agentName": "Otto"}
        record = self.beat(NOON + datetime.timedelta(minutes=15), [suggestion])
        self.assertEqual(record["suggestions"], 1)
        self.assertEqual(self.looks, [["run:r-2"]])
        saved = self.suggestions()
        self.assertEqual(len(saved), 1)
        self.assertTrue(saved[0]["id"].startswith("idea-"))
        self.assertEqual(saved[0]["signals"], ["run:r-2"])
        self.beat(NOON + datetime.timedelta(minutes=30))
        self.assertEqual(len(self.looks), 1)

    def test_quiet_hours_usage_and_switch_hold_the_signals_back(self):
        self.beat()
        self.fail_run("r-3", "2026-11-28T12:05:00Z")
        night = datetime.datetime(2026, 11, 28, 23, 30).astimezone()
        self.assertEqual(self.beat(night)["skipped"], "quiet")
        self.assertEqual(self.beat(NOON + datetime.timedelta(minutes=20), usage=True)["skipped"], "usage")
        self.assertEqual(self.looks, [])
        # Once the gates open, the held signal is still there.
        self.beat(NOON + datetime.timedelta(minutes=30))
        self.assertEqual(self.looks, [["run:r-3"]])
        self.config({"enabled": False})
        self.assertEqual(self.beat(NOON + datetime.timedelta(hours=1))["skipped"], "off")

    def test_daily_limit_of_suggestions(self):
        self.config({"maxPerDay": 1})
        self.beat()
        idea = {"text": "x?", "task": "y", "agent": "", "agentName": "Mochi"}
        self.fail_run("a", "2026-11-28T12:05:00Z")
        self.beat(NOON + datetime.timedelta(minutes=15), [idea, idea])
        self.assertEqual(len(self.suggestions()), 1)
        self.fail_run("b", "2026-11-28T12:20:00Z")
        self.assertEqual(self.beat(NOON + datetime.timedelta(minutes=30))["skipped"], "limit")

    def test_parse_keeps_only_valid_suggestions_for_the_team(self):
        config = {"agent": {"id": "c1", "name": "Mochi"}, "team": [{"id": "o1", "name": "Otto"}]}
        output = 'Here:\n[{"text": "Tests rot. Reparieren?", "task": "fix", "agent": "@otto"},' \
                 ' {"text": "a", "task": "b", "agent": "Nobody"}, {"text": 3}, {"text": "c", "task": "d"}, {"text": "e", "task": "f"}]'
        found = pulse.parse_suggestions(output, config)
        self.assertEqual([s["agent"] for s in found], ["o1", "c1", "c1"])
        self.assertEqual(pulse.parse_suggestions("NOTHING_NEW", config), [])
        self.assertEqual(pulse.parse_suggestions("no json [here", config), [])

    def test_quiet_hours_across_midnight(self):
        night = datetime.datetime(2026, 11, 28, 23, 0)
        self.assertTrue(pulse.quiet_now({}, night))
        self.assertTrue(pulse.quiet_now({}, night.replace(hour=6)))
        self.assertFalse(pulse.quiet_now({}, night.replace(hour=7)))
        self.assertFalse(pulse.quiet_now({"quietFrom": 0, "quietTo": 0}, night))

    def test_declined_suggestions_reach_the_task(self):
        (self.data / "suggestion-answers.json").write_text(json.dumps({
            "idea-1": {"answer": "no", "text": "Soll Otto die README übersetzen?", "time": "2026-11-27T10:00:00Z"},
            "idea-2": {"answer": "yes", "text": "Tests reparieren?", "time": "2026-11-27T11:00:00Z"}}))
        refused = pulse.declined(self.data)
        self.assertEqual(refused, ["Soll Otto die README übersetzen?"])
        task = pulse.pulse_task({"team": [{"name": "Otto"}]}, [pulse.signal("x", "commit", "new")], refused, "Alex")
        self.assertIn("README", task)
        self.assertIn("NOTHING_NEW", task)

    def test_git_changes_are_signals(self):
        subprocess.run(["git", "init", "-q", str(self.project)], check=True)
        (self.project / "a.txt").write_text("x")
        kinds = [s["kind"] for s in pulse.project_changes(str(self.project))]
        self.assertEqual(kinds, ["changes"])


if __name__ == "__main__":
    unittest.main()
