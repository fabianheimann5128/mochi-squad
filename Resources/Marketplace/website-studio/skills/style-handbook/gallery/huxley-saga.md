# Huxley Saga — a sci-fi universe presented as a machine terminal booting up
https://www.huxleysaga.com/ · Studio Freight (universe by concept artist Ben Mauro) · Awwwards SOTD 26.11.2026, 7.35/10 (Design 7.27, Usability 7.29, Creativity 7.54, Content 7.52) + Dev Award 7.38 (WPO 8.20) — verified on awwwards.com/sites/huxley-saga; tags WebGL, GSAP, Vue.js · captured 03.12.2026 (1440×900, 80 steps — footer reached at ~step 30; 390×844, 40 steps)

## The concept from top to bottom
One idea: **the website is the interface of a machine from the Huxley world** — a black terminal on which cinematic frames from the universe are "projected". Everything typed is in a light, technical stencil-like sans, labels look like stamped readouts, numbers decode like a computer, images arrive with RGB fringing like a CRT/scanner feed. The one visible variable is **the colour temperature of the projected film**: red alarm (hero) → desert amber (saga, story) → cold violet/blue (character world, quote) → steel grey with red eyes (books) → blue night (closing quote). The frame (black, white type, 12 px grid) never changes.
1. **Boot / hero:** black, then a red-lit film of a giant robot's face (red eyes); the heavy wordmark assembles letter by letter.
2. **Intro block:** wordmark slides up and is masked; a paragraph about the saga sits on black; a wide film strip grows in below.
3. **Product 1 (prequel novel):** full-bleed amber film; title huge and thin, short copy, bracketed text link.
4. **Product 2 (graphic novel):** same layout, colour shifts to violet.
5. **Story:** title centred over a desert-walk film, text centred.
6. **Characters:** framed portrait carousel (image left, name + bio + class + "appears in" right), thumbnail strip of ~13 characters below.
7. **Quote carousel:** blockquote of a film director over blue battle footage, with dot pagination.
8. **Press:** 2-column list — outlet as a white "stamp" label, headline, VIEW.
9. **Events:** huge date numerals (dd.mm.yy style), short text right.
10. **Stats:** 4 big numbers that decode/scramble into their final value.
11. **Books (shop):** title over steel robot film, 3 product cards with edition selector and buy buttons.
12. **Closing quote** over dark blue film → **footer** with the full-width wordmark, link columns, newsletter.

## First 6 seconds (frames every 0.5 s)
- 0.0–1.0 s: pure #000 (assets loading; no loader UI).
- 1.5 s: nav fades in (tiny caps links left, small wordmark centre, social icons right, a thin rule under the nav); film fades in from black: a robot face lit only by red, eyes glowing.
- 2.0 s: first letter of the big wordmark appears as a **grey, 50 %-opacity ghost** at the top right of its slot.
- 2.5 s: letters H, X, Y ghost/flash in at random order — each letter goes ghost (grey) → solid white after ~0.15 s (steps easing — a hard flicker, not a fade).
- 3.0–4.0 s: remaining letters (U, L, E) flicker in; film cuts to a darker, silhouetted wide shot.
- 4.5 s: wordmark complete, white, edge-to-edge (letters fill 1440 px with 12 px margins). Film continues; bottom-left caption "post-apocalyptic sci-fi universe" and bottom-right "scroll to explore" with a small icon.
- 5.5 s: film fades to near-black between shots — the wordmark holds.
Timing data: 332 elements carry a `0.08s cubic-bezier(0.785,0.135,0.15,0.86)` transition and 77 a `0.15s steps(3)` — i.e. ultra-short, stepped micro-animations everywhere, the "machine" rhythm.

