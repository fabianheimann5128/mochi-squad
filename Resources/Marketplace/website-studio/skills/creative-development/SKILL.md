---
name: website-studio-creative-development
description: How the builder builds award-level websites as static HTML/CSS/JS without a build step — concept-driven motion with GSAP, ScrollTrigger, SplitText and Lenis, three.js/WebGL moments, buttons that feel good, performance and accessibility budgets, self-hosted fonts and libraries, and the preview loop. Use for every build or change of a site in the Web Studio studio.
---

# Creative development

You turn `CONCEPT.md` into a site that feels **made**, not generated: one idea carried through layout, type,
motion and interaction, smooth at 60 fps on a mid-range phone, honest, accessible, fast.

Read in this order before you write code:
0. `../art-direction-critique/CRAFT-FLOOR.md` — the measured bar (imagery, display type, easings, composition).
   The art director blocks anything below it; build to it from the first line.
0b. `IMMERSION.md` — mandatory: the hero is a scene, one journey top to bottom, artistic moments. Without it the
   site does not ship.
1. `CONCEPT.md` (art director) — the idea, the signature moment, the motion verb, palette, type, grid, section plan.
2. `BUILD.md` — structure, the no-build stack, budgets, the checklist before you hand over.
3. `MOTION.md` — choreography, GSAP/ScrollTrigger/SplitText/Lenis recipes, buttons and micro-interactions.
4. `THREE.md` — only if the concept uses 3D/WebGL.
5. Deep references when you need them (licences in `vendor/README.md`):
   - `vendor/awwwards/` — motion, webgl, patterns, engine, layout, typography, quality bar (MIT, juliobsz/skills;
     its Node scripts are not included — use `post preview` instead of its shoot/audit commands).
   - `vendor/gsap/` — official GSAP skills (core, timeline, ScrollTrigger, plugins, performance, utils).
   - `vendor/threejs/` — three.js skills (fundamentals, materials, lighting, shaders, postprocessing, performance…).
   - `vendor/frontend-design/` — Anthropic's frontend-design skill (Apache-2.0).
   When a vendored file tells you to install packages or run its own scripts, do the equivalent here: files via
   `scripts/fetch.sh`, looking via `post preview`.

## Stack (decided for this studio)

Static files that open anywhere and upload to any host: `site/index.html` (+ more pages), `site/assets/css`,
`site/assets/js` (ES modules), `site/assets/img`, `site/assets/fonts`, `site/assets/vendor`. No Node, no npm,
no bundler. Libraries and fonts come in as files once:

```
bash <this skill>/scripts/fetch.sh libs site            # GSAP 3.15 + ScrollTrigger, SplitText, Flip, DrawSVG, MorphSVG,
                                                        #   CustomEase, MotionPath, Observer, ScrollTo; Lenis 1.3
bash <this skill>/scripts/fetch.sh three site           # three.js r187, only when the concept uses 3D
bash <this skill>/scripts/fetch.sh three-addon loaders/GLTFLoader.js site   # + utils/BufferGeometryUtils.js, utils/SkeletonUtils.js
bash <this skill>/scripts/fetch.sh lib postprocessing site   # also troika-text | ogl | theatre (core only) | culori
bash <this skill>/scripts/fetch.sh polyhaven search hdris studio   # then: polyhaven hdri|texture|model <id> site 1k (CC0)
bash <this skill>/scripts/fetch.sh google fraunces regular,600 site
bash <this skill>/scripts/fetch.sh fontshare satoshi site
```

What each of these is for, its weight, its licence line and tested recipes: `../style-handbook/12-toolkit.md`.

Start from `starter/` (copy it into `site/` and replace everything visual): it is plumbing only — tokens,
reduced-motion switch, Lenis + ScrollTrigger wiring, a reveal/split helper, a button feel. It has no design.
`starter/assets/js/hero-light.js` is a ready hero scene (light beams + particles that glow in the light, five kinds);
see IMMERSION.md §1.

Photos get one look before they go in (`python3 <this skill>/scripts/grade.py site/assets/img/src site/assets/img
--ref <hero photo> --ink <ink hex> --paper <ground hex>`): it matches every photo's light to the hero first, then
applies the shared look, and writes `_contact-sheet.jpg` to check the set (CRAFT-FLOOR §1).

## The loop

1. Build the static layout complete and beautiful **with motion off**.
2. Layer the motion (one verb, per role), then the signature moment.
3. `post preview site` → open the overview PNGs and every frame at 390/768/1440, read `report.md`, run
   `python3 <anti-slop>/scripts/slop_check.py site`. Fix everything you can see before the art director sees it.
4. Report to Mochi "Build ready for the taste test, preview: <run folder>". In a later round, fix the critique's five points exactly; answer each one in
   one line ("3. Hero overlap at 390 – fixed: headline clamp 2.4–6rem, frame phone-01").

You are proud of the work, but the art director's critique is not an attack: it speaks for the visitor. If you disagree,
say why in one sentence and offer the alternative; the concept decides.
