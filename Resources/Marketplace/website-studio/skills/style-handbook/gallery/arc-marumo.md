# Arc's Portfolio — a late-night CRT TV playing a shelf of VHS tapes
https://www.arcmarumo.com/ · Arc Marumo (solo designer-developer; Next.js + React + Three.js) · Awwwards SOTD 29.11.2026, 7.26/10 (Design 7.3, Usability 7.06, Creativity 7.59, Content 7.0; Dev Award 7.63, Animations 8.40; users 8.60) — verified on awwwards.com/sites/arcs-portfolio · captured 03.12.2026 (home 1440×900 80 steps, 390×844 40 steps; /profile 1440×900 20 steps)

## The concept from top to bottom
One idea: **the whole viewport is an old CRT television; every project is a VHS tape you flip through on a rental-shop carousel.** There is no page to scroll (document height = 900 px = viewport). The wheel does not move the page, it **rotates the tape carousel**. The one visible variable is **which tape is "inserted"**: the centred tape is in full colour with the cassette peeking out of the sleeve; all others are grey, translucent and tilted away.
1. **Power-on / loading:** dim CRT glass with curved corners, light reflection of a window on the glass, a tick-ruler progress bar "LOADING 0 → 100".
2. **Channel tuned:** UI fades in like an on-screen display (OSD): rainbow-striped logo top centre (retro TV-brand), running timecode "00:00:01", clock with time zone, "B&W [OFF]" toggle, "SOURCE: MAC" — all in monospace caps, exactly like a VCR menu.
3. **Tape shelf:** 6 VHS sleeves on an arc (fan of ±30°), each a project with its own poster typography and one hue (red, yellow, violet-blue, olive, grey, coral).
4. **Flip:** each wheel notch rotates the arc one slot; during motion all sleeves desaturate to grey (≈ grayscale .85, opacity ~60 %), the newly centred one snaps back to colour and lifts its cassette out by ~40 px. Caption below swaps: project name, one-line description, discipline tags.
5. Infinite loop — after tape 6 comes tape 1 again; 80 scroll steps cycled the shelf ~6 times.
6. **Profile page (/profile):** one tape (the designer's own) spins in 3D in the middle of the screen, showing its back cover ("Now Playing", screenshots, barcode). Bio, clients, awards, history and social links are laid out around it and **wrap vertically in an endless loop** behind/in front of the spinning tape (text passes behind the box = real depth).
7. Other route: /news-watch (not captured). Route changes are styled as **channel switches** (CSS keyframes named channel-snow, channel-blue, nf-tear, nf-jolt, nf-static-flare, nf-bars-in — read from the stylesheet, not seen live).

## First 6 seconds (frames every 0.5 s, 1440×900)
- 0.0 s: CRT bezel already drawn: dark glass #131313-ish, rounded "tube" rectangle (radius ~60 px) inside black #050505 surround, soft top highlight, faint diagonal window reflection (a pre-rendered "tv-glass" WebP overlay). Bottom: "LOADING" left, number right, a ruler of ~200 dashes.
- 0.5 s: same; horizontal **roll bar** (lighter band) crawls down the glass (CSS crt-roll, 7 s linear loop) — the TV is alive even while loading.
- 1.0–1.5 s: dashes convert to tall ticks left→right (0 → 76 → 98). Feels like a VU meter, not a spinner.
- 2.0 s: 100 %, ruler fades.
- 2.5 s: empty glass, a thin horizontal line flashes in the top centre (CRT "warm-up" line).
- 3.0 s: OSD appears: logo, timecode, nav, footer data, caption — opacity in, no movement.
- 3.5 s: tape carousel fades in already in place, central tape in colour, cassette lifted. 
- 4–6 s: idle — timecode counts up each second; grain shifts every 0.9 s (steps), screen flicker 0.12 s steps.
Phone variant: the centre tape *rises* from below the caption (≈ +300 px → 0, ~1 s, strong ease-out `cubic-bezier(.16,1,.3,1)`), then the cassette slides out of the sleeve.

## Colour
From the stylesheet (counts) and frame sampling:
| Hex | Role | Area share (est.) |
|---|---|---|
| #050505 / #000 | room around the TV (bezel shadow) | ~15 % |
| #111 / #131313 | CRT glass (base bg) | ~60 % |
| #FFF + #FFF9 / #FFFC | OSD text, at 100/60/80 % alpha | ~3 % |
| per-tape hue: blood red ~#C0141E, mustard ~#C8B43A, violet-blue ~#3A2FB0, olive-khaki, coral ~#FF3131 | poster art on sleeves | ~20 % (only one at full chroma at a time) |
| #C000C0 / #00C0C0 / #0000C0 | SMPTE colour-bar values, used for channel-switch screens | transient |
| #F6F5EE / #FCF8EF | warm paper white (probably for print/profile details; not seen dominant) | <1 % |
- **Why it works:** a near-neutral charcoal field with a *single* saturated hue at a time — the selected tape. Saturation is used as a **selection state**: grey = not chosen, colour = chosen. This is the colour equivalent of focus.
- Each project owns one hue (complementary or triadic neighbours on the wheel: red / yellow / blue / violet), so rotating the carousel is also a colour-change event without ever touching the background.
- Logo stripes (green-yellow-orange-red-violet gradient band) are the only permanent colour: a nod to 1980s electronics branding, small enough (~60×20 px) to stay an accent.
- Glass is never pure black: #111–#131313 plus grain, reflection and vignette → depth and "material".
- "B&W [OFF]" toggle turns the whole site greyscale (CSS `grayscale()` used 8×) — the colour concept becomes a user control.

## Typography
- **PP Neue Montreal Mono, Medium 500** (Pangram Pangram Foundry, commercial licence): all UI and captions, UPPERCASE, 13.7 px at 1440 (13 px at 390), line height 0.8 on h1 (10.99 px — tight, label-like), tracking −0.48 px; body caption 16 px caps. Monospace = machine/OSD voice.
- **PP NeueBit Bold 700** (Pangram Pangram, bitmap/pixel display face): loaded for pixel-style numerals/labels (timecode/loader — likely; not isolated).
- **Poster typography lives inside the imagery**: each sleeve has its own display face (condensed Didone, wide serif, stencil-ish) as part of the texture — this gives typographic variety without loading 6 web fonts.
- Profile bio: a narrow transitional/Didone-style serif, ~28 px, set centred, tight leading (~1.0) — family not identified (not in loaded font list; may be rendered in the WebGL texture or a system serif — unverified).
- Type movement: none on the home (OSD is static, only values change). On /profile the text blocks loop vertically around the 3D tape.
- Hierarchy: project name in grey caps, one-line description in white caps, discipline tags in grey caps with "•" separator — three lines, same size, hierarchy only by brightness.

## Transitions between sections (states)
1. **Loading → OSD:** loader fades (~0.3 s), 0.5 s empty glass with warm-up line, OSD fades in (~0.6 s ease).
2. **Tape to tape (wheel/drag):** carousel rotation ~0.9 s `cubic-bezier(.16,1,.3,1)` (expo-out, 14 elements carry it). During rotation: all sleeves grey. Settle: centre sleeve colour returns + cassette slides out (`sleeve-in`: 0.9 s, delay 0.15 s, from opacity 0 / translateY 6 %).
3. **Caption swap:** old caption `swap-out` 0.42 s `cubic-bezier(.7,0,.84,0)` (expo-in, upward), new `swap-in` 0.8 s expo-out from translateY 100 % (masked line reveal).
4. **Page change (channel switch):** snow for 6 × 0.15 s steps, then blue screen for `--channel-ms`, then colour bars slide in (1.4 s expo-out), plus tear/jolt glitches 0.3 s step-end. (From CSS; not observed live.)
5. **Profile:** tape box rotates continuously on Y; content columns scroll in an infinite vertical loop.

## Animations and interaction catalogue
- **CRT glass overlay** — fixed full-screen image of glass reflection + inner shadow + rounded mask; recipe: a `::after` with a pre-rendered reflection WebP at 15 % opacity, `border-radius: 4vw` mask, inset box-shadow 0 0 120px #000.
- **Roll bar** — a 20 vh gradient band translating 0 → 128 % height, 7 s linear infinite, opacity 4 %.
- **Flicker + grain** — 0.12 s `steps(2)` opacity flicker 0.97↔1; grain PNG jumping position on `steps` every 0.9 s.
- **Tick-ruler loader** — 200 inline dashes, each switches to a tall tick as progress passes its index; number counts 0–100.
- **Live timecode** — HH:MM:SS from page load, updated every second; local clock with zone label in footer. Cheap, makes it feel "broadcast".
- **3D tape carousel** — Three.js: 6 textured box meshes on a circle of radius R, camera inside looking out; wheel delta accumulates into a target angle snapped to 60°; lerp current → target. Shader uniform `uSelected` mixes each tape between greyscale and colour by its angular distance to centre.
- **Cassette pull-out** — the cassette is a separate mesh/sprite behind the sleeve, translates up ~12 % of sleeve height when selected.
- **[PLAY TAPE] hover label** — mono label at cursor/centre on hover; click opens project (not tested).
- **Hover on nav** — `channel-hover`: 0.36 s step-end flicker (steps, not easing — like a cheap OSD).
- **B&W toggle** — `filter: grayscale(1)` on root.
- **Profile tape spin + looping columns** — Y-rotation of box; text columns duplicated and translated with modulo for infinite scroll; z-order switches when they pass behind the box.

## Imagery and 3D
- 2 canvases (Three.js). Sleeves are photographed/designed poster textures with heavy wear (torn edges, white scratches, scuffed corners) — physicality sells the 3D.
- Lighting: soft top key, strong falloff to the sides; non-selected tapes darkened and lowered in contrast, giving depth-of-field without blur.
- The TV glass reflection and vignette are 2D overlays above WebGL — cheap but convincing.
- Sleeve art direction: each project gets a bold typographic poster (one hue + black), printed "Home Video" branding, "VHS" badge, year — a consistent series system.

## Phone (390×844)
- Same CRT frame, portrait, radius ~40 px; OSD simplified: logo top-left, nav "HOME / PROFILE / CONTACT" right; footer: clock, source, B&W toggle.
- Only ~1.5 tapes visible: centre tape large (~65 % width), neighbour sliver at left, steep perspective. Swipe = flip.
- Caption 3 lines at 13 px caps, centred under the tape.
- Intro: tape rises from below after load (see first 6 s).

## What our studio should learn
1. **Make the viewport an object** (TV, window, page of a book): a frame overlay + material (reflection, grain, vignette) turns a website into a *thing*.
2. **Hijack the scroll only when the concept needs it**: here the wheel = "next tape", which is honest because there is no long content.
3. **Saturation as selection state**: everything grey, the chosen item in colour. Works for any gallery.
4. **One hue per project** — pre-decided palette so the page changes colour by content, not by decoration.
5. **Diegetic UI**: every label speaks the concept's language (timecode, SOURCE, B&W, LOADING ruler). Write UI copy *in-world*.
6. **Steps instead of easing for glitches** (`steps()` timing) and expo curves for physical motion — two motion vocabularies, clearly separated.
7. **Loader as a meter**: ticks that fill, a number, and the CRT already alive (roll bar) — nothing generic.
8. **Mask-line caption swaps**: out 0.42 s expo-in up, in 0.8 s expo-out from below, same size every time.
9. **Typography variety inside images**, one UI typeface outside — consistent system, rich look, low font weight budget.
10. **Wear and imperfection on 3D textures** (scratches, torn edges) to avoid plastic CG.
11. **A user-facing mode toggle** (B&W) that reinforces the concept.
12. Live data (clock, counter) makes a static page feel broadcast-live at near-zero cost.

**Slop if imitated badly:** a CRT/VHS filter slapped on normal content (scanlines everywhere, unreadable); scroll-jacking on a long text page; glitch effects without the "channel" logic; retro rainbow stripes as decoration; tape carousel with stock mock-ups and no poster system; mono caps at 11 px for long reading.