## Colour
CSS tokens: `--black #000`, `--white #fff`, `--red red` (contrast colour), dark theme `--theme-fg #fff`; greys #999, #666, #1A1A1A; one deep red #9C0703. Frame samples:
| Hex | Role | Area share (est.) |
|---|---|---|
| #000000 | page ground, all UI panels | ~50 % |
| #FFFFFF | all type, wordmark, stamp labels | ~8 % |
| #999 / #666 | secondary copy, inactive states | ~2 % |
| Film grades: red #2B0001–#9C0703 (hero), amber #A49070 / #BD9B69 / #3A2113 (saga, story), violet #332257 / #201227 (graphic novel), steel #919DA7 / #0C1217 (quote, books) | projected imagery | ~40 % |
- **Why it works:** achromatic UI (black/white/greys only) + **monochromatic film grades** per section. Each film is graded to essentially one hue family, so every section is a single-colour mood (red = threat, amber = desert/past, violet = tech/night, blue-steel = war). The UI never competes with them.
- Pure red is reserved as the brand's contrast colour (robot eyes, hover states) — a single accent with story meaning (machine eyes).
- High value contrast: white type at light weight on pure black; mid-tone film frames are darkened at the bottom via gradient overlays so copy stays legible.
- Colour changes along the scroll only via the films; transitions are hard cuts or fades through black, never gradients between hues.

## Typography
- **NB Architekt** (Neubau, Berlin — commercial licence; geometric/technical sans with stencil-like constructed letters), two weights loaded: **Light 300** for all headlines, **Regular 400** for copy. Not identified: the extra-heavy, extended wordmark (custom lettering, likely SVG; SvgMask component present).
- Headlines (h1): 78.3 px / lh 70.5 px (0.9) / tracking +1.6 px at 1440; 32 px / lh 1.0 / +1.92 px at 390. Product titles render ~70–80 px light caps.
- Section h2: 30.2 px / lh 1.0 / +1.92 px (1440); 20 px / +2 px (390).
- Body: 12 px / lh 16.8 px (1.4) / tracking 12 % (!), uppercase — readouts, not prose. Intro paragraph ~26 px uppercase light, wide tracking.
- Numerals (events, stats) set in the same light face at ~55–70 px with a block cursor while they type.
- Light weight + wide tracking + uppercase = cold, technical, "instrument panel"; the only heavy type is the wordmark → maximal contrast between brand and system voice.
- Motion: letters flicker in (steps), labels get a white block that wipes in from the left and inverts the text to black (LabelHighlight component: `:before` scaleX 0→1, transform-origin left, per-item `--delay`), numbers decode with random digits before settling, a block cursor "types" dates.
- Section intro "THE HUXLEY® SAGA" is a white lead line directly above a grey paragraph — a title/label line in a different brightness (observed).

## Transitions between sections
1. **Hero → intro:** wordmark stays pinned at the top while the film slides up under it and is cropped; then the wordmark leaves upward; intro paragraph on black; ~1 viewport, scrubbed.
2. **Intro → product films:** a framed film strip (~60 % width, thin cyan/red chromatic fringes at its edges) **expands to full bleed** as you scroll (~1.2 viewports, scrubbed). Edges show RGB split, strongest during motion → WebGL plane with chromatic aberration tied to scroll velocity (inferred).
3. **Product → product:** next film rises over the previous like a stacked card; title of the new section snaps in with stepped flicker.
4. **Story:** full-bleed film, centred title/text fade in (~0.4 s ease-out).
5. **Into characters / press / events:** black panels with hairline frames; content appears with 0.08–0.15 s stepped reveals in stagger (each row ~40 ms later).
6. **Stats:** numbers scramble for ~0.8 s then lock.
7. **Books → quote → footer:** films fade through black; footer wordmark rises from below as the last element.

