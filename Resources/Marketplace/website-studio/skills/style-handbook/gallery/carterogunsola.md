# Carter Ogunsola — a live, shared dark desk where the work floats and loops
https://carterogunsola.com/ · personal portfolio of Carter Ogunsola (creative developer, Utah) · award: not verified · captured 03.12.2026
Tech seen: Astro (ClientRouter view transitions), Three.js (6 canvases), Lenis, no GSAP detected; CSS easing tokens; presence/multiplayer feature (cursor labels, online count).

## The concept from top to bottom
The one idea: **the homepage is not a page, it is a room** — a dark, grainy workspace with 17 projects floating as tilted, slightly bent image planes and glossy 3D logo tiles, and *other visitors are visibly in the room with you* (named cursors, "someone joined", online count, an instrument-panel status bar). There is no top or bottom: scroll drives an **infinite carousel loop** (No. 01 → 17 → 01). The one visible variable is **the current project index** (shown as "No. x / 17" + title rolling in the centre).
Journey (desktop, 80 wheel steps ≈ 1.7 full loops, no footer reached because there is none on this view):
1. **Counter loader** on an empty charcoal screen: big number counts 0→100, climbing from bottom-right toward top-right.
2. **Room appears**: HUD bar, wordmark, centred pill nav, toggles; image planes and logo tiles fly into an orbit-like layout around the centre.
3. **Project 01 settles**: a large curved image plane left of centre, project name centre, a glass-framed 3D logo tile right of centre; other projects' images drift at the edges.
4. **Each scroll tick advances the loop**: planes travel diagonally (top-left exit, bottom-left entry; tiles travel top-right ↔ bottom-right), the centre title rolls vertically to the next name.
5. After No. 17 the loop silently restarts at No. 01 — scrolling never ends; other pages (About, Lab, Writing, Studio, Contact) are reached via nav or ⌘K command palette.
Throughout: other visitors' cursors with two-word animal names in pastel tags move across the room; a toast bottom-left reports joins/leaves and online count.

## First 6 seconds
- 0.0 s: charcoal #1E1E1E with grain; only the small "CO" wordmark (two letters in outlined circle/square) bottom-left.
- 0.5 s: "9" (≈ 36 px, white) bottom-right; 1.0 s "27" (moved up); 1.5 s "52"; 2.0 s "78" (top-right). Number position y maps to progress: it **climbs the right edge** as it counts.
- 2.5–3.0 s: "100" holds ~1 s.
- 3.5 s: thin HUD bar appears at the top; image planes pop in at corners, very blurred and RGB-split, flying from off-screen; a small lavender cursor tag sits at centre.
- 4.0 s: planes still moving into slots with strong motion blur; the first title types in with characters scattered ("letters falling into place").
- 4.5–6.0 s: layout settled; title steady; ambient micro drift (planes and tiles rotate ±2° slowly). Total intro ≈ 4 s.

