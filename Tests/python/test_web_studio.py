"""Web Studio squad: the slop check of its pack, the preview verb of the post tool, and the shape of the pack."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "Resources" / "Marketplace" / "website-studio"
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(PACK / "skills" / "anti-slop" / "scripts"))

import post  # noqa: E402
import slop_check  # noqa: E402

SLOP = """<!doctype html><html><head>
<link href="https://fonts.googleapis.com/css2?family=Inter" rel="stylesheet">
<style>
body { font-family: Inter, sans-serif; }
.hero { background: linear-gradient(135deg, #7c3aed, #3b82f6); }
.card { border-radius: 16px; box-shadow: 0 4px 20px rgba(0,0,0,.1); backdrop-filter: blur(10px); }
.a { border-radius: 16px; box-shadow: 0 4px 20px rgba(0,0,0,.1); backdrop-filter: blur(10px); }
.b { border-radius: 20px; box-shadow: 0 4px 20px rgba(0,0,0,.1); backdrop-filter: blur(10px); }
.c { border-radius: 24px; } .d { border-radius: 16px; } .e { border-radius: 16px; }
.x { transition: opacity .3s; }
</style></head><body>
<section><h1>🚀 Elevate your business</h1><p>Welcome to our website. Lorem ipsum dolor sit amet.</p>
<a href="#">Get Started</a><button>Learn more</button></section>
<section><div class="card">One</div><div class="card">Two</div><div class="card">Three</div></section>
<section><p>Trusted by 10,000+ happy customers ★★★★★</p><img src="a.jpg"></section>
</body></html>"""

GOOD = """<!doctype html><html lang="de"><head><meta name="viewport" content="width=device-width">
<link rel="stylesheet" href="assets/site.css"></head><body>
<header><a href="tel:+4930123">Anrufen</a></header>
<main><h1>Sauerteig, der drei Tage reift.</h1>
<p>Bäckerei Korn in Spandau backt jeden Morgen ab fünf Uhr.</p>
<a href="#bestellen">Brot vorbestellen</a>
<img src="assets/brot.webp" alt="Laib mit dunkler Kruste" width="1200" height="800"></main>
<script src="assets/vendor/gsap.min.js"></script><script src="assets/main.js"></script></body></html>"""
GOOD_CSS = """@font-face { font-family: "Fraunces"; src: url(fonts/fraunces.woff2) format("woff2"); }
h1 { font-family: "Fraunces", serif; }
.x { transition: transform .2s; }
@media (prefers-reduced-motion: reduce) { * { animation: none !important; } }"""


class SlopCheckTests(unittest.TestCase):
    def check(self, files):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name, text in files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(text, encoding="utf-8")
            return slop_check.run(root).items

    def ids(self, items, level=None):
        return {i["id"] for i in items if level is None or i["level"] == level}

    def test_the_sloppy_page_is_caught(self):
        items = self.check({"index.html": SLOP})
        blocks, warns = self.ids(items, "BLOCK"), self.ids(items, "WARN")
        self.assertTrue({"third-party", "placeholder", "fake-proof", "a11y-markup", "reduced-motion"} <= blocks, blocks)
        self.assertTrue({"gradient-ai", "font-default", "phrase", "cta-generic", "emoji-icon", "dead-link",
                         "glass", "radius-uniform", "cards-three", "img-size"} <= warns, warns)

    def test_a_careful_page_passes(self):
        items = self.check({"index.html": GOOD, "assets/site.css": GOOD_CSS,
                            "assets/main.js": "if (!matchMedia('(prefers-reduced-motion: reduce)').matches) gsap.to('h1', {y: 0})",
                            "assets/vendor/gsap.min.js": "/* Lorem ipsum in a vendored file is not ours */"})
        self.assertEqual(self.ids(items, "BLOCK"), set(), items)
        self.assertEqual(self.ids(items, "WARN"), set(), items)

    def test_cdn_libraries_and_import_maps_block(self):
        page = '<html><script type="importmap">{"imports":{"three":"https://cdn.jsdelivr.net/npm/three"}}</script>' \
               '<script type="module">import gsap from "https://esm.sh/gsap"</script></html>'
        self.assertIn("third-party", self.ids(self.check({"index.html": page}), "BLOCK"))

    def test_german_phrases_and_buttons(self):
        page = "<html><body><p>Willkommen auf unserer Webseite, Ihr kompetenter Partner.</p><a href='/x'>Mehr erfahren</a></body></html>"
        warns = self.ids(self.check({"index.html": page}), "WARN")
        self.assertTrue({"phrase", "cta-generic"} <= warns, warns)

    def test_ai_voice_tells_are_caught(self):
        page = ("<html><body><h2>Mehl. Wasser. Zeit.</h2><p>Nicht einfach Brot, sondern Handwerk.</p>"
                "<p>Das Geheimnis? Zeit.</p><p>Tauchen Sie ein in unsere Welt.</p>"
                "<p>Eins – zwei – drei – vier – fünf.</p></body></html>")
        warns = self.ids(self.check({"index.html": page}), "WARN")
        self.assertTrue({"staccato", "not-but", "mini-question", "phrase", "dashes"} <= warns, warns)

    def test_a_flowing_story_is_not_flagged(self):
        page = ("<html lang='de'><body><h2>Bei uns ruht jeder Teig 48 Stunden, bevor er in den Steinofen kommt.</h2>"
                "<p>Morgens um sieben riecht die halbe Wrangelstraße nach Roggen. Das sind wir.</p></body></html>")
        warns = self.ids(self.check({"index.html": page}), "WARN")
        self.assertFalse({"staccato", "not-but", "mini-question", "dashes"} & warns, warns)

    def test_the_joined_clause_tic_is_caught(self):
        joined = "".join(f"<p>Am Morgen {i} kommt der Teig aus der Wanne, und danach geht er in den Ofen.</p>" for i in range(4))
        plain = "".join(f"<p>Im Steinofen bekommt das Brot {i} seine Kruste, die beim Schneiden knackt.</p>" for i in range(4))
        self.assertIn("und-chain", self.ids(self.check({"index.html": f"<html><body>{joined}{plain}</body></html>"}), "WARN"))
        self.assertNotIn("und-chain", self.ids(self.check({"index.html": f"<html><body>{plain}{plain}</body></html>"}), "WARN"))

    def test_mixed_headlines_are_blocked_but_eyebrows_and_colour_are_not(self):
        # Owner's rule of 03.12.2026: no word switched to italic, another face or another weight ("Mischschrift").
        # A label above the headline and a second line in another colour are allowed.
        bad = '<html><body><section class="hero"><h1>Brot, das <em>wartet</em>.</h1></section></body></html>'
        self.assertIn("mixed-headline", self.ids(self.check({"index.html": bad}), "BLOCK"))
        self.assertIn("mixed-headline", self.ids(self.check({"index.html": "<html><body><h1>Brot</h1></body></html>", "site.css": "h1 em { font-style: italic }"}), "BLOCK"))
        good = ('<html><body><section class="hero"><p class="eyebrow">Bäckerei in Kreuzberg</p>'
                '<h1>Brot, das zwei Tage wartet. <span class="muted">Und dann knackt.</span></h1>'
                '<p>Jeder Teig ruht 48 Stunden, bevor er in den Ofen kommt.</p></section></body></html>')
        found = self.ids(self.check({"index.html": good, "site.css": "h1 .muted { color: #8a8a8a }"}), "BLOCK")
        self.assertNotIn("eyebrow-hero", found)
        self.assertNotIn("mixed-headline", found)

    def test_numbers_are_listed_for_the_source_check(self):
        items = self.check({"index.html": "<html><body><p>Seit 25 Jahren, 4.800 Kunden, ab 3,50 €</p></body></html>"})
        self.assertGreaterEqual(sum(1 for i in items if i["id"] == "fact-check"), 2)

    def test_exit_code_and_json(self):
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "index.html").write_text(SLOP, encoding="utf-8")
            script = PACK / "skills" / "anti-slop" / "scripts" / "slop_check.py"
            run = subprocess.run([sys.executable, str(script), tmp, "--json"], capture_output=True, text=True)
            self.assertEqual(run.returncode, 1)
            self.assertTrue(json.loads(run.stdout))


class PreviewVerbTests(unittest.TestCase):
    def test_preview_letter(self):
        self.assertEqual(post.parse(["preview", "site"]), {"to": "@preview", "text": "site"})
        self.assertIsNone(post.parse(["preview"]))
        self.assertIsNone(post.parse(["preview", "a", "b"]))
        self.assertIsNone(post.parse(["live", "site"]))  # the live view is gone

    def test_preview_waits_longer_than_a_message(self):
        self.assertGreater(post.PREVIEW_WAIT_SECONDS, post.WAIT_SECONDS)


class PackTests(unittest.TestCase):
    def test_every_skill_has_a_manifest_and_stays_small(self):
        skills = [p for p in (PACK / "skills").iterdir() if p.is_dir()]
        self.assertGreaterEqual(len(skills), 6)
        for skill in skills:
            head = (skill / "SKILL.md").read_text(encoding="utf-8")[:600]
            self.assertTrue(head.startswith("---\nname: "), skill.name)
            self.assertIn("\ndescription: ", head, skill.name)
            size = sum(f.stat().st_size for f in skill.rglob("*") if f.is_file())
            self.assertLess(size, 20 * 1024 * 1024, skill.name)
            self.assertFalse([f for f in skill.rglob("*") if f.is_symlink()], skill.name)

    def test_hero_scene_and_grade_tool_ship_with_the_pack(self):
        dev = PACK / "skills" / "creative-development"
        hero = (dev / "starter" / "assets" / "js" / "hero-light.js").read_text(encoding="utf-8")
        self.assertIn("export function heroLight", hero)
        self.assertIn("prefers-reduced-motion", hero)
        self.assertNotIn("</script", hero)  # safe to inline
        grade = dev / "scripts" / "grade.py"
        self.assertTrue(grade.is_file())
        compile(grade.read_text(encoding="utf-8"), str(grade), "exec")

    def test_no_third_party_scripts_are_shipped(self):
        # Vendored skills come as Markdown only; their launchers and Node scripts stay out of the pack.
        vendor = [f for f in PACK.rglob("vendor/**/*") if f.is_file()]
        self.assertTrue(vendor)
        bad = [f for f in vendor if f.suffix not in (".md", ".txt") and f.name not in ("LICENSE", "NOTICE")]
        self.assertEqual(bad, [])

    def test_the_catalog_listing_brings_exactly_the_pack_skills(self):
        catalog = json.loads((ROOT / "marketplace" / "catalog.json").read_text(encoding="utf-8"))
        listing = next(s for s in catalog["skills"] if s["id"] == "website-studio")
        names = {p.name for p in (PACK / "skills").iterdir() if p.is_dir()}
        self.assertEqual(listing["bundle"]["pack"], "website-studio")
        self.assertEqual(set(listing["bundle"]["skills"]), names)
        self.assertGreaterEqual(listing["version"], 3)
        first_names = {m["name"] for m in listing["members"]}
        for member in listing["members"]:
            self.assertIn(member.get("access", "edit"), ("read", "edit"))
            self.assertLessEqual(len(member["instructions"]["en"]), 4000)
            self.assertLessEqual(len(member["instructions"]["de"]), 4000)
            # A helper is briefed by its step, never by a colleague's first name.
            for other in first_names - {member["name"]}:
                self.assertNotRegex(member["instructions"]["en"] + member["instructions"]["de"], r"\b%s\b" % other)


if __name__ == "__main__":
    unittest.main()
