# Prägen Hätlen — a luxury watch taken apart under a dusk-blue sky: blueprint to metal
https://www.pragenhatlen.com/ · cher ami (PRO) · Awwwards SOTD 27.11.2026, jury 7.30 (design 7.38 / usability 7.06 / creativity 7.38 / content 7.59), dev 7.27 (animations 7.60, responsive 7.80, WPO 6.40), Product Honors nominee; tools listed: GSAP, Cinema 4D, Figma, 360, 3D (verified on awwwards.com) · captured 03.12.2026 · second study: [pragen.md](pragen.md)

## The concept from top to bottom
One idea: "from technical drawing to finished object" — the watch first appears as a white line blueprint, becomes real metal, is exploded into its layers, examined part by part, then re-assembled into a configurable product. Every section is a step of manufacturing.
The one visible variable is **the watch's material state**: line drawing → photoreal render → exploded parts → single part → macro dial → product in three colours. The background is a vertical **sky gradient** (warm off-white top → steel blue middle → onyx bottom) whose middle stop is tied to the selected watch colour (CSS uses a `--watch-color-mid` variable in the gradient).
Page height 16 667 px at 1440 (≈ 18.5 viewports), 13 701 px on phone; 4 canvases (image sequences), 1 video; Lenis smooth scroll.
1. **Loader**: sky gradient full screen, a fine white line drawing of the watch centred, faint vertical grid lines; a row of small mono labels (brand, "loading", a two-line phrase, a counter) appears across the middle.
2. **Hero film**: the gradient fades into a full-bleed macro video of a watchmaker's hands (dial being set, loupe, press). Centred headline in caps ≈ 48 px with a mono subline of three short claims beneath; single CTA button bottom-centre; nav with bracket-numbered links.
3. **Statement**: dark onyx ground; a 36 px sentence-case line "precision in every layer" (own words) with a 2-line grey sub-text; a rendered watch rises from below the fold.
4. **Exploded view** (pinned, ~4 viewports): the watch rotates from front to 3/4, separates into case, crystal, dial, movement, caseback, crown and bracelet, turns to a side view, then to a dramatic 3/4 exploded pose. Thin leader lines with mono labels ("[1] refined finishings", "screw-down crown", "NFC chip", "plate customization", "sapphire glass", bracelet…) draw in from the parts to both sides.
5. **Part chapters** (pinned, 3 × ~1.5 viewports, all with the same layout): left a 3-line 24 px statement, centre one part, right a 12 px grey paragraph:
   a. crystal — first as a white technical drawing with dimension lines, then morphing into rendered metal;
   b. dial — blue waffle-texture dial in its case, tilts to show depth;
   c. movement — open caseback with rotor, slowly rotating.
   The background steps lighter each chapter: #0C1114 → #19232B → #212C36 (measured 83 % → 70 % of the frame).
6. **Macro dial**: a strip of green-dial macro footage grows from a letterbox (≈ 25 % height) to full bleed, slow pan over the textured dial and hands.
7. **About on light**: off-white #ECEBEA ground; a 32 px two-tone sentence (second half grey), CTA, and two dictionary-style columns that define the brand's two invented words; workshop photos in an asymmetric grid.
8. **Collection carousel**: back to the sky gradient (cream → blue → onyx); blue watch large centre, black and green watches small left/right with a blueprint ghost behind each; controls "360 view", "night mode", "engrave" and a wide white CTA.
9. **FAQ**: off-white; mono accordion rows with "[+]" markers and hairline dividers.
10. **Footer**: blue-to-onyx gradient, small mono columns, very wide extended wordmark across the full width (~110 px tall).

## First 6 seconds (0.5 s per frame)
- 0.0 s: near-black #111 (page not painted).
- 0.5 s: full sky gradient + centred white line drawing of the watch at ~35 % opacity (a webp blueprint); faint vertical grid lines.
- 1.0 s: unchanged — calm hold.
- 1.5 s: the wordmark appears small at ~10 % from left, white.
- 2.0–5.0 s: a row of 4 mono labels across the vertical middle (brand · "loading" · a single symbol · a two-word claim) — the labels flicker/scramble in (on phone the word reads "LOADIPD" for one frame, i.e. a character-scramble effect). Drawing stays still: pure, quiet waiting.
- 5.0 s: the hero video fades in **through** the gradient (cross-dissolve ~0.6 s; drawing and labels still visible at 40 % on top), nav and CTA appear; cookie banner bottom-right (declined).
- 5.5 s: hero clean: macro of hands placing a dial, warm skin tones against teal metal.
Loader ≈ 5 s — long, but it shows the product as a drawing, so it is already content.

