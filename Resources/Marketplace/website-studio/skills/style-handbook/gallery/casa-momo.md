# Casa Momo — a host's flat seen as an evening at home: dusk dark, then lamp-lit cream
https://www.casamomo.at/ · Lucas Roßmann (solo, Framer) · Awwwards SOTD 02.12.2026, jury 7.61 (design 7.77 / usability 7.55 / creativity 7.38 / content 7.69), dev award 7.25, Business & Services nominee (verified on awwwards.com/sites/casa-momo) · captured 03.12.2026

## The concept from top to bottom
One idea (our summary): a warm vintage home in an old Graz building, run by one host. The site behaves like walking from a dark hallway into a lamp-lit room.
The one visible variable is the **background value**: olive-black (#0E1201) for the first ~60 % of the page, then one long scroll-linked fade to cream (#FFF0CA), ending in a terracotta (#BC6F45) footer. Everything else (type, grid, radius, pacing) stays constant.
Page height 19 327 px at 1440 (≈ 21.5 viewports); 15 158 px on phone.
1. **Wordmark intro** (0–2.5 s): "CASA MOMO" in a vintage display serif, centred, on olive-black; the two words drift apart horizontally.
2. **Hero film** (2.5 s →): a rounded stadium-shaped video window opens between the words and expands to full bleed; "CASA" sits top-left, "MOMO" bottom-right, both 180 px, cream. Film: cinematic lifestyle edit (couple, light-blue convertible Beetle, lamps, radio, sofas, coffee), cuts every ~1–1.5 s.
3. **Hero exit**: the film is not cut; the next section (olive-black) rises over it while the film darkens to ~30 % brightness. Wordmark collapses into a small "CASA MOMO" logo top-left that stays sticky.
4. **Statement 1** ("between minimalism and coziness…" in own words): 5 lines, 72 px grotesk, right-aligned with a stepped indent; words light up from ~25 % to 100 % cream as you scroll.
5. **Image expand**: a rounded card (radius ~40 px, ~70 % width) rises from below and grows to full width, radius → 0; tag pills ("Boutique N°3", "Living Room") appear bottom-right.
6. **Apartments**: right-aligned heading with a small count pill at left; 2-column gallery of 9 flats, the two columns offset vertically (left starts higher) and moving at slightly different speeds. Each card: name "Boutique N°1" + spec pills (m², guests, parking).
7. **Host**: "Hi, I'm …" heading 72 px, portrait in a rounded card that grows to a large photo; two short paragraphs + a ghost button.
8. **Object sequence** (the signature scene): centred line "Feel at home. Beautifully." while cut-out vintage objects (armchair, rattan lamp, cushion, lilies in vase, radio, ceramic jug, small plant, framed picture) fly past at different depths and a thin line drawing of an arched old-building window/door draws itself behind the text.
9. **Blackout → dawn**: objects leave, screen is near-empty olive-black for ~2 frames, then the background lerps through muddy olive (~#6E6B52) to cream in ~1.5 viewports.
10. **Statement 2** on cream (a line about care for a temporary home, paraphrased): same layout as statement 1, now dark text revealed word by word.
11. **Image expand 2** (old-building room with crumbling plaster mural), same mechanic as 5.
12. **Philosophy**: three square cards in a row — olive-black / terracotta / cream-beige — each with a thin line icon (concentric circles, sun rays, window) and a number chip; they rise staggered.
13. **Reviews**: heading as an infinite marquee ("Recent Reviews •" repeated), review cards in a horizontal row that slides with scroll, then 3 big stats (count, Booking score, Airbnb score).
14. **Locations**: big heading, façade photo in a rounded card that grows, short text + button.
15. **Footer**: terracotta panel slides up over the cream page; nav columns, contact; a giant cream wordmark (≈ 290 px cap height) runs as an endless marquee.

## First 6 seconds (loader/intro, frame by frame, 0.5 s per frame)
- 0.0 s: solid #0E1201, nothing else.
- 0.5 s: "CASA MOMO" fades in centred, ~1 word gap, cream #FFF0CA, display serif (fade + slight blur-out on phone frame 1: letters still soft and ~40 % opacity).
- 1.0 s: same, words start drifting apart.
- 1.5 s: "CASA" moved to left third, "MOMO" to right third — gap ~3× word width. Ease-in-out, ~1.2 s total.
- 2.0 s: a stadium/pill-shaped mask (radius = half height, ~830 × 500 px) appears between the words showing the hero film; words have already jumped to their final corner positions (CASA top-left, MOMO bottom-right) at 180 px.
- 2.5 s: mask expanded to full viewport, corners square; nav (3 links + cream "Book Now ↗" button) and hero copy (2-line 16 px text + small button) bottom-left are visible.
- 3.0–6.0 s: film plays; cuts at ~3.0, 3.5, 4.5, 5.0 s (Beetle → mushroom lamp → radio/wall lamp → sofa window → black lamp on design book). No loader bar, no percentage.
Total intro ≈ 2.5 s before content; it doubles as the logo reveal.

## Colour
| hex | role | share of total scroll |
|---|---|---|
| #0E1201 | olive-black ground (green-tinted, not neutral) | ~55 % |
| #FFF0CA | warm cream: text on dark, ground on light | ~30 % (incl. text) |
| #BC6F45 | terracotta: footer, 1 philosophy card, review stars | ~10 % |
| #131415 / #050505 | button text, fine dark text on cream | <2 % |
| ~#6E6B52 | not a token: the visible mid-point while the bg lerps dark→cream | transient |
| photos | honey wood, sage, rust sofa, dusty blue | the rest |
Measured frames: hero-out 88 % #0E1201; statement 80 %; cream section 79–93 % cream; footer 66–78 % terracotta.
Why it works:
- **Analogous warm scheme** around yellow-orange: olive (yellow-green, very low value), cream (yellow, very high value), terracotta (orange, mid value). All three share warmth, so no colour fights the photos, which are graded to the same honey/olive range.
- **Value is the drama, hue is constant**: the big change is from L≈5 to L≈95 — a "lights on" moment. Hue barely moves.
- The black is **tinted** (green-yellow, ~#0E1201) so the cream on it reads like lamplight on a dark wall; pure #000 would look cold and digital.
- Terracotta is saved for the end (and one card) — the accent is earned, then it floods the footer as the "warm brick" closing note.
- Contrast: cream on olive-black ≈ 17:1, terracotta panel with cream text ≈ 2.9:1 (only used for giant wordmark and nav-size text — borderline for small text).

## Typography
- **Display serif "EL PACRE"** (custom/foundry unknown — not verified): high-contrast flared/glyphic caps with wedge serifs, vintage hotel-signage feel. Used only for the wordmark: 180 px / lh 216 px (1.2) at 1440; 54 px / 48.6 px on phone; footer marquee ≈ 400 px. Normal tracking, all caps.
- **"Lay Grotesk"** (grotesk, licence/foundry not verified): every heading and statement. Statements 72 px / lh 72 px (1.0), tracking −0.9 px (−1.25 %) at 1440; 36 px / 36 px, −1 px on phone. Section headings ("Apartments", "Locations") ≈ 48–80 px. Card titles 21.6 px / 1.0. Weight 400 only — the hierarchy is pure size, never bold.
- **Inter 400** for 12–16 px UI text, spec pills, nav, SEO H1 (the real H1 is a 16 px line, the visual hero is the wordmark).
- Statement layout: right-aligned ragged-left block, each line indented a little less ("staircase" shape) — gives a hand-set, editorial rhythm.
- Motion of type: wordmark split-and-reposition (intro); statement words go from low to full opacity tied to scroll; headings slide up ~40 px with fade; wordmark marquee ~60 px/s in the footer.
- Eyebrow check: no eyebrow over the hero. Above the "Apartments" section heading there is a tiny count pill on the opposite side (section label). Statement words are temporarily two-tone during the scroll reveal (progressive reveal, not a single highlighted word).

## Transitions between sections
1. Intro → hero: pill mask expands from ~58 % × 55 % to full bleed, ~0.6 s, ease-out (Framer spring; site JS contains a spring with stiffness 100/damping 10 and cubic-bezier(0.66,0,0,1)). Trigger: time.
2. Hero → statement: next section overlaps the sticky hero; hero film dims (black overlay to ~70 %) as it is covered; ~1 viewport of scroll. Trigger: scroll-linked.
3. Statement → image: rounded card scales from ~0.7 to 1.0 width, border radius 40 → 0 px, over ~0.8 viewport. Scroll-linked.
4. Gallery → host: no special effect, columns end, big heading slides in; portrait card scales up (~0.85 → 1.0).
5. Host → object scene: text fades, black pause ~0.3 viewport, then objects enter.
6. Object scene → cream: **scroll-linked background colour interpolation** #0E1201 → #FFF0CA across ~1.5 viewports; the text colour flips at the midpoint (cream → dark). This is the big turning point of the story.
7. Philosophy cards: three cards rise with ~0.1 s stagger, 0.6 s ease-out.
8. Locations → footer: terracotta footer is revealed from below (curtain), roughly 1 viewport, the page above scrolls away normally (no parallax visible).
Smooth scroll: Lenis is active (class detected), so all scroll-linked moves are inertia-smoothed.

## Animations and interaction catalogue
- **Split wordmark intro** — trigger load; 1.2 s drift + 0.6 s mask open. Recipe: two spans in a flex row; animate `gap` (or translateX ±30vw) with ease-in-out; at t=1.4 s start a `clip-path: inset(22% 21% round 999px)` on the video layer animating to `inset(0 round 0)`; FLIP the words to their corner positions.
- **Hero film** — autoplay muted loop, ~15–20 s edit with 1–1.5 s cuts, everything graded warm. Recipe: one compressed MP4 (≤4 MB), poster frame, `object-fit: cover`.
- **Scroll word-reveal** — each word's opacity 0.25 → 1 when its position crosses ~60 % viewport. Recipe: split words, `IntersectionObserver` with a scrubbed progress (or CSS `animation-timeline: view()`), opacity mapped per word index.
- **Rounded image expand** — scroll-scrubbed scale + radius. Recipe: sticky wrapper 150vh tall; inside, the card's `clip-path: inset(x% round r)` with x 15→0 and r 40→0 px tied to progress.
- **Two-speed gallery** — right column lags ~10 % behind left. Recipe: `translateY(progress * -80px)` on one column only.
- **Flying-object scene** — 8 cut-out PNG objects at 3 depth layers move upward at 0.6×/1×/1.6× scroll speed, some rotate 5–15°, a couple pass in front of the headline. A line drawing (SVG arch window, 1 px stroke, olive ~#3A3A22) draws via `stroke-dashoffset` behind. Recipe: sticky 300vh stage, objects absolutely positioned, `y = base + progress*speed*vh`.
- **Background lerp** — Recipe: one scroll value 0–1 across a spacer section, interpolate `--bg` in OKLCH between the two tokens and set on `body`; flip `--fg` at 0.5.
- **Staggered card rise** — 3 cards, 0.1 s stagger, translateY 60 → 0, 0.6 s cubic-bezier(0.66,0,0,1).
- **Text marquee** — heading and footer wordmark loop; Recipe: duplicate content twice, `translateX(-50%)` keyframes 20–30 s linear.
- **Horizontal review row** — cards translate left with vertical scroll (scroll-jacked track) — not verified whether it is drag-able.
- **Hover** — "Book Now ↗" chip (not measured in capture; arrow nudge assumed, not verified).

## Imagery and 3D
- No WebGL, no 3D (0 canvases, 1 video). All drama comes from photography and film.
- Hero film: shot like a fashion/travel spot — golden-hour exteriors, practical lamps in interiors, shallow depth of field, warm highlights and crushed olive shadows. People appear only from behind/side, mid-shot.
- Apartment photos: daylight, eye-level, straight verticals, warm white balance; every room has one saturated object (rust sofa, cobalt table, mustard rug) that rhymes with the brand palette.
- Object scene: individual vintage objects photographed and cut out (clean alpha), softly side-lit so they look like they float in the dark room. Object choice tells the brand story (flea-market vintage) without text.
- Line drawing of the window arch = the building's architecture reduced to a 1 px brand ornament; the philosophy icons use the same line weight.

## Phone (390 × 844)
- Intro identical in sequence; wordmark at 54 px; the stacked CASA/MOMO sit top-left/bottom-right of a full-height portrait video crop.
- Nav collapses to a small "Menu" chip top-right; "CASA MOMO" logo stays sticky top-left.
- Statements 36 px, still right-aligned staircase; 6 lines instead of 5.
- Gallery becomes 1 column, cards full width, spec pills on one line under each.
- Object scene kept on phone, objects scaled ~60 %, text on 2 lines centred.
- Philosophy cards stack vertically (full-width, ~280 px tall each).
- Reviews: one card per screen with peeking neighbours; stats in a 3-column row (still fits at 390).
- Footer wordmark marquee kept.

## What our studio should learn
1. Pick **one variable** that changes over the page (here: light level). Plan the scroll as a light curve: dark 0–60 %, dawn 60–65 %, light 65–95 %, warm accent 95–100 %.
2. Make the black **tinted toward the brand hue** (L≈5, chroma low but non-zero). Never #000 or #111 neutral for a warm brand.
3. Three-colour palette max: dark ground, light ground (which is also the text colour on dark), one accent kept for the ending.
4. Let the **logo be the intro**: a 2–3 s wordmark choreography that opens into the hero, instead of a spinner.
5. Character comes from **one** expressive display face used only for the name/wordmark; all other text in one neutral grotesk at weight 400, hierarchy by size (72 / 48 / 22 / 16).
6. Statement paragraphs as huge, tight (lh 1.0, −1.25 % tracking) right-aligned staircase blocks with a scroll-scrubbed word reveal.
7. One reusable signature mechanic (rounded card → full bleed) repeated 3–4 times gives coherence; do not invent a new effect per section.
8. Build one **set piece** in the middle (the flying objects) that visualises the brand story with real cut-out objects at 3 parallax depths.
9. The palette change must be **scroll-linked and slow** (≥1.5 viewports) so it feels like time passing, not a cut.
10. Grade every photo/film to the palette before building; the page colours are taken from the footage.
11. Footer as a destination: full colour panel + giant wordmark marquee — closes the loop with the intro.
12. Keep UI chrome tiny (12–16 px Inter, small chip buttons) so the content does the talking.
Slop if imitated badly: a random dark-to-light fade with no story reason; stock cut-out objects that do not belong to the brand; word-reveal on every paragraph (it is used on only two statements here); a fancy display font used for body text; a pill-mask intro that runs longer than 3 s; ungraded photos that clash with the tinted ground.
