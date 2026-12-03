---
name: website-studio-style-handbook
description: The Website Studio's art-direction handbook — the journey method, house reference, colour theory and light, typography, space and page architecture, motion and scroll, transitions, WebGL/three.js scenes, anti-AI-slop, fourteen small-business recipes, an effect index and an award gallery (19 site studies with the gap list and taste test), with values measured on award-winning sites (Dec 2026). Read the chapter for the pass you are in; CRAFT-FLOOR.md stays the bar the art director blocks on.
---

# Style handbook

A practitioner's manual, not a rulebook: every chapter explains what a technique is, when it fits and when not, how
to build it (numbers, tokens, an original recipe), where it was measured, and what the slop version looks like next
to the crafted one. All analyses are in our own words; no code, text or images of other sites were copied. Measured
values carry their date ("measured 03.12.2026"); anything not verified says so.

## House constants (where a chapter disagrees, these win; details in 09 §0.1)

- **Owner's headline rule (blocker):** no word or phrase in a headline switched to italic, another family or another
  weight ("Mischschrift"). Emphasis comes from size, line breaks, scale against the image and the words themselves.
- **Labels and colour are tools (owner's decision 03.12.2026):** a small label above a headline (the hero included)
  and a word or second line in another colour (a grey second line) are allowed when deliberate: the label carries
  real information, the coloured line adds a real second thought. Never as a reflex on every section; the art director judges
  in critique (CRAFT-FLOOR §2).
- **Hero:** a scene (≥ L1, IMMERSION §1) + one line (≥ 96 px at 1440, ≥ 42 px at 390) + one sentence + one action.
- **Page:** one journey with one visible variable, 10–16 desktop screens; each pin ≤ 300 vh (≤ 180 vh on phones),
  pinned + horizontal ≤ 35 % of the page.
- **Colour:** palette from the business's own materials, place and hour, built in OKLCH; accent ≤ 4 % of the area
  outside one deliberate flood; ground hand-overs scrubbed with `color-mix(in oklch)` (06 §3.1).
- **Type:** section display ≥ 72 px, line height ≥ 0.80, body 17–18 px plus a "spoken" role of 24–42 px.
- **Motion:** only the tokens of 05 §0 (`--ease-out`, `--ease-curtain`, `--ease-quint`, `--ease-snap`, `--ease-soft`).
- **Images:** the imagery ladder of 09 §0.2; one grade for all (`../creative-development/scripts/grade.py`).

## Chapters

| # | Chapter | What it gives you | Who | When |
|---|---|---|---|---|
| 00 | [Journey method](00-journey-method.md) | concept → one variable → motion score → hand-overs → ending; worksheet | art director, builder | concept |
| 09 | [Business archetypes](09-business-archetypes.md) | 14 trade recipes: angle, variable, hero scene, palette, type, sections, moments, traps | art director, writer | concept: start from the trade, then beat it |
| 01 | [House reference](01-house-reference-praxel.md) | praxel-deutschland.de and mochi-squad.com in numbers; the Kornwerk gap list | art director, builder | concept and every critique |
| 08 | [Anti-AI-slop](08-anti-ai-slop.md) | the tells (look, layout, motion, copy DE/EN) and the crafted alternative; 25-question self-test | art director, writer | draft copy, every critique |
| 02 | [Colour, light and imagery](02-colour-and-light.md) | colour theory (Itten, harmonies, German associations), OKLCH palettes, contrast, the page as a day, grading | art director, builder | concept; build pass 2 |
| 03 | [Typography](03-typography.md) | free display faces by mood, scales, tracking, emphasis without switching faces, German specifics, loading | art director, builder | concept; build pass 1 |
| 04 | [Space, grid, architecture](04-layout-space-architecture.md) | spacing tokens, grids, collage, rhythm, 11 section sequences, nav, footer, mobile, designed subpages | art director, builder, writer | concept; build pass 1 |
| 05 | [Motion and scroll](05-motion-and-scroll.md) | motion tokens, 37+ techniques with recipes, SVG filters, sound policy, reduced motion, performance | builder, art director | build pass 3 |
| 06 | [Transitions and loaders](06-transitions-and-loaders.md) | the first seconds, section hand-overs, page/menu/modal motion, endings | builder, art director | build pass 3 |
| 07 | [WebGL and three.js](07-webgl-threejs.md) | 24 scene types for small businesses, art direction of 3D scenes, light/colour setup, budgets, phone test | builder, art director | concept (scene); build pass 3 |
| 10 | [Effect index](10-effects-index.md) | every effect → chapter, fits, never for, cost; 30 artistic moments by mood | all | whenever you look for an idea |
| 12 | [Toolkit](12-toolkit.md) | what each library is for and not for, its weight and CONTENT-SOURCES line (GSAP plugins, Lenis, three.js, Poly Haven, postprocessing, troika, OGL, Theatre core, culori); 11 tested recipes (10 in the browser, 1 in Node); 15 Codrops effect families as ideas only | builder, art director | build pass 3 and when choosing a scene; art director at concept (what is buildable, what it costs) |
| 11 | [Award gallery](11-award-gallery.md) + [gallery/](gallery/README.md) | what award sites do that ours don't: concept carried top to bottom, palettes, type voices, 22 named transitions, loaders, staging, rhythm, phone; the 20-item gap list and the taste test; 19 site studies | art director, builder | concept and every critique (art director runs the taste test §11) |
| 13 | [Colour psychology](13-colour-psychology.md) | evidence on colour meaning (cited studies, associations, conventions), Itten at screen scale, European signs, WCAG colour checks, 15 palettes from the contributed studies (Astra, reviewed) | art director | concept, when choosing a palette |
| 14 | [Effects catalogue](14-effects-catalogue.md) | observed techniques by family plus every section hand-over of the 20 contributed studies, each with fits / never / cost / original recipe (Astra, reviewed) | builder, art director | build pass 3; art director when choosing moments |
| 15 | [Small-business patterns](15-small-business-patterns.md) | 15 ranked patterns with build steps, brief example, review test and failure mode (Astra, reviewed) | art director | concept and critique |
| 16 | [Sources and reading](16-sources-and-reading.md) + [sources.jsonl](sources.jsonl) | 101 annotated sources (psychology, copy, colour, form, type, image, 3D, light, architecture) as tables with access and the studio question each answers; 23-title reading shelf; how to weigh evidence; rights notes (contributed Expert Source Handbook, reviewed) | art director, writer, builder | when you need the reason behind a rule or a deeper read; never required to build |
| 17 | [Art movements atlas](17-art-movements-atlas.md) | 23 movements and traditions → one borrowable principle, a web use and a failure test each; cultural-accuracy rules | art director, builder | concept, when a direction feels interchangeable; builder when building the borrowed rule |
| 18 | [Craft of image and light](18-craft-of-image-and-light.md) | shot lists as questions, sequences, motion that explains, `<picture>`/alt; 3D modelling, glTF, optimisation; light on reflective things, honest camera, colour management, bench tests | builder, art director, writer (alt, rights) | concept (shot list); hero prototype; build pass 2–3; critique of any render |
| 19 | [Working instructions](19-working-instructions.md) | six passes (briefing, art direction, colour and form, 3D and light, copy, acceptance) mapped to our roles and playbook steps, with CF/IA source checks and a worked example | art director, builder, writer | at each playbook step it names |

## By moment

- **Concept (art director):** 00 worksheet → 09 for the trade → 11 §1–§2 and two gallery studies of the same mood → 02/03
  for palette and faces → 04 for the section plan → 07 for the hero scene. A concept that is just the trade
  recipe is not done: change at least the angle or the variable.
- **The build passes:** pass 1 layout and type (03, 04); pass 2 images and colour (02); pass 3 motion, hand-overs and
  scene (05, 06, 07); mobile (04 §7). Use the chapter checklists at the end of each.
- **The art director's critique:** CRAFT-FLOOR first → `slop_check.py` → 08 self-test → 01 gap list as the bar → 11 §10 gap
  list and §11 taste test → the chapter checklists.
- **The writer's copy:** 08 copy tables, the trade's voice line in 09, 01 §10, in-world chrome words in 11 §1.5;
  honest persuasion and the human edit in `../seo-conversion/PERSUASION-AND-EDITING.md`.
- **Going deeper:** 19 says which pass to run at which step; 17 when a concept needs a sharper principle; 18 for
  images, 3D and light; 16 for the sources behind it all.
