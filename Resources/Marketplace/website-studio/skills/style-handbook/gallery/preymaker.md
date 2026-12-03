# Preymaker — the predator's wing: one black-feather film that every project cuts through
https://preymaker.com/ · site by DashDigital Studio (credited in the footer) · award: not verified (no Awwwards page checked) · captured 03.12.2026
Tech observed: Next.js (`_next` assets), GSAP present in the bundle, ~19 `<video>` elements, many .mp4 sources (Mux strings in HTML, so likely Mux-hosted), no canvas/WebGL, scroll height reported as 900 px = the page scrolls inside its own container (virtual/smooth scroll), not the document.

## The concept from top to bottom
The one idea: **the studio is a bird of prey; the site is its reel.** A slow, monochrome macro shot of black feathers (the "prey/maker" wing) opens and closes the page; between the two wings the screen is nothing but full-bleed moving footage. The one visible variable: **which film fills the frame** — the layout never changes, only the moving picture behind a fixed, centred title block.
1. Loader (0–5 s): pale grey screen, tiny black bird glyph centred, "LOADING…" left, percentage right — the bird is the only shape.
2. Reveal: the black feather video is wiped in by a diagonal (≈35° slanted) mask from bottom-left to top-right, like a wing slicing the pale screen.
3. Hero (100vh): feather film, white two-line statement at x≈722 px (the centre column), MENU centred top, SEARCH right, "Scroll Down" at the bottom of the centre column.
4. Project stack (~11 projects, ~1.3 screens of scroll each): each project is a 100vh video panel that slides up from the bottom edge *over* the previous one (clip from below). The title block (client name in caps, project name, small white "View Work" chip, discipline "VFX · Color · Design" at the far right) sits locked at 50 % viewport height, so the new panel's top edge literally slices through the old title.
5. Grid (2 columns × ~5 rows of 16:9 autoplaying clips, 8 px gutters) — the "more work" mosaic, still on black.
6. "SEE MORE WORK (221)" centred link with a superscript count.
7. Manifesto paragraph: one large paragraph (~40 px) on black, first line indented ~120 px (typographic paragraph indent instead of a heading).
8. Partners: right column list of 21 client names in caps with a tiny superscript role ("Brand", "Tech partner"); a highlight band of ~4 names in white moves down the list as you scroll, the rest stay grey; the matching client logo appears small in the far-left column, vertically centred.
9. News: 4 thumbnails in a row with 12 px captions.
10. Footer (≈60 % of a screen on black + 40 % feather film): closing three-sentence claim at 40 px, then copyright / e-mail / credit in one row, then the **feather film returns** with "NEXT PAGE" and "WORK" — the page ends where it began, so the wing bookends the journey.

## First 6 seconds (loader/intro, frame by frame, 0.5 s per frame)
- 0.0–2.0 s: flat #121212 (page not painted yet).
- 2.5 s: switches to pale cool grey #F0F4F7; 24 px black bird mark centred; 8–9 px caps micro-text at far left and far right (tiny, almost invisible at first).
- 3.0–4.5 s: left reads "LOADING…", right counts to "100%"; the mark does not move — stillness is the point.
- 5.0 s: micro-text changes to a second line (a short statement, unreadable at capture size) — a beat before the cut.
- 5.5 s: the feather video arrives through a **diagonal wedge mask**: lower-left triangle and top-right triangle still pale, the black wing band crossing the screen at roughly −35°. Next frame (~6.0 s) is full hero. Estimated wipe duration 0.6–0.8 s, ease-in-out (matches the 0.7 s cubic-bezier(0.39, …) family measured).
- Cookie banner (white card, bottom left, 350×30 px) arrives with the hero; declined in capture.

