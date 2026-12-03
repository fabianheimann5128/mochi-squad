# Chande Bootcamp 2026 — a design retreat told as a scrapbook of event print on a pixel-green grid
http://chandebootcamp.com/ · Kaixa (PRO) with Phap and Lumen Studio · Awwwards SOTD 30.11.2026, jury 7.57 (design 7.63 / usability 7.15 / creativity 7.94 / content 7.85), dev 7.37, Typography Honors nominee (verified on awwwards.com) · captured 03.12.2026

## The concept from top to bottom
One idea (our summary): the event's own printed matter, laid out on a forest table — tickets, stamps, flyers, posters, stickers — framed by a strict UI chrome made of coloured blocks and pixel gradients. Analogue scrapbook inside a digital grid.
The one visible variable is the **lime #68F12B pixel field**: a stepped, mosaic-like gradient (green tiles fading to cream/black) that appears at every seam between sections and doubles as the loader bar, dividers, button fills and footer. Wherever it shows, a transition is happening.
Page height 19 871 px at 1440 (≈ 22 viewports), 19 881 px on phone. 18 canvases (WebGL/2D effects), 1 video.
1. **Loader** (0–3.5 s): one thin horizontal bar mid-screen on dark green-black; logo glyph, "LOADING nn %", a lime block that grows; two more labelled slots ("Workjam", "Chill & Fun") sit to the right.
2. **Header build** (3.5–4 s): the loader bar flies to the top and becomes the header: cream logo cell, dark cells, green cell with a menu dot icon — a coloured-block nav.
3. **Hero**: left 1/2 a mosaic of 4 speaker portraits in cells with lime/green name tabs plus animated pixel-gradient tiles; right 1/2 cream panel with logo glyph, big condensed title (3 lines, 80 px caps) and a "(©26)" mark; bottom-left column: dates, place, one-line mission, small video thumbnail with "Video recap" tag.
4. **Manifesto**: on cream, a 4-line caps headline with inline pill-shaped "UI chips" (coloured outline pills with little glyphs) embedded in the text; a second short phrase sits bottom-right in parentheses.
5. **Photo wall + "06 years"**: full-height film photos (a man walking a mountain road, a ticket on a wooden rail) on the left 2/3, a dark side column with mono text and section counters on the right; lime square frames zoom out of the photo as a "lens" transition.
6. **Stripe wipe**: horizontal bands from cream through sage to dark green stack up like blinds and reveal the next photo.
7. **Workshop scene**: full-bleed photo of people crafting at a wooden table; collage pieces drop onto it one by one: a ticket ("03 days"), a stamp with a mascot, a postage-stamp photo of a lake, a "chill" sticker, a stamped photo of a group.
8. **Statement on cream**: 4+4 lines of 48 px condensed caps; words fill from light grey to black (and a few to lime) as you scroll; parenthesised words in the text are part of the typographic voice.
9. **Roles**: concentric-ring discs (lime/dark, beige/green, lime/black) roll in; a centred stack of 10 role names in condensed caps ("art director… photographer") next to a small portrait; two pill buttons.
10. **"(12) events"**: a band of alternating black/white circles on lime runs like a film strip, then a cream canvas where posters and flyers are **dealt in one by one with a real paper-curl animation** (WebGL page bend + soft shadow) until a dense scrapbook of ~15 items with stickers covers the screen. A 3D butterfly flies across the whole page from here on.
11. **Schedule**: a huge concentric lime/green/white rainbow arc rises, then a centred agenda per day (date left "02 OCT", countdown right "D-1 12–20"); activities in black caps, highlights in lime caps; photos in green-framed cards between.
12. **Night**: background switches to near-black for the farewell day; circle film-strip again; a second scrapbook of stamped photos and stickers on black.
13. **Testimonial**: big caps quote (≈ 40 px) next to a portrait on dark; a handwritten signature draws itself.
14. **Footer**: stripe wipe dark → black; huge white logo glyph (~650 px) made of quarter-circles and squares, credits in tiny caps, two CTA cells ("Become a partner", "Register…") in green; bottom-left a living pixel-gradient animation; the butterfly keeps flying around the logo.

## First 6 seconds (0.5 s per frame)
- 0.0 s: #182818-ish dark (measured 95 % of frame), empty.
- 0.5 s: one 1 px vertical lime tick at ~32 % width — the cursor of the bar.
- 1.0 s: the bar "boots": the logo glyph and lime pixel blocks appear glitch-style (scramble), short lime segments at 4 x-positions.
- 1.5 s: clean bar: logo + "CHANDE BOOTCAMP" in 2 lines left, "LOADING 33 %" label, a lime block ~120 px, labels "Workjam" and "Chill & Fun" further right in small caps.
- 2.0–3.0 s: lime block grows 52 → 79 → 93 % across its slot; text counter updates.
- 3.5 s: 100 %; the bar slides to the top edge and splits into the header cells (cream / dark / green / lime).
- 4.0 s: cream hero panel, pixel dots dissolve in on the left; title types/scrambles in: "CHANDE BOOTC…" half drawn.
- 4.5–6.0 s: hero complete; portrait cells, animated pixel-gradient tiles (green ramps changing every ~0.5 s), "(©26)".
Loader is honest (real %), ~3.5 s, and is literally the header-to-be.

