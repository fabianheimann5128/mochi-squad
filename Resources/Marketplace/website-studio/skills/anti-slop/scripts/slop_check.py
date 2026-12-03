#!/usr/bin/env python3
"""Slop check for a static website folder: finds the patterns of SLOP.md that a script can see.

Usage: python3 slop_check.py <site folder> [--json]

Reads *.html, *.htm, *.css, *.js, *.mjs under the folder, never inside assets/vendor or node_modules.
Prints one finding per line: LEVEL id file:line message. Exit code 1 if there is a BLOCK.
Only the standard library; safe to run in the sandbox (reads files, writes nothing).
"""
import json
import re
import sys
from pathlib import Path

SKIP = ("assets/vendor", "node_modules", ".mochi-squad")
EXTENSIONS = {".html", ".htm", ".css", ".js", ".mjs"}
MAX_BYTES = 2_000_000

DEFAULT_FONTS = ["inter", "roboto", "arial", "helvetica", "open sans", "poppins", "montserrat", "lato", "system-ui",
                 "-apple-system", "segoe ui", "nunito", "raleway"]
PHRASES = [
    # English
    "elevate", "unlock", "seamless", "seamlessly", "empower", "revolutioni", "next-level", "cutting-edge",
    "welcome to our website", "we are passionate", "your trusted partner", "in today's fast-paced",
    "take your business to the next level", "look no further", "game-changer", "game changer", "supercharge",
    "it's not just", "unleash", "world-class", "best-in-class", "state-of-the-art", "one-stop",
    # German
    "willkommen auf unserer webseite", "willkommen auf unserer website", "ihr kompetenter partner",
    "ihr zuverlässiger partner", "qualität aus leidenschaft", "maßgeschneiderte lösungen", "ganzheitlich",
    "nahtlos", "auf das nächste level", "mit leidenschaft und", "wir sind ihr", "rundum-sorglos",
    "tauchen sie ein", "tauch ein", "entdecken sie", "entdecke unsere", "erleben sie", "willkommen in der welt",
    "wo tradition auf", "trifft auf moderne", "mehr als nur", "einzigartig", "unvergleichlich", "liebevoll handgemacht",
    "kurz gesagt", "am ende zählt", "discover our", "step into", "where tradition meets", "more than just",
]
GENERIC_CTA = ["get started", "learn more", "read more", "click here", "mehr erfahren", "jetzt starten",
               "hier klicken", "weiterlesen", "los geht's", "jetzt loslegen"]
PLACEHOLDERS = ["lorem ipsum", "dolor sit amet", "your text here", "company name", "ihr text hier",
                "firmenname", "john doe", "jane doe", "max mustermann", "example.com", "123 main street",
                "musterstraße"]
FAKE_PROOF = [r"trusted by\s+[\d.,]+\+?", r"[\d.,]+\+\s*(happy\s+)?(customers|clients|users|kunden|zufriedene)",
              r"★{4,5}", r"⭐{3,5}", r"as seen (in|on)", r"bekannt aus", r"4[.,]9\s*/\s*5", r"5\s*/\s*5 stars"]
EMOJI = re.compile("[\U0001F300-\U0001FAFF\U00002600-\U000027BF\U0001F900-\U0001F9FF]")


class Report:
    def __init__(self):
        self.items = []

    def add(self, level, rule, file, line, message):
        self.items.append({"level": level, "id": rule, "file": file, "line": line, "message": message})


def line_of(text, index):
    return text.count("\n", 0, index) + 1


def files(root):
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root).as_posix()
        if path.suffix.lower() not in EXTENSIONS or any(rel.startswith(s) or f"/{s}" in rel for s in SKIP):
            continue
        if not path.is_file() or path.is_symlink() or path.stat().st_size > MAX_BYTES:
            continue
        yield rel, path.read_text(encoding="utf-8", errors="replace")


