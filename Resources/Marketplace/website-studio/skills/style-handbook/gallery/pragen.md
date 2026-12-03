# Prägen Hätlen — a watch is disassembled layer by layer on scroll, from blueprint to steel
https://www.pragenhatlen.com/ · studio: Cher Ami (credited "Conception" in footer) · award: not verified · captured 03.12.2026 · second study: [pragen-hatlen.md](pragen-hatlen.md)
Stack seen: Vite build (index-*.js/css, CSS modules), Lenis smooth scroll, 4 canvases, 1 hero video (mp4), 96 .webp references (scroll image sequences: class names "Sequence", "sequenceView"), no Three.js detected. Page height 16 667 px at 1440×900 (≈18.5 screens), 13 701 px at 390×844.

## The concept from top to bottom
The one idea: "minted / held" — a Swiss watch for crypto collectors is presented like a technical object being authenticated: it starts as a line drawing (blueprint), becomes metal, comes apart into its layers, and each layer is explained like a spec sheet; then it is reassembled into the product you can configure.
The one visible variable: **material state of the watch** — wireframe line → rendered steel → exploded layers → single part → macro detail → product on a gradient. The camera always looks at the same object.
Journey (desktop):
1. Loader: vertical gradient (light #ECEBEA top → steel blue #52667E middle → onyx #0C1114 bottom) with a faint square grid; a white line-drawing of the watch centred (~170×330 px); one row of mono labels across the middle: brand wordmark, "LOADING", "MINT", "YOUR LEGACY" fading in left to right.
2. Hero: full-bleed video, extreme close-ups of a watchmaker with loupe and tweezers placing hands on a textured dial; "[SCROLL]" mono hint and a pale lavender CTA bar "PLACE YOUR INTEREST" bottom-centre (fixed for the whole page). Desktop hero headline not visible in captured frames (unverified); phone shows an uppercase 2-line H1 centred over the video with a mono sub-line below.
3. Video panel shrinks upward (bottom edge rises) revealing onyx #0C1114; a centred sans statement "Precision in every layer" + 2-line grey paragraph fades up.
4. The rendered watch rises from below the fold into the centre (front view, blue dial) — the product arrives.
5. Scroll-scrubbed image sequence: watch rotates to 3/4, then explodes along its axis — bracelet ring, case, crystal, dial, movement separate into a floating spiral; then rotates to side/back views and settles in a hero 3/4 exploded pose.
6. Callout lines draw out from parts to mono labels on both sides ("[+] NFC CHIP", "SCREW-DOWN CROWN" …, 6 labels), with [+] toggles.
7. The exploded watch drifts up and out; spec chapters start: left a 24 px sans statement, centre a single part, right a 12 px grey paragraph, separated by a 1 px hairline across the page.
   7a. Crystal ring: first as a white technical drawing with dimension lines → crossfades to rendered steel ring (blueprint → material, again).
   7b. Dial: blue textured dial, tilts slightly with scroll; background panel steps lighter (#141D24 → #232B36).
   7c. Movement: calibre seen from the back, panel steps again.
8. Macro: a green dial close-up image slides up as a card and expands to full-bleed (hands, indices, brand print, "AUTOMATIC").
9. About: page flips to light #ECEBEA; two-column "dictionary entry" for the two invented German words (pronunciation, meaning, "for us"); atelier photos (engraving machine, gloved hands) in an asymmetric collage moving at different speeds.
10. Collection: the loader's gradient returns full-screen; three watches in a carousel (black, blue centre-large, green), PREVIOUS/NEXT, tool buttons "360 VIEW / NIGHT MODE / ENGRAVE", CTA becomes white and wider.
11. FAQ on light ground: category accordion in mono caps with [+] markers.
12. Footer: steel-blue → onyx gradient, giant extended wordmark across the full width (~1280 px wide), small mono links.

## First 6 seconds
- 0.0–0.5 s: flat #121212 (before paint).
- 0.5 s: gradient ground appears instantly (light top, blue middle, black bottom) with faint grid.
- 1.0–2.0 s: watch line-drawing fades in at ~30 % → 60 % opacity (stroke-only, white).
- 2.0–3.0 s: mono label row reveals left→right: wordmark (white, bold), then three grey labels with text-scramble/decoding look (characters settle into words — confirmed on phone FAQ labels; on loader inferred from the stepwise appearance).
- 3–6 s: held, labels slightly flicker; loader still showing at 6 s on a cold load. Next captured frame (~1 s later) is already the hero video → exit transition not captured (unverified; likely a fade/slide of the gradient).
- Phone: same loader composition, labels stacked.

## Colour
| hex | role | share |
|---|---|---|
| #0C1114 (onyx blue) | main dark ground, product stage | ~45 % |
| #141D24, #19232B, #212C36, #232B36 | stepped dark panels per spec chapter (each step +3–4 L*) | ~15 % |
| #52667E (blue-sky medium) | gradient middle, blue dial, footer | ~10 % |
| #ECEBEA / #EEEAE7 / #F1EEE6 | light ground (about, FAQ, loader top) | ~20 % |
| #BDC4D4 (blue-sky) | CTA bar fill (pale lavender-steel) | <1 % |
| #FFFFFF @ 16–40 % | hairlines, secondary text on dark | lines |
| watch variants | blue #52667E/#0C1114, green #5A6A6D/#171E1E, black #5D5D5D/#191919 — the page gradient re-tints to the selected watch | collection |
How colour changes: blueprint gradient → onyx (making-of) → panels step lighter as you go deeper into the parts → light paper (story/brand) → gradient again (buy) → dark footer. The gradient bookends the page.
Why it works: monochromatic cool palette built from the product's own dial colour (blue steel) — every surface is a tint/shade of one hue (~210°), so the metal renders and the UI look like one material. Contrast is value-only; the only "colour" events are the dial colours (blue, green), which become the accent automatically. Light #ECEBEA is a warm grey (hue ~30°) — the one temperature shift, used for the human/atelier chapter. CTA in a desaturated lavender keeps it visible without breaking the mono-hue scheme.

## Typography
- **Manrope** (geometric-grotesque sans, Mikhail Sharanda, SIL OFL; 400/500) — H1 48 px / lh 1.0 uppercase at 1440, 33.3 px at 390; H2 36 px / lh 1.1 (500) and 32 px uppercase; spec statements 24 px / lh 1.08 (400); body 16 px / lh 1.15 (very tight for body).
- **Red Hat Mono** (Red Hat, SIL OFL) — all labels, nav, callouts, FAQ categories: 12 px / lh 1.33 uppercase at 1440, 11.4 px at 390; numbered "[01] COLLECTION" nav.
- Wordmark: extended/wide grotesque logotype (image/SVG, not a webfont), reused 1280 px wide in the footer.
- Pairing logic: sans = product voice, mono = technical spec / blockchain register. Mono gives the "instrument panel" and "ledger" feeling at once.
- Observed: "Swiss watchmaking for the crypto community." with the second half in grey — one part of the headline in another colour.
- Type motion: mono labels decode (random glyphs → real letters, ~400–600 ms, per-character stagger); sans statements fade+rise 20 px; grey paragraphs fade later than headings (~150 ms).

## Transitions between sections
1. Loader → hero video: not captured (unverified).
2. Hero video → onyx statement: video container's bottom edge rises 1:1 with scroll (clip from bottom), uncovering the dark section beneath; statement fades in at ~40 % progress.
3. Statement → product: watch image rises from below (translateY 100 % → 0), statement fades up/out. Pinned stage starts.
4. Product → exploded view: scroll-scrubbed frame sequence in a pinned stage (estimated ~1.5–2 screens of scroll for ~100 frames); a thin progress bar at the very top of the viewport fills (blue line under the nav).
5. Exploded → spec rows: exploded watch slides up and out; a hairline row with three columns slides in; content inside swaps by crossfade while the row stays pinned; panel background steps lighter at each swap (~400 ms, cubic-bezier(.215,.61,.355,1) — easeOutCubic, the single easing in the CSS, 64 uses).
6. Spec → macro: macro dial card slides up from bottom inside a framed area, then grows to full-bleed (~1 screen).
7. Macro → light about: light panel slides up over the macro image (hard edge).
8. About → collection: gradient panel rises over the collage.
9. Collection → FAQ → footer: plain scroll, FAQ light panel, footer revealed.
Durations in CSS: 0.16 s (micro hover), 0.4 s (main, 51 uses), 0.5 s, 0.75 s, 1 s (large reveals) — all easeOutCubic.

## Animations and interaction catalogue
1. **Blueprint loader** — SVG line drawing + grid on a 3-stop gradient; labels decode in sequence. Recipe: inline SVG with stroke-dasharray draw (1.2 s), CSS gradient background, label decoder (below).
2. **Text decode/scramble** — every mono label resolves from random ASCII ("A@LT(EU…") to the real text on enter. Recipe: for each char, show random glyph from a set until frame ≥ index×2, then lock; requestAnimationFrame, total 30–40 frames; IntersectionObserver trigger; keep width stable with monospace.
3. **Scroll-scrubbed image sequence** — pre-rendered 3D frames (webp) drawn to a canvas, frame = round(progress × (n−1)). Recipe: pinned section 300 vh, preload frames in an Image array, draw on rAF with Lenis progress; serve 2 sizes (desktop/phone).
4. **Callout lines** — 1 px lines draw from part to label (scaleX 0→1 from the part side, 0.4 s), labels decode afterwards; [+] opens a tooltip (not tested).
5. **Stepped panel brightness** — each spec chapter darkens/lightens the stage by one token step, so depth = brightness.
6. **Blueprint → render crossfade** — technical drawing of a part crossfades into the photoreal part at the same size/position.
7. **Top progress bar** — 2 px line at top edge grows with page progress (visible in dark sections).
8. **Fixed CTA bar** — 230×24 px lavender bar bottom-centre throughout; on light sections turns onyx with light text; on collection becomes white and 2.5× wider (state per section).
9. **Collection carousel** — side watches smaller and dimmer, centre large; background gradient re-tints to the chosen model (CSS variables --watch-color-mid/--watch-color-dark per model); tools 360 VIEW / NIGHT MODE / ENGRAVE (not tested).
10. **Nav** — numbered mono items "[01] COLLECTION" etc., current item brighter; on phone collapses to "[+] MENU".
11. **Atelier collage parallax** — photos at 0.8× / 1.2× speeds against text.
12. **Footer giant wordmark** — full-width, cut by the bottom edge on desktop.

## Imagery and 3D
- Hero: real macro video — shallow depth of field, skin tones, cool steel, a teal dial; graded cool with soft highlights; slow hand movements.
- Product: pre-rendered photoreal 3D (likely offline render, delivered as image sequence): brushed steel with sharp specular edges, blue/green waffle-textured dials, studio softbox lighting from top-left, dark seamless background matched exactly to the page colour (#0C1114) so the object floats with no visible box.
- Exploded view arranged in a spiral, with blue rings (gaskets) as colour accents in the inner layers.
- Macro still (green dial) with very shallow focus, diagonal composition.
- Atelier photos: documentary, clinical light, white gloves, machines — "Swiss lab" codes.
- Line drawings: white 1 px technical drawings with dimension lines and numbers — the blueprint layer of the concept.

## Phone (390×844)
- Same order; hero H1 33 px centred over the video with a mono sub-line beneath; cookie banner covers the lower third on first load (left untouched by the capture; nothing accepted).
- Sequence runs at full width; callout labels replaced by numbered markers 01–06 on the parts (labels below) — less text over the image.
- Spec rows become stacked: statement above, part below, paragraph after.
- CTA becomes a full-width bar (370 px) pinned at the bottom; collection tools become a 3-button row above it.
- About dictionary columns stay 2-up at 390 (tight, 12 px text). FAQ labels decode visibly on scroll.
- Footer wordmark fits full width (~370 px).

## What our studio should learn
1. Make the hero object the whole site: one object, many states (drawing → material → parts → detail → product). Every section is a new state of the same thing.
2. Derive the entire palette from the object (here the dial blue): one hue, 6–8 value steps as tokens, plus one warm neutral for the "human" chapter.
3. Use value steps as depth: going deeper into the story = the background changes one token step.
4. Bookend: the loader's visual (gradient + drawing) returns at the end (collection) and in the footer — the page closes a loop.
5. A mono typeface as a second voice for spec/data/navigation gives instant "instrument" credibility; keep it at 11–12 px uppercase.
6. Text decode on labels only (never on headlines or body) — a texture that fits a crypto/tech theme; it must suit the concept.
7. Scroll-scrubbed image sequences give "3D" quality without WebGL risk; match the render background to the page hex exactly.
8. One easing for the whole site (easeOutCubic) and 3–4 durations → coherent motion feel.
9. One fixed CTA that changes state per section instead of CTA buttons everywhere.
10. Hairline grids (1 px at 16 % white) and three-column spec rows look engineered — use them as the layout's skeleton.
11. Callouts with lines from the object to labels turn product features into a diagram instead of bullet lists.
12. Per-product colour variables let the whole stage re-tint when the user changes a variant.
Slop if imitated badly: a scramble effect on every piece of text; a generic GLB spinning in a three.js canvas with default lighting instead of crafted renders; dark-mode-by-default with no value steps (flat #000); a blueprint loader that has nothing to do with the product; mono labels in brackets everywhere as decoration; a giant footer wordmark just because it is trendy; a two-tone grey/black headline whose grey half adds nothing.

## Build notes and what could not be verified
- Scroll budget (estimate, 80-step capture ≈ 190 px per step): hero video ≈ 1 screen, product rise ≈ 0.7, explode sequence ≈ 2 screens, each spec row ≈ 1.5, macro ≈ 1, about ≈ 2, collection ≈ 1.5, FAQ ≈ 1.5.
- Layout skeleton: 4-column nav grid across the top (two items left, wordmark centre, two right), spec rows on a 3-column grid (statement 25 % / object 25 % / paragraph 25 %, right column grey), 1 px hairlines spanning the full width at the row's top.
- Fixed UI: nav (mono, 12 px), 2 px progress line at the top, CTA bar bottom-centre — three anchors.
- Not verified: loader exit, desktop hero headline visibility, the frame count of the sequence, whether the exploded view is canvas or stacked webp layers, 360 VIEW / NIGHT MODE / ENGRAVE interactions, [+] callout tooltips, award status.
- Studio credited in the footer ("Conception: Cher Ami"); Awwwards entry not checked.
- Hero headline on phone sits centred over the video with the mono sub-line BELOW it (not an eyebrow above).
- Body line-height 1.15 at 16 px is tighter than usual; it works here only because paragraphs are short (≤6 lines) and grey; do not copy for long text.
- Cookie banner (Accept/Decline) appears bottom-right on desktop and bottom on phone; the capture did not click it.
- Reduced-motion behaviour not tested.
