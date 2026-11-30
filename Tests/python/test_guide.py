"""The app's guide for agents (0.3.4): copied into the shared area, named in every briefing, readable without asking."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import launcher  # noqa: E402
from test_launcher import make_spec  # noqa: E402


class GuideTests(unittest.TestCase):
    def test_the_shipped_guide_names_the_places_of_the_app(self):
        text = launcher.GUIDE.read_text(encoding="utf-8")
        for place in ("Watchers", "Mochi Memory", "Settings", "Look only", "When something does not work"):
            self.assertIn(place, text)

    def test_every_agent_learns_where_the_guide_is_and_may_read_it(self):
        with tempfile.TemporaryDirectory() as shared, tempfile.TemporaryDirectory() as project:
            spec = launcher.attach_guide(make_spec(project), shared=shared)
            guide = Path(spec["guide"])
            self.assertTrue(guide.is_file())
            self.assertEqual(guide.read_text(encoding="utf-8"), launcher.GUIDE.read_text(encoding="utf-8"))
            self.assertIn(str(guide), launcher.build_prompt(spec))
            allow = launcher.build_claude_settings(spec, home="/Users/test")["permissions"]["allow"]
            self.assertIn(f"Read(/{guide})", allow)
            # The whiteboard line in a message is explained in the briefing.
            self.assertIn("[Whiteboard open:", launcher.build_prompt(spec))
            # A guide that cannot be read is left out, the agent still starts.
            self.assertNotIn("guide", launcher.attach_guide(make_spec(project), shared=shared, source="/nonexistent/guide.md"))

    def test_a_spec_file_cannot_point_the_guide_elsewhere(self):
        with tempfile.TemporaryDirectory() as project:
            spec = make_spec(project)
            spec_in = dict(spec, guide="/etc/passwd")
            self.assertNotIn("guide", launcher.validate_spec(spec_in))


class ShowInAppTests(unittest.TestCase):
    def test_the_coordinator_may_open_a_place_but_nothing_else_goes_through(self):
        import bridge
        self.assertTrue(bridge.valid_arguments("show_in_app", {"place": "watchers"}))
        self.assertFalse(bridge.valid_arguments("show_in_app", {"place": "watchers", "extra": "x"}))
        self.assertFalse(bridge.valid_arguments("show_in_app", {}))
        self.assertTrue(bridge.valid_arguments("propose_watcher", {"project": "/p", "sentence": "s", "condition": "c", "task": "t",
                                                                   "minutes": "60", "web": "no"}))


if __name__ == "__main__":
    unittest.main()
