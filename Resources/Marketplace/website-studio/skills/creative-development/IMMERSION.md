# IMMERSION.md — from a nice page to an experience

A clean page with good type is the **floor**, not the goal. Award sites are experiences: the visitor is pulled into
one concept from the first frame to the footer, and some moments are close to art. This file is mandatory for the builder's
motion pass and for the art director's critique. A site without what §1–3 ask for scores **Creativity ≤ 6** and does not ship.

## 1. The hero is a scene, not a header

The first screen must move, react and belong to the concept. Pick one and make it excellent:

| Scene | How (static site, our stack) | Fits |
|---|---|---|
| **Shader over a photo** | WebGL fragment shader on the hero photo (fetch.sh three, or raw WebGL): slow noise displacement, heat shimmer, a ripple under the pointer, a light sweep that follows the cursor | food, craft, places, products |
| **Particles that mean something** | three.js `Points`: flour dust drifting in a light beam, embers, steam, sparks; they part around the pointer, settle on scroll | bakeries, cafés, workshops, events |
| **Typographic scene** | giant split headline that assembles from letters/lines (SplitText) and reacts to scroll (weight, tracking, skew), text masked over video or photo (`background-clip: text`, `mix-blend-mode`) | studios, brands, statements |
| **Object in 3D** | the product or a symbolic object (loaf, cup, bottle, tool) as a lit model or a simple shaded geometry, turning with scroll and pointer | products, shops |
| **Image sequence / video scrub** | a short sequence scrubbed by scroll (pinned), e.g. dough rising, a crust cracking | process stories |

**Ready floor:** `starter/assets/js/hero-light.js` is a working hero scene without libraries: beams of light over the
photo, particles that only glow inside the light (dust, steam, embers, snow, motes), depth and bokeh, a slow
push-in, pointer and scroll response. Copy it into `site/assets/js/`, then make it the concept's own (where the light
comes from, its colour from the palette, what scrolling does to it), or build a better scene. Check it with two
frames a second apart: the difference must be visible at a glance.

No business is too quiet for a scene; pick the one that belongs to it. Parallax and a pointer light on a still photo
do **not** count as a scene on their own.

Rules: the hero scene loads fast (first frame < 1.5 s, still fallback image), pauses off screen, respects reduced
motion, and **never hides the headline or the main action**.

## 2. One journey from top to bottom

- Write the **scroll script** in CONCEPT.md: what the visitor *experiences* in each section as a story beat
  (arrival → craft → people → offer → invitation), and the **one variable** that drives it (time of day, temperature,
  hours of rest, light, distance). Every section changes that variable visibly: colour temperature shifts, a counter
  advances, light moves, the background changes from night to morning.
- At least **three scroll scenes** beyond the hero: a pinned scene where something transforms (scrubbed timeline), a
  horizontal or layered gallery with parallax depth (0.8–1.2), and a reveal that is specific to the concept (a
  mask, a wipe in the shape of the subject, an image that unfolds). No section may simply fade up.
- **Transitions between sections**: colour/ground changes blend (scrubbed `background-color`), elements hand over
  (the last image of one section becomes the first of the next), never a hard white gap.
- **Persistent elements** that travel with the visitor: a small counter, a progress line, a cursor follower that
  means something (a thermometer, a clock hand), a sticky label that changes per section.

- **The second half is as strong as the first.** Every section below the hero has its own scroll scene or artistic
  moment; no two neighbouring sections may both be "text column + image column". Products, the course, contact and
  the footer are scenes too (a list that the light moves along, a slip that fills, a footer where the day ends).

## 3. Artistic moments

At least two moments that feel made by a person with taste, for example: a headline in one face where one word is
replaced by an image (never a word switched to italic or another family, see CRAFT-FLOOR §2); a full-bleed photo with a text column interrupting it; a grain/noise overlay that
gives the page a material; a slow marquee of huge type behind a cut-out photo; a cursor that reveals a second image
under the first (mask on hover); a footer that is a scene of its own (closing the story: night falls, the oven cools).

## 4. Interaction that feels physical

Magnetic main actions, buttons that change shape on hover, images that tilt a few degrees with the pointer, links
whose underline draws, smooth scroll with Lenis, eased everything (custom curves only, see CRAFT-FLOOR §3).

## 5. Budgets still apply

60 fps while scrolling, WebGL paused off screen, DPR ≤ 2, no layout shift, everything readable without motion. An
immersive site that stutters on a phone is worse than a quiet one.
