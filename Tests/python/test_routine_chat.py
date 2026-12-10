"""A routine run's task is not the user's message: the briefing names the routine, and the history reader hands the
chat the routine mark instead (the app shows one small line). Earlier runs are known by the briefing's routine sentence."""
import os
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import common  # noqa: E402
import history  # noqa: E402
import launcher  # noqa: E402
import routine  # noqa: E402

REPLY_TASK = ("Check the user's connected mailbox for replies to job applications, following the skill \"Job applications\".")


class RoutineChatTests(unittest.TestCase):
    def setUp(self):
        self.area = tempfile.TemporaryDirectory()
        self.addCleanup(self.area.cleanup)

    def spec(self, unattended=True, **extra):
        raw = {"provider": "claude", "project": self.area.name, "task": REPLY_TASK, "sessionId": str(uuid.uuid4()),
               "owner": "Alex", "agent": {"name": "Mochi", "job": "", "canEdit": True}, "unattended": unattended}
        raw.update(extra)
        return launcher.validate_spec(raw)

    def test_a_routine_briefing_names_the_routine_and_the_reader_marks_the_run(self):
        prompt = launcher.build_prompt(self.spec(routine="app-applications-replies"))
        self.assertIn(common.ROUTINE_LINE, prompt)
        self.assertIn(common.ROUTINE_MARK + " app-applications-replies", prompt.split(common.TASK_MARK)[0])
        shown = history.user_text(prompt)
        self.assertEqual(shown, common.ROUTINE_MARK + " app-applications-replies\n" + REPLY_TASK)
        # The chat list names it by its task, without the mark.
        self.assertEqual(history.chat_title(shown), REPLY_TASK)

    def test_a_run_of_an_earlier_version_is_marked_by_its_routine_sentence(self):
        prompt = launcher.build_prompt(self.spec())
        self.assertNotIn(common.ROUTINE_MARK, prompt)
        self.assertEqual(history.user_text(prompt), common.ROUTINE_MARK + "\n" + REPLY_TASK)
        # Codex runs carry the session line first.
        self.assertEqual(history.user_text(launcher.codex_prompt(self.spec(), prompt)), common.ROUTINE_MARK + "\n" + REPLY_TASK)

    def test_a_german_run_of_an_older_version_is_marked_too(self):
        prompt = (common.BRIEFING_MARK + "\nDu bist Mochi.\nDies ist eine geplante Routine; Alex ist nicht am Rechner."
                  + common.LEGACY_TASK_MARKS[0] + "Schau ins Postfach.")
        self.assertEqual(history.user_text(prompt), common.ROUTINE_MARK + "\nSchau ins Postfach.")

    def test_the_routine_sentence_counts_only_at_the_start_of_a_line(self):
        prompt = common.BRIEFING_MARK + "\nNotes: " + common.ROUTINE_LINE + " (quoted)" + common.TASK_MARK + "Hello"
        self.assertEqual(history.user_text(prompt), "Hello")

    def test_a_chat_message_is_not_marked(self):
        prompt = launcher.build_prompt(self.spec(unattended=False, routine="app-applications-replies"))
        self.assertNotIn(common.ROUTINE_MARK, prompt)
        self.assertEqual(history.user_text(prompt), REPLY_TASK)
        self.assertEqual(history.user_text("Check my mailbox, please."), "Check my mailbox, please.")

    def test_build_spec_hands_over_the_routine_id(self):
        # Memory, skills and the guide are read from and written to a scratch area, never the user's.
        area = Path(self.area.name)
        with mock.patch.object(common, "DATA", area / "data"), mock.patch.object(common, "SHARED", area / "shared"), \
                mock.patch.object(common, "HOME", area), mock.patch.dict(os.environ, {"HOME": str(area)}):
            squad = area / "Squad"
            squad.mkdir()
            spec = routine.build_spec({"id": "app-applications-replies", "provider": "claude", "project": str(squad),
                                       "task": REPLY_TASK, "quiet": True, "agent": {"name": "Mochi", "job": "", "canEdit": True}},
                                      "Alex", str(uuid.uuid4()))
        self.assertIn(common.ROUTINE_MARK + " app-applications-replies", launcher.build_prompt(spec))


if __name__ == "__main__":
    unittest.main()
