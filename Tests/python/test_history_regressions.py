"""Genuine synthetic histories only. No clients, home directories or network are used."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import history


def write_rows(path, rows):
    path.write_text("".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")


class HistoryRegressionTests(unittest.TestCase):
    def setUp(self):
        self.area = tempfile.TemporaryDirectory()
        self.addCleanup(self.area.cleanup)
        self.path = Path(self.area.name) / "history.jsonl"

    def test_long_round_keeps_its_original_audience(self):
        start = {"type": "user", "message": {"content": "Team chat · Test: Entwurf prüfen"}}
        read = {"type": "assistant", "message": {"content": [
            {"type": "tool_use", "name": "Read", "input": {"file_path": "Entwurf.md"}}
        ]}}
        write_rows(self.path, [start] + [read] * 620)
        page = history.read(self.path, "claude", 0, 40)
        self.assertTrue(any(item["kind"] == "turn" and "Team chat" in item["detail"]
                            for item in page["steps"]))

    def test_a_protocol_term_in_a_user_question_preserves_legacy_steps(self):
        question = {"type": "event_msg", "payload": {
            "type": "user_message", "message": "Was heißt item_completed in der Doku?"
        }}
        command = {"type": "response_item", "payload": {
            "type": "function_call", "name": "exec_command",
            "arguments": json.dumps({"cmd": "echo Entwurf"})
        }}
        write_rows(self.path, [question, command])
        page = history.read(self.path, "codex", 0, 40)
        self.assertEqual([s["tool"] for s in page["steps"] if s["kind"] == "tool"], ["run"])

    def test_side_chain_text_stays_out_of_the_computer_panel(self):
        write_rows(self.path, [
            {"type": "assistant", "message": {"content": [{"type": "text", "text": "Offen"}]}},
            {"type": "assistant", "isSidechain": True,
             "message": {"content": [{"type": "text", "text": "Hilfsrunde"}]}}
        ])
        self.assertEqual([event["text"] for event in history.activity(self.path, "claude")], ["Offen"])

    def test_complete_line_split_across_two_updates_is_shown_once(self):
        message = {"type": "user", "message": {"content": "Prüfnotiz"}}
        self.path.write_bytes(json.dumps(message).encode())
        initial = history.read(self.path, "claude", 0, 40)
        self.assertEqual(initial["messages"], [])
        with self.path.open("ab") as file:
            file.write(b"\n")
        later = history.read(self.path, "claude", initial["position"], 40)
        self.assertEqual([m["text"] for m in later["messages"]], ["Prüfnotiz"])

    def test_a_line_of_unexpected_shape_does_not_stop_the_chat(self):
        write_rows(self.path, [
            {"type": "user", "message": "kein Objekt"},
            [1, 2, 3],
            {"type": "user", "message": {"content": "Danach normal"}},
        ])
        page = history.read(self.path, "claude", 0, 40)
        self.assertEqual([m["text"] for m in page["messages"]], ["Danach normal"])

    def test_an_overlong_line_is_skipped(self):
        long = {"type": "user", "message": {"content": "x" * (history.MAX_LINE + 10)}}
        write_rows(self.path, [long, {"type": "user", "message": {"content": "kurz"}}])
        page = history.read(self.path, "claude", 0, 40)
        self.assertEqual([m["text"] for m in page["messages"]], ["kurz"])

    def test_first_base_reads_no_more_than_its_limit(self):
        filler = {"type": "user", "message": {"content": "y" * 8192}}
        usage = {"type": "assistant", "message": {"model": "m", "content": [], "usage": {"input_tokens": 5}}}
        write_rows(self.path, [filler, usage])
        with self.path.open("rb") as f:
            self.assertIsNone(history.first_base(f, "claude", limit=512))
            self.assertEqual(history.first_base(f, "claude"), 5)

    def test_queued_messages_are_marked(self):
        write_rows(self.path, [{"type": "attachment", "timestamp": "2026-11-29T08:00:00Z",
                                "attachment": {"type": "queued_command", "prompt": "Später bitte"}}])
        page = history.read(self.path, "claude", 0, 40)
        self.assertEqual(page["messages"][0].get("queued"), True)

    def test_codex_command_arguments_are_filtered_in_the_computer_panel(self):
        done = {"type": "event_msg", "payload": {"type": "item_completed", "item": {
            "type": "CommandExecution", "command": ["bash", "-lc", "curl -H 'Authorization: Bearer abcdefghijklmnop' --token geheim123 x"]}}}
        write_rows(self.path, [done])
        text = history.activity(self.path, "codex")[0]["text"]
        self.assertNotIn("geheim123", text)
        self.assertNotIn("abcdefghijklmnop", text)

    def test_a_fifo_is_not_read(self):
        fifo = Path(self.area.name) / "pipe.jsonl"
        import os
        os.mkfifo(fifo)
        with self.assertRaises(OSError):
            history.read(fifo, "claude", 0, 40)


class PrivateFileTests(unittest.TestCase):
    def test_logs_and_state_are_private_also_when_they_existed(self):
        import os
        import common
        import pulse
        import routine
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "routine-runs.jsonl"
            log.write_text("")
            os.chmod(log, 0o644)
            routine.append_record({"id": "x", "output": "y" * (routine.LOG_OUTPUT + 50)}, log)
            self.assertEqual(log.stat().st_mode & 0o777, 0o600)
            self.assertLess(len(log.read_text()), routine.LOG_OUTPUT + 200)
            state = Path(folder) / "pulse-state.json"
            pulse.write_json(state, {"a": 1})
            self.assertEqual(state.stat().st_mode & 0o777, 0o600)
            line = Path(folder) / "pulse.jsonl"
            pulse.append_line(line, {"a": 1})
            self.assertEqual(line.stat().st_mode & 0o777, 0o600)
            target = Path(folder) / "settings.json"
            target.write_text("{}")
            os.chmod(target, 0o644)
            common.write_private(target, "{}")
            self.assertEqual(target.stat().st_mode & 0o777, 0o600)


class JournalRootTests(unittest.TestCase):
    def test_only_histories_in_client_folders_are_read_from_the_app(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder) / ".claude" / "projects"
            (root / "p").mkdir(parents=True)
            inside = root / "p" / "a.jsonl"
            inside.write_text("")
            outside = Path(folder) / "elsewhere.jsonl"
            outside.write_text("")
            link = root / "p" / "b.jsonl"
            link.symlink_to(outside)
            roots = [str(root.resolve())]
            self.assertTrue(history.allowed_journal(str(inside), roots))
            self.assertFalse(history.allowed_journal(str(outside), roots))
            self.assertFalse(history.allowed_journal(str(link), roots))
            self.assertFalse(history.allowed_journal(str(root / "p" / "notes.txt"), roots))


class ModeCacheTests(unittest.TestCase):
    def test_the_codex_format_is_remembered_per_file(self):
        with tempfile.TemporaryDirectory() as folder:
            journal = Path(folder) / "rollout-a.jsonl"
            cache = Path(folder) / "modes.json"
            done = {"type": "event_msg", "payload": {"type": "item_completed", "item": {"type": "AgentMessage", "content": []}}}
            write_rows(journal, [done])
            self.assertTrue(history.cached_mode(str(journal), "codex", cache))
            with mock_reports() as calls:
                with journal.open("a") as f:
                    f.write("{}\n")
                self.assertTrue(history.cached_mode(str(journal), "codex", cache))
                self.assertEqual(calls, [])
            # A new file under the same name is checked again.
            journal.unlink()
            write_rows(journal, [{"type": "event_msg", "payload": {"type": "user_message", "message": "hi"}}])
            self.assertFalse(history.cached_mode(str(journal), "codex", cache))


def mock_reports():
    import contextlib
    from unittest import mock

    @contextlib.contextmanager
    def patched():
        calls = []
        original = history.reports_items
        with mock.patch.object(history, "reports_items", side_effect=lambda *a, **k: calls.append(a) or original(*a, **k)):
            yield calls
    return patched()


class ServeTests(unittest.TestCase):
    def test_the_helper_answers_one_line_per_request_and_survives_bad_ones(self):
        import io
        with tempfile.TemporaryDirectory() as folder:
            outside = Path(folder) / "a.jsonl"
            outside.write_text("")
            requests = io.StringIO("\n".join([
                json.dumps({"args": ["read", str(outside), "claude", "0", "40"]}),
                "kein json",
                json.dumps({"args": ["serve"]}),
                json.dumps({"args": ["thread", "40", str(outside)]}),
            ]) + "\n")
            answers = io.StringIO()
            history.serve(requests, answers)
            lines = answers.getvalue().splitlines()
        self.assertEqual(len(lines), 4)
        self.assertTrue(lines[0].startswith("ERR "))  # not a client history
        self.assertTrue(lines[1].startswith("ERR ") and lines[2].startswith("ERR "))
        self.assertTrue(lines[3].startswith("OK "))
        self.assertEqual(json.loads(lines[3][3:])["messages"], [])
