---
name: website-studio-anti-slop
description: The Web Studio rulebook against AI-looking websites ("AI slop") plus an automatic slop check for HTML/CSS/JS/text. Use before building, while building, and in every critique round. Run `python3 <this skill>/scripts/slop_check.py site` and read SLOP.md.
---

# Anti-slop

A visitor decides in one second whether a site was made with care or generated. The patterns in `SLOP.md` are
the tells. Each one has a reason and what to do instead. None is forbidden when the concept truly asks for it —
then `CONCEPT.md` says why, in one line.

## Use

1. **Before the concept** (art director): read `SLOP.md` section A (look) and B (structure).
2. **Before writing copy** (writer): read section C (words) and D (honesty).
3. **While building** (builder): section E (code and motion).
4. **Every critique round** (art director) and before "done": run the check and fix every `BLOCK`, justify or fix every
   `WARN`:

```
python3 <path of this skill>/scripts/slop_check.py site
python3 <path of this skill>/scripts/slop_check.py site --json   # machine-readable
```

The script reads `site/**/*.html|css|js|mjs` (never `assets/vendor`), prints findings with file and line,
and exits 1 if there is a `BLOCK`. It is a net, not a judge: a clean run does not make a site good.

## The genericness test (ask it at every decision)

> "If I gave this brief to a generic model, would it land here?"

If yes — the colour, the hero, the font, the section order, the headline — change it until the answer is no,
and write down what you changed.