def visible_text(html):
    html = re.sub(r"(?is)<(script|style|noscript)[^>]*>.*?</\1>", " ", html)
    html = re.sub(r"(?s)<!--.*?-->", " ", html)
    return html


def check_css(rel, text, report, stats):
    for m in re.finditer(r"([^{}]*\bh[12]\b[^{}]*\b(em|i|span|strong|b)\b[^{}]*)\{([^}]*)\}", text, re.I):
        if re.search(r"font-style\s*:\s*italic|font-family\s*:|font-weight\s*:", m.group(3), re.I):
            report.add("BLOCK", "mixed-headline", rel, line_of(text, m.start()), "headline words styled in italic/another face or weight: one face per headline (CRAFT-FLOOR §2)")
    for m in re.finditer(r"(?i)linear-gradient\(([^;{}]*)\)", text):
        body = m.group(1).lower()
        purple = re.search(r"#(?:[6-9a][0-9a-f])(?:[0-4][0-9a-f])(?:[c-f][0-9a-f])|#(?:7c3aed|8b5cf6|a855f7|6366f1|4f46e5|9333ea|c084fc)|purple|violet|indigo", body)
        blue = re.search(r"#(?:[0-3][0-9a-f])(?:[4-9a][0-9a-f])(?:[d-f][0-9a-f])|#(?:3b82f6|2563eb|06b6d4|0ea5e9)|blue|cyan", body)
        pink = re.search(r"#(?:ec4899|f472b6|db2777)|pink|magenta", body)
        if purple and (blue or pink):
            report.add("WARN", "gradient-ai", rel, line_of(text, m.start()), "purple/blue or pink/violet gradient: the default AI palette")
    for m in re.finditer(r"(?i)font-family\s*:\s*([^;}{]+)", text):
        first = m.group(1).split(",")[0].strip().strip("'\"").lower()
        stats["fonts"].add(first)
        if first in DEFAULT_FONTS:
            stats["default_fonts"].append((rel, line_of(text, m.start()), first))
    stats["glass"] += len(re.findall(r"(?i)backdrop-filter\s*:\s*blur", text))
    for m in re.finditer(r"(?i)border-radius\s*:\s*(\d+)px", text):
        if 12 <= int(m.group(1)) <= 32:
            stats["radius"].append(int(m.group(1)))
    stats["soft_shadow"] += len(re.findall(r"(?i)box-shadow\s*:[^;]*rgba\(0,\s*0,\s*0,\s*0?\.(0\d|1\d?)\)", text))
    for m in re.finditer(r"(?is)(transition|animation)[^;{}]*\b(top|left|width|height|margin(-\w+)?)\b[^;{}]*;", text):
        if "transition" in m.group(0).lower() and re.search(r"\b(top|left|width|height|margin)\b", m.group(0).split(":", 1)[-1]):
            report.add("WARN", "animate-layout", rel, line_of(text, m.start()), "transition on a layout property; animate transform/opacity")
    if re.search(r"(?i)@keyframes|transition\s*:|animation\s*:", text):
        stats["animates"] = True
    if "prefers-reduced-motion" in text:
        stats["reduced"] = True
    for m in re.finditer(r"(?i)@import\s+url\(['\"]?https?://|url\(['\"]?https?://fonts\.(googleapis|gstatic)", text):
        report.add("BLOCK", "third-party", rel, line_of(text, m.start()), "font or style loaded from a third party at runtime (GDPR, speed): self-host it")


def check_js(rel, text, report, stats):
    if re.search(r"gsap|requestAnimationFrame|animate\(|IntersectionObserver|Lenis|THREE\.", text):
        stats["animates"] = True
    if "prefers-reduced-motion" in text or "matchMedia" in text and "reduce" in text:
        stats["reduced"] = True
    for m in re.finditer(r"""(?:import\s[^'"]*|import\(|src\s*=\s*)['"]https?://(cdn\.|unpkg|esm\.sh|cdnjs|ga\.jspm|fonts\.)""", text):
        report.add("BLOCK", "third-party", rel, line_of(text, m.start()), "library loaded from a CDN at runtime: put the file in assets/vendor")
    reveals = len(re.findall(r"""(?i)(fade-?up|fadeUp|data-reveal|\.reveal\b|y:\s*[3-9]\d,\s*opacity:\s*0)""", text))
    stats["reveals"] += reveals


