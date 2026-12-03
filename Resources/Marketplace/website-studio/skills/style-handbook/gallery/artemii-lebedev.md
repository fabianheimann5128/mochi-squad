# Artemii Lebedev — a portfolio as a TV you zap through: one fixed screen, the channel changes
https://artemiilebedev.com · self-made (independent art director, Serbia/New York) · Awwwards Site of the Day 22.11.2026, score 7.27 (verified) · Webflow + GSAP + Lenis + Three.js detected, 16 videos, 0 canvases on load · captured 03.12.2026

## The concept from top to bottom
The one idea: **channel surfing**. There is no page to scroll (document height = viewport, 900 px). The screen is a fixed monospaced control panel laid over a full-bleed video; every wheel tick or auto-timer "changes the channel" to the next project, and the background video cuts to that project's film (a real-world staged scene with the client site on a laptop/monitor). The one visible variable is **the highlighted row** in the project list — a white bar that fills like a progress bar, then jumps to the next row while the picture changes.

1. Load: black screen, a white card (top-left) and a small white tag ("SELECTED WORK") appear first as empty boxes, then their text types in.
2. Idle state (the "TV"): full-bleed cinematic film for project 1 (a documentary-style shoot: a person, a studio clock, camera dollies); over it a 9-row project list at screen centre with a second column (industry) and a third (year).
3. The active row gets a white highlight bar that **grows left→right over ~5–6 s** (a channel timer). When full, the next row activates.
4. Each project is a short film edited like a commercial: 3–6 shots of real people/hands/objects (keyboard, hard drive, taxi light, film camera), then the final shot shows the client website on a real device in a staged set (laptop on concrete floor, monitor in a garden of plants, monitor against grey rock, a jar held in hands). The website on the device scrolls (screen recording mapped onto the device).
5. Wheel scroll = zap: the list advances one row per ~3 wheel ticks; the video hard-cuts (or quick glitch cut) to the next film.
6. Project 2 (fintech): dark set, blue screen on a laptop; project 3 (healthcare): orange-lit macro of molecule models; project 4 (wellness): monitor among plants, beige grade; project 5 (music) …; project 6 (tattoo): monochrome rocks; project 7 (food): saturated orange packaging. Each channel brings its **own colour grade** while the UI stays the same.
7. Persistent UI: info card (name, role, nav: Work / Alter-ego / Journal / Information / Archive / Contact, "Expand"), counter "6 ongoing projects", commissions email; top row: a rotating short tagline, location, live clock with timezone; bottom: "Press Esc for effects (?)", social links, and a round "…" button with "Click and hold".
8. Hidden layers (not explored in capture): Esc toggles visual effects; click-and-hold reveals more (per Awwwards: "WebGL fullscreen to carousel" transition, expandable navigation, interactive work gallery) — **not verified**.

## First 6 seconds (loader/intro)
- 0.0–0.5 s: black; white rectangle (the future info card, 504 × 227 px at 1440) and small tag box appear empty.
- 0.5–1.0 s: card text and list text appear (type-on/flicker of monospaced characters); first film starts behind (dark, blurred, a person in profile).
- 1.0–6.0 s: film plays; the first list row's highlight starts as a tiny white block on the first letters and widens (typewriter cursor → bar). Tagline at top changes once (rotating phrases).
- Footage cuts every ~0.8–1.5 s inside each film (fast commercial edit).

## Colour
| Role | Hex | Area |
|---|---|---|
| Page black (body) | #0A0A0A | under everything, visible during cuts |
| UI white (card, highlight bar, tag) | ~#F1F1F1 (awwwards lists #f1f1f1) | ~8 % |
| UI text on card | ~#111111 / grey ~#777 for the role line | <1 % |
| Video | per project: teal-black, electric blue, amber/orange, beige-sage, monochrome grey, burnt orange | ~90 % |

