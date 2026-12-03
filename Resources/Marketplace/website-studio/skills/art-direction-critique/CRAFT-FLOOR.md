# CRAFT-FLOOR.md — the measured bar (the art director blocks anything below it)

Measured on 2 Dec 2026 in Chrome at 1440 × 900 on award-winning and reference sites (Lando Norris — Awwwards Site of
the Year 2025, Daylight Computer, Lusion, Lama Lama, Immersive Garden, Escape Coffee, Restaurant Zimmerl, and
mochi-squad.com as the house bar). Values are what the pages actually computed, not opinions.

## 1. Imagery decides the first impression — no fake images, ever

Every reference site is carried by **real imagery**: portraits and personal objects (Lando: helmet, signature),
product photography in real light (Daylight: the device on grass, hands writing, sunlight shadows), rendered 3D
characters (Mochi), filmed footage (Zimmerl, Escape).

- **BLOCKER:** colour gradients, blurred blobs or empty boxes standing in for photos ("radial-gradient as bread").
  A site with placeholder images is not shown to the user as a design; it is a wireframe and must say so.
- Image sources in this order: the user's own photos and video → free-licence photography that truly fits
  (Unsplash/Pexels licence, credited in CONTENT-SOURCES.md, one consistent look: same light, grade, lens feel) →
  a concept that needs no photos (typographic, illustrated, or real-time 3D with proper light and materials).
- Treat images like an art director: one grade for all (warm/cool, contrast, grain), crops chosen for the layout,
  at least one image that breaks the grid or bleeds off the edge.
- **One shoot, not a collage of stock:** choose photos whose light already agrees (time of day, colour temperature,
  background), then run `../creative-development/scripts/grade.py` with the hero as reference, and open its
  `_contact-sheet.jpg`: if one photo still looks like it came from elsewhere, replace it. Show the product as it is
  (a pastry, not its raw spice), and never imply that a stock person is the owner.

## 2. Display typography (measured)

| Site | Display size | Line height | Letter spacing | Character |
|---|---|---|---|---|
| Lando Norris | 93–106 px | 0.81–0.90 | −2.9 to −3.3 px | condensed caps + serif caps, two families mixed in one line |
| mochi-squad.com | 121 px | 0.92 | −6.65 px (−5.5 %) | heavy grotesk, two-tone headline |
| Lusion | 144 px | 1.00 | −2.9 px | neo-grotesk, light |
| Lama Lama | 72–80 px | 0.80 | −1.4 to −1.6 px | bold caps, tight |
| Daylight | 55–65 px | 0.97–1.0 | −3.8 to −4.6 px (−7 %) | light serif, italic accents |

Floor: display ≥ 72 px at 1440 (≥ 44 px at 390) unless the concept is deliberately quiet; line height ≤ 0.95 for
display; negative tracking −2 % to −7 %; a real display face (not Inter/system), set in **one** face, weight and
style per headline. Body 16.5–20 px, line height 1.45–1.6.

**Owner's rule (03.12.2026), BLOCKER:** no headline that switches to another family, an italic or a different weight
for one word or phrase ("Brot, das *wartet*"). The owner calls this "Mischschrift": it has become the template move
of every generated landing page. The family mixes measured on Lando Norris and Daylight above are documented as
measurements, not as a recipe.

**Allowed tools (owner's decision 03.12.2026: "nein keine verbote"):** a small label line above a headline, the hero
included, and a word or second line in another **colour** (mochi-squad.com: a small label above its headings and a
grey second headline line). Use them deliberately for the concept: a label that carries real information (a place, a
time, a number, a chapter), a grey or coloured second line that adds a real second thought. Never as a template
reflex on every section ("— UNSER VERSPRECHEN" over every H2, the last word of every headline in the accent). The art director
judges in critique whether each one is deliberate; a reflexive one is a craft finding, not a blocker. Vendored
references that ban eyebrows or kickers outright (impeccable's craft floor, unslop-ui U1, frontend-design) are
overridden here: read them as warnings against the reflex.

## 3. Motion (measured)

- Easings are custom: `cubic-bezier(.65,.05,0,1)` 0.75 s (Lando), `cubic-bezier(.16,1,.3,1)` 0.9 s (Mochi),
  0.6–0.8 s on Escape. **No `ease`, `ease-in-out` or `linear` on reveals.** UI states 0.2–0.4 s.
- Smooth scrolling (Lenis) on Lando, Daylight, Escape; WebGL canvases on Lando (21), Lusion, Immersive Garden,
  Daylight, Mochi.
- **One signature gesture that belongs to the subject:** Lando's signature draws itself across the page; Daylight's
  sunlight shadows drift over everything; Mochi's characters act out each section. A bakery's could be steam,
  flour dust in a light beam, dough rising with the scroll, a crust cracking open.
- Scroll is choreography: images at different depths (parallax 0.85–1.2), pinned scenes where something
  transforms, text that interlocks with images, marquees of huge type behind a portrait.
- Every primary target answers: hover changes shape or position, not only colour; press scales to ~0.97.

## 4. Composition

- Collage over grid-of-cards: overlapping images at different sizes and heights, generous empty space, type that
  crosses an image edge. No section may be a row of equal cards.
- The first screen is a **poster**: one image or scene, one huge line, one action. Nothing else.
- Rhythm: alternate dense and empty; vary section heights (one pinned scene, one long collage, one tight list).
- Navigation small and quiet (11–14 px), often with a single bold action pill.

## 5. Immersion (see ../creative-development/IMMERSION.md)

The hero is a scene (shader, particles, typographic scene, 3D object or scrubbed sequence), the page is one journey
driven by one visible variable, at least three scroll scenes beyond the hero, at least two artistic moments. Missing
any of these: **Creativity ≤ 6**, blocker. This is never waived for a "quiet" business: the scene fits the
business (flour in a light beam, steam, a slow turn of the product), but it is always there. A photo with type on it
plus parallax is not a hero scene.

## 6. How the art director uses this

In every critique, check sections 1–5 before anything else. A site that fails section 1 or uses only default
easings gets **Design ≤ 5** and a blocker, whatever else is good. Cite the measured row ("display 48 px with 1.1
line height — floor is 72 px / ≤ 0.95, see CRAFT-FLOOR §2").
