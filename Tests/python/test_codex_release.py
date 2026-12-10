"""Codex without Homebrew or Node.js (launch audit 41): the app downloads OpenAI's own release, checks the SHA-256
GitHub publishes for it, OpenAI's code signature (before the first start) and that the program starts, and only then
puts it in place and links it into ~/.local/bin when nothing is there. Nothing here goes online or touches the real
~/.local: the release, the download, codesign and the shell are stand-ins, the folders temporary.
"""
import hashlib
import io
import json
import os
import subprocess
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import common  # noqa: E402
import launcher  # noqa: E402

ARCH = "aarch64"
URL = launcher.CODEX_RELEASE_DOWNLOADS + "rust-v0.175.0/codex-aarch64-apple-darwin.tar.gz"


def archive(name="codex-aarch64-apple-darwin", body=b"#!/bin/sh\necho codex-cli 0.175.0\n", link=False):
    data = io.BytesIO()
    with tarfile.open(fileobj=data, mode="w:gz") as bundle:
        entry = tarfile.TarInfo(name)
        if link:
            entry.type, entry.linkname = tarfile.SYMTYPE, "/bin/sh"
            bundle.addfile(entry)
        else:
            entry.size, entry.mode = len(body), 0o644
            bundle.addfile(entry, io.BytesIO(body))
    return data.getvalue()


def release(blob, url=URL, digest=None):
    return {"tag_name": "rust-v0.175.0", "assets": [
        {"name": "codex-x86_64-apple-darwin.tar.gz", "browser_download_url": URL.replace("aarch64", "x86_64"), "digest": "sha256:" + "0" * 64},
        {"name": "codex-aarch64-apple-darwin.tar.gz", "browser_download_url": url,
         "digest": digest or "sha256:" + hashlib.sha256(blob).hexdigest()}]}


class Answer(io.BytesIO):
    def __init__(self, data):
        super().__init__(data)
        self.headers = {"Content-Length": str(len(data))}


def opener(pages):
    asked = []

    def open_(request, timeout=None):
        asked.append(request.full_url)
        page = pages[request.full_url]
        return Answer(page if isinstance(page, bytes) else json.dumps(page).encode())
    open_.asked = asked
    return open_


class ReleaseAssetTests(unittest.TestCase):
    def test_the_archive_for_this_mac_with_its_checksum(self):
        blob = archive()
        self.assertEqual(launcher.codex_release_asset(release(blob), ARCH), (URL, hashlib.sha256(blob).hexdigest()))

    def test_no_checksum_or_another_host_is_refused(self):
        blob = archive()
        self.assertIsNone(launcher.codex_release_asset(release(blob, digest="none"), ARCH))
        self.assertIsNone(launcher.codex_release_asset(release(blob, url="https://example.com/codex.tar.gz"), ARCH))
        self.assertIsNone(launcher.codex_release_asset(release(blob, url=launcher.CODEX_RELEASE_DOWNLOADS + "../../x/codex.tar.gz"), ARCH))
        self.assertIsNone(launcher.codex_release_asset({}, ARCH))
        self.assertIsNone(launcher.codex_release_asset({"assets": [{"name": "other"}]}, ARCH))


