# Two26 Studio — one orange hand-drawn line is the studio's signature, path and logo
https://two26.studio/ · Two26 Studio (Bucharest), credited with ZzStudio · Awwwards SOTD 24.11.2026, jury 7.39 (design 7.41 / usability 7.32 / creativity 7.45 / content 7.35), dev 7.28 (responsive 8.00, animations 7.40, accessibility 6.80), Portfolio Honors nominee; tech: Webflow, GSAP, React (verified on awwwards.com) · captured 03.12.2026
Note: [two26.md](two26.md) is a second, independent study of the same site; read both.

## The concept from top to bottom
One idea: "two people, one continuous line" — the studio's wordmark is drawn as a single monoline stroke (the "w" in TWO is a looping line), and that same orange stroke reappears as the intro animation, the hero ribbon, the services path and the footer pattern.
The one visible variable is **the orange line #FF5400**: it draws the logo, wraps the hero, becomes a curved marquee ribbon, snakes through the services list, and finally fills the whole footer as a solid orange field with the line as a ghost pattern.
Scroll happens inside a wrapper (document height reports 900 px; content ≈ 17 viewports by frame count). 7 videos, 0 canvases; Lenis + GSAP on Webflow.
1. **Line intro**: a single orange stroke draws itself on blush pink, forming the looping "w", then the whole "TWO 26" stacked logo.
2. **Hero**: two hand-drawn characters (a man and a woman) walk in place carrying cardboard signs "TWO" and "26", two cats walking at the edges; huge orange condensed caps headline above (2 lines); black pill stickers with short tongue-in-cheek tags pop onto the headline; thick orange line loops swirl from the edges.
3. **Ribbon**: a thick orange band with cream caps text runs as a curved, tilted marquee (≈ −8°) across the screen and wipes the hero away.
4. **About**: on cream, a centred 6-line statement (60–80 px) that starts in pale peach and is "inked" word by word: peach → bright orange → black as you scroll. Small orange pill stickers with jokes land on top of single words.
5. **Showreel row**: a horizontal strip of 3–4 video tiles (sport, illustrated still life, illustrated character at a laptop, a blue panel) slides in from the right and drifts left with scroll.
6. **Selected works**: heading 100 px caps centred; a 3-column grid of project cards (photo + client logo icon + name + category + orange arrow button). Each card has a colour blob in the project's brand colour that morphs/rises behind the photo.
7. **Interlude**: orange caps sentence with black stickers ("there's a whole page for that" in own words) and a small button.
8. **Services**: heading "this is our thing" (own words) then one orange line snakes down the page, drawing as you scroll; services in orange caps sit along the curve, each with a small hand-drawn icon (pencil, letter dice, browser, sun-sketch, clapper, camera, glasses) and a speech-bubble description. The not-yet-drawn part of the path is shown in pale peach.
9. **Testimonials**: heading, then a big rounded orange panel with a stack of slightly rotated cream cards (deck), progress ticks underneath.
10. **FAQ**: heading + a sleeping cat illustration with an orange arrow; questions as rounded chat bubbles, the open one shows the answer as a reply bubble (chat metaphor).
11. **Footer**: full orange field with faint line-loop pattern, "that's enough website" style sign-off (own words), links, and a gigantic cream "TWO 26" wordmark (~290 px cap height) bleeding off the bottom.

