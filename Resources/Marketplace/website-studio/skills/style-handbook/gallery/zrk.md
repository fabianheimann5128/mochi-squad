# ZRK / Zirka — the whole site is a targeting display: you scroll through the interceptor's own HUD
https://www.zrk.technology/ · studio not verified (Webflow build) · award: not verified · captured 03.12.2026
Tech observed: Webflow + GSAP (ScrollTrigger, SplitText) + Lenis smooth scroll; 2 canvases; ~1,061 .webp references in the HTML = scroll-scrubbed **image sequences** drawn to canvas (no Three.js scene); 5 videos; page height 35,640 px at 1440 (≈40 screens), 32,916 px on phone. Easings in the code: power2.out (most), power2.inOut, power3.out/inOut, power4.inOut, expo.out.
Content note: a defence-product site (drone interceptor) using real war photography; analysed for design only.

## The concept from top to bottom
The one idea: **the visitor looks through the interceptor's sensor.** Every element is an instrument: corner brackets, crosshair cursor with live X/Y readout, Kyiv clock, monospace telemetry, scope rings, a barcode-style progress bar. The one visible variable: **the scope** — a ring/reticle in the centre whose reading changes (speed, flight time, radius, altitude, lock) while the drone rotates behind it.
1. Loader: near-black screen with viewfinder corner marks, logo top centre, "LOADING · ■ · WWW.ZRK.TECH" across the middle, "( 71% )" bottom — the orange square is the only colour.
2. Orange flash: the square grows to fill the screen, then the orange slides up and away, revealing the hero headline (orange text first, then white).
3. Hero: drone fins in hard side-light (canvas sequence), headline bottom-left 72 px, telemetry block top-left, red crosshair cursor, "X: 720 / Y: 450" bottom corners, framed HUD header.
4. Specs ×5 (pinned, ~3 screens each): label left ("Max speed"), index right ("001"…"005"), giant number centre inside a scope ring; the drone rotates/flies through the scope as the number counts up (224→340 km/h; 14→20 min with an orange arc gauge; 22→30 km radius with radar rings; 5700→6000 m as a rolling odometer drum; target tracking with a moving lock box).
5. Real FPV/thermal footage of an interception, ending in digital static noise and a block-glitch wipe to black.
6. Threat statement: centred sentence that scales up past the viewport; a small inline reticle icon in the line grows into a giant orange reticle that fills the screen.
7. Numbers: two launch counts (Middle East, then Ukraine, the second about fifty times larger, "01/02" → "02/02") in orange, slot-machine digit roll.
8. System anatomy: a one-line claim about combat experience pinned top-left while the camera (image sequence) travels down the drone: sensor dome, electronics, motors, full vehicle; small bordered spec cards bottom-left cross-fade per part.
9. Archive 01–05: left column giant ghost index "01" + title + mono caption; right a large photo in orange duotone with a cluster of white crosshairs, date/time/product stamp; next card replaces it.
10. Cost comparison: "Fight efficiently…" headline; bar list (own product orange $5K vs $100K/$500K/$1M+ grey barcode bars) and an orange thermal silhouette of the target.
11. Big statement centred with a small image that grows to full-bleed (zoom-through) into an orange-graded render; two huge stats appear on the orange gradient.
12. System grid: dark night scene of the ground station, 6 numbered feature tabs along the bottom, green screen glows.
13. Finale: a closing line about the next generation centred, scrolling telemetry columns left/right, orange-lit hangar, logo burst animation over the headline.