class FetchTests(unittest.TestCase):
    def setUp(self):
        # The link into the Terminal's folders goes to a temporary folder, never to the real ~/.local/bin.
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.bin = Path(scratch.name) / "local" / "bin"

    def fetch(self, pages, folder, version=lambda path: "0.175.0", signed=lambda path: True, path=lambda: None):
        with mock.patch("sys.stdout", io.StringIO()) as out:
            code = launcher.fetch_codex(opener=opener(pages), arch=ARCH, target=folder, version=version, signed=signed,
                                        bin_folder=self.bin, path=path)
        return code, out.getvalue()

    def test_an_unsigned_download_is_deleted_before_it_ever_starts(self):
        blob = archive()
        started = []
        with tempfile.TemporaryDirectory() as folder:
            old = Path(folder) / "codex"
            old.write_text("old")
            code, said = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: blob}, folder,
                                    version=lambda path: started.append(path) or "0.175.0", signed=lambda path: False)
            self.assertEqual(code, 1)
            self.assertEqual(started, [])
            self.assertEqual(os.listdir(folder), ["codex"])
            self.assertEqual(old.read_text(), "old")
            self.assertIn(launcher.CODEX_GUIDE, said)
            self.assertFalse(os.path.lexists(self.bin / "codex"))

    def test_the_download_is_linked_into_the_terminal_once_and_never_over_something_else(self):
        blob = archive()
        pages = {launcher.CODEX_RELEASE_API: release(blob), URL: blob}
        with tempfile.TemporaryDirectory() as folder:
            code, said = self.fetch(pages, folder, path=lambda: [str(self.bin), "/usr/bin"])
            self.assertEqual(code, 0)
            link = self.bin / "codex"
            self.assertEqual(os.readlink(link), str(Path(folder) / "codex"))
            self.assertNotIn("PATH", said)
            # A newer download replaces the app's copy: the link stays and finds the new one.
            newer = archive(body=b"#!/bin/sh\necho codex-cli 0.176.0\n")
            code, _ = self.fetch({launcher.CODEX_RELEASE_API: release(newer), URL: newer}, folder)
            self.assertEqual(code, 0)
            self.assertEqual(os.readlink(link), str(Path(folder) / "codex"))
            self.assertEqual(launcher.client_version(str(link)), "0.176.0")

    def test_an_existing_codex_in_the_terminal_folder_is_left_alone(self):
        blob = archive()
        pages = {launcher.CODEX_RELEASE_API: release(blob), URL: blob}
        for kind in ("file", "link", "broken link"):
            with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as other:
                self.bin.mkdir(parents=True, exist_ok=True)
                link = self.bin / "codex"
                if kind == "file":
                    link.write_text("mine")
                else:
                    target = Path(other) / ("codex" if kind == "link" else "gone")
                    if kind == "link":
                        target.write_text("other")
                    os.symlink(target, link)
                before = os.readlink(link) if link.is_symlink() else link.read_text()
                code, _ = self.fetch(pages, folder)
                self.assertEqual(code, 0, kind)
                self.assertEqual(os.readlink(link) if link.is_symlink() else link.read_text(), before, kind)
                link.unlink()

    def test_a_terminal_folder_missing_from_path_is_said_in_one_line(self):
        blob = archive()
        with tempfile.TemporaryDirectory() as folder:
            code, said = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: blob}, folder,
                                    path=lambda: ["/usr/bin", "/bin"])
            self.assertEqual(code, 0)
            self.assertTrue(self.bin.is_dir())
            hint = [line for line in said.splitlines() if "PATH" in line]
            self.assertEqual(len(hint), 1)
            self.assertIn(str(self.bin), hint[0])

    def test_a_checked_download_is_put_in_place_as_a_runnable_program(self):
        blob = archive()
        with tempfile.TemporaryDirectory() as folder:
            code, _ = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: blob}, folder)
            self.assertEqual(code, 0)
            program = Path(folder) / "codex"
            self.assertTrue(os.access(program, os.X_OK))
            self.assertEqual(launcher.client_version(str(program)), "0.175.0")
            # Nothing else is left behind.
            self.assertEqual(sorted(os.listdir(folder)), ["codex"])

    def test_a_download_that_does_not_match_the_checksum_is_thrown_away(self):
        blob = archive()
        with tempfile.TemporaryDirectory() as folder:
            code, said = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: archive(body=b"evil")}, folder)
            self.assertEqual(code, 1)
            self.assertEqual(os.listdir(folder), [])
            self.assertTrue(said.strip())

    def test_a_link_inside_the_archive_is_never_unpacked(self):
        blob = archive(link=True)
        with tempfile.TemporaryDirectory() as folder:
            code, _ = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: blob}, folder)
            self.assertEqual(code, 1)
            self.assertEqual(os.listdir(folder), [])

    def test_a_program_that_does_not_start_keeps_the_old_one(self):
        blob = archive()
        with tempfile.TemporaryDirectory() as folder:
            old = Path(folder) / "codex"
            old.write_text("old")
            code, _ = self.fetch({launcher.CODEX_RELEASE_API: release(blob), URL: blob}, folder, version=lambda path: "")
            self.assertEqual(code, 1)
            self.assertEqual(old.read_text(), "old")
            self.assertEqual(os.listdir(folder), ["codex"])

    def test_offline_says_so_and_downloads_nothing(self):
        def offline(request, timeout=None):
            raise OSError("no network")
        with tempfile.TemporaryDirectory() as folder, mock.patch("sys.stdout", io.StringIO()) as out:
            code = launcher.fetch_codex(opener=offline, arch=ARCH, target=folder, version=lambda path: "1.0.0",
                                        signed=lambda path: True, bin_folder=self.bin, path=lambda: None)
            self.assertEqual(code, 1)
            self.assertIn("no network", out.getvalue())
            self.assertEqual(os.listdir(folder), [])