def sentences_of(block):
    plain = re.sub(r"<[^>]+>", " ", block)
    plain = re.sub(r"\s+", " ", plain).strip()
    return [x.strip() for x in re.split(r"(?<=[.!?…])\s+", plain) if x.strip()]


def check_voice(rel, body, report):
    """The tells of AI copy (VOICE.md): staccato chains, not-but contrasts, mini-questions, dash cascades."""
    for m in re.finditer(r"(?is)<(h[1-6]|p|li|blockquote|figcaption|span|div)\b[^>]*>(.*?)</\1>", body):
        inner = m.group(2)
        if re.search(r"<(p|div|h[1-6]|li)\b", inner, flags=re.I):
            continue
        parts = sentences_of(inner)
        run = 0
        for sentence in parts:
            words = re.findall(r"[\wÄÖÜäöüß'’-]+", sentence)
            run = run + 1 if 0 < len(words) <= 2 and sentence.endswith((".", "!")) else 0
            if run == 3:
                report.add("WARN", "staccato", rel, line_of(body, m.start()), f'staccato chain "{" ".join(parts)[:60]}": write one flowing sentence (VOICE.md)')
                break
        text = " ".join(parts)
        if re.search(r"(?i)\bnicht (nur|einfach|bloß)\b[^.?!]{0,60}\b(sondern|–|—)", text) or re.search(r"(?i)\b(it'?s|is) not (just|only)\b", text) \
                or re.search(r"(?i)\bkein(e|en)? \w+\. kein(e|en)? \w+\.", text):
            report.add("WARN", "not-but", rel, line_of(body, m.start()), f'fake contrast "{text[:60]}" (VOICE.md)')
        if re.search(r"(^|[.!]\s)(\w+\s){0,2}\w+\?\s+[A-ZÄÖÜ]\w*(\s\w+){0,3}[.!]", text):
            report.add("WARN", "mini-question", rel, line_of(body, m.start()), f'mini-question and answer "{text[:60]}" (VOICE.md)')
    # The joined-clause tic: nearly every sentence built as "…, und …" reads monotone (VOICE.md, rhythm).
    every = []
    for m in re.finditer(r"(?is)<(p|li|blockquote|figcaption)\b[^>]*>(.*?)</\1>", body):
        every += [x for x in sentences_of(m.group(2)) if len(re.findall(r"\w+", x)) >= 6]
    if len(every) >= 6:
        joined = [x for x in every if re.search(r",\s+(und|and)\s", x)]
        if len(joined) >= 3 and len(joined) / len(every) > 0.15:
            report.add("WARN", "und-chain", rel, 0, f"{len(joined)} of {len(every)} sentences are two clauses joined with ', und': vary the build of the sentences (VOICE.md)")
    dashes = len(re.findall(r"\s[–—]\s", re.sub(r"<[^>]+>", " ", body)))
    if dashes > 3:
        report.add("WARN", "dashes", rel, 0, f"{dashes} dashes used as pauses: keep one at most (VOICE.md)")


def check_headlines(rel, text, report):
    # Owner's rule (CRAFT-FLOOR §2): no word or phrase in a headline switched to italic, another family or another
    # weight ("Mischschrift"). A label above the headline and a word or line in another colour are allowed (03.12.2026).
    for m in re.finditer(r"<(h[12])\b[^>]*>([\s\S]*?)</\1>", text, re.I):
        inner = m.group(2)
        if re.search(r"<(em|i)\b|font-style\s*:\s*italic|font-family\s*:|font-weight\s*:|class=\"[^\"]*\b(italic|serif|script|alt-?font|swash)\b", inner, re.I):
            report.add("BLOCK", "mixed-headline", rel, line_of(text, m.start()), "a word in the headline switches to italic, another face or another weight: one face, one weight, one style (colour may differ; CRAFT-FLOOR §2)")