## First 6 seconds (frame by frame, 0.5 s per frame)
- 0.0–1.0 s: #050505, "LOADING" and URL in 9 px mono, 6×6 px orange square centred, "( 0% )".
- 1.5–2.0 s: corner viewfinder marks + logo fade in (bg lifts to #131313 with film grain).
- 2.5 s: labels spread outward (LOADING moves left to x≈320, URL to x≈1110) — the line "opens".
- 3.0 s: percentage at 71 %.
- 3.5 s: orange square scaled to ~180 px; 4.0 s ~420×330 px (non-uniform scale, wider than tall); 4.5 s full screen #FC4F00.
- 5.0 s: orange panel lifts to the top 30 % (slides up, power4.inOut est. 0.8 s); hero headline appears below in orange, words split with gaps (SplitText reveal in progress).
- 5.5 s: hero settled: drone film, white headline, HUD header. Total intro ≈5.5 s.

## Colour
| hex | role | share |
|---|---|---|
| #050505 / #0D0D0D / #131313 | grounds (with grain noise) | ~65 % |
| #DDDDDD / #F5F5F5 | type, numbers, rings | ~8 % |
| #FC4F00 (measured #F55112 on screen) | signal orange: progress, gauges, CTA border, own-product row, duotone photos, reticle | ~10 % overall, up to 80 % in archive/orange-render sections |
| greys of the renders (#1a1a1a–#9a9a9a) | drone imagery, monochrome | ~15 % |
| #4D65FF | tiny blue cursor dot (one-off accent) | <0.1 % |
| night greens (screen glows) | system scene only | <1 % |
- Scheme: **achromatic + one hot accent** (complementary to nothing — orange on neutral reads as "warning/signal", the colour of tracer, thermal, hazard). The orange is used semantically: anything orange = active, own, targeted, progress.
- Along the scroll the orange **grows**: 6 px square (loader) → thin progress bars and arc gauges (specs) → full reticle → duotone photos (archive) → full-screen orange gradient render → orange-lit finale. Colour as a dramatic arc: signal → threat → fire.
- Duotone discipline: real photos are mapped to black→orange (no other hues), so documentary images join the palette instead of breaking it.
- Value contrast: type #DDD on #0D0D0D ≈ 14:1; orange on black ≈ 6:1, fine for large numerals.

## Typography
- **Inter Display** 500 (neo-grotesque display cut of Inter, SIL OFL licence, free) for all headlines/numbers — set very tight: 72 px / 63 px leading (0.88) / −3.6 px (−0.05 em) at 1440 for the hero; 48 px / 0.9 / −0.04 em for section lines; 32 px / 0.9 / −0.03 em for sub-headlines; spec numerals ~190 px.
- **Geist Mono** 400 (Vercel, SIL OFL) for all micro-copy: 10 px / 13 px caps, used for telemetry, captions, nav, labels.
- Phone: hero 40 px / 35 px / −1.12 px; sections 32 px / −2.1 px; mono stays 10 px.
- Pairing logic: tight, warm display grotesk = the human statement; mono caps = the machine. Every screen contains both voices.
- How type moves: SplitText word/char reveals (power2.out); scroll-scrubbed word lightness (words go grey→white as you scroll — seen in "…can fight back" and "written by the"); odometer digit drums for numbers; whole headline scaling past the viewport (statement section); faded ghost indices "01" in #2a2a2a at ~160 px.
- **Headline check:** the hero has a small boxed tag "PRODUCT | ZIRKA" directly above the headline, a label line that carries the product name. The threat headline places an orange reticle icon between two words (a glyph inside a headline). The cost row "Interceptor Zirka $5K" in orange is a data row, not a headline. The grey-to-white word scrub is a temporary reveal state, not a permanent style switch.

## Transitions between sections
1. Loader → hero: orange square grows (scale, ~1.5 s, power3.inOut), fills screen, then lifts like a shutter (~0.8 s) revealing the hero; triggered by preload complete.
2. Hero → specs: headline fades and drifts up (~0.4 s, scroll-scrubbed), the sequence darkens to black, a single red crosshair remains, then the scope ring and number fade up — "the screen goes into targeting mode". Scrubbed, ~1 screen.
3. Spec → spec: label/number cross-fade to grey (opacity ~0.4) then new values count in; index 001→002; the drone keeps flying (one continuous image sequence across all five specs, so the object never cuts).
4. Specs → FPV footage: hard cut to washed-out real camera feed, then **digital static** (1–2 frames of RGB noise), then thermal grey footage, then **block glitch** (rectangular chunks drop to black) — a "signal lost" transition.
5. Threat statement: text scales ~1.5–3× beyond the edges while its inline reticle scales up and takes over the screen (zoom-through, scrubbed ~2 screens) → becomes the background of the numbers section.
6. Numbers → system: number scrolls up normally; the system image sequence rises from the bottom.
7. Archive cards: card N fades to ~30 % (title, photo, text dim together) while card N+1 fades in from below; pinned with the left index changing 01→05.
8. Cost → statement: grid scrolls up; centred statement with a 110 px image tile below it that scales to full-bleed (scale 1→~8, scrubbed), becoming the orange render background.
9. Render → system scene: orange section slides up as a hard edge revealing the dark scene underneath (sticky layer below).
10. Finale: logo starburst animates in over the headline (radial strokes expanding).
Header progress bar runs across all of it: barcode of ~250 vertical 1 px ticks; ticks turn orange left→right with scroll progress; a small "scan" bright patch flickers inside.

## Animations and interaction catalogue
1. **Scroll-scrubbed image sequence** (drone rotation/fly-through) — trigger: scroll; ~150–250 frames per shot. Recipe: preload WebP frames (1440 px, ~40–80 KB each), draw `frames[Math.round(p*(n-1))]` to a full-screen canvas in a ScrollTrigger `onUpdate` with `scrub:0.5`; pin the section for 250–300vh.
2. **Scope HUD** — SVG ring with 120 tick marks, crosshair lines, label chip "SPEC: 02 | FLIGHT TIME". Recipe: one SVG, `stroke-dasharray` for ticks; orange arc gauge = second circle with `stroke-dashoffset` tied to the counted value.
3. **Counting numerals** — 224→340 scrubbed with the sequence. Recipe: gsap tween `{val}` with `snap:1`, `onUpdate` writes textContent; use tabular figures (`font-variant-numeric: tabular-nums`) so width doesn't jitter.
4. **Odometer drum** (altitude) — the numbers above/below the current value visible in #333 inside the ring, sliding vertically. Recipe: a column of stacked values in an overflow-hidden ring mask, translateY by value×lineHeight.
5. **Lock box** — four orange corner brackets that travel and snap onto the target, with small triangle markers. Recipe: absolute div with 4 pseudo-element corners; animate x/y/size along keyframes tied to scroll.
6. **Crosshair cursor + coordinate readout** — red "+" follows the mouse (lerp 0.15), corners show "X: 720 / Y: 450" live. Recipe: rAF loop, `transform: translate3d`, readout updated at 30 fps.
7. **Live clock** "KYIV, 11:35:17" in the header — Intl.DateTimeFormat with timeZone, 1 s interval.
8. **Barcode scroll progress** — 1 px ticks every 3 px; ticks before progress = orange; occasional brightness flicker. Recipe: CSS `repeating-linear-gradient` for ticks + an orange layer clipped to `width: progress%`, plus a 40 px bright segment with random jitter.
9. **Telemetry text** — mono blocks ("TARGET ACQUIRED … STATUS: NOMINAL") typed/scrambled in. Recipe: char scramble (random glyphs resolving L→R over 0.6 s).
10. **Word-lightness scrub** — SplitText words, opacity 0.25→1 staggered across scroll (scrub).
11. **Orange duotone + crosshair grid** for documentary photos — CSS: grayscale image under an orange `mix-blend-mode: multiply`/`screen` pair, or pre-graded; 3×3 white "+" cluster as overlay.
12. **Signal-loss glitch** — 2 frames of noise texture + rectangular block mask to black. Recipe: canvas noise for 80 ms, then 6–10 `clip-path` rectangles stepping out (steps(4)).
13. **Film grain** everywhere — fixed full-screen noise PNG at ~4 % opacity, animated position (steps) for life.
14. **CTA "CONTACT US"** — orange text, thin orange bordered box with corner brackets; hover fills (0.35 s ease, matches measured transition).

## Imagery and 3D
- Drone: CG renders delivered as image sequences — matte black/graphite materials with visible surface grain, lit by a **single hard key** (strong side light raking across fins, big soft highlight bands on the fuselage), deep falloff to black, shallow depth of field and motion blur on propellers. Camera language: extreme close-ups, slow orbits, fly-bys through the scope.
- Late section: same model graded into a warm orange-to-black gradient environment (sunset/fire feeling).
- Documentary: real photos (strike aftermath, factory, ground crews) and FPV/thermal video, all forced into the orange duotone or monochrome thermal — consistent grade over mixed sources.
- System scene: night exterior, cold blue key from above (spotlight cone), tiny green screen glows — the only scene with a second hue.
- Everything framed by HUD chrome: corner brackets 16 px from edges, 1 px #333 rules, consistent 16 px margins.

## Phone (390 × 844)
- Header collapses to logo + short barcode progress + CONTACT US; nav links and clock hidden.
- Hero: headline 40 px bottom-left, eyebrow tag remains, telemetry block top-left, X/Y readouts stay.
- Specs restacked vertically: label top-centre ("Max speed"), scope + number centre, index "001" bottom-centre — a vertical instrument instead of a horizontal one. Same scrubbed sequence (portrait crops) and counters.
- Odometer, lock box and rings all preserved at ~280 px diameter.
- Page still ~33,000 px: nothing removed, only re-flowed.

## What our studio should learn
1. **Pick a metaphor that becomes the UI.** Here: a targeting display. Every component (nav, progress, cursor, captions) is an instrument of that world. Decide the metaphor before any layout.
2. **One accent colour with a meaning.** Achromatic site + one hot accent that always means the same thing (active/own/progress). Let its area grow along the page as the story's tension curve.
3. **Duotone all documentary images** into the palette so mixed-quality sources look like one film.
4. **Display + mono pairing.** A tight display grotesk (−0.04 to −0.05 em, leading 0.88–0.9) for human statements, a 10 px mono for machine data. Both free (Inter Display, Geist Mono).
5. **Giant numbers with instruments.** A single 150–190 px number inside a drawn gauge, counted by scroll, is more memorable than a stats row.
6. **One continuous object across sections.** The drone image sequence runs through five specs without a cut; content changes around a constant hero object.
7. **Image sequences over WebGL** when the asset is pre-rendered: cinematic lighting at 60 fps, cheap on devices; budget ~10–15 MB per pinned shot, lazy-load the next shot.
8. **Transitions in the metaphor's language:** signal loss, lock-on, scope zoom — not generic fades.
9. **Living chrome:** clock, coordinates, barcode progress, grain — small, low-contrast, constantly alive; it makes a dark page feel powered-on.
10. **Phone = re-composed instrument**, not a shrunk desktop: rotate the layout axis (label top, dial centre, index bottom).
11. **Pin + scrub with restraint:** each pinned chapter ~250–300vh; release to normal scroll between chapters so the site breathes.
12. **Ghost indices** (huge #2a2a2a numbers) give chapter structure without headings or eyebrows.
**Slop if imitated badly:** "HUD" stickers and fake telemetry on a site whose subject has nothing to do with sensors (metaphor must come from the product); orange used decoratively everywhere from the start (no arc); a 40-screen scroll without enough content per chapter; image sequences that stutter because frames aren't preloaded; eyebrow tags and icons inside every headline by reflex; grain/glitch at high opacity making text unreadable; copying their reticle, logo burst or wording.
