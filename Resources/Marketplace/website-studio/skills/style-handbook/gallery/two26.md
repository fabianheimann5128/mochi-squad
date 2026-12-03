# Two26 Studio — one orange hand-drawn line that ties the whole studio together
https://two26.studio/ · studio: Two26 (two-person branding studio, Bucharest; built on Webflow) · award: not verified (Awwwards page not checked) · captured 03.12.2026 · second study of this site: [two26-studio.md](two26-studio.md)
Tech seen in source: Webflow + GSAP (ScrollTrigger, SplitText, DrawSVG, MotionPath), Lenis smooth scroll, Lottie (14 refs), 7 `<video>`, 0 canvases.

## The concept from top to bottom
The one idea: **a single orange monoline stroke** (the same stroke weight as the logo lettering) is the studio's handwriting. It draws the logo, loops around the hero, becomes a curved ticker ribbon, becomes the road the services travel along, and finally turns into a faint looping wallpaper in the footer behind a giant logo. The visible variable is **how much of the line exists** (drawn length), plus a single colour, #FF5400, that rises from accent (~10 %) to full-bleed (~100 %) at the end.
Journey at 1440×900 (≈ 7.5 screens):
1. **Loader (0–3.5 s):** blush background, the line writes the wordmark letter by letter.
2. **Orange wipe (~3.6 s):** a full-screen #FF5400 panel flashes, then lifts away to reveal the hero.
3. **Hero:** huge condensed uppercase two-line headline (centre, 128 px) with 3 small black pill stickers stuck on it at angles; below, two illustrated characters walk left-to-right carrying signs that spell the studio name; a ginger cat and a black-white cat walk with them; thick orange loops sweep in from both edges.
4. **Ribbon:** the line thickens into an orange band ~70 px tall, tilted ~-8°, carrying a white condensed uppercase marquee; it crosses the screen while the hero scrolls away — the curtain between hero and content.
5. **About:** cream page; one big centred paragraph (80 px) starts pale peach and **ink fills word by word** as you scroll (peach → orange → black front). Orange pill stickers with tiny jokes pop onto random words.
6. **Pinned-gallery transition:** three tilted illustration cards slide in from the right in a horizontal strip, then the strip is passed by a large "selected works" title.
7. **Work grid:** 3-column cards (photo/video tiles, 4:5), each with client logo dot, name, category in orange caps, round orange arrow button.
8. **Hand-off line:** an orange condensed statement with black pills, then a black "see all" pill.
9. **Services = the line as a road:** a long pinned section where the orange line **draws itself with scroll** through 7 service names (brand strategy → art direction); each name is split by a small sticker icon and has a tiny note bubble. Not-yet-drawn line is pre-printed in pale peach (#F9E2E1-ish) so you see the route ahead.
10. **Testimonials:** a full-width orange rounded panel; cream cards stacked like a fanned deck, the top card rises and settles; a vertical dash indicator on the right.
11. **FAQ:** heading left, chat-bubble accordion right; a black line-drawn sleeping cat with an orange arrow pointing at it peeks from lower-left.
12. **Footer:** page turns 100 % orange; the line becomes a 10 %-opacity looped wallpaper; the wordmark fills the full width in cream (~300 px cap height); a joke closing line top-left.

## First 6 seconds
- 0.0–0.4 s: flat blush #F9E2E1, nothing.
- 0.9 s: a tiny orange stroke appears centre-top (start of "W" curl).
- 1.4 s: the "W" is complete; the stroke is written with DrawSVG (dash offset), roughly constant speed ~0.35 s per letter, `power2.inOut`.
- 2.3 s: "W" alone, then a comma-like tail starts → line 2 begins ("2").
- 2.8 s: "TWO" plus "2"; 3.2 s: full stacked "TWO / 26", ~70 px tall, centred.
- 3.6 s: frame is solid #FF5400 — an orange panel covers the screen (clip/translate, ~0.3 s).
- 4.0 s: panel gone; hero is half-built: headline top row masked (only upper halves of letters visible — line-mask reveal from below), characters still semi-transparent/flat-coloured (image fading in).
- 4.5 s: headline fully up, 3 stickers popping in with overshoot (`back.out(2.5)`), side loops drawing in from the edges, nav pills present.
- 5.5 s: stickers settle, characters crisp, cats in place. Total intro ≈ 4.5 s.

## Colour
| hex | role | approx. area |
|---|---|---|
| #F8EEE8 / #EBEAE6 | warm cream paper (main background) | ~60 % |
| #F9E2E1 | blush (loader + hero background, "future" part of the line) | ~10 % |
| #FF5400 | signature orange: line, headlines, ribbon, buttons, testimonial panel, footer | ~20 % (rises to 100 % at the end) |
| #000000 / near-black | body headlines, pill stickers, nav pills | ~8 % |
| #9BD4D7 | pale teal side tab (fixed award badge on the right edge) | <1 % |
| #1A54E4 / #153FE3 | client-brand blue, only inside project imagery | in images |
Along the scroll: blush (warm, soft) → cream (neutral) → orange accents → orange panel (testimonials) → full orange (footer). It is a **controlled crescendo of one hue**: saturation area grows as trust grows.
Why it works: a **monochromatic-plus-neutral scheme** — one saturated warm hue (orange, ~20° hue) against tints of the same family (blush, cream, all warm, low-chroma), so nothing fights it; black is the only contrast partner. Orange on cream keeps temperature consistent; the blush "unfinished line" is literally a tint of the accent (orange at ~15 % on cream), so the future path reads as "same thing, not yet". Client images are the only place other hues appear — work looks vivid because the frame is calm.

## Typography
- **Display condensed:** custom/test-licensed condensed grotesk ("MD Nichrome" by Mass-Driver, file named *test* — trial licence, not verified for production), weights 700 (hero) and a "Dark" 400 cut for H2 and the big paragraph. Narrow, rounded-cornered, very tall x-height, slightly playful terminals.
  - 1440: H1 128 px / line-height 0.8 (102 px), uppercase; H2 100 px / 0.85, uppercase; services names ~48 px uppercase; big about-paragraph 80 px / 1.05, sentence case, tracking -1 px.
  - 390: H1 72 px / 0.8; H2 48 px / 0.85; paragraph 40 px / 1.05.
- **Wordmark lettering:** a monoline rounded hand-drawn display (logo, loader, footer) — it is the line itself turned into type.
- **Text face:** Neue Montreal 400/500 (Pangram Pangram) for nav, notes, FAQ, captions at 10–14 px.
- Section labels: tiny 10 px uppercase sans above each H2 at left ("about", "featured projects", "services" style) — section eyebrows.
- How type moves: H1 lines reveal from a mask (yPercent 100 → 0, ~0.8 s `power3.out`, stagger 0.1); big paragraph **colour-scrub per word** (SplitText words, scrubbed with ScrollTrigger, ~start 80 % → end 30 % viewport); the word currently being reached is orange, finished words black (the active-word orange is a moving cursor, not a highlighted word in the final state — but at rest it can look like a recoloured word). Stickers ride on top of words with elastic pop (`elastic.out(1.1, 0.4)`).

## Transitions between sections
1. **Loader → hero:** full-screen orange panel wipe, ~0.35 s in + 0.35 s out, `power2.inOut`; triggered by load-complete.
2. **Hero → about:** the tilted orange marquee ribbon sweeps diagonally across (scroll-scrubbed, ribbon moves ~1.2× scroll speed and its text marquees sideways); hero characters leave upward under it. Feels like a banner pulled across a stage.
3. **About → work:** ink-fill paragraph finishes, then a horizontal strip of 3 tilted illustration cards enters from the right while the page scrolls (x-translate scrubbed, `scrub: 1.2` found in source); cards overlap the next title.
4. **Work → statement:** plain scroll; statement lines rise from mask, pills pop on with `back.out`.
5. **Statement → services:** section pins (~4 screens of scroll); the line draws with scroll from top-right, snaking left/right; service names fade/slide in as the drawn tip reaches them. Pale preview line shows the remaining path.
6. **Services → testimonials:** line exits bottom-left, orange rounded panel scrolls up; card deck lifts (~0.6 s `power2.out`) when it enters at "top 80 %".
7. **FAQ → footer:** footer is revealed underneath (page content scrolls up over a fixed orange footer, "curtain" reveal), cream giant wordmark already sitting at the bottom.

## Animations and interaction catalogue
- **Line-writing logo loader** — trigger: load. Recipe: single SVG path per glyph, `stroke-dasharray = length`, animate `stroke-dashoffset` length→0 per glyph, 0.3–0.4 s each, stagger 0.05, `power2.inOut`; round caps and joins.
- **Walking characters + cats** — trigger: always (loop). Likely Lottie or sprite videos (7 `<video>` on page; not verified which). Recipe: pre-render each character as a short transparent walk-cycle (WebM/Lottie), play looped, translate the container slowly so they "progress" a few px per second; pause when off-screen.
- **Sticker pills on headlines** — trigger: enters viewport. Recipe: absolutely positioned black pills, rotation −8°…+6°, scale 0 → 1 with `back.out(2.5)`, 0.45 s, stagger 0.12; hover wobble ±3°.
- **Diagonal marquee ribbon** — trigger: scroll. Recipe: thick SVG path (or rotated div) with text on a path; translate text along path at constant speed + add scroll velocity.
- **Word-by-word ink fill** — trigger: scroll scrub. Recipe: split into words, each word `color` interpolated light tint → ink as its index passes progress; 1 tween with stagger mapped to scroll.
- **Scroll-drawn service road** — trigger: pinned scroll. Recipe: one long SVG path with two copies: pale full path underneath, orange path on top with dashoffset scrubbed by scroll progress; compute tip with `getPointAtLength` and fire label reveals when tip y passes each label (30 `getTotalLength` calls in source confirm this approach).
- **Card deck testimonials** — trigger: enter + drag/click (not tested). Recipe: 3 cards stacked with rotations −3/0/+2°, front card translates in from +40 px y, 0.6 s `power2.out`.
- **Chat-bubble FAQ** — trigger: click. Recipe: question pills left-aligned, answer bubble right-aligned with height auto animation 0.35 s.
- **Hover on work cards** — arrow button rotates/expands (not fully verified in capture).
- **Fixed micro-UI:** nav = two pill buttons left, wordmark centre, opening hours + black "let's talk" pill right; all persistent.

## Imagery and 3D
- No WebGL, no 3D. Imagery is (a) flat 2D character illustrations with ink outlines and orange fills (only one hue + white + black — on-palette), (b) client project photography: warm, soft-daylight product shots, pastel backgrounds, plus some full-colour illustrations from client work.
- Staging: work tiles are equal 4:5 cards on cream with 6 px radius; the colour in the images is the only multi-hue area, so the grid reads as a gallery wall.
- Line-drawn cat mascot recurs (hero, FAQ) — a running character gag that makes the site feel authored.

## Phone (390×844)
- Hero headline wraps to 3 lines at 72 px, stickers stay on top; characters scale to full width under it; ribbon remains (thinner, ~40 px).
- Nav collapses to wordmark left + square menu icon right (orange outline).
- About paragraph stays huge (40 px) with the same word fill — on phone it is a full-screen typographic moment.
- Work grid → single column, full-width cards.
- Services road becomes a tall vertical S-curve, labels alternate left/right; the path is redrawn for portrait (separate SVG), not just scaled.
- Testimonial panel full width; footer giant wordmark scaled to width.
- The teal award tab stays fixed on the right edge, partly covering content (a flaw).

## What our studio should learn
1. **Pick one graphic device and make it the protagonist.** Here a stroke of fixed weight; the logo, ribbon, road and footer wallpaper are all that one stroke.
2. **Let one colour grow with the scroll**: accent ~10 % at top → full-bleed at the footer. Plan the area share per section before designing.
3. **Warm tinted neutrals, never #FFF.** Cream #F8EEE8 and blush #F9E2E1 are tints of the accent's family; pure white appears only inside cards.
4. **Show the path ahead**: a pale preview of the line, solid where you have been. Progress becomes visual.
5. **Condensed display at 100–130 px with 0.8–0.85 line-height** reads as a poster; pair with one neutral grotesk at 10–14 px for everything small. Two families total.
6. **Mascot + humour as a rhythm device**: one recurring character every 2–3 sections keeps attention without adding colours.
7. **Make the loader brand work**, not a spinner: write the logo with the concept device in <4 s, then one decisive wipe.
8. **Pin one section and give it 3–4 screens of scroll** — the centrepiece (here services) should be the longest dwell.
9. **Ease vocabulary:** `power2.out` for most moves (0.3–0.8 s), `back.out(1.6–2.5)` only for small objects that "pop", elastic only for stickers. Big things never overshoot.
10. **Redraw, don't shrink, for phone**: the road gets a portrait path.
11. **Footer as finale:** full-bleed accent + full-width wordmark + the device as wallpaper — an ending, not a link dump.
Slop if imitated badly: stickers on every heading (they work because each is a tiny joke tied to a word); confetti of loops without one continuous logic; illustration characters in random styles/colours; a ribbon marquee for no reason; orange "active word" left behind as an accidental one-word highlight; trial-licensed fonts shipped to production.