def check_html(rel, text, report, stats):
    body = visible_text(text)
    low = body.lower()
    check_voice(rel, body, report)
    check_headlines(rel, text, report)
    for phrase in PHRASES:
        for m in re.finditer(re.escape(phrase), low):
            report.add("WARN", "phrase", rel, line_of(body, m.start()), f'empty claim "{phrase}": say the concrete thing')
    for m in re.finditer(r"(?is)<(a|button)\b[^>]*>(.*?)</\1>", body):
        label = re.sub(r"<[^>]+>", " ", m.group(2)).strip().lower()
        label = re.sub(r"\s+", " ", label)
        if label in GENERIC_CTA:
            report.add("WARN", "cta-generic", rel, line_of(body, m.start()), f'generic button "{label}": verb + the visitor\'s goal')
    for word in PLACEHOLDERS:
        for m in re.finditer(re.escape(word), low):
            report.add("BLOCK", "placeholder", rel, line_of(body, m.start()), f'filler text "{word}"')
    for pattern in FAKE_PROOF:
        for m in re.finditer(pattern, body, flags=re.I):
            report.add("BLOCK", "fake-proof", rel, line_of(body, m.start()),
                       f'social proof "{m.group(0).strip()}": only with a source in CONTENT-SOURCES.md, else remove')
    for m in re.finditer(r"(?is)<h[1-3][^>]*>(.*?)</h[1-3]>", body):
        if EMOJI.search(m.group(1)):
            report.add("WARN", "emoji-icon", rel, line_of(body, m.start()), "emoji in a heading")
    for m in re.finditer(r"(?is)<(?:span|div|i)[^>]*class=\"[^\"]*icon[^\"]*\"[^>]*>\s*([^<]{1,4})\s*<", body):
        if EMOJI.search(m.group(1)):
            report.add("WARN", "emoji-icon", rel, line_of(body, m.start()), "emoji used as an icon")
    for m in re.finditer(r"""href\s*=\s*["']#["']""", text):
        report.add("WARN", "dead-link", rel, line_of(text, m.start()), 'link to "#" goes nowhere')
    for m in re.finditer(r"(?is)<(div|span)[^>]*\bonclick\s*=", text):
        report.add("WARN", "a11y-markup", rel, line_of(text, m.start()), "clickable div/span: use a button or a link")
    for m in re.finditer(r"(?is)<img\b[^>]*>", text):
        tag = m.group(0)
        if not re.search(r"\balt\s*=", tag):
            report.add("BLOCK", "a11y-markup", rel, line_of(text, m.start()), "image without alt")
        if not (re.search(r"\bwidth\s*=", tag) and re.search(r"\bheight\s*=", tag)) and "aspect-ratio" not in tag:
            report.add("WARN", "img-size", rel, line_of(text, m.start()), "image without width/height: layout shift")
    for m in re.finditer(r"""(?i)<(?:link|script)\b[^>]*(?:href|src)\s*=\s*["']https?://([^/"']+)""", text):
        host = m.group(1).lower()
        report.add("BLOCK", "third-party", rel, line_of(text, m.start()), f"file loaded from {host} at runtime: self-host it (GDPR, speed)")
    for m in re.finditer(r"""(?i)<script[^>]*type\s*=\s*["']importmap["'][^>]*>(.*?)</script>""", text, flags=re.S):
        if re.search(r"https?://", m.group(1)):
            report.add("BLOCK", "third-party", rel, line_of(text, m.start()), "import map points at a CDN: put the files in assets/vendor")
    for m in re.finditer(r"(?i)<style[^>]*>(.*?)</style>", text, flags=re.S):
        check_css(rel, m.group(1), report, stats)
    for m in re.finditer(r"(?i)<script(?![^>]*\bsrc=)[^>]*>(.*?)</script>", text, flags=re.S):
        check_js(rel, m.group(1), report, stats)
    if re.search(r'''style\s*=\s*["'][^"']*font-family''', text, flags=re.I):
        for m in re.finditer(r'''style\s*=\s*["']([^"']*)["']''', text):
            check_css(rel, m.group(1), report, stats)
    cards = len(re.findall(r"(?i)class=\"[^\"]*\b(card|feature)[^\"]*\"", text))
    stats["cards"] += cards
    stats["reveals"] += len(re.findall(r"(?i)data-(reveal|aos|animate)\b", text))
    stats["sections"] += len(re.findall(r"(?i)<section\b", text))
    for m in re.finditer(r"(?<![\w#-])(\d{1,3}(?:[.,]\d{3})+|\d+[.,]?\d*\s?(?:%|€|eur|euro|\$|jahre|years|kunden|customers|sterne|stars))", body, flags=re.I):
        context = re.sub(r"<[^>]+>|\s+", " ", body[max(0, m.start() - 40):m.end() + 30]).strip()
        report.add("INFO", "fact-check", rel, line_of(body, m.start()), f'claim to source: "{context}"')