## Colour
| hex | role | approx. share |
|---|---|---|
| #0C1114 onyx blue | dark ground for the 3D chapters, text on light | ~40 % |
| #19232B / #212C36 | stepped deeper/medium slates for chapters 2–3 | ~15 % |
| #52667E steel blue | middle stop of the sky gradient, footer top | ~10 % |
| #BDC4D4 sky | CTA button fill, light labels | ~3 % |
| #ECEBEA / #F1EEE6 | warm off-white: about, FAQ, gradient top | ~25 % |
| #636D90 / #265D44 / #262626 | watch dial colours (blue, green, black) | product only |
Along the scroll: gradient (loader) → warm film → onyx → slightly lighter slates (3 steps) → green macro → off-white → gradient → off-white → gradient footer.
Why it works:
- **Cool monochrome (blue-grey) value scale** from #0C1114 to #ECEBEA — like a sky from night to dawn; titanium/steel feel matches the product.
- The single "colour" event is the product itself: blue or green dial is the most saturated thing on any screen. UI is desaturated so the dial wins.
- Warm off-white (#ECEBEA, slightly red) at the top of the gradient keeps the sky from being clinical — a split-temperature gradient (warm top, cool bottom).
- Stepping the background lighter per chapter gives a feeling of progress without any visible transition.
- Configurator colour drives the background gradient → the product "lights the room".

## Typography
- **Manrope** 400/500 (Google Fonts, OFL; geometric-grotesk): H1 48 px / lh 48 px (1.0), caps, 500 at 1440; 33 px / 1.0 on phone. H2 36 px / lh 39.6 (1.1) sentence case; 32 px caps; 24 px / 1.08 for chapter statements (24.96 px on phone). Body 16 px / 18.4 px. Tracking normal.
- **Red Hat Mono** 400 (Google Fonts, OFL): all labels, nav, CTA, FAQ, callouts — 12 px / 16 px, uppercase. Bracket notation "[01]", "[+]" everywhere = technical-sheet voice.
- **Wordmark**: an extended/wide grotesk in caps (logo artwork, family not verified), ~110 px tall in the footer at 1440, used as a full-width band.
- Type is small and quiet; the 3D object is the headline. Statements are 3 lines max, centre column 30 % width.
- Type motion: mono labels scramble-decode in; statements cross-fade between chapters (old line fades to ~30 % while the next fades in at the same spot); FAQ titles scramble when the section enters.
- Headline check: the hero has a mono subline **under** the headline. The about headline sets its second half in grey (two-tone headline).

## Transitions between sections
1. Loader → hero: cross-dissolve gradient → video, ~0.6 s, ease-out; drawing lingers on top and fades last.
2. Hero → statement: onyx section scrolls up over the video (no parallax), video area letterboxes to ~25 % then disappears — ~0.5 viewport.
3. Statement → exploded view: watch render rises from bottom edge into centre, then the section pins; parts separate in a pre-rendered image sequence scrubbed by scroll (canvas, class names reference "sequence"). Leader lines draw 0.3–0.5 s after the pose settles.
4. Chapter → chapter: section stays pinned; part swaps in place via the sequence; background lightens one step with a hard horizontal edge that rises (a new panel slides up), statement text cross-fades.
5. Drawing → metal (crystal chapter): the white technical drawing is wiped top-to-bottom into the rendered part (a horizontal reveal line), ~0.4 viewport.
6. Movement → macro: a letterboxed video strip rises from bottom and grows to full height (clip-path inset), ~1 viewport.
7. Macro → about: off-white panel slides up over the footage.
8. About → collection: gradient panel slides up; watch row fades/scale-ins 0.9 → 1.0.
Easing: cubic-bezier(0.215, 0.61, 0.355, 1) ("easeOutCubic") dominates — 0.4 s ×51, 0.16 s, 0.5 s, 0.75 s, 1 s variants; plus 0.3 s ease-out.

## Animations and interaction catalogue
- **Blueprint-to-render** — Recipe: stack a line-art PNG/SVG and the render; animate `clip-path: inset(0 0 X% 0)` on the render from 100 → 0 % while a 1 px light line rides the edge.
- **Scroll-scrubbed exploded view** — pre-rendered in Cinema 4D (tools list), ~150–250 frames, drawn to canvas. Recipe: preload webp frames, pin section 400vh, `frame = round(progress * (n-1))`, `drawImage` on rAF; serve a smaller set on phone.
- **Leader-line callouts** — thin 1 px lines + mono labels; Recipe: SVG polylines with `stroke-dashoffset` animation 0.4 s easeOutCubic, labels fade in 0.1 s after; numbered "[n]" chips on phone instead of full labels.
- **Pinned chapter layout** — 3 columns (statement 30 % / object 40 % / detail 30 %), section bg steps lighter. Recipe: one sticky stage; swap content by progress thresholds; bg colours as an array of tokens.
- **Rotating movement** — slow continuous rotation of the caseback render (sequence loop) while pinned.
- **Letterbox-to-full video** — `clip-path: inset(37.5% 0)` → `inset(0)` with scroll.
- **Scramble labels** — mono text randomises for ~0.3 s then resolves (visible on loader and FAQ).
- **Configurator** — prev/next carousel of 3 watches; "360 view" (rotate sequence), "night mode" (lume dial render), "engrave" (caseback text). Background gradient mid-stop follows the active colour. (Only static state captured; behaviour inferred from labels and CSS — not verified interactively.)
- **Sticky CTA** — "place your interest" button pinned bottom-centre on every dark section; becomes white on gradients, black on off-white.
- **Scroll progress** — a thin line at the very top of the viewport grows with scroll (visible as a short bar at the top-left in every frame).
- **Accordion** — "[+]" rows, 0.4 s easeOutCubic height.

## Imagery and 3D
- Pre-rendered photoreal 3D (C4D): brushed titanium, sapphire with blue edge reflections, waffle-texture dials; studio lighting with a big soft key from top-left and a cool rim — metal reads silver-blue on the slate backgrounds, no hard shadows, object floating in empty space.
- Video: macro handheld-looking footage of watchmakers (hands, loupe, press, tweezers), shallow depth of field, warm skin vs teal metal — the only warm imagery, placed at the start to say "made by people".
- Macro dial footage: green dial, slow camera slide, raking light emphasising texture.
- Line drawings: precise white technical drawings with dimension lines as a recurring motif (loader, crystal chapter, ghost behind carousel watches).
- Workshop photos (about) small and asymmetric so they do not compete with the renders.

## Phone (390 × 844)
- Same loader (labels stacked vertically to the left of the drawing).
- Hero headline 2 lines centred (33 px), mono subline, CTA becomes a full-width sticky bar at the bottom of every screen.
- Exploded view kept full width; side labels replaced by numbered chips 01–06 on the parts.
- Chapters become single column: statement top (25 px, centred), object middle, paragraph below — still pinned.
- Configurator: watch centred, neighbours cropped at the edges, three tool buttons in one row above the CTA.
- Footer wordmark fills width (~45 px tall).

## What our studio should learn
1. Pick a **process** as the narrative spine (drawing → material → parts → detail → product) and give each section one step of it.
2. Let a single hero object carry the page; type stays small (24–48 px) and quiet so the object is the headline.
3. A vertical **sky gradient** (warm light top, cool mid, onyx bottom) as the brand ground, and tie its mid stop to the product colour.
4. Desaturate all UI; the only saturated pixels are the product.
5. Step background values per chapter (+4–6 L each) to show progress without transitions.
6. Pre-render complex 3D into scroll-scrubbed image sequences — photoreal quality with no WebGL risk; pin for 3–4 viewports.
7. Technical-sheet voice: mono 12 px caps labels, bracket numbering, leader lines — consistent everywhere (nav, callouts, FAQ).
8. Use the loader to show the product as a blueprint, then dissolve into film — the loader is the first chapter.
9. Start with human hands on video before going to cold renders — warmth first, precision second.
10. Repeat one layout (3-column pinned chapter) for all part chapters; the content changes, the frame does not.
11. One sticky primary CTA that adapts its colour to the ground, instead of many buttons.
12. Close with a full-width extended wordmark band on the gradient — brings back the loader's sky.
Slop if imitated badly: a 5 s loader with nothing to look at; a spinning generic 3D object with no story; gradients without a reason (here it is a sky that tracks the product); leader lines with fake labels; low-frame-count sequences that stutter (needs 150+ frames, preloaded); grey half-sentences in every headline whether or not the second half adds a thought.
