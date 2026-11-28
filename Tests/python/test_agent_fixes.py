"""Fixes for routines, briefings and kept chats (audit of 28 November 2026). Nothing here runs a client or launchd."""
import json
import os
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import history  # noqa: E402
import launcher  # noqa: E402
import routine  # noqa: E402


class _Lock:
    def close(self):
        pass


class FolderRunTests(unittest.TestCase):
    """05: a folder run that is followed by a second one reads the routine again before it."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.folder = self.dir.name
        self.base = {"id": "abc12345", "trigger": "folder", "folder": self.folder, "active": True, "task": "Look", "agent": {}}

    def tearDown(self):
        self.dir.cleanup()

    def main(self, states):
        """Runs routine.main with the routine as it reads at each look; returns how many runs started."""
        reads = iter(states)
        last = [states[-1]]

        def find(_id, _path=None):
            try:
                last[0] = next(reads)
            except StopIteration:
                pass
            return last[0]

        runs = []
        with mock.patch.object(routine, "find_routine", side_effect=find), \
                mock.patch.object(routine, "single_run", return_value=_Lock()), \
                mock.patch.object(routine, "folder_changed", return_value=True), \
                mock.patch.object(routine, "run", side_effect=lambda *a, **k: runs.append(a[1])):
            routine.main(["abc12345"])
        return runs

    def test_two_runs_while_awake(self):
        self.assertEqual(len(self.main([self.base, self.base, self.base])), 2)

    def test_archived_between_runs_stops_the_follow_up(self):
        asleep = dict(self.base, sleeping=True)
        self.assertEqual(len(self.main([self.base, self.base, asleep])), 1)

    def test_removed_between_runs_does_not_fall_back_to_the_old_routine(self):
        self.assertEqual(len(self.main([self.base, self.base, None])), 1)

    def test_paused_between_runs_stops_the_follow_up(self):
        self.assertEqual(len(self.main([self.base, self.base, dict(self.base, active=False)])), 1)

    def test_archived_while_waiting_for_the_lock(self):
        self.assertEqual(len(self.main([self.base, dict(self.base, sleeping=True)])), 0)

    def test_sleeping_before_the_start(self):
        self.assertEqual(len(self.main([dict(self.base, sleeping=True)])), 0)


def spec(project, **agent):
    base = {"name": "Mira", "job": "researcher", "canEdit": True}
    base.update(agent)
    return launcher.validate_spec({"provider": "claude", "project": project, "task": "Tidy up the downloads.",
                                   "sessionId": str(uuid.uuid4()), "owner": "Alex", "agent": base})


class AccessBriefingTests(unittest.TestCase):
    """70: what needs a yes is said once per kind of access, so no two sentences disagree."""

    def test_full_access_with_the_computer_has_one_exception(self):
        with tempfile.TemporaryDirectory() as project:
            prompt = launcher.build_prompt(spec(project, fullAccess=True, computerUse=True))
            self.assertIn("The one exception", prompt)
            self.assertIn("also when you operate the computer", prompt)
            self.assertNotIn("never send, buy or delete", prompt)
            self.assertNotIn("Do not publish or upload anything", prompt)
            self.assertEqual(prompt.count("costs money"), 1)

    def test_restricted_computer_use_asks_before_sending_buying_deleting(self):
        with tempfile.TemporaryDirectory() as project:
            prompt = launcher.build_prompt(spec(project, computerUse=True))
            self.assertIn("do not send, buy or delete anything through the computer", prompt)
            self.assertIn("Do not publish or upload anything", prompt)
            self.assertNotIn("The one exception", prompt)

    def test_routines_never_run_with_the_full_access_text(self):
        with tempfile.TemporaryDirectory() as project:
            raw = launcher.validate_spec({"provider": "claude", "project": project, "task": "Go.", "sessionId": str(uuid.uuid4()),
                                          "owner": "Alex", "unattended": True, "agent": {"name": "Mira", "fullAccess": True}})
            prompt = launcher.build_prompt(raw)
            self.assertNotIn("full access", prompt)
            self.assertIn("Do not publish or upload anything", prompt)


class GroupBriefingLimitTests(unittest.TestCase):
    """68: members beyond the twelfth are counted in the briefing instead of left out silently."""

    def test_more_members_are_named_as_a_count(self):
        with tempfile.TemporaryDirectory() as project:
            notes = [f"M{i} (Agent), last task: t{i}" for i in range(14)]
            raw = launcher.validate_spec({"provider": "claude", "project": project, "task": "Go.", "sessionId": str(uuid.uuid4()),
                                          "owner": "Alex", "agent": {"name": "Mira"}, "group": "Ops", "groupNotes": notes, "groupMore": 3})
            self.assertEqual(len(raw["groupNotes"]), launcher.GROUP_NOTES)
            self.assertEqual(raw["groupMore"], 5)
            self.assertIn("and 5 more colleagues in the group", launcher.build_prompt(raw))

    def test_count_is_checked(self):
        with tempfile.TemporaryDirectory() as project:
            for wrong in (True, -1, "7", 10**9):
                raw = launcher.validate_spec({"provider": "claude", "project": project, "task": "Go.", "sessionId": str(uuid.uuid4()),
                                              "owner": "Alex", "agent": {"name": "Mira"}, "group": "Ops", "groupNotes": ["Lia"], "groupMore": wrong})
                self.assertEqual(raw["groupMore"], 0)
                self.assertNotIn("more colleague", launcher.build_prompt(raw))


class KeptChatsTests(unittest.TestCase):
    """29: chats of a deleted agent stay under "More chats" through the squad's own list."""

    def test_kept_chats_are_listed_for_their_squad_only(self):
        with tempfile.TemporaryDirectory() as folder:
            project = os.path.realpath(folder)
            rollout = Path(folder) / "rollout-2026-11-28T10-00-00-abc.jsonl"
            rollout.write_text(json.dumps({"type": "event_msg", "payload": {"type": "user_message", "message": "Plan the launch"}}) + "\n")
            (Path(folder) / "agents.json").write_text("[]")
            (Path(folder) / "kept-chats.json").write_text(json.dumps([
                {"project": folder, "path": str(rollout)}, {"project": "/elsewhere", "path": str(rollout)},
                {"project": folder, "path": "/etc/hosts"}, {"project": folder}, "nonsense"]))
            items = history.archived_chats(project, set(), data=folder)
            self.assertEqual([(i["provider"], i["title"]) for i in items], [("codex", "Plan the launch")])
            self.assertEqual(history.archived_chats("/elsewhere-not-real", set(), data=folder), [])


if __name__ == "__main__":
    unittest.main()