## Colour
| token | hex | role | area |
|---|---|---|---|
| paper (dark) | #1E1E1E | background | ~80 % |
| surface | #262626 | nav pill, toasts, buttons | ~3 % |
| mono-500 | #484848 | dividers, HUD chips | ~1 % |
| ink | #F7F7F7 | titles, nav text | ~2 % |
| ink-muted | #F7F7F7 at 52 % | meta text | ~1 % |
| line / fill | #F7F7F7 at 6 % / 8 % | hairlines, chip fills | — |
| presence tags | pastel lavender, butter yellow, coral, sky blue (~#B6A8F0, #E8D36A, #F49A6C, #7FA6E8 — sampled from frames, approximate) | other users' cursors | ~1 % |
| light theme | paper #D6D6D5, warm surface #FDFCFB | toggle top-right | — |
- All interface colour is **achromatic**; the only chroma comes from the work (images, iridescent logos) and the tiny cursor tags. It works as a **gallery-black-box**: neutral dark field, so the content supplies the colour and the RGB-split edges glow.
- Grain textures are defined as tokens (fractal noise SVGs at 1.6–5.5 % alpha + an 8 px dot screen) — the "black" is actually textured paper, which kills the flat-digital look.
- No colour change along scroll; variation comes from each project's image palette passing through.

## Typography
- **Oracle** (variable, weights 200–1000, oblique 0–13°; by Dinamo, commercial licence) — the only sans. Nav 16 px, project title 32 px / 1.4, meta 12.3 px uppercase with −0.02 em tracking (−0.25 px), line-height 1.1.
- **PP Neue Montreal Mono** (Pangram Pangram, 300–650) — HUD bar values, cursor name tags, "online" count, 9–11 px.
- Hierarchy is made by **scale and weight restraint**, not size drama: biggest text on the home is 32 px. The drama is in the 3D, so type stays quiet.
- Phone: title stays 32 px (h1 measured 32 px at 390), meta ~11 px.
- Counter line "No. 08 / 17" in small mono-like sans sits above the project title (an index label above a title).
- How type moves: the centre title **rolls** (outgoing name slides up and clips, incoming slides up from below — two lines briefly visible as a slot-machine) ~0.4–0.5 s, `cubic-bezier(.16,1,.3,1)` (ease-out-expo, the site default `--ease`); first load uses a **scramble/scatter** where letters arrive offset and snap in. Meta chips and "view project" roll the same way, 1–2 frames later (stagger ~40 ms).

## Transitions between sections
There are no stacked sections on the home; the transitions are **between projects** and **between pages**.
1. **Loader → room:** counter reaches 100, then all planes fly in from off-screen with motion blur (~0.8 s, ease-out-expo).
2. **Project → project (scroll):** every wheel impulse moves the whole constellation along a diagonal track; velocity adds blur + chromatic aberration + extra bend to the planes (stronger with faster scroll), and settles back to a clean, gently curved plane at rest. Snap to the nearest index after ~0.3 s idle (not fully verified — frames show settled states roughly every 1–2 s).
3. **Page change:** Astro ClientRouter (View Transitions API) — cross-page morph without reload (not captured, inferred from source).
4. **Theme toggle:** sun/moon segmented control swaps paper/ink tokens; transitions 0.25–0.5 s with `cubic-bezier(.5,…)`/ease-out-expo (106 elements carry 0.5 s transitions).

## Animations and interaction catalogue
- **Climbing percentage loader** — trigger: asset loading. Recipe: number element absolute at right; `bottom = progress%`; text = rounded progress; fade out at 100 after 0.6 s hold.
- **Infinite loop carousel in WebGL** — trigger: wheel/touch. Recipe: N planes on a parametric path (e.g. ellipse or diagonal line in 3D); global `offset += velocity`; each plane at `(i/N + offset) mod 1`; lerp offset each frame (factor ~0.08) for inertia; snap to nearest `1/N` when idle.
- **Velocity-driven distortion** — Recipe: vertex shader bends the plane along x with `bend = k * velocity`; fragment shader samples r/g/b with offsets proportional to velocity (RGB split) + film grain; at rest keep a small permanent curve (~5 % bow) so planes feel like paper.
- **Glass 3D logo tiles** — Recipe: rounded box geometry, dark body, bevel with iridescent/thin-film-like material (MeshPhysical with iridescence or env map), logo as emissive decal; slow idle rotation ±3°.
- **Slot-machine title roll** — trigger: index change. Recipe: wrapper `overflow:hidden; height:1lh`, two spans, translateY −100 % over 0.45 s ease-out-expo.
- **Letter scatter-in** on first title — Recipe: split letters, start with random x/y ±20 px and rotation ±30°, opacity 0, settle in 0.5 s, stagger 20 ms.
- **Presence cursors** — trigger: real (or simulated — not verified) other visitors. Recipe: websocket/realtime channel broadcasting normalized cursor x/y at ~15 Hz; render an outline arrow + pastel tag with a random adjective-animal name; interpolate positions; toast "someone joined / N online" bottom-left with 3 s life.
- **HUD status bar** — local time, FPS, online count, LCP, presence on/off, next booking slot — tiny mono chips on the top 16 px; turns the site into an instrument.
- **⌘K command palette** and notification bell — power-user affordances in the chrome.
- **Grain overlay** — fixed pseudo-element with SVG noise tile, `pointer-events:none`, 2–5 % alpha.

## Imagery and 3D
- Project imagery: cinematic stills and video frames (portraits in golden-hour backlight, silhouettes at sunset, macro of a turbine/radial object, claymation-like 3D landscapes); graded slightly crushed, warm highlights. On the planes they get film grain + chromatic fringe — everything is unified by the **same lens treatment**, regardless of source.
- Logo tiles: dark glass cards with bevelled chrome edge and iridescent logos — a "trophy cabinet" for clients.
- Staging: depth via scale (big centre plane ~490×290 px, edge planes ~250 px, partially off-canvas) and rotation (−25…+20°). Composition is asymmetric: images left, tiles right, title centre — a constant triangle.
- Lighting: no visible light rig on the planes (unlit textures); tiles have env-map reflections.

## Phone (390×844)
- Same loop, vertical: one large plane at top (~270 px wide), title block centre, a single tile peeking from the bottom; neighbours peek in at the right edge.
- Nav collapses to icon buttons (bell, search, theme, menu); HUD bar hidden; presence toast is a full-width bar at the bottom ("N people joined · 87 online").
- Swipe = scroll; the RGB split and grain stay (on phone the grain is more visible, almost noisy — a bit heavy).
- Title 32 px, meta chips ~11 px; still readable.

## What our studio should learn
1. **A concept can be a place, not a page.** Decide the metaphor (desk, room, archive, map) and build every element as an object in it.
2. **Make one number the hero**: here the project index; the counter loader foreshadows it (0→100, then 01→17).
3. **Quiet type when the scene is loud**: max 32 px on the home, one variable family + one mono for data. Restraint reads expensive.
4. **One lens for all media**: same grain, same curve, same aberration on every image → a heterogeneous portfolio looks like one film.
5. **Motion that responds to velocity**, not just position: distortion proportional to scroll speed, clean at rest.
6. **Infinite loop instead of a long page** when there is a set of equal items; snap to an index so it never rests half-way.
7. **Liveness signals** (online count, other cursors, local time, FPS) create a sense of "now" — buildable with any realtime channel; must be real or honestly labelled.
8. **Tokenised easing**: define 3–4 named curves (ease-out-expo for arrivals, in-out-quart for swaps) and use only those; durations 0.2/0.3/0.5 s.
9. **Texture the dark**: #1E1E1E plus 2–5 % noise beats pure black; never #000.
10. **Achromatic UI, chromatic content**: let the work carry all colour; keep UI accents to tiny tags.
11. **Command palette + theme toggle** as craft details for a developer-facing audience.
Slop if imitated badly: random floating cards with no index/loop logic (becomes a screensaver); fake "people online" numbers (dishonest — never fake presence); RGB split always on (nausea, cheap glitch look); 6 WebGL canvases without performance budget on phones; a HUD full of meaningless stats; eyebrow-style counters that count nothing.
