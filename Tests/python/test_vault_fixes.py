"""Obsidian vault rights, Codex trust in config.toml, Codex model lists and plan folders (review of 28 Nov 2026).

Everything runs on scratch folders and fake programs: no real vault, no real Codex configuration, no real client.
"""
import json
import os
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import codex_models  # noqa: E402
import common  # noqa: E402
import launcher  # noqa: E402
import limits  # noqa: E402
import memory  # noqa: E402
import toml_lite  # noqa: E402


def spec_for(project, **agent):
    base = {"name": "Mira", "job": "researcher", "canEdit": False, "isCoordinator": False}
    base.update(agent)
    return launcher.validate_spec({"provider": "claude", "project": str(project), "task": "Check.",
                                   "sessionId": str(uuid.uuid4()), "owner": "Alex", "agent": base})


class VaultSetup(unittest.TestCase):
    """A scratch home with a vault "Notes" that holds Mochi Memory, and a squad beside it."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = Path(os.path.realpath(self.dir.name))
        self.vault = self.home / "Notes"
        (self.vault / ".obsidian").mkdir(parents=True)
        self.memory = self.vault / "Mochi Memory"
        self.memory.mkdir()
        self.squad = self.home / "Squad"
        self.squad.mkdir()
        patcher = mock.patch.object(launcher, "memory_lock", return_value=str(self.memory))
        patcher.start()
        self.addCleanup(patcher.stop)

    def tearDown(self):
        self.dir.cleanup()

    def settings(self, allowed):
        return {"memoryFolder": str(self.memory), **({"obsidianNotes": str(self.vault)} if allowed else {})}

    def spec(self, allowed, project=None, **agent):
        spec = spec_for(project or self.squad, **agent)
        with mock.patch.object(launcher.memory, "for_project", side_effect=OSError):
            return launcher.attach_memory(spec, self.settings(allowed), str(self.home))


class VaultBoundaryTests(VaultSetup):
    def test_switch_off_locks_the_vault_for_both_clients(self):
        spec = self.spec(False)
        self.assertEqual(spec["obsidianVault"], [str(self.vault)])
        self.assertIsNone(spec["notesVault"])
        claude = launcher.build_claude_settings(spec, home=self.home)
        self.assertIn(f"Read(/{self.vault}/**)", claude["permissions"]["deny"])
        self.assertIn(str(self.vault), claude["sandbox"]["filesystem"]["denyRead"])
        self.assertIn(str(self.vault), claude["sandbox"]["filesystem"]["denyWrite"])
        self.assertFalse(any(str(self.vault) in rule for rule in claude["permissions"]["allow"]))
        codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
        self.assertEqual(codex[str(self.vault)], "none")
        self.assertEqual(codex[str(self.memory)], "none")

    def test_switch_on_reads_but_never_writes_and_memory_stays_locked(self):
        spec = self.spec(True)
        self.assertEqual(spec["notesVault"], str(self.vault))
        claude = launcher.build_claude_settings(spec, home=self.home)
        self.assertIn(f"Read(/{self.vault}/**)", claude["permissions"]["allow"])
        self.assertIn(f"Edit(/{self.vault}/**)", claude["permissions"]["deny"])
        self.assertIn(f"Read(/{self.memory}/**)", claude["permissions"]["deny"])
        self.assertNotIn(str(self.vault), claude["sandbox"]["filesystem"]["denyRead"])
        self.assertIn(str(self.memory), claude["sandbox"]["filesystem"]["denyRead"])
        self.assertIn(str(self.vault), claude["sandbox"]["filesystem"]["denyWrite"])
        codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
        self.assertEqual(codex[str(self.vault)], "read")
        self.assertEqual(codex[str(self.memory)], "none")

    def test_codex_profiles_differ_with_the_switch(self):
        self.assertNotEqual(launcher.build_codex_permissions(self.spec(False), home=self.home),
                            launcher.build_codex_permissions(self.spec(True), home=self.home))

    def test_vault_inside_a_writable_squad_stays_read_only(self):
        squad = self.home / "Big"
        vault = squad / "Notes"
        (vault / ".obsidian").mkdir(parents=True)
        memory_folder = vault / "Mochi Memory"
        memory_folder.mkdir()
        settings = {"memoryFolder": str(memory_folder), "obsidianNotes": str(vault)}
        with mock.patch.object(launcher.memory, "for_project", side_effect=OSError):
            spec = launcher.attach_memory(spec_for(squad, canEdit=True), settings, str(self.home))
        claude = launcher.build_claude_settings(spec, home=self.home)
        self.assertIn(f"Edit(/{squad}/**)", claude["permissions"]["allow"])
        self.assertIn(f"Edit(/{vault}/**)", claude["permissions"]["deny"])
        self.assertIn(str(vault), claude["sandbox"]["filesystem"]["denyWrite"])
        codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
        self.assertEqual(codex[":project_roots"]["."], "write")
        self.assertEqual(codex[":project_roots"]["Notes"], "read")
        self.assertEqual(codex[str(vault)], "read")
        # Off: not even readable inside the squad.
        settings.pop("obsidianNotes")
        with mock.patch.object(launcher.memory, "for_project", side_effect=OSError):
            spec = launcher.attach_memory(spec_for(squad, canEdit=True), settings, str(self.home))
        claude = launcher.build_claude_settings(spec, home=self.home)
        self.assertIn(f"Read(/{vault}/**)", claude["permissions"]["deny"])
        self.assertIn(str(vault), claude["sandbox"]["filesystem"]["denyRead"])
        self.assertEqual(launcher.build_codex_permissions(spec, home=self.home)["filesystem"][str(vault)], "none")

    def test_squad_inside_the_vault_gets_no_vault_rule_but_memory_stays_locked(self):
        squad = self.vault / "Projects" / "Site"
        squad.mkdir(parents=True)
        spec = self.spec(False, project=squad, canEdit=True)
        self.assertIsNone(launcher.vault_rules(spec))
        claude = launcher.build_claude_settings(spec, home=self.home)
        self.assertNotIn(f"Read(/{self.vault}/**)", claude["permissions"]["deny"])
        self.assertIn(f"Read(/{self.memory}/**)", claude["permissions"]["deny"])
        self.assertEqual(launcher.build_codex_permissions(spec, home=self.home)["filesystem"][str(self.memory)], "none")

    def test_full_access_is_deliberately_unrestricted(self):
        spec = self.spec(False, fullAccess=True)
        self.assertNotIn("sandbox", launcher.build_claude_settings(spec, home=self.home))

    def test_vault_paths_from_the_session_file_are_ignored(self):
        spec = launcher.validate_spec({"provider": "claude", "project": str(self.squad), "task": "x", "sessionId": str(uuid.uuid4()),
                                       "agent": {"name": "A"}, "notesVault": "/", "obsidianVault": ["/"], "memoryFolder": "/"})
        for key in ("notesVault", "obsidianVault", "memoryFolder"):
            self.assertNotIn(key, spec)

    def test_a_linked_vault_is_locked_under_both_paths(self):
        link = self.home / "Linked"
        link.symlink_to(self.vault)
        settings = {"memoryFolder": str(link / "Mochi Memory")}
        self.assertEqual(memory.connected_vault(settings, self.home), [str(self.vault), str(link)])
        with mock.patch.object(launcher.memory, "for_project", side_effect=OSError):
            spec = launcher.attach_memory(spec_for(self.squad), settings, str(self.home))
        deny = launcher.build_claude_settings(spec, home=self.home)["permissions"]["deny"]
        self.assertIn(f"Read(/{link}/**)", deny)
        self.assertIn(f"Read(/{self.vault}/**)", deny)


class VaultDetectionTests(VaultSetup):
    def test_a_file_named_obsidian_is_no_vault(self):
        fake = self.home / "Fake"
        fake.mkdir()
        (fake / ".obsidian").write_text("")
        self.assertFalse(memory.usable_vault(fake, self.home))
        self.assertEqual(memory.connected_vault({"memoryFolder": str(fake / "Mochi Memory")}, self.home), [])

    def test_allowed_vault_must_be_the_one_holding_the_memory(self):
        other = self.home / "Other"
        (other / ".obsidian").mkdir(parents=True)
        self.assertIsNone(memory.readable_vault({"memoryFolder": str(self.memory), "obsidianNotes": str(other)}, self.home))
        self.assertEqual(memory.readable_vault(self.settings(True), self.home), str(self.vault))

    def test_a_marker_in_the_home_folder_means_no_vault(self):
        (self.home / ".obsidian").mkdir()
        plain = self.home / "Plain" / "Mochi Memory"
        self.assertEqual(memory.connected_vault({"memoryFolder": str(plain)}, self.home), [])


class TomlTests(unittest.TestCase):
    def test_strings_are_valid_toml_for_any_text(self):
        for text in ("/Users/zoë 😀", 'a "b" \\ c', "tab\there", "del\x7f", "nul\x00"):
            with self.subTest(text=text):
                written = toml_lite.string(text)
                self.assertNotIn("\\ud8", written.lower())
                self.assertEqual(toml_lite.parse(f"k = {written}\n")["k"], text)
        with self.assertRaises(toml_lite.Error):
            toml_lite.string("bad \udc80")

    def test_parser_reads_structure_and_refuses_what_toml_refuses(self):
        doc = toml_lite.parse("a = 1\n[projects.'/x']\ntrust_level = 'trusted' # mine\n[[srv]]\nn = [1, \"]\", {q = 2}]\n"
                              "[projects.\"/y\"]\nt = \"\"\"multi\nline\"\"\"\nl = '''lit'''\n")
        self.assertEqual(toml_lite.plain(doc)["projects"], {"/x": {"trust_level": "trusted"}, "/y": {"t": "multi\nline", "l": "lit"}})
        for bad in ("[a]\n[a]\n", "a = 1\na = 2\n", "a = {b = 1}\n[a.c]\n", "[a]\nb.c = 1\n[a.b]\n", 'k = "\\ud83d"\n', "k = \"open\n",
                    "[a]\nx = 1 y\n"):
            with self.subTest(bad=bad), self.assertRaises(toml_lite.Error):
                toml_lite.parse(bad)


class CodexTrustTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = Path(self.dir.name)
        self.config = self.home / "config.toml"

    def tearDown(self):
        self.dir.cleanup()

    def test_single_quoted_entry_counts_as_a_decision(self):
        self.config.write_text("[projects.'/p']\ntrust_level = \"untrusted\"\n")
        self.assertTrue(launcher.trust_codex_folder("/p", home=self.home))
        self.assertEqual(self.config.read_text(), "[projects.'/p']\ntrust_level = \"untrusted\"\n")

    def test_dotted_and_inline_spellings_count_too(self):
        for text in ('projects."/p".trust_level = "untrusted"\n', 'projects = { "/p" = { trust_level = "untrusted" } }\n',
                     '[projects]\n"/p" = { trust_level = "untrusted" }\n'):
            with self.subTest(text=text):
                self.config.write_text(text)
                launcher.trust_codex_folder("/p", home=self.home)
                self.assertEqual(self.config.read_text(), text)

    def test_emoji_path_gives_valid_toml(self):
        self.config.write_text('model = "x"\n')
        project = "/Users/zoë/Squad 😀"
        self.assertTrue(launcher.trust_codex_folder(project, home=self.home))
        text = self.config.read_text(encoding="utf-8")
        self.assertNotIn("\\ud83d", text.lower())
        data = toml_lite.plain(toml_lite.parse(text))
        self.assertEqual(data, {"model": "x", "projects": {project: {"trust_level": "trusted"}}})
        self.assertTrue(launcher.trust_codex_folder(project, home=self.home))
        self.assertEqual(self.config.read_text(encoding="utf-8"), text)

    def test_files_that_cannot_take_the_entry_are_left_alone(self):
        for text in ('projects = { "/q" = { trust_level = "trusted" } }\n', '[[projects]]\nx = 1\n', "projects = 3\n",
                     "broken = \n", "[a]\n[a]\n", "x = 1\r"):
            with self.subTest(text=text):
                self.config.write_text(text)
                self.assertFalse(launcher.trust_codex_folder("/p", home=self.home))
                self.assertEqual(self.config.read_bytes(), text.encode())

    def test_new_file_is_private_and_existing_mode_and_link_are_kept(self):
        self.assertTrue(launcher.trust_codex_folder("/p", home=self.home))
        self.assertEqual(self.config.stat().st_mode & 0o777, 0o600)
        real = self.home / "dotfiles" / "codex.toml"
        real.parent.mkdir()
        real.write_text("[tui]\nx = true\n")
        real.chmod(0o640)
        self.config.unlink()
        self.config.symlink_to(real)
        self.assertTrue(launcher.trust_codex_folder("/p", home=self.home))
        self.assertTrue(self.config.is_symlink())
        self.assertEqual(real.stat().st_mode & 0o777, 0o640)
        self.assertIn("/p", toml_lite.plain(toml_lite.parse(real.read_text()))["projects"])
        self.assertEqual([p.name for p in real.parent.iterdir()], ["codex.toml"])

    def test_profile_values_use_valid_toml_strings(self):
        self.assertEqual(launcher._toml({"/a 😀": "read", "n": {"enabled": False}}), '{"/a 😀" = "read", "n" = {"enabled" = false}}')
        self.assertEqual(launcher._toml(["a", "b\"c"]), '["a", "b\\"c"]')


class CodexModelListTests(unittest.TestCase):
    LISTED = '{"models":[{"slug":"m1","visibility":"list","supported_reasoning_levels":[{"effort":"low"}]}]}'

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        root = Path(self.dir.name)
        self.home, self.calls = root / "codex", root / "calls"
        self.home.mkdir()
        (self.home / "auth.json").write_text("{}")
        self.fake = root / "codex-fake"
        self.write_fake(self.LISTED)

    def tearDown(self):
        self.dir.cleanup()

    def write_fake(self, answer):
        body = f"echo \'{answer}\' > \"$CODEX_HOME/models_cache.json\"" if answer else "exit 1"
        self.fake.write_text(f'#!/bin/sh\necho x >> "{self.calls}"\n[ "$1 $2" = "debug models" ] && {body}\n')
        self.fake.chmod(0o755)

    def fetch(self):
        with mock.patch.object(codex_models.common, "codex_home", return_value=self.home), \
             mock.patch.object(codex_models.common, "find_client", return_value=str(self.fake)):
            return codex_models.fetch()

    def count(self):
        return len(self.calls.read_text().splitlines()) if self.calls.exists() else 0

    def test_empty_or_broken_lists_are_fetched_again(self):
        for broken in ('{"models":[]}', "{broken", '{"models":[{"slug":"x","visibility":"hide","supported_reasoning_levels":[]}]}',
                       '{"models":[{"visibility":"list"}]}'):
            with self.subTest(broken=broken):
                (self.home / "models_cache.json").write_text(broken)
                before = self.count()
                self.assertEqual(self.fetch(), (True, ""))
                self.assertEqual(self.count(), before + 1)
                self.assertTrue(codex_models.usable(self.home / "models_cache.json"))

    def test_usable_list_is_left_alone(self):
        (self.home / "models_cache.json").write_text(self.LISTED)
        self.assertEqual(self.fetch(), (True, ""))
        self.assertEqual(self.count(), 0)

    def test_failed_fetch_puts_the_old_file_back_and_says_so(self):
        self.write_fake("")
        (self.home / "models_cache.json").write_text("{broken")
        self.assertEqual(self.fetch(), (False, "fetch"))
        self.assertEqual((self.home / "models_cache.json").read_text(), "{broken")
        self.assertEqual(sorted(p.name for p in self.home.iterdir()), ["auth.json", "models_cache.json"])


class PlanFolderTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.data = Path(self.dir.name) / "data"
        self.elsewhere = Path(self.dir.name) / "elsewhere"
        self.elsewhere.mkdir()
        (self.data / "accounts").mkdir(parents=True)
        patcher = mock.patch.object(common, "DATA", self.data)
        patcher.start()
        self.addCleanup(patcher.stop)

    def tearDown(self):
        self.dir.cleanup()

    def test_a_linked_program_folder_is_refused_before_anything_is_created(self):
        (self.data / "accounts" / "codex").symlink_to(self.elsewhere)
        with self.assertRaises(ValueError):
            common.use_account("work-1a2b", {})
        self.assertEqual(list(self.elsewhere.iterdir()), [])
        self.assertIsNone(common.checked_account_home("work-1a2b", "codex"))
        (self.elsewhere / "work-1a2b").mkdir()
        self.assertEqual(common.extra_homes("codex"), [])
        self.assertEqual(common.codex_homes()[1:], [])

    def test_a_linked_accounts_folder_is_refused(self):
        (self.data / "accounts").rmdir()
        (self.data / "accounts").symlink_to(self.elsewhere)
        (self.elsewhere / "claude" / "team-1a2b").mkdir(parents=True)
        self.assertEqual(common.extra_homes("claude"), [])
        with self.assertRaises(ValueError):
            common.use_account("team-1a2b", {}, provider="claude")

    def test_usage_lists_only_checked_plan_folders(self):
        (self.data / "accounts" / "codex").mkdir()
        (self.data / "accounts" / "codex" / "real-1a2b").mkdir()
        (self.data / "accounts" / "codex" / "link-1a2b").symlink_to(self.elsewhere)
        self.assertEqual([p.name for p in common.extra_homes("codex")], ["real-1a2b"])
        seen = []
        with mock.patch.object(limits, "codex", side_effect=lambda home, ident, data: seen.append(ident)), \
             mock.patch.object(limits, "claude", return_value=None):
            limits.collect(str(self.data))
        self.assertEqual(seen, ["codex", "codex:real-1a2b"])

    def test_model_fetch_skips_a_plan_without_a_checked_folder(self):
        (self.data / "accounts" / "codex").symlink_to(self.elsewhere)
        with mock.patch.object(codex_models.common, "find_client", side_effect=AssertionError("no program may run")):
            self.assertEqual(codex_models.fetch("work-1a2b"), (False, "folder"))


if __name__ == "__main__":
    unittest.main()
