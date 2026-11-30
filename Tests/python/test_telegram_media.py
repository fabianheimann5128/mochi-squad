"""Telegram voice messages, photos, files and buttons (0.3.4), with a fake Telegram: nothing goes on the network."""
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import telegram  # noqa: E402

ME = 4242


def private(message):
    return {"update_id": 1, "message": dict({"from": {"id": ME}, "chat": {"id": ME, "type": "private"}}, **message)}


class FakeTelegram:
    """Answers getFile and the file download, notes every request."""

    def __init__(self, data=b"OggS-voice", file_size=None, path="voice/file_1.oga"):
        self.data, self.path = data, path
        self.file_size = len(data) if file_size is None else file_size
        self.requests = []

    def __call__(self, request, timeout=20):
        url = request if isinstance(request, str) else request.full_url
        self.requests.append(url)
        if url.endswith("/getFile"):
            body = {"ok": True, "result": {"file_path": self.path, "file_size": self.file_size}}
        elif "/file/bot" in url:
            return io.BytesIO(self.data)
        else:
            body = {"ok": True, "result": True}
        return io.BytesIO(json.dumps(body).encode())


class ClassifyTests(unittest.TestCase):
    def test_voice_photo_and_file_of_the_paired_account_are_media(self):
        kind = telegram.classify(private({"voice": {"file_id": "v1", "file_size": 3000}}), ME)
        self.assertEqual(kind[0], "media")
        self.assertEqual(kind[1]["kind"], "voice")
        photo = telegram.classify(private({"photo": [{"file_id": "s", "file_size": 10, "width": 90, "height": 90},
                                                     {"file_id": "l", "file_size": 900, "width": 1280, "height": 960}],
                                           "caption": "Was ist das?"}), ME)
        self.assertEqual((photo[1]["kind"], photo[1]["file_id"], photo[1]["caption"]), ("photo", "l", "Was ist das?"))
        doc = telegram.classify(private({"document": {"file_id": "d", "file_name": "Rechnung.pdf", "file_size": 5}}), ME)
        self.assertEqual((doc[1]["kind"], doc[1]["name"]), ("document", "Rechnung.pdf"))

    def test_strangers_and_groups_get_nothing(self):
        self.assertIsNone(telegram.classify(private({"voice": {"file_id": "v1"}}), 999))
        group = {"update_id": 1, "message": {"from": {"id": ME}, "chat": {"id": -5, "type": "group"}, "voice": {"file_id": "v"}}}
        self.assertIsNone(telegram.classify(group, ME))

    def test_only_the_paired_accounts_buttons_count(self):
        press = {"update_id": 2, "callback_query": {"id": "q1", "from": {"id": ME}, "data": "a:1"}}
        self.assertEqual(telegram.classify(press, ME), ("button", {"user": ME, "data": "a:1", "query": "q1"}))
        other = {"update_id": 2, "callback_query": {"id": "q1", "from": {"id": 7}, "data": "a:1"}}
        self.assertIsNone(telegram.classify(other, ME))
        self.assertIsNone(telegram.classify(press, None))


class DownloadTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.out = io.StringIO()

    def events(self):
        return [json.loads(line) for line in self.out.getvalue().splitlines()]

    def link(self, fake):
        link = telegram.Link("1:x", out=self.out, opener=fake)
        link.allowed = ME
        link.folder = self.folder
        return link

    def test_a_voice_message_lands_in_the_apps_folder_only(self):
        link = self.link(FakeTelegram(path="voice/../../../etc/passwd"))
        link.download({"user": ME, "kind": "voice", "file_id": "v", "name": "voice.ogg", "size": 10})
        self.assertEqual(self.events(), [{"fileError": {"user": ME, "reason": "network"}}])
        link = self.link(FakeTelegram())
        link.download({"user": ME, "kind": "voice", "file_id": "v", "name": "../../x.ogg", "size": 10})
        event = self.events()[-1]["file"]
        self.assertEqual(os.path.dirname(event["path"]), self.folder)
        self.assertTrue(event["path"].endswith(".ogg"))
        self.assertEqual(Path(event["path"]).read_bytes(), b"OggS-voice")
        self.assertEqual(oct(os.stat(event["path"]).st_mode & 0o777), "0o600")

    def test_too_large_or_without_folder_is_refused(self):
        link = self.link(FakeTelegram())
        link.download({"user": ME, "kind": "document", "file_id": "d", "name": "big.mov", "size": telegram.MAX_DOWNLOAD + 1})
        self.assertEqual(self.events()[-1], {"fileError": {"user": ME, "reason": "large"}})
        link = self.link(FakeTelegram(data=b"x" * 10, file_size=telegram.MAX_DOWNLOAD + 1))
        link.download({"user": ME, "kind": "document", "file_id": "d", "name": "big.mov", "size": 10})
        self.assertEqual(self.events()[-1], {"fileError": {"user": ME, "reason": "network"}})
        link.folder = None
        link.download({"user": ME, "kind": "voice", "file_id": "v", "name": "v.ogg", "size": 1})
        self.assertEqual(self.events()[-1], {"fileError": {"user": ME, "reason": "network"}})


class SendTests(unittest.TestCase):
    def test_files_and_buttons_go_to_the_paired_account_only(self):
        fake = FakeTelegram()
        link = telegram.Link("1:x", out=io.StringIO(), opener=fake)
        link.allowed = ME
        link.command(json.dumps({"ask": "Darf Otto löschen?", "buttons": [{"title": "Erlauben", "data": "a:1"}], "to": 999}))
        self.assertEqual(fake.requests, [])
        link.command(json.dumps({"ask": "Darf Otto löschen?", "buttons": [{"title": "Erlauben", "data": "a:1"}], "to": ME}))
        self.assertTrue(fake.requests[-1].endswith("/sendMessage"))
        with tempfile.NamedTemporaryFile(suffix=".pdf", delete=False) as handle:
            handle.write(b"%PDF-1.4")
        link.upload(handle.name, "Hier", ME)
        self.assertTrue(fake.requests[-1].endswith("/sendDocument"))

    def test_the_upload_body_names_the_file_safely(self):
        body, kind = telegram.multipart({"chat_id": "1"}, "document", 'a"b\r\n.pdf', b"DATA")
        self.assertIn(b'filename="a_b__.pdf"', body)
        self.assertTrue(kind.startswith("multipart/form-data; boundary=mochi"))


if __name__ == "__main__":
    unittest.main()
