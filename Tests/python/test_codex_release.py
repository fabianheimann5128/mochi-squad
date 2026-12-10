"""Codex without Homebrew or Node.js (launch audit 41): the app downloads OpenAI's own release, checks the SHA-256
GitHub publishes for it and that the program starts, and only then puts it in place. Nothing here goes online: the
release and the download are stand-ins.
"""
import hashlib
import io
import json
import os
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
    def fetch(self, pages, folder, version=lambda path: "0.175.0"):
        with mock.patch("sys.stdout", io.StringIO()) as out:
            code = launcher.fetch_codex(opener=opener(pages), arch=ARCH, target=folder, version=version)
        return code, out.getvalue()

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
            code = launcher.fetch_codex(opener=offline, arch=ARCH, target=folder, version=lambda path: "1.0.0")
            self.assertEqual(code, 1)
            self.assertIn("no network", out.getvalue())
            self.assertEqual(os.listdir(folder), [])


class PlacesTests(unittest.TestCase):
    def test_the_downloaded_codex_is_found_and_updated_the_same_way(self):
        self.assertIn(common.CODEX_FOLDER, common.client_locations("codex"))
        self.assertNotIn(common.CODEX_FOLDER, common.client_locations("claude"))
        binary = str(common.CODEX_FOLDER / "codex")
        plan = launcher.update_plan("codex", binary, realpath=lambda path: path)
        self.assertEqual(plan["how"], "release")
        self.assertEqual(plan["command"][-1], "fetch-codex")

    def test_the_codex_of_the_chatgpt_app_counts_in_both_application_folders(self):
        places = [str(place) for place in common.client_locations("codex")]
        self.assertTrue(any(place.startswith("/Applications/ChatGPT.app/") for place in places))
        self.assertTrue(any(place.startswith(str(common.HOME / "Applications/ChatGPT.app/")) for place in places))


if __name__ == "__main__":
    unittest.main()
