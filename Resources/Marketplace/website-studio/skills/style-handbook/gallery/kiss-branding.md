# Kiss Branding — a brand agency told as a body's reaction to a kiss

https://kissbranding.co.uk/ · studio Beaucoup. (beaucoup.studio) for Kiss, Leeds · Awwwards Site of the Day 03.12.2026 (7.48: design 7.63, usability 7.11, creativity 7.77, content 7.41; Dev 7.64) · captured 03.12.2026
Stack: WordPress + GSAP per Awwwards. In the page I saw Lenis smooth scroll, one canvas (the particle burst) and MP4 loops (Kissing-loop_1.mp4 1920×1080, a 1920×836 footer video).
Capture note: the site's firewall blocks automated browsers, so it was studied by hand in a normal browser (no user-agent spoofing).
Instead I studied the site in the app's built-in browser (a normal browser) at 1440×900 and 375×812 with screenshot sequences every 0.3–1 s, and declined cookies via Customise → Refuse.

## The concept from top to bottom
The one idea: the name taken literally. A brand should provoke a physical reaction like a kiss.
The site shows that reaction in the body: thermal footage of a kiss, cut with micro shots (blood cells, a beating heart in MRI, a dilating iris), all graded hot red/orange.
The UI works the same way: one red "tongue" shape shoots out of the cupid logo and floods the screen.
The one visible variable: **red coverage**. It is the logo shape growing from a thin wedge to the full screen, then shrinking back to a red mark or red type on black/cream.
Red (#E70000) is always present, and how much of the screen it owns tells you where you are.
Journey (home is a single 100vh screen; inner pages scroll):
1. Home 0–3 s: a full-bleed video montage. Purple/red motion-blur streaks → logo wedge flash → thermal kiss → blood cells → heart MRI → iris → kiss loop. Cuts every 0.6–1.0 s.
   The white cupid logo sits at left middle (x≈40), "Brands that Kiss" in serif beside it, and a tiny "watch film ›" link at the centre.
2. First wheel tick: the video darkens to about 30 % and is tinted red (multiply). A red curved wedge grows from the logo towards the centre of the screen.
   Its tip points at the lips/pupil, like a laser or a tongue. Scroll-scrubbed: a small tick holds it half open.
3. Further ticks: the wedge widens until the screen is solid #E70000, and the menu becomes a wheel. Nav words in serif at 72 px rotate vertically in an endless loop.
   The active item is white at 100 % and indented 60 px; neighbours fade out with distance. "Get in touch" and a script "Kiss" wordmark sit at the right middle, and secondary links sit in a tiny top row.
4. Click the active item: the screen turns dark red (the red layer drops to about 70 % over the old video) → black (about 0.4 s). The new page's own wheel appears in the same position, then its video fades in.
5. Selected Work uses the same wheel (project names at 72 px) over a full-bleed project video, with a stat block on the right: a context line, a huge number (e.g.
   "110%"), a result caption, tags and "view study". Turning the wheel cuts to black for about 0.3 s, then the stats stagger in and the next video fades in.
6.
   What We Do (about 10,300 px): an intro video window with three small caps lines → black → a grain particle burst (canvas) behind huge condensed red words stacking one per scroll beat ("moments / that / matter") → a cream (#F3EDDF) section listing five services in red serif at 128 px, revealed one after another with blur → grey/black → "From Soul" with a wedge-shaped red beam and a pink/orange illustrated face profile (a gradient portrait) → "to Society" completes on the right → a full red section with a horizontal video row: big condensed white words (impact / clarity / love) on cards → a footer with a full-bleed video, a massive condensed cream line plus a script second line, contacts and legal.
7. The cupid logo stays pinned at left middle on every screen. It changes colour with the background: white on video/red, red on black/cream.

## First 6 seconds (home, 1440×900, built-in browser)
- 0.0–1.2 s: magenta/violet/red diagonal motion streaks (a long-exposure light-painting clip). The small cupid logo is already at x≈40, y≈450.
- 1.2–1.8 s: a black wedge with a yellow-orange inner glow (the logo shape filled with the video) shoots from the logo to the centre. This is the brand gesture, shown once in the intro.
- 1.8–2.4 s: the thermal kiss (two faces in profile, yellow-red). "Brands that Kiss" is set at the left middle, with "watch film ›" in 9 px caps at the exact centre (between the lips).
- 2.4–3.0 s: red blood cells streaming (microscope).
- 3.0–3.6 s: a heart in greyscale MRI, beating.
- 3.6–4.2 s: a macro iris, warm brown, the pupil dilating.
- 4.2–6.0 s: back to the kiss, and the montage loops. The title and centre link never move; only the footage cuts. The cookie bar (black, centred, 12 px) appears at the bottom.
- Rhythm: about 0.6 s per shot. Hard cuts, no dissolves. Every shot is framed with its focal point at the screen centre (lips, pupil, ventricle), so the eye never jumps.

## Colour
| Hex | Role | Area share |
|---|---|---|
| #E70000 (Awwwards lists #D30000) | brand red: menu field, wedge, big words, logo on dark | 100 % in the menu, 15–40 % on content pages |
| #000000 | page ground, cuts, burst background | ~40 % of the inner pages |
| #F3EDDF | cream service section | one 2–3 screen section |
| #FFFFFF | type on video/red, particles | ~3 % |
| footage: thermal yellow ~#F5D020 → orange ~#F06A1A → red ~#C8140A, blood red ~#B0101A, iris amber ~#C88A3A | hero montage | 100 % of home |
| illustration: pink ~#F05A8A, peach ~#F4B27A, violet ~#5A3A9A | "From Soul" portrait | one section |
| 30 % white | secondary labels (email/call/find us) | <1 % |
How colour moves: hot footage → red flood (menu) → black (cuts) → red type on black/grain → red type on cream (a warm, calm interlude) → red-gradient illustration → full red section → black footer.
The red is never diluted into tints: it is either 100 % red or red at reduced opacity over black.
Why it works: a **monochromatic warm scheme** (red, orange, yellow are analogous hues 0–50°) anchored by black and a warm off-white.
Red is the colour of arousal, blood and lips, so the palette literally means the concept. High value contrast (red on black, red on cream, white on red) replaces any second accent colour.
The one cool tone (violet in the intro streaks and the illustration shadows) only acts as temperature contrast that makes the red feel hotter.

## Typography
- **PP Migra** (Pangram Pangram, commercial): a high-contrast display serif with sharp, slightly calligraphic details, weight 400 only.
  1440: menu/project wheel 72/72 px, tracking -1px; service list 128 px / 140.8; section labels 32/35.2; the hero title "Brands that Kiss" about 36 px. 375: wheel 48 px, services 60 px.
- **TT Commons Pro Condensed 800** (TypeType, commercial): an extra-bold condensed grotesk for shouts.
  1440: 200 px with tracking -6px ("moments/that/matter"), 102 px and 64 px with -3px (impact / clarity / love). 375: 82 px. Always uppercase visually, set in red or white.
- **TT Commons Pro 400/700**: UI at 10–12 px. Nav/labels 10 px 700 uppercase with 0.5px tracking. Contact lines 12/13.2. Stat numbers in bold at about 90 px ("110%").
- A script logotype "Kiss" (custom lettering, an image/SVG) sits beside "get in touch". The footer pairs a condensed caps line with a script second line (not for us: owner's rule; it is a font/style switch inside one headline).
- How type moves: the wheel items translate on a vertical loop with eased snapping (about 0.5 s cubic-bezier(.23,…) per the measured transitions) and the active item slides +60 px right.
  Condensed words stack one per scroll step (each fades up and sharpens from blur in about 0.4 s). The service words reveal from blur(10px) at 0.3 opacity to sharp, one after another as you scroll.
  Text never letter-splits or bounces: big moves are always whole words.

## Transitions between sections
1. **Home → menu (the "kiss" wedge)**, triggered by a wheel or swipe. A filled SVG path is anchored at the logo; its two curved edges meet in a point at the screen centre.
   It scales/morphs from a thin sliver to covering the viewport while the video gets a red multiply layer and drops to about 30 % brightness.
   Scroll-scrubbed for the first ~200 px, then it completes on its own in about 0.6 s, expo-out.
   The wedge also returns on What We Do ("From Soul" beam), so the transition is a recurring brand gesture, not a one-off.
2. **Menu → page**, triggered by clicking the active wheel item.
   A red multiply over the frozen old video (about 0.2 s) → full black (about 0.3 s) → the new page's wheel/title appears in exactly the same screen position → the background video fades in (about 0.6 s).
   Because the wheel sits in the same place on every page, the cut feels like a continuous shot.
3. **Project → project (works wheel)**, triggered by a wheel tick. Wheel rotation of 72 px per item, the video cuts to black, the stat block lines stagger in (about 0.08 s apart), the new video fades in over about 0.5 s.
4. **Video window → black → burst**: the intro window on What We Do shrinks/fades. The small caps text holds alone on black for about 1 screen (a breath), then the particle canvas explodes from the centre.
5. **Black → cream**: a hard section change, but the pinned logo flips white→red at the same moment, so the identity bridges the cut.
6. **Cream → grey → black → illustration**: a soft fade through grey (about 1 screen of scroll) while the "From Soul" beam draws in from the logo.
7. **Illustration → red section**: the red section rises over it as a plain block, and the video cards slide horizontally with scroll.

## Animations and interaction catalogue
1. **Montage hero** (autoplay loop). Recipe: one H.264 loop, 6–8 shots of 0.5–0.8 s each, every focal point centred, graded into one hue range. Title and CTA fixed on top. Keep the file at or under 1080p.
2. **Scroll-scrubbed wedge reveal** (first wheel). Recipe: an SVG path from the logo point to the centre.
   Map wheel progress 0→1 to a path morph (sliver → full rect) with GSAP and a scrubbed timeline, plus a red overlay with mix-blend-mode multiply whose opacity goes 0→1. Snap to 1 after a threshold.
3. **Infinite nav wheel** (wheel/drag/keys). Recipe: duplicate the item list 5 times and translateY by index × line height (72 px), wrapping modulo.
   Lerp toward the target index, snap with a 0.5 s ease-out. The active item gets translateX(60px) and opacity 1.
   The others get opacity by distance (1 → 0.25 → 0.08) through a vertical mask-image gradient.
4. **Wheel-as-gallery** (works). The same component drives a full-bleed video and a stat panel. On index change: video opacity 0 → swap src → fade 0.5 s; stat lines stagger 0.08 s with translateY 12px→0.
5. **Particle burst behind words** (What We Do).
   Recipe: a canvas with about 20k white points in a Gaussian radial distribution; radius and brightness scale with scroll; a 1-frame jitter gives the grain.
   Red condensed words are added one per 100vh of a pinned section.
6. **Blur-to-sharp list** (services). Each row starts at blur(12px) and opacity 0.3, and goes to sharp at full opacity when it crosses 60 % of the viewport. The previous rows stay sharp.
7. **Adaptive pinned logo** (always). A fixed SVG at left middle whose fill is swapped per section with a data attribute (white on video/red, #E70000 on black/cream), transitioning 0.3 s.
8. **Hover**: links fade 0.3 s ease (104 elements use 0.3s ease; 32 use 0.5s cubic-bezier(.23,1,.32,1) for bigger reveals, measured).
9. **Horizontal video cards** (red section): a pinned row with translateX scrubbed by scroll; the big word is set over each card's left edge.
10. **Footer video** (1920×836) under the giant closing line.

## Imagery and 3D
- No 3D. The power is in **found and shot footage graded into one temperature**: thermal-camera kiss, microscope cells, MRI heart, macro eye, light-painting streaks.
  These are scientific images re-read as emotion. Unverified whether they are licensed stock or the agency's own film.
- Case-study videos are naturalistic client footage (product shots, a flag over a city, a bar exterior at night) with no grade imposed. Black cuts and the red UI hold them together.
- One illustrated piece: a profile face in a pink-orange-violet gradient with vein-like branches in the red beam (soft airbrush 3D look, 2D).
- Staging: everything is centred on the screen's middle row (y≈50 %). The logo, wheel, CTA and footage focal points all sit on one horizontal line, which is the "kiss line". The edges are left for chrome.

## Phone (375×812)
- The home video is cropped to the two mouths. The logo is at left middle, with "Brands that Kiss" (about 36 px serif) beside it and "watch film ›" below it instead of at the centre.
- A swipe gives the same red wedge, now thin across the middle line of the portrait screen.
- The wheel drops to 48 px serif. Services go to 60 px. The condensed shout words go to 82 px (one word fills about 90 % of the width).
- The intro video window and its small caps lines stay centred, and the particle burst fills the full height. The layout keeps the logo pinned at the left middle on phone too.

## What our studio should learn
1. **Take the brand name literally and build the whole site from that one physical idea** (kiss = lips, blood, heat, the moment before contact). Every asset must be explainable through it.
2. **One recurring gesture shape.** A single custom SVG form (here the wedge from the logo) is used for the menu transition, the intro flash and a content section. Design one shape and reuse it three times.
3. **A palette with one hot colour and two neutrals.** #E70000 + black + warm cream, with white only on red or video. Never tint the hero colour down to pinks; use opacity over black instead.
4. **Grade all footage into the concept's temperature.** Mismatched stock only works when it is pushed through one grade (thermal LUT, red multiply).
5. **Fast montage with a fixed centre.** Cuts every 0.6 s only feel calm when every shot puts its focal point in the same spot and the type never moves.
6. **One navigation component everywhere.** The infinite wheel is the menu, the work index and the project switcher. Learn one interaction, and the site feels like an object.
7. **Same position across page changes.** Put the active title in the identical screen spot on every page, cut through black, and the change reads as a continuous shot.
8. **Two typefaces with a clear job split.** A refined display serif for names (72–128 px, tight -1px tracking) and an extra-bold condensed sans for shouts (200 px, -6px tracking). The UI sans stays at 10–12 px.
9. **Give the reader breaths.** Small caps lines alone on black for a full screen before the explosion. Black frames between cuts are rhythm, not emptiness.
10. **Scroll-scrubbed reveals that complete themselves** after a threshold, so a half-scrolled state never lingers awkwardly.
11. **A pinned logo that recolours per section** keeps identity on screen without a header bar.
Slop if imitated badly: random bloody or medical stock without the concept link (it reads as horror). Red everywhere at full area (exhausting; Kiss alternates with black and cream).
A wheel menu without keyboard/scroll fallbacks. Script + condensed + serif mixes in one line (they do it in the footer; we don't). 200 px shouts with a filler word.
Our own builds must stay reachable for automated checks (no firewall that blocks the studio's capture).
Not verified: the exact path data/easing of the wedge (scrubbed, estimated); case-study detail pages ("view study" not opened); the Our Studio page (not visited); footage licensing; whether the site has sound.
