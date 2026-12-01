"""C10 (review of 01 Dec 2026): choosing the memory folder must never weaken the fixed locks.

The fixed locks (credentials, client folders, other apps' data) are kept apart from the memory's own lock, which is
lifted where agents use the memory directly. A memory folder that is, contains or lies inside a protected area gets no
rights at all, for Claude and for Codex. Everything runs in a scratch home; no real memory, vault or client is used.
"""
import os
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import launcher  # noqa: E402


def spec_for(project, **agent):
    base = {"name": "Mira", "job": "researcher", "canEdit": True, "isCoordinator": False}
    base.update(agent)
    return launcher.validate_spec({"provider": "claude", "project": str(project), "task": "Check.",
                                   "sessionId": str(uuid.uuid4()), "owner": "Alex", "agent": base})


class MemoryGuardTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.home = Path(os.path.realpath(self.dir.name))
        self.ssh = self.home / ".ssh"
        self.ssh.mkdir()
        (self.ssh / "id_ed25519").write_text("fake key")
        self.squad = self.home / "Squad"
        self.squad.mkdir()

    def attach(self, folder, **agent):
        with mock.patch.object(launcher.memory, "for_project", side_effect=OSError):
            return launcher.attach_memory(spec_for(self.squad, **agent), {"memoryFolder": str(folder)}, str(self.home))

    def assert_ssh_locked(self, spec):
        claude = launcher.build_claude_settings(spec, home=self.home)
        allow, deny = claude["permissions"]["allow"], claude["permissions"]["deny"]
        filesystem = claude["sandbox"]["filesystem"]
        for rule in (f"Read(/{self.ssh})", f"Read(/{self.ssh}/**)", f"Edit(/{self.ssh})", f"Edit(/{self.ssh}/**)"):
            self.assertIn(rule, deny)
        self.assertIn(str(self.ssh), filesystem["denyRead"])
        self.assertIn(str(self.ssh), filesystem["denyWrite"])
        self.assertFalse(any(str(self.ssh) in rule for rule in allow), allow)
        self.assertFalse(any(str(self.ssh) in path for path in filesystem.get("allowWrite", [])))
        codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
        self.assertEqual(codex[str(self.ssh)], "none")
        self.assertFalse(any(path.startswith(str(self.ssh) + "/") for path in codex), codex)

    def test_folders_that_overlap_a_protected_area_are_refused(self):
        link = self.home / "Shortcut"
        link.symlink_to(self.ssh)
        refused = [self.ssh, self.ssh / "notes", self.home, self.home / "Library", Path("/"),
                   self.home / ".claude" / "memory", self.home / "Library" / "Application Support" / "Notes",
                   self.home / "Library" / "Keychains", link, link / "inner", common.DATA / "memory",
                   common.SHARED / "outbox", "relative/Mochi Memory", "", None]
        for folder in refused:
            self.assertFalse(launcher.memory_allowed(folder, self.home), folder)
        for folder in (self.home / "Mochi Memory", self.home / "Documents" / "Notes" / "Mochi Memory",
                       self.home / "Library" / "Mobile Documents" / "iCloud~md~obsidian" / "Notes" / "Mochi Memory",
                       self.home / ".sshnotes"):
            self.assertTrue(launcher.memory_allowed(folder, self.home), folder)

    def test_moved_client_folders_are_protected_too(self):
        moved = Path("/Volumes/Data/claude-config")
        with mock.patch.object(common, "ORIGINAL_HOMES", (moved,)):
            self.assertFalse(launcher.memory_allowed(moved / "Mochi Memory", self.home))
            self.assertFalse(launcher.memory_allowed(Path("/Volumes/Data"), self.home))
            self.assertTrue(launcher.memory_allowed(Path("/Volumes/Data/Notes"), self.home))

    def test_the_memory_lock_ignores_a_protected_folder(self):
        self.assertIsNone(launcher.memory_lock({"memoryFolder": str(self.ssh)}, self.home))
        self.assertIsNone(launcher.memory_lock({"memoryFolder": str(self.home)}, self.home))
        fine = self.home / "Notes" / "Mochi Memory"
        self.assertEqual(launcher.memory_lock({"memoryFolder": str(fine)}, self.home), str(fine))

    def test_memory_in_ssh_gets_no_rights_and_ssh_stays_locked(self):
        spec = self.attach(self.ssh)
        for key in ("memoryVault", "memoryFolder", "obsidianVault", "notesVault"):
            self.assertNotIn(key, spec)
        with mock.patch.object(launcher, "memory_lock", return_value=str(self.ssh)):
            self.assert_ssh_locked(spec)

    def test_a_forged_memory_vault_in_a_protected_area_cannot_lift_the_fixed_lock(self):
        # Before the fix the lock list was filtered by the memory vault, so ~/.ssh lost its lock and became writable.
        for edit in (True, False):
            spec = dict(spec_for(self.squad, canEdit=edit), memoryVault={"root": str(self.ssh), "writable": True})
            with mock.patch.object(launcher, "memory_lock", return_value=str(self.ssh)):
                self.assert_ssh_locked(spec)
            # Also through a link to it.
            link = self.home / f"Link{edit}"
            link.symlink_to(self.ssh)
            spec = dict(spec_for(self.squad, canEdit=edit), memoryVault={"root": str(link), "writable": True})
            with mock.patch.object(launcher, "memory_lock", return_value=str(link)):
                self.assert_ssh_locked(spec)

    def test_memory_containing_a_protected_area_is_ignored_without_locking_the_home(self):
        spec = self.attach(self.home)
        self.assertNotIn("memoryVault", spec)
        # The home is not locked as "memory" (that would lock the squad as well); the fixed locks are all there.
        locked = launcher.fixed_locks(self.home)
        with mock.patch.object(launcher.memory, "folder", return_value=self.home):
            self.assertEqual(launcher.memory_locks(self.home), [])
            claude = launcher.build_claude_settings(spec, home=self.home)
            codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
        self.assertNotIn(str(self.home), claude["sandbox"]["filesystem"]["denyRead"])
        for path in locked:
            self.assertIn(path, claude["sandbox"]["filesystem"]["denyRead"])
            self.assertEqual(codex[path], "none")
        self.assert_ssh_locked(spec)

    def test_an_ordinary_memory_folder_still_works_and_keeps_the_fixed_locks(self):
        folder = self.home / "Mochi Memory"
        folder.mkdir()
        with mock.patch.object(launcher.memory, "for_project", return_value=(folder, [], [])):
            spec = launcher.attach_memory(spec_for(self.squad), {"memoryFolder": str(folder)}, str(self.home))
        self.assertEqual(spec["memoryVault"]["root"], str(folder))
        with mock.patch.object(launcher, "memory_lock", return_value=str(folder)):
            claude = launcher.build_claude_settings(spec, home=self.home)
            codex = launcher.build_codex_permissions(spec, home=self.home)["filesystem"]
            self.assertIn(f"Edit(/{folder}/**)", claude["permissions"]["allow"])
            self.assertNotIn(str(folder), claude["sandbox"]["filesystem"]["denyRead"])
            self.assertEqual(codex[str(folder)], "write")
            self.assert_ssh_locked(spec)


if __name__ == "__main__":
    unittest.main()
