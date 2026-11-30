"""Review of 30 November 2026: earlier sessions merged into one history keep different messages apart.
Synthetic histories in a temporary folder only; no clients, home directories or network."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import history


def write_rows(path, rows):
    path.write_text("".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")


def user(text, stamp="2026-11-30T11:12:13Z"):
    return {"type": "user", "timestamp": stamp, "message": {"content": text}}


class ThreadMergeTests(unittest.TestCase):
    def setUp(self):
        self.area = tempfile.TemporaryDirectory()
        self.addCleanup(self.area.cleanup)
        self.folder = Path(self.area.name)

    def texts(self, *files):
        return [line["text"] for line in history.thread([str(path) for path in files], 40)["messages"]]

    def test_same_opening_different_endings_both_stay(self):
        prefix = "a" * 200
        first = self.folder / "one.jsonl"
        write_rows(first, [user(prefix + " erster Entwurf"), user(prefix + " zweiter Entwurf")])
        self.assertEqual(self.texts(first), [prefix + " erster Entwurf", prefix + " zweiter Entwurf"])

    def test_a_continued_session_shows_its_copied_start_once(self):
        first, second = self.folder / "one.jsonl", self.folder / "two.jsonl"
        write_rows(first, [user("Hallo"), user("Weiter", "2026-11-30T11:13:00Z")])
        # A continuation copies the earlier lines and goes on.
        write_rows(second, [user("Hallo"), user("Weiter", "2026-11-30T11:13:00Z"), user("Neu", "2026-11-30T11:20:00Z")])
        self.assertEqual(self.texts(first, second), ["Hallo", "Weiter", "Neu"])

    def test_the_same_message_twice_in_one_second_stays_twice(self):
        first = self.folder / "one.jsonl"
        write_rows(first, [user("Ja"), user("Ja")])
        self.assertEqual(self.texts(first), ["Ja", "Ja"])


if __name__ == "__main__":
    unittest.main()