def codesign(verify=0, team=launcher.OPENAI_TEAM, calls=None):
    """Stand-in for /usr/bin/codesign: the strict check's answer, then the details with the given team id."""
    def run(command, **kwargs):
        if calls is not None:
            calls.append(command)
        if "--verify" in command:
            return subprocess.CompletedProcess(command, verify, "", "" if verify == 0 else "code object is not signed at all")
        details = ("Executable=/x/codex\nIdentifier=codex\nAuthority=Developer ID Application: Someone (" + team + ")\n"
                   "TeamIdentifier=" + team + "\n")
        return subprocess.CompletedProcess(command, 0, "", details)
    return run


class SignatureTests(unittest.TestCase):
    def test_only_a_strict_developer_id_signature_of_openais_team_passes(self):
        calls = []
        self.assertTrue(launcher.codex_signed_by_openai("/x/codex", run=codesign(calls=calls)))
        verify = calls[0]
        self.assertEqual(verify[:3], ["/usr/bin/codesign", "--verify", "--strict"])
        requirement = verify[verify.index("-R") + 1]
        self.assertIn('certificate leaf[subject.OU] = "' + launcher.OPENAI_TEAM + '"', requirement)
        self.assertIn("anchor apple generic", requirement)
        # Unsigned or broken, or signed by another team: refused.
        self.assertFalse(launcher.codex_signed_by_openai("/x/codex", run=codesign(verify=1)))
        self.assertFalse(launcher.codex_signed_by_openai("/x/codex", run=codesign(team="ABCDE12345")))

        def missing(command, **kwargs):
            raise OSError("no codesign")
        self.assertFalse(launcher.codex_signed_by_openai("/x/codex", run=missing))

    def test_a_plain_script_is_not_taken_for_openais_program(self):
        with tempfile.TemporaryDirectory() as folder:
            program = Path(folder) / "codex"
            program.write_text("#!/bin/sh\necho codex-cli 0.175.0\n")
            program.chmod(0o755)
            self.assertFalse(launcher.codex_signed_by_openai(program))


class LoginPathTests(unittest.TestCase):
    def test_the_path_of_a_new_terminal_is_read_past_greetings(self):
        asked = []

        def shell(command, **kwargs):
            asked.append((command, kwargs))
            return subprocess.CompletedProcess(command, 0, "Welcome!\n__MOCHI_PATH__/usr/bin:~/.local/bin/:/bin\n", "")
        found = launcher.login_path(run=shell, shell="/bin/zsh")
        self.assertEqual(found, ["/usr/bin", str(Path.home() / ".local/bin"), "/bin"])
        # Asked with a plain PATH, so the folders the app adds for itself do not count.
        self.assertEqual(asked[0][1]["env"]["PATH"], "/usr/bin:/bin:/usr/sbin:/sbin")
        self.assertEqual(asked[0][0][:2], ["/bin/zsh", "-ilc"])

    def test_no_answer_means_unknown(self):
        def silent(command, **kwargs):
            raise subprocess.TimeoutExpired(command, 10)
        self.assertIsNone(launcher.login_path(run=silent, shell="/bin/zsh"))
        self.assertIsNone(launcher.login_path(run=lambda c, **k: subprocess.CompletedProcess(c, 1, "", ""), shell="/bin/zsh"))


class PlacesTests(unittest.TestCase):
    def test_the_downloaded_codex_is_found_and_updated_the_same_way(self):
        self.assertIn(common.CODEX_FOLDER, common.client_locations("codex"))
        self.assertNotIn(common.CODEX_FOLDER, common.client_locations("claude"))
        binary = str(common.CODEX_FOLDER / "codex")
        plan = launcher.update_plan("codex", binary, realpath=lambda path: path)
        self.assertEqual(plan["how"], "release")
        self.assertEqual(plan["command"][-1], "fetch-codex")

    def test_codex_from_npm_next_to_a_hand_unpacked_node_is_found(self):
        with tempfile.TemporaryDirectory() as home:
            folder = Path(home) / ".local/opt/node-v24.11.1-darwin-arm64/bin"
            folder.mkdir(parents=True)
            with mock.patch.object(common, "HOME", Path(home)):
                self.assertIn(folder, common.client_locations("codex"))

    def test_the_codex_of_the_chatgpt_app_counts_in_both_application_folders(self):
        places = [str(place) for place in common.client_locations("codex")]
        self.assertTrue(any(place.startswith("/Applications/ChatGPT.app/") for place in places))
        self.assertTrue(any(place.startswith(str(common.HOME / "Applications/ChatGPT.app/")) for place in places))


if __name__ == "__main__":
    unittest.main()
