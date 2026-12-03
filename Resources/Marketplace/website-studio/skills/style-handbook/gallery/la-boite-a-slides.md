# La boite à slides — a presentation agency's site played as one continuous slideshow of glass shards
https://laboiteaslides.fr/ · Sparkk (Evan Fasquelle) · Awwwards SOTD 23.11.2026, 7.50/10 (Design 7.27, Usability 7.66, Creativity 7.70, Content 7.58) + Dev Award 7.46; nominated Business & Services Honors — verified on awwwards.com/sites/la-boite-a-slide; tools GSAP, Three.js, Nuxt · captured 03.12.2026 (1440×900 80 steps + second run 160 steps to the footer; 390×844 40 steps)

## The concept from top to bottom
One idea: **the page is a slideshow — each section is a full-screen "slide" with its own solid theme colour, and the transition between slides is a rising curved colour wipe.** Behind every slide floats a WebGL field of **glass triangles** (shards of a broken screen/slide, glossy, refractive) that re-arrange per slide: scattered, falling, standing in a row like dominoes, forming arrows, framing a VR headset. The one visible variable is the **slide background colour**: violet → white → acid green → white → cyan → white → black → white → deep indigo → white → violet. Type system and nav stay fixed.
1. **Loader:** violet field, small two-triangle logo mark spinning in the centre (~2 s).
2. **Hero slide (violet #6630FF):** glass-triangle storm, 3-line condensed caps statement; last line in navy. A floating mini video player bottom-left (testimonial clip with captions).
3. **White slide:** a convex white arc rises from the bottom and swallows the violet; second statement in navy with the last word in violet.
4. **Positioning slide (white):** a centred paragraph lights up line by line (grey → navy), glass shards frame it from top and bottom.
5. **Acid-green slide:** green arc rises; shards stand vertically in a receding row like dominoes; agency statement left, small paragraph right; lines light up.
6. **Showcase (white):** condensed heading, 2-column grid of client project images with condensed client names and small category pills.
7. **Marquee slide:** huge violet condensed caps running horizontally ("since 2002 • ISO 9001"), intro copy + checklist.
8. **Cyan proof slide:** cyan arc rises; shards build big glass arrows; three proof statements (no delay, budget stability, rebuy rate) each with seal icons, lighting up line by line.
9. **Expertise list (white):** stacked condensed caps list of services; the active one solid navy, others ghosted; a small image card slides beside the active item.
10. **Black "beyond PowerPoint" slide:** a 3D VR headset rises from the bottom, the camera flies *into* its lens → black with prismatic chromatic edges → a disco-ball-like sphere of slide thumbnails expands into a 3D tunnel/sphere of hundreds of floating slides.
11. **Studio slide (white):** heading + violet card with the studio's sub-brand logo, card slides in from below.
12. **Resources (white):** 3 article cards.
13. **Indigo quality slide (#120042):** headline; 3 certification badge cards (tilted, glossy) fly across the headline in a 3D carousel.
14. **Testimonials (white):** horizontal card row; **FAQ** accordion.
15. **Footer slide (violet):** big CTA headline, glass shards again (book-end with the hero), frosted-glass footer panel with link columns.

## First 6 seconds (frames every 0.5 s, 1440×900)
- 0.0 s: violet #6630FF fill (phone: 1 s of #111 first), tiny "Menu" pill top centre.
- 0.5–1.5 s: two-triangle logo mark (~30 px) rotating/flipping in the centre — the only loader.
- 2.0 s: big glass triangles sweep in as a frosted lattice (a grid of large glass panels very close to the camera, slightly blurred), then pull back; mini video player pops in bottom-left.
- 2.5 s: headline lines slide up from line masks, letters slightly clipped while moving (fast, ~0.5 s each, stagger ~100 ms); third line arrives in navy.
- 3.0–6.0 s: shards keep drifting and rotating slowly around the headline (depth parallax, some sharp specular highlights). Nav complete: wordmark left, "Menu" pill centre, white "Request a quote" button right. Player cycles clips.
Easing data: 37 elements with 1.5 s `cubic-bezier(.13,.93,.13,.93)` and 5 with 2 s `cubic-bezier(.06,.93,.07,.93)` (very fast start, long soft landing); UI 0.25–0.27 s ease-out.

## Colour
From the HTML (counts) and frames:
| Hex | Role | Area share (whole page, est.) |
|---|---|---|
| #6630FF electric violet | brand, hero + footer slide, accent words, marquee | ~22 % |
| #FFFFFF / off-white gradient greys | "neutral" slides between colour slides | ~45 % |
| #120042 deep indigo-navy | text colour on light slides, quality slide bg, buttons | ~12 % |
| #70F74A / #62F740 acid green | one full slide | ~7 % |
| #29DAFF cyan | one full slide | ~7 % |
| #080808 / #111 | VR / slides-universe slide | ~7 % |
- **Why it works:** one saturated hue family per slide on a **white "rest" slide in between** — rhythm of colour / rest / colour, like a deck alternating title slides and content slides. Violet, green and cyan are high-chroma, roughly triadic-ish around blue (violet 258°, cyan 193°, green 105°) — energetic, digital, unmistakably "screen colours".
- Text never goes pure black: navy #120042 is a dark violet, so it harmonises with the brand violet (shared hue).
- Glass shards take the slide colour by refraction, so 3D always matches the slide without extra colours.
- White slides are not flat: soft grey gradients and blurred shards give depth.
- Accent rule visible in headlines: one line or word coloured differently (navy on violet, violet on white).

## Typography
- **FK Screamer** (Florian Karsten Typefaces, commercial; ultra-condensed grotesk, uppercase use) 700 for all display: first measured h2 52.7 px / lh 1.0 (small heading); hero statement renders ~110–130 px visually (estimate from frames); section h2 98.3 px / lh 78.7 (0.8); marquee/expertise 221 px / lh 166 (0.75) at 1440. Phone: 42 / 78.4 / 114.8 px, lh 0.8.
- **Inter (variable, 100–900)**: h1 (SEO line / statements) 600, 45.7 px / lh 47.5 (1.04) / tracking −1.83 px (−4 %) at 1440; 28 px / −1.12 px at 390. Body 14 px / lh 22.5 (1.6) at 1440, 11.2 px at 390 (small).
- Contrast pair: shouting condensed caps (Screamer) vs calm tight Inter sentences — slides "title" vs "content".
- Type motion: each display line rises out of a mask (~0.5 s, stagger 80–120 ms); statements in Inter light up line by line from 25 % grey to full navy as you scroll (scrubbed); expertise list behaves like a slot machine (active item solid, neighbours ghosted at ~10 %); marquee runs horizontally linked to scroll.
- "NOS EXPERTISES"-type small label line above a section heading appears (observed). Hero itself has no eyebrow.

## Transitions between sections
1. **Curved colour wipe (signature):** next slide's colour rises from the bottom as a wide convex arc (a giant ellipse, radius ≈ 1.5× viewport width), edge soft-shadowed; scrubbed over ~0.8 viewport. Used for every colour change (violet→white, white→green, green→white, white→cyan, cyan→white, white→black, white→indigo, white→violet).
2. **Shard choreography change:** during each wipe the glass field re-forms (scattered → dominoes → arrows → framing), interpolated over ~1.5 s with the fast-start curve.
3. **Statement out:** previous heading clips upward line by line while the arc passes.
4. **Into the headset:** 3D headset rises (scrubbed), camera dollies into the lens; black with RGB-fringed ring edges, then a sphere of slide thumbnails expands into a full-screen 3D field of floating slides (scrubbed ~2 viewports).
5. **Badges:** certification cards fly in a 3D arc across the headline (horizontal carousel driven by scroll), tilted ±15°.
6. **Footer:** violet arc, CTA headline rises, frosted footer panel fades up; shards return (book-end).

## Animations and interaction catalogue
- **Glass shard field** — Three.js (1 canvas). Recipe: ~40 instanced triangular prisms, MeshPhysicalMaterial (transmission ~1, roughness 0.05, thickness 0.5, IOR ~1.5) + environment map; each slide defines a target layout (positions/rotations array); tween all instances to the new layout on section change with 1.5 s `cubic-bezier(.13,.93,.13,.93)`; idle: slow rotation noise.
- **Arc wipe** — a full-width div with `border-radius: 50% 50% 0 0 / 30vh 30vh 0 0` translating from 100 % to 0 with scroll, background = next slide colour.
- **Line-lit statements** — split into lines, opacity 0.25 → 1 mapped to scroll progress line by line.
- **Mask-rise headlines** — each line in overflow-hidden wrapper, yPercent 110 → 0, 0.5–0.7 s, stagger 0.1 s.
- **Floating testimonial player** — a small fixed video card (bottom-left, ~170×120 px) with captions, auto-cycling clips; follows you only in the hero.
- **Project grid** — image cards with condensed client name + category pill; hover zoom on image (not tested).
- **Scroll-velocity marquee** — huge condensed caps moving horizontally in proportion to scroll.
- **Slot-machine expertise list** — list stacked in a pinned viewport; scroll moves the list, the item at centre gets full opacity and a thumbnail card.
- **Headset dive + slide sphere** — GLTF headset model; camera path into lens; then instanced planes textured with portfolio slides arranged on a sphere, expanding.
- **Badge carousel** — 3 tilted glossy cards moving across in 3D, driven by scroll.
- **Buttons** — pill buttons with a small circle icon on the left that expands on hover (inferred from pill + circle shape); nav "Menu" pill with dot-grid icon.
- **Smooth scroll** — Lenis detected.

## Imagery and 3D
- Main 3D: glass prisms with studio-style HDRI lighting → crisp specular streaks, refraction of the slide colour; soft depth blur on near shards. Feels like product CG, not abstract blobs.
- Secondary 3D: VR headset model (white/grey, soft studio light), thumbnail sphere, glossy badge cards.
- Photography: client work as bold, saturated campaign images (rocket over Earth, sneaker skate, tea pack on yellow, aerial highway) — all high-contrast, rounded corners ~12 px.
- A real-person video (agency founder) as the trust device in the floating player.

## Phone (390×844)
- Loader: 1 s dark, then violet with the spinning mark.
- **No glass shard field on phone** at the hero (flat violet) — the 3D is reduced/removed; colour slides remain and become rectangular blocks (the arc wipe is flatter/straight).
- Headline left-aligned, 4 lines at ~78 px, navy last line; next statement already peeks in from bottom-right — slides overlap tighter.
- Project grid single column, near full width; client name + pill inside the image.
- Cyan proof block: statements alternate left/right alignment.
- Expertise list at ~42–78 px Screamer, all items legible.
- Body text 11.2 px (small).

## What our studio should learn
1. **Translate the client's craft into the site's structure**: a slide agency's site *is* a slideshow. Find the equivalent for every brief.
2. **Colour slides with white rest slides between** — strong rhythm, and each colour slide is remembered.
3. **One recurring 3D motif that re-arranges per section** (shards → dominoes → arrows) instead of new effects per section.
4. **Signature transition used everywhere** (curved colour wipe) — consistency reads as design.
5. **Condensed display + tight sentence sans**, both at extreme sizes (220 px vs 14 px).
6. **Fast-start/slow-landing curves** (`.13,.93,.13,.93`) for big moves feel premium and snappy.
7. **Dark text tinted with the brand hue** (#120042) rather than black.
8. **Proof as staged statements** (one claim per screen, seal icons) instead of a logo wall.
9. **A dive-into-object moment** (headset lens) as the single cinematic climax, then the product universe.
10. **Book-end the page**: footer reuses the hero colour and 3D field.
11. **Human video early** (floating player) to add warmth to a very graphic site.
12. On phone, cut the heavy 3D but keep the colour rhythm — the concept survives without WebGL.

**Slop if imitated badly:** random rainbow of section colours with no rhythm; glass blobs as decoration with no relation to the subject; arc wipes on every small block; 14 different headline colour accents (and any single-word colour accent is against our rule anyway); condensed caps for long sentences; floating video widget that never closes; 36,000 px of page with nothing new after half.