## First 6 seconds (0.5 s per frame)
- 0.0 s: blush pink #F9E7E7-ish, empty.
- 0.5 s: a short orange stroke appears left of centre (the pen starts).
- 1.0 s: the stroke has travelled and hooks into a "ז"-like curve — the line is being drawn, not faded.
- 1.5–2.5 s: it completes the looping "w" (the logo's signature letter), small and centred, then moves slightly.
- 3.0 s: the full stacked wordmark "TWO / 26" pops in at ~100 px.
- 3.5 s: wordmark gone, page empty for one frame (a breath).
- 4.0 s: header appears (pill links left, centred logo, opening hours, black "let's talk" pill with orange dot right); the two walking characters are already there; the headline area shows horizontal orange dashes (letters about to slide up from a mask).
- 4.5–6.0 s: headline letters rise in; three black pill stickers slap on one after another at slight angles; thick orange loops sweep in from the left and right edges; the characters' clothing re-colours between frames (orange fill vs outline), i.e. a frame-by-frame "boiling" hand-drawn animation; the cats walk.
On phone the intro is identical plus orange corner triangles top-right/bottom-left during the draw.

## Colour
| hex | role | approx. share |
|---|---|---|
| #F8EEE8 cream | main ground (about, works, services, FAQ) | ~55 % |
| #FF5400 signal orange | line, headlines, ribbon, testimonial panel, footer | ~20 % (100 % in footer) |
| blush pink (~#F9E6E6, measured bucket #f8e8e8) | hero ground only | ~8 % |
| #000 / near-black | body text, pill stickers, buttons | ~7 % |
| pale peach (~#F8C8A8) | un-inked text, undrawn path | ~3 % |
| project colours (cobalt, violet, teal, red) | only inside work cards | ~7 % |
| light teal | Awwwards badge (not part of the design) | — |
Along the scroll: pink → cream (rest of page) → orange panel (testimonials) → cream → full orange footer.
Why it works:
- **Monochrome orange + tints**: orange, peach (orange tint) and cream (very light orange tint) — the whole site is one hue at three values, so the line is always the loudest thing.
- Black only for small things (pills, body copy) — maximum contrast punctuation without a second hue.
- The project colours are allowed only inside cards, so client work never fights the studio's own brand.
- Ending in a full-orange field is a **colour crescendo**: 20 % → 100 % orange.

## Typography
- **MD Nichrome** (Mass-Driver; ultra-condensed grotesk, loaded as "Mdnichrometest" / "Mdnichrometest Dark" — the font-family name suggests a trial build, licence not verified): H1 128 px / lh 102.4 px (0.8) / weight 700, caps at 1440; 72 px / 57.6 px on phone. H2 100 px / lh 85 (0.85) caps; 60 px / 63 sentence case. Statement paragraph 80 px / lh 84 px (1.05) / −1 px; caps variant 80 / 68 (0.85). Phone: statement 40 px / 42 px, caps 56 / 47.6, H2 48 / 40.8.
- **Neue Montreal** 400/500 (Pangram Pangram; neo-grotesk): UI, pills, card meta, FAQ bubbles, 12–16 px.
- Logo: custom monoline wordmark (the looped "w").
- Characteristic feel: very tall condensed caps, tight leading 0.8–0.85, centred; body sentence-case in the same condensed family for the statement.
- Type motion: headline letters rise from a mask line (staggered ~40 ms per letter); statement words ink from peach → orange → black with scroll (a moving highlight front); pill stickers pop with overshoot and slight rotation.
- Headline check: no eyebrow above the hero headline (tiny section labels like "a bit about us" sit above later section statements). During the scroll-ink, a band of words is temporarily orange while others are black — a moving highlight, not a fixed one-word colour switch, but it reads as multi-colour headline. Stickers covering words are an overlay, acceptable.

## Transitions between sections
1. Intro → hero: logo vanishes, hero elements build in ~2 s (header first, headline rise 0.6 s, stickers at 0.2 s intervals, loops sweep 0.8 s).
2. Hero → about: the curved orange ribbon (marquee text) slides up diagonally over the hero, then the cream page continues under it — ~0.8 viewport, scroll-linked; the ribbon keeps scrolling text horizontally.
3. About → showreel: tiles enter from the right edge as a horizontal track tied to vertical scroll (~1 viewport).
4. Showreel → works: tiles shrink/move up while the heading appears; cards rise with 0.1 s stagger; brand-colour blobs morph inside each card (a blob grows from a corner and changes shape, ~0.8 s).
5. Works → interlude → services: the line enters from the right edge at the top and starts drawing; drawn portion orange, ahead of it a pale peach "preview" of the path.
6. Services → testimonials: the line exits bottom-left, orange panel with rounded corners rises (radius ~24 px).
7. Testimonials → FAQ: cards deck shuffles (top card slides off, next rotates to 0°), then cream.
8. FAQ → footer: orange footer slides up as a full panel; the wordmark rises from below the fold.
Easing inferred: smooth GSAP ease-out (power2/3-like) with overshoot on stickers; no CSS transitions were detected in the measurement (all GSAP).

## Animations and interaction catalogue
- **Self-drawing logo line** — Recipe: SVG path with `stroke-dasharray = length`, animate `stroke-dashoffset` length → 0 in 1.8 s ease-in-out; then swap to the full wordmark.
- **Boiling hand-drawn characters** — 2–3 slightly different drawings per pose looped at ~6–8 fps, plus a walk cycle (video or Lottie; 14 Lottie refs were found in the other study). Recipe: Lottie or a sprite sheet `steps(n)` animation.
- **Sticker pills** — black rounded pills with white 12 px text land on the headline: from scale 1.4, rotate ±10°, opacity 0 to scale 1, rotate ±4°, 0.4 s with back-out ease; 0.2 s stagger.
- **Curved marquee ribbon** — Recipe: SVG `<textPath>` on a wide curved path; animate `startOffset` for the loop and translate the whole ribbon with scroll.
- **Scroll-ink statement** — Recipe: split words; for each word compute progress p from scroll; colour = p<0 peach, 0–0.15 orange, >0.15 black.
- **Horizontal showreel strip** — pinned section, `x = -progress * (trackWidth - vw)`; muted autoplay videos.
- **Card blob morph** — each project card has an SVG blob in the client colour; on enter/hover it morphs between 2–3 shapes (GSAP MorphSVG-like or CSS `border-radius` keyframes).
- **Scroll-drawn services path** — Recipe: one long SVG path behind the list; two copies: pale full path + orange path whose dashoffset follows scroll progress; service labels fade/slide in when the drawn tip passes them (compare label y to drawn length via `getPointAtLength`).
- **Testimonial deck** — stacked cards rotated −3°/+2°/−1°; next card animates to front, progress ticks below.
- **FAQ as chat** — question bubbles left, answer bubble indented right with outline; opening = height + fade 0.3 s.
- **Footer pattern** — faint orange-on-orange loops (5 % lighter) slowly drifting.
- **Hover** — orange round arrow buttons on cards rotate/slide the arrow (not verified in capture); "let's talk" pill has an orange dot.

## Imagery and 3D
- No 3D. Imagery = (a) the studio's own flat illustration style (thick outline, orange fills, deliberately wobbly), (b) client case photography: bright, saturated product shots, hands holding objects, strong flat colour backgrounds that match each brand.
- Illustrations are animated with a hand-made, low-frame-rate charm instead of smooth tweening.
- Cats are a running joke (hero, FAQ) — character through recurring mascots.

## Phone (390 × 844)
- Same line intro; corner triangles in orange frame the screen.
- Header: logo left, square orange-outline menu icon right.
- Headline 3 lines at 72 px, stickers kept; characters below; ribbon at the bottom of the first screen already.
- Statement 40 px, 11 lines, same ink effect.
- Works: one card per row, blob morph visible as a big colour shape that fills the card before the photo shows.
- Services path becomes a vertical S-curve down the screen, labels alternate left/right of the curve.
- Testimonial panel full width; FAQ bubbles full width.

## What our studio should learn
1. Find **one graphic gesture** in the brand (here a single continuous stroke) and use it as loader, divider, navigation path and footer pattern.
2. One hue, three values (orange / peach / cream) + black for punctuation. Client colours only inside case cards.
3. Let the loader draw the logo — 2–3 s, then a one-frame breath before the hero.
4. Hero with **characters doing something** (walking with signs) instead of a stock image — illustration made for the brand, animated at a low frame rate.
5. Turn lists into journeys: services along a scroll-drawn path with icons, not a grid of boxes.
6. Use a curved marquee ribbon as a transition that "wipes" one section into the next.
7. Ultra-condensed caps at lh 0.8 for display, a neo-grotesk at 12–16 px for UI; keep the display face in sentence case for long statements so it stays readable.
8. Personality in micro-copy objects (sticker pills, chat-bubble FAQ, a cat) — but each one is a reusable component.
9. End with a colour crescendo: full-brand-colour footer with a giant wordmark.
10. Preview the path ahead (pale line) so scrolling has a visible goal.
11. Rounded panels (radius ~24 px) for emphasised blocks (testimonials) on a flat page.
Slop if imitated badly: random squiggles that are not derived from the logo; stickers on every heading; a cat/mascot without a running story; ink-on-scroll on all paragraphs; using a trial font build in production (check licence); multi-colour headlines without a reason in the words.
