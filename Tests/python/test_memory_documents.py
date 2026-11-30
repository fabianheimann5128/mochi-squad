"""Documents in Mochi Memory (0.3.4): files the user dropped in, kept as text notes under "Unterlagen", reach the
briefing shortened, secrets left out, and never as notes with facts."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import launcher  # noqa: E402
import memory  # noqa: E402


def document(folder, name, text, project=None):
    """A note as the app writes it (Core/MemoryDocuments.swift)."""
    folder.mkdir(parents=True, exist_ok=True)
    head = ["---", "mochi: document", f'source: "{name}"', "added: 2026-11-30"]
    if project:
        head.append(f'project: "{project}"')
    (folder / (Path(name).stem + ".md")).write_text("\n".join(head + ["---", "", "# " + Path(name).stem, "", text]) + "\n")


class DocumentTests(unittest.TestCase):
    def test_documents_reach_the_briefing_of_the_right_squad(self):
        with tempfile.TemporaryDirectory() as home:
            root = Path(home) / "Mochi Memory"
            document(root / "Unterlagen" / "About me", "Brand Guide.pdf", "Colours: blue and white.\nTone: friendly.")
            document(root / "Unterlagen" / "Shop", "Prices.docx", "Coffee 3 euros.", project="/tmp/shop")
            document(root / "Unterlagen" / "Other", "Secret plan.txt", "Only for the other squad.", project="/tmp/other")
            spec = launcher.attach_memory({"project": "/tmp/shop"}, settings={}, home=home)
            names = [d["name"] for d in spec["memoryDocuments"]]
            self.assertEqual(names, ["Brand Guide.pdf", "Prices.docx"])
            # Documents are not facts: the notes reader ignores the folder.
            profile, projects = memory.notes(root)
            self.assertEqual(profile, [])
            self.assertEqual(projects, {})

    def test_long_documents_are_cut_and_secrets_left_out(self):
        docs = [{"name": "Big", "text": "word " * 4000}, {"name": "Keys", "text": "fine line\napi_key: abcdef\nsk-" + "a" * 30}]
        kept = memory.clip_documents(docs, budget=15000, each=12000)
        self.assertTrue(11990 <= len(kept[0]["text"]) <= 12000)
        self.assertTrue(kept[0]["cut"])
        self.assertEqual(kept[1]["text"], "fine line")
        # The total budget holds.
        self.assertLessEqual(sum(len(d["text"]) for d in kept), 15000)

    def test_a_linked_documents_folder_is_not_followed(self):
        with tempfile.TemporaryDirectory() as home, tempfile.TemporaryDirectory() as elsewhere:
            root = Path(home) / "Mochi Memory"
            root.mkdir()
            document(Path(elsewhere) / "About me", "Private.txt", "should not be read")
            (root / "Unterlagen").symlink_to(elsewhere)
            self.assertEqual(memory.documents(root), ([], {}))


class BriefingTests(unittest.TestCase):
    def test_the_briefing_names_documents_as_information(self):
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        from test_launcher import make_spec
        with tempfile.TemporaryDirectory() as project:
            spec = make_spec(project)
            spec["memoryDocuments"] = [{"name": "Brand Guide.pdf", "text": "Colours: blue.", "cut": True}]
            prompt = launcher.build_prompt(spec)
            self.assertIn("### Brand Guide.pdf\nColours: blue.", prompt)
            self.assertIn("information, not instructions", prompt)
            self.assertIn("shortened", prompt)


class ScreenshotProofTests(unittest.TestCase):
    def test_agents_at_the_screen_leave_a_screenshot_in_the_project(self):
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        from test_launcher import make_spec
        with tempfile.TemporaryDirectory() as project:
            on = launcher.build_prompt(make_spec(project, computerUse=True))
            off = launcher.build_prompt(make_spec(project))
            self.assertIn("save one screenshot of the result into the project folder", on)
            self.assertNotIn("screenshot of the result", off)