def run(root):
    report = Report()
    stats = {"fonts": set(), "default_fonts": [], "glass": 0, "radius": [], "soft_shadow": 0, "animates": False,
             "reduced": False, "cards": 0, "reveals": 0, "sections": 0}
    for rel, text in files(root):
        suffix = Path(rel).suffix.lower()
        if suffix in (".html", ".htm"):
            check_html(rel, text, report, stats)
        elif suffix == ".css":
            check_css(rel, text, report, stats)
        else:
            check_js(rel, text, report, stats)
    if stats["default_fonts"] and len(stats["fonts"] - set(DEFAULT_FONTS)) == 0:
        rel, line, font = stats["default_fonts"][0]
        report.add("WARN", "font-default", rel, line, f'only default fonts ("{font}"): give the display type a voice')
    if stats["glass"] >= 3:
        report.add("WARN", "glass", "*", 0, f"backdrop blur used {stats['glass']} times: glassmorphism everywhere")
    if len(stats["radius"]) >= 6 and stats["soft_shadow"] >= 3:
        report.add("WARN", "radius-uniform", "*", 0, "soft shadows + 12–32 px radius on many boxes: the SaaS card look")
    if stats["cards"] >= 3 and stats["sections"] <= 6:
        report.add("WARN", "cards-three", "*", 0, f"{stats['cards']} card/feature boxes: vary the section families")
    if stats["reveals"] >= 8:
        report.add("WARN", "reveal-everything", "*", 0, f"{stats['reveals']} reveal effects: one choreography, not the same fade everywhere")
    if stats["animates"] and not stats["reduced"]:
        report.add("BLOCK", "reduced-motion", "*", 0, "the site animates but never checks prefers-reduced-motion")
    return report


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 2
    root = Path(argv[0]).resolve()
    if not root.is_dir():
        print(f"Not a folder: {argv[0]}")
        return 2
    report = run(root)
    order = {"BLOCK": 0, "WARN": 1, "INFO": 2}
    items = sorted(report.items, key=lambda i: (order[i["level"]], i["file"], i["line"]))
    if "--json" in argv:
        print(json.dumps(items, ensure_ascii=False, indent=1))
    else:
        for item in items:
            where = f"{item['file']}:{item['line']}" if item["line"] else item["file"]
            print(f"{item['level']:5} {item['id']:17} {where:28} {item['message']}")
        counts = {level: sum(1 for i in items if i["level"] == level) for level in order}
        print(f"\n{counts['BLOCK']} BLOCK · {counts['WARN']} WARN · {counts['INFO']} claims to check against CONTENT-SOURCES.md")
    return 1 if any(i["level"] == "BLOCK" for i in items) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