## Colour
| hex | role | share |
|---|---|---|
| #000000 / #050505 | page ground for grid, partners, footer | ~35 % of the scroll |
| #121212 | pre-paint/loader dark | first 2 s |
| #F0F4F7 | loader paper (cool off-white) | first 3 s only |
| #FFFFFF | all type, View Work chip background | ~3 % |
| #8A8A8A-ish grey | inactive partner names | <1 % |
| footage | every colour comes from the films (teal/orange grades, desert ochre, steel blue) | ~60 % |
- The UI itself is strictly **achromatic**: black, white, one grey. All chroma is delegated to the work. This is the colour strategy of a gallery wall: neutral frame, saturated paintings.
- Hero and footer feathers are graded to near-monochrome silver with crushed blacks — a cool, desaturated key that makes the first saturated project film (warm skin, teal city) feel like a colour "punch".
- Along the scroll the colour temperature alternates film to film (cool city → warm eye close-up → red/teal Mercedes interior → desert ochre → space navy) — simultaneous contrast between adjacent panels during each slide-over (warm over cool, cool over warm) is what makes the cuts feel edited, not stacked.
- The only bright light-on-dark inversion is the 2.5 s pale loader: a high-key flash before a low-key film, like a projector before the reel.

## Typography
- One family: **New Grotesk** (served as "NewGrotesk", weights 400/500/600/700; neo-grotesque sans; foundry/licence not verified — likely a commercial grotesk, possibly a self-hosted custom licence).
- Hero/section statements: 40 px / 42 px line height / −0.8 px tracking (−0.02 em), weight 600, at 1440; 24 px / 26 px / −0.48 px on 390.
- Project client names: 40 px caps 600 (same size as hero — hierarchy by caps, not size).
- Partner list: ~26 px caps 600 with 12 px superscript role labels; tight 34 px rhythm.
- Meta/navigation: 12 px / 14 px, −0.12 px, 400–600, caps for MENU/SEARCH/NEXT PAGE.
- Manifesto paragraph: ~40 px, leading ~1.05, first-line indent ~8 % of width.
- Range: just two sizes (40 and 12) carry 95 % of the site; the ratio 3.3:1 is extreme and therefore confident.
- How type moves: type almost never animates on its own; it is **sliced by moving image** — the incoming panel's top edge cuts the previous title in half (one captured frame: hero line clipped horizontally at y≈428). Partner names shift grey→white in a moving window.
- Headline check: no eyebrow above the hero headline; no single-word style switches. Superscript counts "(221)" and role labels are tags beside nav items, not headline treatments.

## Transitions between sections
1. Loader → hero: diagonal wedge mask wipe, ~0.7 s, ease-in-out, triggered by load complete.
2. Hero → project 1: the next 100vh video panel rises from below, its top edge a hard horizontal line (no shadow, no radius). Scroll-scrubbed (1:1 with scroll, smoothed); the hero video itself stays fixed (does not scroll away) — so it reads as a "cover" over a still plate.
3. Project → project (×10): same slide-over. Inside each project panel the video itself appears to play a short edit (eye close-up → wider shot) while scroll is between panels; the title block text swaps when the new panel's edge passes 50 % viewport (title is fixed/sticky at centre, content of title belongs to its panel and is clipped with it).
4. Last project → grid: the stack releases into normal flow; the grid scrolls up conventionally. Clips autoplay muted.
5. Grid → manifesto → partners → news: plain scroll on black; partners list has a scroll-linked highlight band.
6. Footer → feather: footer's bottom 40 % is the hero film again, framed below the text — not a transition but a return.
Measured CSS transitions: 0.7 s cubic-bezier(0.19, 1, 0.22, 1) (expo-out family, 38 elements), 0.7 s cubic-bezier(0.39, …) (30), 1.5 s cubic-bezier(0.19, …) (25, probably image/video fades), 0.6 s (10). Hover states use 0.6–0.7 s expo-out.

