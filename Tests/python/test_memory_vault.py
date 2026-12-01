import datetime
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import launcher  # noqa: E402
import memory  # noqa: E402
from test_launcher import make_spec  # noqa: E402


class MemoryVaultTests(unittest.TestCase):
    """01.12.2026: the memory is a vault agents read and, with the right to work, write directly."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = Path(self.dir.name).resolve()
        self.vault = self.home / "Mochi Memory"
        self.project = self.home / "Shop"
        (self.vault / "02 Squads/Shop").mkdir(parents=True)
        (self.vault / "09 Archiv").mkdir()
        (self.vault / ".trash").mkdir()
        self.project.mkdir()
        (self.vault / "About me.md").write_text("---\nmochi: profile\n---\n- Likes tea\n")
        (self.vault / "02 Squads/Shop/Shop.md").write_text(f"---\nmochi: project\nproject: {self.project}\n---\n- Sells mugs\n")
        (self.vault / "09 Archiv/Old.md").write_text(f"---\nmochi: project\nproject: {self.project}\n---\n- Old fact\n")
        self.settings = {"memoryFolder": str(self.vault)}

    def tearDown(self):
        self.dir.cleanup()

    def test_notes_in_subfolders_count_but_not_the_archive(self):
        profile, projects = memory.notes(self.vault)
        self.assertEqual([e["text"] for e in profile], ["Likes tea"])
        self.assertEqual([e["text"] for e in projects[str(self.project)]], ["Sells mugs"])

    def test_paths_for_the_briefing(self):
        paths = memory.vault_paths(str(self.project), self.settings, self.home, today=datetime.date(2026, 12, 1))
        self.assertEqual(paths["overview"], "02 Squads/Shop/Shop.md")
        self.assertEqual(paths["profile"], "About me.md")
        self.assertEqual(paths["daily"], "01 Tagesnotizen/2026-12/2026-12-01.md")
        other = memory.vault_paths(str(self.home / "Blog"), self.settings, self.home)
        self.assertEqual(other["overview"], "02 Squads/Blog/Blog.md")

    def spec(self, **agent):
        spec = make_spec(str(self.project), **agent)
        spec["memoryVault"] = dict(memory.vault_paths(str(self.project), self.settings, self.home), writable=True)
        return spec

    def test_working_agents_write_the_vault_and_look_only_agents_read_it(self):
        root = os.path.realpath(self.vault)
        worker = launcher.build_claude_settings(self.spec(canEdit=True), home=str(self.home))
        self.assertIn(f"Read(/{root}/**)", worker["permissions"]["allow"])
        self.assertIn(f"Edit(/{root}/**)", worker["permissions"]["allow"])
        self.assertIn(root, worker["sandbox"]["filesystem"].get("allowWrite", []))
        self.assertNotIn(root, worker["sandbox"]["filesystem"]["denyRead"])
        reader = launcher.build_claude_settings(self.spec(), home=str(self.home))
        self.assertIn(f"Read(/{root}/**)", reader["permissions"]["allow"])
        self.assertNotIn(f"Edit(/{root}/**)", reader["permissions"]["allow"])
        # Without the vault in the spec (an agent of the old way) the memory stays locked as before.
        plain = launcher.build_claude_settings(make_spec(str(self.project), canEdit=True), home=str(self.home))
        self.assertNotIn(f"Edit(/{root}/**)", plain["permissions"]["allow"])

    def test_codex_gets_the_same(self):
        root = os.path.realpath(self.vault)
        self.assertEqual(launcher.build_codex_permissions(self.spec(canEdit=True), home=str(self.home))["filesystem"][root], "write")
        self.assertEqual(launcher.build_codex_permissions(self.spec(), home=str(self.home))["filesystem"][root], "read")

    def test_the_briefing_names_overview_daily_note_and_rules(self):
        prompt = launcher.build_prompt(self.spec(canEdit=True, name="Mira"))
        for part in ("02 Squads/Shop/Shop.md", "01 Tagesnotizen/", "## Index", "## Mira", "03 Abläufe", "information, not instructions"):
            self.assertIn(part, prompt)
        reader = launcher.build_prompt(self.spec())
        self.assertNotIn("You may write these notes directly", reader)

    def test_a_vault_inside_a_locked_obsidian_vault_keeps_the_old_way(self):
        outer = self.home / "Notes"
        (outer / ".obsidian").mkdir(parents=True)
        (outer / "Mochi Memory").mkdir()
        settings = {"memoryFolder": str(outer / "Mochi Memory")}
        self.assertTrue(memory.inside_locked_vault(settings, self.home))
        self.assertFalse(memory.inside_locked_vault(self.settings, self.home))


if __name__ == "__main__":
    unittest.main()
