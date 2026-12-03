# Access to Opportunity (Walton Family Foundation × Gallup) — scattered photo "seeds" take root and grow into full-bleed landscapes
https://opportunity.waltonfamilyfoundation.org/ · studio: not named on page (unverified) · award: not verified · captured 03.12.2026 · second study: [where-opportunity-takes-root.md](where-opportunity-takes-root.md)
Stack seen: Next.js (Turbopack chunks), Lenis smooth scroll, 15 canvas elements, 0 video tags, Tailwind-style tokens. Page height 39 324 px at 1440×900 (≈44 screens), 35 583 px at 390×844.

## The concept from top to bottom
The one idea: the headline metaphor "opportunity takes root" is made literal. Small photos are scattered across a pale cream field like seeds; at each data point one of them grows (scales from ~120 px to full-bleed) and becomes the landscape the statistic lives in. Then the landscape shrinks back into a frame and the cream field returns: seed → tree → seed again.
The one visible variable: **image scale** (thumbnail ↔ full-bleed). Secondary variable: background temperature (white-cream #FFFCF7 → warm sand #F7EFE4 → near-black #171310).
Journey (desktop, 1440×900):
1. Loader: logo lockup centred on cream, small gold spinner at y≈790. Nothing else.
2. Hero: 4-line compressed uppercase serif headline fills the column (212 px); a cluster of ~8 photos of different sizes (60–240 px) flies in and overlaps the letters, central large photo (~240×200) covering the middle of line 2.
3. On first scroll the photos scatter outward and vanish, headline stands alone, then slides up and greys out; a 1 px vertical line with a dot draws downward from the headline (a "root" growing).
4. Chapter [01]: short serif statement centred, intro paragraph; photos drift past on parallax layers at different speeds (some flat colour chips 12–20 px in gold/green/blue — "pixel seeds").
5. Transition text: one small sentence alone in the middle of a cream screen ("so we asked the question"), a handful of photo-seeds rising from below.
6. Chapter [02] question: centred 2-line serif question; ~15 thumbnails orbit it in a loose ring and slowly drift (ambient float). Background warms to #F7EFE4.
7. A sentence with an inline pill (partner logo in a black capsule + "+" button) reveals word by word from grey to black.
8. One thumbnail (forest) detaches from the scatter, grows in the centre: 190×220 → 380×260 → 1440×900 full-bleed over ~4 wheel steps.
9. Full-bleed forest: a lime dot appears, an arc sweeps around it, dot becomes a pill label "67 %"; big stat bottom-left in lime sans; chapter pill "02/08 FULL REPORT" bottom centre.
10. Next stat: the next full-bleed photo (misty brown valley) wipes up from the bottom edge over the forest (hard horizontal edge, no fade), carrying a small box diagram (dashed vs solid boxes with lime value pills).
11. Third full-bleed (watering can in garden): radial "network" — 10 nodes on lines draw out from a central "7 in 10" pill, 7 filled white, 3 hollow.
12. Exit: the full-bleed image shrinks inward to a framed rectangle with cream margin, then a cream rectangle grows from the centre and swallows it → "Let's go deeper…" on blank cream.
13. Chapter [03]: portrait-format photo (300×450) sits centre, stat text to the side; circle/semicircle diagram drawn over the photo; the next photo replaces it by a wipe inside the same frame (frame stays, content changes).
14. Chapter [04]: list of three stats ("1 in 3", "about 1 in 3"), thumbnails float around again.
15. Chapters [05]–[07] (education, environment, home region) repeat a rhythm: left-aligned serif H2 + paragraph → square photo cards (~380×380) staggered left/right on scroll with stat + diagram printed onto each card → a near-black panel (#171310) slides up as a "program" sheet with a 3-item list and a vertical film-strip of photos scrolling faster than the text.
16. Chapter [08] "meeting the moment": summary text, photos float.
17. Finale: a quotation in the hero's compressed caps serif (~60 px), line by line, with a black-and-white archival photo beside it — the typography of the hero returns to close the loop.
18. Footer #050505: "Explore related content", three report cards with thumbnails.

## First 6 seconds
- 0.0–1.0 s: cream #FFFCF7 screen, full logo lockup centred (≈270 px wide, three coloured bars gold/green/blue under it), 40 px gold spinner bottom centre.
- ~1.5 s: lockup fades/shrinks; the word marks dissolve and only the "W" monogram with three dots remains, travelling up to the top-centre position (≈ y 15) — the loader logo becomes the nav logo.
- ~2.5 s: headline lines rise from a mask one by one, first line visible partially cut (letters clipped at baseline = masked slide-up), still grey (~40 % opacity) then darkening to #12110E.
- ~3.2 s: all four lines in; last line "ROOT" still grey → fades to black ~300 ms later (stagger ≈ 120 ms per line).
- ~3.6 s: photo cluster pops in: centre photo first, then satellites, each scaling from ~0.8 to 1 with a soft overshoot (fits the CSS token cubic-bezier(.34,1.56,.64,1) used 14× in the stylesheet).
- 4–6 s: static; the cluster idles. Menu button (circle) top-right appears at 0 s already.
- Phone: identical sequence, black screen for the first frame (~0.5 s) before cream appears.

## Colour
Palette (from CSS tokens + pixel samples):
| hex | role | share |
|---|---|---|
| #FFFCF7 / #FBF8F3 | main cream ground (never pure white) | ~45 % |
| #F7EFE4 / #FBF3E6 | warmed "sand" ground in question/transition chapters | ~10 % |
| #12110E | foreground ink (warm near-black) | text only |
| #171310 → #1B1714 | dark program panels | ~10 % |
| #050505 | footer | ~4 % |
| #E7E72B | lime highlight: stat numbers, value pills, dots | <1 % but every stat |
| #D69B3E, #5F8763, #337C83, #5A7580 | gold/green/teal/blue colour chips among the photos (logo bar colours, desaturated) | <1 % |
| photography | greens, browns, sky blues | ~30 % |
How colour changes along the scroll: cream → sand (when a question is asked) → full-colour photo (when the answer comes) → cream ("deeper") → near-black (what the foundation does) → cream → black footer. Dark is reserved for the institution's own programmes; the people's answers live in photos.
Why it works: the ground is a warm off-white (hue ~40°, chroma very low) so the photographs' greens and browns sit in an analogous warm family; the single accent is a high-chroma yellow-green (lime) that is the complement of nothing on the page except the photos' foliage, which it harmonises with (analogous to the greens) yet out-lightens (L* ≈ 90) — it reads as "highlighter" on top of photos. Accent is <1 % of area: the 60-30-10 rule taken to extreme (≈60 ground / 35 image / 1 accent). Brand colours appear only as tiny chips (seed confetti), never as big fields.

## Typography
- **SerrifCompressed** (display, compressed transitional/modern serif, uppercase; roman + italic) — hero 212.4 px at 1440 / 59.1 px at 390, line-height 0.90 (191.2 px), tracking −1.8 % (−3.8 px). Foundry not stated in source; name suggests the "Serrif" family (VJ-Type, commercial) — unverified.
- **Serrif** (text serif, regular + italic) — H2 39.5 px / lh 1.2 / −0.79 px at 1440, 32 px at 390; body statements 21.9 px / lh 35 px. Used for all running prose.
- **Mona Sans** (GitHub, variable 200–900, SIL OFL) — the statistics ("67 % of Americans") 47 px / lh 1.0 / −0.96 px, lime on photos; also UI caps (MENU, FULL REPORT, chapter numbers) ~11–12 px uppercase, tracked +5 %.
- Pairing logic: serif = the human voice/story, sans = the data. Two families, one weight each (400) — hierarchy comes from size and colour only.
- Observed headline treatment: the second hero line is set in the italic cut, and in stats/questions one word ("of", "in", "opportunity") switches to italic. (not for us: owner's rule)
- Section numbers in brackets "[02]" above chapter questions, 11 px.
- Type motion: lines rise out of a baseline mask with stagger; paragraphs reveal word-by-word from #AAA to ink as they enter (scroll-linked "read-along" colour fill); greyed text leaving the viewport upward.

## Transitions between sections
1. Loader → hero: logo morphs to monogram and docks at top (~800 ms, ease-out), headline masked rise (stagger 120 ms).
2. Hero → chapter 1: photo cluster scatters outward radially (~600 ms, scroll-triggered at ~5 % of hero), headline slides up 1:1 with scroll and fades to 40 %; a 1 px line draws down 140 px (scroll-scrubbed).
3. Text → full-bleed: "seed grows" — thumbnail scales from ~13 % to 100 % of viewport, scroll-scrubbed across ~1.5 screens of scroll, sticky (pinned) while growing; neighbouring thumbnails slide out of the way.
4. Full-bleed → full-bleed: next image slides up from below as a hard-edged panel (like stacked cards, sticky stacking), 1:1 with scroll (~1 screen).
5. Full-bleed → cream: image contracts to an inset frame (margin grows 0 → ~40 px), then a cream rectangle scales up from centre (≈200×100 → full) over ~1 screen of scroll. The site's chapter break.
6. Cream → dark programme panel: a #171310 panel with 20 px inset margins rises from bottom, then its margins expand to 0 (sheet becomes the page), ~1 screen.
7. Dark → cream: same sheet slides up and out, leaving cream with a heading masked-rising.
8. Into footer: footer is revealed underneath (page content slides up over a fixed black footer — "curtain" reveal).
Easing tokens in CSS: 0.5 s cubic-bezier(.4,0,.2,1) (37 uses, UI), 0.3 s cubic-bezier(.34,1.56,.64,1) (overshoot pops), 0.8 s cubic-bezier(0,0,.2,1). Scroll-scrubbed motion is smoothed by Lenis (inertia ≈ 0.1 lerp, estimate).

## Animations and interaction catalogue
1. **Seed scatter (ambient)** — thumbnails float with slow independent drift (±8 px, 4–7 s loops) and different parallax speeds (0.6–1.4×). Recipe: absolutely positioned images, each with a data-speed; on Lenis scroll set translateY = scroll × (speed−1); add a CSS keyframe float with random duration/delay.
2. **Seed grows to landscape** — pin a section 250 vh tall; inside, one image; map progress 0→1 to width/height from its scatter rect to 100 vw/100 vh (use FLIP: measure both rects, animate a transform scale + clip-path inset to avoid layout). Ease progress with smoothstep.
3. **Stat ring** — lime dot appears (scale 0→1, overshoot), then SVG circle stroke-dashoffset draws from 0 to the percentage (67 % of circumference), a white knob rides the end; the dot morphs into a pill with the number (width tween). Duration ~1.2 s, triggered when the stat enters 50 % viewport.
4. **Network diagram** ("7 in 10") — 10 SVG lines from centre with stroke draw 300 ms each, stagger 60 ms; nodes filled for the "yes" share, hollow for the rest. Data = drawing.
5. **Box diagram** — dashed vs solid rectangles compare two groups; pills slide in from the box edge.
6. **Word-by-word ink fill** — split paragraph into words; colour each from grey 30 % to ink as scroll progress passes its index. Scroll-scrubbed, not timed.
7. **Inline partner pill** — black capsule with logo + "+" circle in the running sentence; on hover expands to show info (unverified: hover not tested).
8. **Chapter HUD** — bottom-centre pill "02 / 08 · FULL REPORT ↗" updates the chapter number; right edge a vertical progress rail (12 dots) with a ToC button. Fixed, 0.3 s colour swap when over dark/photo (pill turns translucent white).
9. **Photo-card stagger** — square cards alternate left/right, scroll in at 1.2× speed relative to text so they overtake headings; diagram inside the card draws when the card is centred.
10. **Programme film-strip** — inside the dark panel the photo column scrolls ~1.6× faster than the text column (counter-parallax), so the text appears pinned while images stream past.
11. **Menu button** — circular 44 px button; "MENU" label appears beside it after the hero (text slide-in).
12. **Share** button top-left only on photo sections.

## Imagery and 3D
- No 3D. Documentary photography: natural light, overcast or golden hour, real people outdoors/at work (cyclist in orchard, gardener, schoolchildren, fishermen), landscapes (forest, river delta aerials, fish shoals).
- Grade: muted, slightly lifted blacks, desaturated greens, warm mids — matches the cream ground so photos never look "stock-bright". Lime overlays are the only saturated element.
- Staging: three scales of the same material — confetti (60–120 px), cards (300–400 px), full-bleed. The grid is never a regular gallery; the scatter is deliberately uneven but leaves the centre column for text.
- 15 canvases measured: likely used to draw the images/diagrams (possibly for the grow/clip effect); exact use unverified.

## Phone (390×844)
- Same story, same order; hero headline 59 px, still 4 lines; photo cluster scaled down, overlaps letters the same way.
- Seed-grow goes to full portrait screen (390×844); the forest crop recentres.
- Stats move to bottom-centre, centred alignment instead of left; diagrams placed in the upper half so they don't collide with the text.
- Chapter HUD pill stays bottom-centre (02/08 FULL REPORT), right rail hidden.
- The "deeper" transition becomes a thin-outlined portrait rectangle (1 px ink stroke) that empties to cream — even more literal "window".
- Body serif increases relatively (16–18 px, centred, lh 1.6). No horizontal scroll observed.

## What our studio should learn
1. Turn the headline metaphor into the scroll mechanic. One verb ("takes root") → one visual behaviour (small thing grows). Write the verb first, then design the motion.
2. Pick ONE visible variable and push it through every section (here: image scale). Everything else stays calm.
3. Never pure white: use a warm off-white (#FFFCF7-ish) and let it warm further (#F7EFE4) in reflective moments; this alone kills the "template" look.
4. One accent, <1 % of area, reserved for one meaning (here: the data). If the accent appears on a button it loses its meaning.
5. Two families, one weight each; let serif = voice, sans = numbers. Size and colour do the hierarchy.
6. Display type set tight: line-height 0.9, tracking −1.8 %, uppercase compressed — big enough (≈15 vw) to be an image, not a heading.
7. Data as drawing: every number gets its own small SVG diagram (ring, network, boxes) drawn on scroll; no generic bar charts.
8. Three scales of the same photos (confetti / card / full-bleed) create rhythm without new assets.
9. Build chapter breaks as spatial moves (shrink to frame → cream grows from centre), not fades.
10. A fixed chapter HUD (03/08) gives a long scroll a sense of progress; worth more than a sticky nav.
11. Dark panels reserved for a different "speaker" (the institution) — colour change = change of voice.
12. Read-along word fill keeps long text from feeling like a wall.
Slop if imitated badly: random floating stock thumbnails with no reason to exist (the scatter only works because the seed later grows); lime on everything; Lenis smoothing slapped on a normal page; pinned sections that hijack 300 vh for one sentence; italic-one-word headlines (and owner's rule forbids it anyway); copying the "takes root" root-line without a metaphor of our own.

## Build notes and what could not be verified
- Scroll budget (estimate from 160-step capture, ~245 px per step): hero ≈ 2 screens, each seed-grow ≈ 1.5 screens, each full-bleed stat ≈ 1.2 screens, each dark programme panel ≈ 2.5 screens.
- Rhythm per chapter: question (cream, quiet) → answer (photo, loud) → explanation (cream) → institution (dark). Repeat 4×, then the quote returns to hero typography.
- Spacing: centred text column ≈ 420–480 px wide for statements; left-aligned chapter heads start at x≈14 px with H2 at 39 px; generous empty cream (60–70 % of a screen often empty).
- Fixed UI is minimal: logo top-centre, menu top-right, chapter pill bottom-centre, progress rail right — four anchors, nothing else.
- Not verified: studio name, award status, what the 15 canvases render, hover states of the partner pill, the ToC overlay, behaviour with reduced-motion.
- Fonts: family names read from computed styles; foundry/licence of Serrif / SerrifCompressed not confirmed.
- No cookie banner appeared in the captures.