## Animations and interaction catalogue
1. **Stacked video slide-over** — trigger: scroll; timing: 1 project per ~1.2–1.4 viewport of scroll. Recipe: each project = `section{height:200vh}` containing a `position:sticky;top:0;height:100vh` frame; frame has `clip-path: inset(var(--t) 0 0 0)` where `--t` goes 100%→0% over the first 100vh of its section (ScrollTrigger scrub 0.5–1). Z-index increases per project. Title block sits inside the frame at `top:50%`, so it gets clipped with the frame.
2. **Fixed centre-column grid** — all text aligns to one vertical line at 50 % (x≈722). Recipe: 2-column page grid, everything content starts in column 2; column 1 holds only logo/meta. The asymmetry is the brand.
3. **Diagonal loader wipe** — trigger: assets ready. Recipe: `clip-path: polygon()` on the hero video animating from a thin diagonal sliver to full rectangle (4 points, both ends travelling), 0.7 s, cubic-bezier(0.65,0,0.35,1).
4. **Percentage loader** — 0–100 % counter at screen edge, 12 px caps; bird mark static centre. Recipe: count real preload progress (first video `canplaythrough` + fonts), never a fake timer >1.5 s.
5. **View Work chip** — 12 px white pill-less rectangle (radius ~2 px), black text; hover probably inverts (not verified).
6. **Partner highlight window** — trigger: scroll position; ~4 consecutive names white, others #8a8a8a; logo of the "current" name at far left, vertically centred, crossfade. Recipe: IntersectionObserver with a 20 %-tall rootMargin band at viewport centre; toggle `.is-active` (color transition 0.3 s); swap the side logo.
7. **Autoplay mosaic** — muted, looped, `playsinline` 16:9 clips with 8 px gutter; plays only in view (recipe: pause off-screen with IntersectionObserver to save CPU).
8. **Superscript counts** — "(221)", "21" partners: numbers as quiet data, not badges.
9. **Smooth scroll** — inertia feel; document height stays 900 px → custom scroll container (recipe: Lenis on a wrapper, or GSAP ScrollSmoother).

## Imagery and 3D
- Hero/footer: a CG or macro-photographed black feather film, rim-lit from top-right with a hard specular edge on each barb, deep black background, slow drift; graded silver-monochrome, crushed blacks, no colour. It is "brand texture" rather than an illustration.
- Projects: the studio's own commercial films (VFX/colour work) — high-end grades: teal-orange, warm skin close-ups, desert ochre, deep-space navy. Each panel opens on an extreme close-up (eye, skin, feather, grille) — a consistent "macro first, then context" editing rule that ties back to the feather macro.
- No 3D on the page itself; all depth comes from video.
- No borders, no rounded corners, no shadows on media; full-bleed panels and a tight 8 px-gutter grid.

## Phone (390 × 844)
- Same structure; hero statement drops to 24/26 px, left-aligned at 12 px margin, sitting at ~40 % height.
- Menu reduced to logo + MENU; SEARCH hidden.
- Project stack keeps the slide-over, with **portrait crops** of the same films (eye fills the screen); title block moves to ~50 % height with "View Work" chip to the right of the title.
- Grid becomes a single column of 16:9 cards with client + project name overlaid bottom-left and a small "Work" tag — denser info than desktop (overlay text instead of hover).
- No horizontal scroll; videos still autoplay.

## What our studio should learn
1. **One brand image as bookends.** Open and close on the same signature moving image; the visitor feels a loop and a finished story. Ours: pick one owned visual motif (not a stock photo) and return to it in the footer.
2. **Neutral UI, saturated content.** Keep interface strictly black/white/one grey; let the content carry all colour. Never colour the chrome when the content is colourful.
3. **Two type sizes.** 40 px statements + 12 px meta, one family, 600 weight, −0.02 em tracking. Discipline beats a big type scale.
4. **One alignment line.** Put every text block on a single vertical line (here 50 %). It replaces decoration as the structuring device.
5. **Slide-over stack for case studies.** Sticky 100vh panels revealed by `clip-path inset` from below; fix the title at 50 % so the edge slices it — that slicing is the "crafted" moment.
6. **Macro first, context second.** Each media panel opens on an extreme close-up. Choose crops before choosing layouts.
7. **Honest loader.** Static mark + edge micro-text + real percentage, ≤2.5 s, then a geometric mask wipe (diagonal) into the hero — not a fade.
8. **Expo-out everywhere.** Use cubic-bezier(0.19,1,0.22,1) at 0.6–0.7 s for UI, 1.5 s for media fades; one easing family across the site.
9. **Lists as typographic objects.** Client/feature lists in large caps with tiny superscript roles, and a scroll-linked highlight band instead of logo walls.
10. **Paragraph indent instead of a heading** for an "about" statement — a print move that signals editorial confidence.
11. **Performance plan for video:** poster frames, pause off-screen, adaptive HLS (Mux-like) — otherwise the concept collapses on slow connections.
**Slop if imitated badly:** a dark site with random stock clips and no signature bookend image; stacking panels that just scroll (no sticky + clip) so nothing is sliced; adding gradients/glows to "help" the black UI; more than two type sizes; autoplaying 15 heavy videos with no lazy-load; copying the feather (it is their brand — find our own motif).