## Colour
| hex | role | approx. share |
|---|---|---|
| #0F1513 | ink / dark ground (green-black) | ~35 % |
| #F4F3EB | cream paper ground | ~35 % |
| #68F12B | lime: signal, loader, pills, highlights, pixel fields | ~10 % |
| #236C3C / #245535 | forest green: nav cells, rings, frames | ~7 % |
| #1B2625 / #182220 | panel dark (side column, cells) | ~5 % |
| #E9E2C8 | beige ring/tab ink | ~2 % |
| photos & print | warm film (rust, wood, foliage), red stamp ink, yellow stickers | rest |
Along the scroll: dark (loader) → cream/dark split (hero) → dark side column with photos → cream (manifesto/roles) → cream canvas (posters) → black (night, testimonial, footer). Lime never changes; grounds alternate cream ↔ green-black roughly every 2–3 viewports.
Why it works:
- **Monochromatic green scale** from #0F1513 to #68F12B with cream as the neutral — one hue family, many values; feels like nature + screen at once.
- Lime is a **high-chroma accent at ~10 %** — loud but rationed: only on interactive bits, loader and transitions.
- Cream (warm, slightly yellow) instead of white keeps the print/paper idea and makes the film photos sit naturally.
- Red stamp ink and yellow stickers come only from the photographed print objects — complementary to green, so the collage pops without changing the UI palette.

## Typography
- **Phudu** (Google Fonts, OFL; condensed display grotesk, verified loaded 500/600/700): all headlines, uppercase. Hero H1 80 px / lh 57.6 px (0.72!) / tracking −3.2 px (−4 %) at 1440; H2 79.5 px / lh 62 px (0.78) / −3.18 px. Phone: H1 58 px / lh 42 px / −2.33 px; H2 41.6 px / 31.6 px. Body-caps 12 px / 500 / −0.24 px (desktop), 16.6 px on phone. Lines overlap almost to touching — a dense, poster-like block.
- **Geist Mono 500** (Vercel, OFL): long-form text in the dark side column and phone captions, uppercase, wide line spacing, bracket labels like "[ UI/UX design community ]".
- **Google Sans Flex 700**: loaded, minor use (not verified where).
- Inline pill glyphs inside headlines (outline capsules in orange/yellow/lime with icons) act as "type ornaments".
- Motion of type: scramble/decode on load (script named "scramble"), word-by-word fill from grey → black (some to lime) while scrolling, role list slides up line by line, handwritten signature stroke-draws.
- Headline check: the hero title has no eyebrow; the manifesto and statements **colour single words lime** and use parenthesised words as accents. The dates/place lines above the mission in the hero column are small meta info.

## Transitions between sections
1. Loader → header: bar translates to y=0 and morphs into header cells, ~0.5 s, ease cubic-bezier(.65,0,.35,1) (most used easing in CSS, 12×).
2. Hero → manifesto: pixel-gradient band rises; tiles flip from green to cream in stepped rows (~6 rows, staggered ~40 ms) — scroll-linked.
3. Manifesto → photo wall: dark ground slides over; photo is revealed inside a lime square frame that scales from 30 % to 100 % with 3 nested frames (lime/white/green) as a "zoom through" — ~0.8 viewport.
4. Photo → workshop scene: **blinds/stripe wipe** — 10–12 horizontal bands in cream → sage → forest → black stack in with ~30 ms stagger (scroll-linked).
5. Collage items: each drops in with a quick overshoot (easings cubic-bezier(.3,1.4,.5,1) / (.2,1.45,.35,1) found in CSS), ~0.35–0.45 s, staggered as you scroll.
6. Roles → events: circle film strip slides horizontally while the next block moves up.
7. Posters: each poster lands with a WebGL paper-curl (corner lifts, page bends, shadow sharpens on landing), ~0.8 s.
8. Events → schedule: concentric arc (rainbow of 5 rings) grows from bottom centre to fill the screen, then clears to cream.
9. Day 3 → night: ground cross-fades cream → black under the sticky date column.
10. Testimonial → footer: stripe wipe again (dark greens to black).
Page transitions: Barba + GSAP + Lenis are all present (gallery/about pages swap without reload — not tested).

