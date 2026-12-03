# Polpharma Biologics — "almost identical": two glass forms that keep merging, the visual idea of a biosimilar
https://www.polpharmabiologics.com/ · widelab.co (Grzegorz Leśniewicz, Tomasz Sidorowicz, Sławek Buczyniak, Maciej Postek) · Awwwards Site of the Day 25.11.2026, score 7.36 (verified) · Webflow + Barba + GSAP + Lenis + Three.js (all detected), 6 canvases, 5 videos · captured 03.12.2026

## The concept from top to bottom
The one idea: **similarity made visible**. The logo is a rounded square next to a circle — two shapes that are nearly the same. The whole site stages that pair: two glass spheres that touch, overlap and separate; a circle inside a rounded square; vials that are copies of each other. The one visible variable is **the overlap of two forms** (apart → touching → overlapping → one inside the other). Colour runs from deep teal (the lab, the molecule) to white (the clean business pages) and back to teal for the footer.

1. Loader (white): logo mark (square + circle) centred; the square slides into the circle, the pair becomes one teal dot, the dot grows to a ~200 px disk and then floods the screen.
2. Hero (teal gradient): two huge glass lenses (a dome from the top and a sphere from the bottom) almost kiss in the middle — a liquid meniscus bridges them. Centred serif headline (3 lines) + one-line sans subtitle; scroll arrow bottom-centre; "Get in touch" bottom-right.
3. Scroll: the hero greys out and a flat teal panel slides up over it (hard edge); statement 2 centred in serif.
4. A white diamond (a rotated rounded square) rises from the bottom carrying a glass sphere — the logo's square and circle again.
5. Bubble sequence (pinned, teal gradient top-dark → bottom-mint): one sphere → a second sphere slides in and overlaps (Venn) → they separate vertically → many small bubbles rise like carbonation; three key facts appear right ("2", "12+", regulatory standards) in small sans, the "what we do" sentence bottom-left in serif.
6. Product shot: a 3D-rendered vial (teal cap, white label) rotates inside a glass circle inside a glass rounded square; side facts (location, markets) in two small lines.
7. Teal → white: the glass square becomes a flat pale-mint rounded square on white; the vial blurs out (defocus) as the page turns white.
8. Split statement on white: a big pale-mint quarter-circle shape fills the left; two-column text: a short serif lead ("We know …") at 60 px shrinks to 20 px while the sentence continues at the right; a small teal diamond-in-circle icon; the next lead replaces it; four vials slide in from the left edge.
9. "Swiss engineered, supplied globally" — centred serif on white.
10. Key pillars: left column (red dot + small label, serif heading, paragraph, coral pill button, 4-item index with the active one marked) + right a big circle containing a diamond with a 3D animated helix of white tubes (like a DNA strand made of test tubes) that **re-arranges itself** for each of 4 pillars (spiral → diagonal → drop shape → fan). Pagination dots inside a second outlined diamond.
11. White → teal: a glass rounded square rises with the next title "From concept to commercial supply" seen through it (refracted), then two overlapping circles.
12. Lifecycle (teal): left sticky heading + CTA, right a numbered list of 4 phases (1 Development … 4 Lifecycle management) with sub-items 1.1–4.3; a small glass card with a rotating syringe/vial stays sticky bottom-left.
13. Pipeline (pale mint → white): centred serif title, then a table (program, reference drug, area, status, partner, "Read more") rows fade in one by one.
14. Team: four grey-scale portraits in pale-mint cards, round-cropped.
15. Insights: horizontal card slider (white, dark teal, mid teal cards) with circular "More" buttons sitting in glass squares.
16. Careers (mint) and partnerships (teal) CTAs with glass circle motifs.
17. Pre-footer: a vial rises, then a full-width 3D render of a production line of vials (shallow depth of field).
18. Footer (teal #005453): office, two link columns; bottom-left a glass square and a glass circle — the logo as 3D objects.

## First 6 seconds (loader/intro)
- 0.0–0.5 s: white; logo mark (square outline + filled circle, ~24 px) centred; small teal words at top-left and bottom-right (loader captions).
- 0.5–1.0 s: the square slides behind/into the circle, they merge into one teal dot; captions move to vertical centre at the left/right edges.
- 1.0–1.5 s: single dot ~12 px.
- 1.5–2.0 s: dot grows to ~200 px disk (ease-in-out).
- 2.0–2.5 s: disk floods the screen; hero appears with the full nav (pill nav items on translucent background, coral "Contact" pill).
- 2.5–3.5 s: headline lines fade/rise; subtitle appears ~0.4 s after.
- 3.5–6 s: hero lenses breathe very slightly (WebGL/video, subtle refraction shift). Total intro ≈ 2.5 s.

## Colour
| Role | Hex | Area |
|---|---|---|
| Deep teal (brand, verified on awwwards) | #005453 | ~35 % |
| Light mint (verified) | #C6ECEB | ~10 % (gradient ends, panels) |
| Pale mint-grey shapes on white | ~#E4EEED | ~10 % |
| White | #FFFFFF | ~35 % |
| Coral accent (CTA pills, red dots) | ~#F2645A | <1 % |
| Teal-black top of gradients | ~#0A2E2E | ~5 % |

- Along the scroll: teal (hero, science) → white (business, pillars) → teal (process) → mint/white (pipeline, team, insights) → teal (footer). Teal sections are atmospheric gradients (dark top → mint bottom, vertical, ~0 → 100 % over the viewport), white sections are flat.
- Theory: a **monochromatic teal ramp** (5 steps from teal-black to mint to white) gives a clinical, trustworthy calm; the only hue outside the ramp is **coral, the complement of teal**, used only for action (Contact, "Work with us", bullet dots). Tiny chromatic aberration (red/blue fringes) on the glass edges adds the only other colours — it signals "optics/lab" and makes the renders read as real glass.

## Typography
- Display: **Concrettem 400** (a soft, slightly wedge-serif text-display serif; foundry not verified — likely commercial). 1440: 160 px (statement), 80 px / 1.0 (hero H1), 60 px / 1.08, 40 px / 1.12; tracking −4 % across all sizes (−3.2 px at 80). 390: H1 36 / 36, H2 32 / 34.6, 28 / 31.4. Only regular weight, sentence case, centred for statements, left for content.
- Text/UI: **Seasonsans 500** (rounded grotesk; foundry not verified) 20 / 26.4 at 1440, 18 / 23.8 at 390; small labels 11–12 px uppercase with a coral dot.
- Observed: small "WHAT WE DO" / "KEY PILLARS" labels with a coral dot above section headings — eyebrows (the hero itself has none).
- Type motion: lines fade up 20–30 px with 0.4 s cubic-bezier(0.25, …) (28 elements); the split statement does a **scale handoff** (lead word shrinks from 60 → 20 px while sliding left, ~0.8 s scrubbed); headline seen through glass is refracted by the 3D object passing in front.

## Transitions between sections
1. Loader → hero: shape-merge then disk flood (~2 s, time-based).
2. Hero → statement: hero desaturates/greys (overlay to ~#7a8686) while a flat teal panel slides up over it — the "lab glass fogs" cut; scroll-scrubbed ~0.6 screen.
3. Statement → bubbles: a white diamond rises from below and opens like a window onto the bubble scene (clip-path polygon grows), ~1 screen.
4. Bubbles: pinned for ~4 screens; spheres translate/scale and new ones are spawned (Three.js scene, scroll-scrubbed).
5. Vial in glass frame → white: the teal recedes upward as a hard edge; the glass square flattens into a pale shape; the vial defocuses (CSS blur ~20 px) — depth-of-field as a transition.
6. Pillar → pillar: helix reconfigures (3D tubes interpolate positions over ~1 s), text cross-fades; pagination dots move. Trigger: scroll steps (pinned ~4 screens).
7. White → teal process: a glass rounded square rises as a lens, refracting the next title, then becomes two circle outlines.
8. Page changes via Barba (detected) — likely a teal curtain/disk transition (not verified, no navigation done).

## Animations and interaction catalogue
- **Logo-merge loader**: two DOM shapes, the square translates into the circle (0.4 s), circle scales 1 → 20 (0.6 s, power3.inOut) → hero revealed underneath with clip-path circle.
- **Glass spheres (WebGL)**: Three.js `MeshPhysicalMaterial` with transmission 1, thickness 0.5–1.5, ior ~1.45, roughness 0.05, slight `dispersion`/chromatic aberration; environment = a blurred teal gradient; positions driven by ScrollTrigger progress. Recipe: one scene, 2 large spheres + 10–20 small bubbles rising with noise; camera fixed.
- **Glass frames**: same material on a rounded box (RoundedBoxGeometry) and a torus/circle — the logo pair in 3D, re-used in nav, cards and footer.
- **Helix of tubes**: 16–24 instanced white tubes (`InstancedMesh`) with red inner ends; 4 target layouts (spiral, diagonal, drop, fan); tween each instance's matrix between layouts with a stagger of 20 ms.
- **Defocus out**: blur filter 0 → 20 px + opacity to 0.4 on the product image as the section scrolls out.
- **Numbered lifecycle list**: active phase number in a circle outline; sub-items fade in when the phase reaches the centre.
- **Pipeline table**: rows fade up one by one (stagger 80 ms).
- **Insight slider**: horizontal drag; cards alternate white/dark teal/mid teal; "More" button is a circle inside a glass square (hover: circle fills, 0.3 s ease — 92 elements share 0.3 s ease).
- **Pill nav**: each nav item its own translucent pill; coral Contact pill; on white sections pills turn light grey.
- Hover on buttons: arrow slides, background fills (0.3 s ease) — not deeply tested.

## Imagery and 3D
- High-end CGI throughout: glass/liquid lenses, vials with teal caps and white labels, test-tube helix, production-line render with shallow depth of field. No photography except team portraits (grayscale, round crops).
- Lighting: soft studio light from top, environment reflections only in teal/mint, subtle rim highlights; chromatic fringes on glass edges; no harsh shadows.
- Staging: objects always inside a geometric frame (circle, rounded square, diamond) — the logo shapes are the stage. Video files (5) appear to carry some of the 3D (pre-rendered) while canvases do live glass.

## Phone (390 × 844)
- Height 25,004 px (desktop 26,125 px) — almost identical journey.
- Hero headline left-aligned 36 px, subtitle + "Get in touch" pill under it; nav collapses to a coral burger pill.
- Bubble scene stays (canvas full-height), facts become a single top-aligned label + number that changes as you scroll ("Approved biosimilars 2" → "Years biologics expertise 12+").
- Diamond reveal and teal/white sequence kept; pillars stack text over the helix.

## What our studio should learn
1. **Derive the visual system from the logo's geometry.** Two shapes in the logo became the loader, frames, 3D objects, buttons and footer art.
2. Make the concept a **relation between two things** (apart/overlap/inside) and animate that relation along the scroll.
3. Monochrome ramp of the brand colour (5 steps) + its **complement only for actions**. No third colour.
4. Atmospheric vertical gradients for "science" sections, flat white for "business" sections — the change of surface tells the reader which mode they're in.
5. One display serif in one weight, −4 % tracking, sizes 160/80/60/40 — a tight scale feels engineered.
6. Use **depth of field as a transition** (blur the hero object as the page turns).
7. Real-looking glass needs transmission + IOR + slight dispersion + a coloured environment; never plain opacity.
8. Re-arranging the same 3D object for each list item (helix layouts) beats a new illustration per item.
9. Text seen through a refracting object is a strong, cheap-to-describe moment.
10. Loader ≤ 2.5 s that tells the brand story in one gesture (merge → flood).
11. Keep corporate content (pipeline table, team, news) calm and plain once the concept is established — the concept frames it, it doesn't fight it.

Slop if imitated badly: random glass blobs from a stock 3D pack with no link to the logo; glassmorphism cards (blur + white 10 % border) everywhere; teal gradient + coral CTA copied as "medical style"; chromatic aberration on everything; small dot-labels above every heading; 3D that stutters on phones — provide pre-rendered video fallbacks as they did.
