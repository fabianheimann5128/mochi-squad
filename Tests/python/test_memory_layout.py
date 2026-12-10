import datetime
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import memory  # noqa: E402


class MemoryLayoutTests(unittest.TestCase):
    """Launch wave 2: a new memory gets folder names in the interface language; one that has its folders keeps them."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = Path(self.dir.name).resolve()
        self.vault = self.home / "Mochi Memory"
        self.vault.mkdir()
        self.project = self.home / "Shop"
        self.settings = {"memoryFolder": str(self.vault)}

    def tearDown(self):
        self.dir.cleanup()

    def paths(self, language):
        with mock.patch.dict(os.environ, {"MOCHI_LANG": language}):
            return memory.vault_paths(str(self.project), self.settings, self.home, today=datetime.date(2026, 12, 1))

    def test_a_new_memory_follows_the_interface_language(self):
        english = self.paths("en")
        self.assertEqual(english["daily"], "01 Daily notes/2026-12/2026-12-01.md")
        self.assertEqual(english["processes"], "03 Processes")
        german = self.paths("de")
        self.assertEqual(german["daily"], "01 Tagesnotizen/2026-12/2026-12-01.md")
        self.assertEqual(german["processes"], "03 Abläufe")

    def test_a_memory_keeps_the_folders_it_has(self):
        (self.vault / "01 Tagesnotizen").mkdir()
        paths = self.paths("en")
        self.assertEqual(paths["daily"], "01 Tagesnotizen/2026-12/2026-12-01.md")
        # The other folders follow the language the memory already uses.
        self.assertEqual(paths["processes"], "03 Abläufe")
        (self.vault / "03 Processes").mkdir()
        self.assertEqual(self.paths("de")["processes"], "03 Processes")

    def test_both_archives_are_left_out(self):
        for name in ("09 Archiv", "09 Archive"):
            (self.vault / name).mkdir()
            (self.vault / name / "Old.md").write_text(f"---\nmochi: project\nproject: {self.project}\n---\n- Old\n")
        (self.vault / "Shop.md").write_text(f"---\nmochi: project\nproject: {self.project}\n---\n- New\n")
        _, projects = memory.notes(self.vault)
        self.assertEqual([e["text"] for e in projects[str(self.project)]], ["New"])


if __name__ == "__main__":
    unittest.main()