- The site itself owns no colour — only black and off-white. **All colour comes from the films**, and each project has a deliberately different grade (blue fintech, amber science, beige wellness, grey tattoo, orange food). The UI is achromatic so it sits on any grade.
- Theory: maximum **achromatic contrast** (near-black / off-white) for the frame, letting the content be the hue. The off-white (#F1F1F1) instead of pure white keeps the card from glowing on dark footage.

## Typography
- One family: **Fragment Mono 400** (free, Google Fonts / OFL), uppercase everywhere. 1440: list and UI ~12–13 px with line spacing ~20 px; H1 (name) measured 21.3 px / 19.2 px line height (0.9), −0.22 px. Phone: same mono ~11 px.
- Grid: list starts at 46 % width, industry column at 72 %, year right-aligned at the edge; info card spans 0–36 %. Everything aligns to ~4 columns.
- No display type at all — the films carry the drama; type is a control panel/teleprompter.
- Motion: text appears by flicker/type-on; the highlight bar is a growing white rectangle behind the active row (text inverts to black on it). Transitions measured: 0.9 s cubic-bezier(0.16, 1, 0.3, 1) (expo-out, 31 elements), 0.55 s same curve (12), 0.45 s ease (23).

## Transitions between sections
There are no sections; transitions are between channels.
1. Channel change: video hard cut, sometimes a 2–3 frame glitch (RGB split/scanline visible in one frame on phone) — ~100 ms. Trigger: wheel (≈3 ticks) or timer end (~5–6 s).
2. Highlight jump: the white bar collapses on the old row and starts growing on the next (0.45 s ease for the collapse; growth linear over the dwell time).
3. Inside a film: commercial-style cuts every 0.8–1.5 s, ending on the device hero shot (held 2–4 s while the website on the device scrolls).
4. Click-and-hold / "Expand": opens the WebGL carousel / full navigation — not captured (not verified).

## Animations and interaction catalogue
- **Timer highlight** (signature). Recipe: active row has a `::before` white bar with `transform: scaleX(0)` origin left; animate to 1 linearly over the dwell time (e.g. 6 s); on complete, advance index. Text colour switches to black via `mix-blend-mode: difference` or a duplicated text layer clipped to the bar.
- **Wheel zap**. Recipe: prevent page scroll; accumulate `deltaY`; every 300 px of delta, advance index ±1 and reset the timer; debounce 400 ms so one flick = one channel.
- **Video channel swap**. Recipe: preload all films muted (`preload="auto"` for the next one only); on change, set `currentTime = 0`, play, and swap `opacity` instantly; optional 80 ms glitch layer (CSS steps on a noise/RGB-split image).
- **Live clock + timezone** in the header (updates per second) — makes it feel like a broadcast.
- **Rotating tagline** at top-centre (changes every few seconds).
- **Hover on a row** (not tested): likely previews that channel.
- **Esc for effects**: toggles a visual layer (not tested).
- Hold button: circular outlined button with three dots, "Click and hold" label (press-and-hold interaction; not tested).

## Imagery and 3D
- Real live-action films per project, graded like commercials: shallow depth of field, motivated practical lights (studio LED, taxi light, window light), heavy grade per project. People shown in action (directors, editors, hands on keyboards) — the work is presented as if a crew shot a launch film for each site.
- The client websites appear on physical devices in staged sets (laptop on a concrete floor with blue screen spill; monitor among plants; monitor among grey rocks; product jar in hand); screen content is a live scroll recording.
- Three.js is loaded (for the carousel/expand view, per Awwwards) but no canvas exists on the default view.

## Phone (390 × 844)
- Same concept: full-height film, info card at top (name, MENU, EXPAND, counter, email), "SELECTED WORK" tag at ~40 % height, list with three columns compressed (name / industry / year) in the lower half, social links at the bottom.
- The timer highlight starts as a cursor block on the first letters and widens (captured).
- A glitch frame (RGB vertical stripes) appears during a channel change (captured).
- Only the first 6 s could be recorded; the capture hung afterwards, so phone wheel/touch behaviour is **not verified**.

## What our studio should learn
1. A page does not have to scroll. If the content is a set of equal items (projects, products, dishes), **one fixed stage + a changing channel** can be stronger than a long page.
2. Make the progress visible as part of the UI (the row bar fills = timer). It invites waiting and explains autoplay without any text.
3. Let the **content carry the colour**; keep the frame achromatic (near-black + off-white) and one mono font.
4. Each item gets its own grade/mood — variety inside a strict frame.
5. Show work **in the world** (devices in real sets, hands, people) instead of flat screenshots.
6. Broadcast details (live clock, location, a counter) make a static frame feel alive.
7. Wheel input mapped to discrete steps (zap) with debounce; respect reduced motion by pausing the timer.
8. Preload only the next film; hard cuts are cheaper and more confident than cross-fades.
9. Mono type at 12–13 px works only because everything is on a strict column grid.
10. Keep one hidden layer (hold / Esc) as a reward, never for essential content.

Slop if imitated badly: a dark site with stock "cinematic" footage unrelated to the client; tiny mono text that's unreadable on bright video (needs the white card/bar); autoplay with no visible timer; zapping that hijacks scroll on a page that has real long content; glitch effects on every cut; a portfolio concept transplanted onto a local business that needs an address and opening hours visible.