## Animations and interaction catalogue
- **Letter-flicker wordmark** — on load. Recipe: split into letters, shuffle order, for each: opacity 0 → 0.4 grey → 1 white with `steps(3)` over 0.15 s, 120–250 ms random gaps.
- **Stamp-label wipe** — on reveal/hover. Recipe: label span with `::before` white block `transform: scaleX(0)`, origin left; on enter scaleX(1) with 0.25 s `cubic-bezier(.23,1,.32,1)`, text colour flips to black at 50 %; stagger with `--delay`.
- **Decoding numbers** — on enter. Recipe: every 40 ms replace each digit with a random digit, lock digits left→right over ~0.8 s.
- **Typing dates with block cursor** — characters appear one by one (~50 ms each), a white block cursor leads.
- **Chromatic film planes** — WebGL (1 canvas, Three.js detected): video textures on planes; fragment shader offsets R and B channels by `uVelocity * 0.004` → fringes during scroll, clean at rest.
- **Film-strip expand** — scrubbed scale/clip from 60 % width to 100 %.
- **Character carousel** — portrait slides with 5-dot indicator, arrow buttons in framed squares, thumbnail strip with active frame; transitions 0.4 s ease-out.
- **Quote carousel** — dots + arrows, quote text swaps with flicker.
- **Hairline frame corners** — small "+" crosshairs at panel corners (targeting reticle motif) and 1 px rules under nav/sections.
- **Cursor/scroll indicator** — thin vertical white bar at the right edge acting as progress indicator.
- **Smooth scroll** — Lenis detected.

## Imagery and 3D
- 3 `<video>` elements + WebGL. All imagery is high-end concept-art CG (the IP's own renders): weathered robots, armoured soldiers, desert ruins, megastructures. Lighting is cinematic: single strong key, volumetric haze, deep shadows.
- Grades are near-monochrome per section (red, amber, violet, steel). Grain and slight softness = film look.
- Staging: films are either full-bleed backgrounds under type, or framed inside thin-ruled panels like monitor feeds.
- Product shots (book covers) are flat, small, on black cards — commerce is quiet, the world is loud.

## Phone (390×844)
- Same boot: black → red film → letter flicker wordmark (now ~290 px wide at top), nav reduced to small wordmark + "MENU" with 4-dot icon.
- Headline 32 px, h2 20 px, body stays 12 px/12 % tracking.
- Characters: portrait full width, thumbnails as a horizontal strip with arrow buttons, bio below in a framed panel.
- Press becomes a single column of stamp labels + headline + VIEW; events show dates as white-boxed labels (inverted) — mobile uses the stamp style more.
- Stats numbers appear one per row, decoding with a large block glyph.
- Page 12,273 px (desktop 10,881 px).

## What our studio should learn
1. **Pick a diegetic interface** for the brand (terminal, instrument, archive) and make every micro-detail obey it: labels, numbers, cursors, crosshairs.
2. **Achromatic UI + monochrome-graded imagery per section**: colour comes only from the pictures, each section one hue with a meaning.
3. **Two motion vocabularies**: `steps()` for UI (flicker, stamps, typing) and long scrubbed curves for film/space. Never mix them on one element.
4. **Extreme weight contrast**: one ultra-heavy wordmark, everything else Light 300. No middle weights.
5. **Wide tracking (+12 %) on small caps copy** makes 12 px text look engineered and intentional.
6. **Data as spectacle**: decode numbers, type dates — even a press list becomes part of the world.
7. **Frame imagery like monitor feeds** (hairlines, corner crosses) instead of drop shadows/rounded cards.
8. **Velocity-linked chromatic aberration** — a subtle physical response to scrolling; zero when still.
9. **Letter-by-letter random assembly** for a hero wordmark (~2.5 s total) — memorable, cheap.
10. **Keep commerce quiet**: small cards on black at the end, after the world has been sold.
11. Use full-bleed film only behind short text; long copy always sits on pure black.

**Slop if imitated badly:** glitch/flicker on everything until nothing reads; RGB split as permanent decoration; "hacker" scramble on body text; generic stock sci-fi or AI images with inconsistent grades; light 300 type at 12 px on busy video; adding a second accent colour; long uppercase paragraphs on desktop (already near the limit here).