## Animations and interaction catalogue
- **Pixel-gradient tiles** — grids of ~20 × 8 rounded squares whose colours step through a green ramp; rows shift every ~0.5 s. Recipe: a canvas or CSS grid; colour = ramp[(row + t) mod n]; update at 2–4 fps for a deliberately "stepped" digital feel.
- **Scramble-decode text** — loader labels and titles resolve from random glyphs. Recipe: per character, swap random chars for 6–10 ticks of 30 ms, then lock left-to-right.
- **Loader that becomes the header** — Recipe: render the header markup in the centre at load, animate its `top` and the progress cell width; on 100 % FLIP to final position.
- **Scrapbook drop** — stickers/stamps/photos with white deckle borders fall in, slight random rotation (−8°…+8°), overshoot ease. Recipe: absolutely positioned PNGs, IntersectionObserver per item, GSAP from {y:-40, scale:1.1, rotation:±12, opacity:0}.
- **Paper-curl posters** (WebGL module "poster") — plane geometry with a bend deformation along a diagonal, animated from curled to flat; shadow plane underneath. Recipe: Three.js PlaneGeometry 32×32 segments, vertex shader rotates vertices around a moving fold line.
- **3D butterfly** (module "koi/flyer", WebGL) — a realistic sage-green butterfly follows a path across sections, flaps, lands on the footer logo. Recipe: two textured wing planes hinged at the body, flap sin(t·12), position along a Catmull-Rom path driven by scroll + noise.
- **Glass "bubble" lens** — settings file shows a refractive bubble with dispersion following the cursor over the logo (not seen during our capture — not verified visually).
- **Word fill on scroll** — grey → black per word; selected words → lime.
- **Signature draw** — SVG path, stroke-dashoffset, ~1.2 s.
- **Circle film strip** — row of alternating black/white circles on lime translating with scroll (marquee).
- **Dev panel** — the site ships an in-page settings panel (key "H") where the designers tuned every effect; the saved values become defaults. Worth copying as a process, not as a feature.
- Hover states: 0.3 s ease colour swaps on nav cells; 0.15 s ease on small links (from measured transition counts: 0.4 s cubic-bezier ×89, 0.3 s ease ×75, 0.15 s ease ×50).

## Imagery and 3D
- Photography: real event photos, analogue/film look — warm, slightly faded, visible grain, natural light in forest and wooden halls; people candid at work.
- Print design: the event's own tickets, posters, stamps and stickers are the hero imagery — photographed or rendered with deckle edges, red stamp ink, signatures. They give texture against the flat UI.
- WebGL is used for physical behaviour of print (curl, shadow) and one living creature (butterfly), never for abstract blobs.
- Portrait cells: subjects shot against saturated colour backdrops (orange, graffiti), cropped square, with name tabs.

## Phone (390 × 844)
- Loader identical, bar full width; header becomes logo + "Hanoi 16:40 GMT+7" local clock + lime menu square.
- Hero stacks: 2 × 2 portrait grid with name tabs, then the cream title block (58 px), then a pixel-gradient band, then dark info block with video recap.
- Manifesto reflows to 5 lines; chips stay inline.
- Side mono column becomes full-width text blocks under each photo.
- Roles: discs shrink to 2 per row, labels inside the rings ("Neutral", "Technology").
- Posters/scrapbook: the collage is rebuilt as a vertical stack with overlaps, still with stickers; butterfly still flies.
- Stripe wipes and pixel fields are kept full width — they work even better vertically.

## What our studio should learn
1. Derive the whole UI from **the client's real artefacts** (here: event print). The page is the scrapbook, not a template with photos dropped in.
2. One **signature texture** (the pixel-gradient field) reused for loader, dividers, buttons, footer. Every section seam uses it — that is the "one concept carried top to bottom".
3. A monochrome hue family (5–6 values of one green) + warm cream neutral + one high-chroma accent at ≤10 %.
4. Make the loader **become** the header — no throwaway loader.
5. Condensed display caps at lh 0.72–0.78 and −4 % tracking for poster density; mono for long text in brackets for an archival voice.
6. Alternate cream and dark grounds every 2–3 viewports so the page "breathes"; switch to black for the emotional/night part.
7. Use WebGL for **physics of real objects** (paper curl, a butterfly), not for decoration.
8. Collage items drop with a springy overshoot (cubic-bezier(.3,1.4,.5,1)) and small random rotation — handmade feeling.
9. Blinds/stripe wipes built from the palette's own value ramp are a cheap, strong transition.
10. Build a tuning panel for effect parameters during development; ship only the saved values.
11. Show real people with names (portrait cells, testimonial with signature) — community sites live on faces.
12. Keep a live detail (local clock in header) to make the site feel present.
Slop if imitated badly: lime-on-everything (it works because it is ≤10 %); random stickers that are not the brand's own print; a pixel gradient that is just a CSS linear-gradient (it must be stepped tiles); an 8-second loader; collage so dense it hides the information; colouring single headline words (forbidden for us anyway).
