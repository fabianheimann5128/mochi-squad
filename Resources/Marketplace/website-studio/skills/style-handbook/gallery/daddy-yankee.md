# Daddy Yankee — a 30-year career told as one giant scrolling poster timeline
https://daddyyankee.com/ · Yes Chef Studio (Ravi Klaassens) · Awwwards Site of the Day 01.12.2026, score 7.42 (verified on awwwards.com/sites/daddy-yankee) · Webflow + Lenis, sound-enabled · captured 03.12.2026

## The concept from top to bottom
The one idea: **the page is a tour poster that keeps printing itself** — every era of the artist's career is a new poster sheet in one of three flat inks (cobalt blue, signal red, cream paper), and you tear from one sheet to the next. The one visible variable is **the year**: a huge condensed numeral (1990 → 2026) that counts up as you scroll; everything else (colour of the sheet, photo, headline) hangs off that number. The journey ends where it began: the new album artwork, so the page is a loop "new chapter → origin → new chapter".

1. Gate screen (blue): portrait of the artist cut out over a giant cream monogram, small neon-yellow "ENTER" with rules left/right. Click = consent to sound.
2. Hero (blue): album title in neon-yellow condensed type ~240 px high, a photographic cumulus cloud overlaps the lower half of the letters, a video of two motion-smeared red figures walking on a beach sits in front of the cloud. Date tiny above-left, a red "LISTEN" text button on the cloud.
3. Scroll 1: the hero video grows out of the blue into a framed rectangle (thin red keyline), then shrinks into a small framed portrait between the words of the artist name, which slide in from left and right in red on cream.
4. Era list (cream): three chapter names stacked under the portrait (Foundations / Globalization / Crystallization, each with a small italic year range) — it is the table of contents.
5. One-line intro paragraph, then "THE HISTORY" and the first year: 1990 in navy, ~270 px, left; short paragraph right; a small framed photo between them on a thin vertical rule.
6. Year counter: the numeral rolls digit by digit (1990→1993→1994) like a split-flap, the paragraph and photo swap with it.
7. Milestone poster (blue): a cream ink-blob shape grows from a small circle around "1995" until it covers the screen; inside, the album title is split into syllables around the year (NO / MER / CY with 19 and 95 to the sides) — a typographic record label.
8. Torn-paper edge (red rising over blue) → red poster "2002 THE RISE", small yellow-framed cover photos scattered around.
9. Full-bleed candid photo (laughing young artist) slides up over the red as a hard horizontal wipe.
10. Cream poster: a quote-headline in navy condensed caps set as a centred stack ("Gasolina", the lead single …), cover photos with red keylines slide past at different speeds.
11. "WORLD / WIDE" set huge with a letter-spaced genre word between the two lines.
12. Torn blue edge → blue poster: a magazine-honour headline set as poster type, video still on the right.
13. Full-bleed portrait reveal (sheepskin collar) as a band growing out of blue.
14. Cream timeline resumes: 2007, 2008, 2009 rolling numerals, each with paragraph + framed image.
15. Red poster: a "2010 …" decade headline as a centred stacked headline; then "BARRIO / FINO" scaled to full width.
16. Full-bleed portrait on a deep teal backdrop wipes up.
17. Cream timeline 2012 → 2021.
18. Red poster "LEGEN DADDY", "LA ÚLTIMA VUELTA WORLD TOUR".
19. Blue poster "LA META" with a dark studio video under a light-bar.
20. Blue poster a farewell-show date — a full sentence set as poster type.
21. Cream 2024/2025, then a big cut-out portrait with red headline "… PERSON OF THE YEAR '26" wrapping around him.
22. Blue torn edge → "THE / NEXT / ERA" in yellow, words entering from different sides.
23. Back to the hero composition (album title + cloud + red figures) — the loop closes.
24. Footer: the beach video goes full-bleed; footer UI (newsletter line, socials, legal) sits on the moving image in white.

## First 6 seconds (loader/intro)
- 0.0–0.5 s: blue gate already painted, cut-out portrait and cream monogram static (no fade-in, the image is the loader backdrop).
- 0.5–1.5 s: a small neon-yellow percentage with rules either side counts (captured 82 % → 99 %) at bottom centre.
- ~1.5 s: the counter is replaced by "ENTER" at the same spot, same rules. Nothing moves until the click.
- Cookie banner bottom-left (rejected by the tool).
- After click (0–1.4 s): the portrait and monogram **dissolve in organic blotches** (a noise/threshold mask, edges look like ink drops) revealing the blue; a cloud rises from below; the red-figure video fades in inside it; the yellow title fades in last with the header bar (STORE · STAY TUNED · logo · EN/ES · MENU). Total ~1.4 s.

## Colour
| Role | Hex (approx., measured from frames; awwwards lists #E4332A and #244A98) | Area |
|---|---|---|
| Cobalt "sky" sheet | #2F5FA8 – #244A98 | ~35 % |
| Signal red sheet / keylines | #E4332A | ~20 % |
| Cream paper (body bg, measured rgb 236,232,220) | #ECE8DC | ~35 % |
| Navy for year numerals and text on cream | ~#1E3F8A | ~5 % |
| Neon lemon (hero title, ENTER, frames on red) | ~#E8F032 | ~2 % |
| Photo/video colour | — | rest |

- Change along the scroll: cream (chronicle pages) alternates with full-screen red or blue "milestone" sheets roughly every 2–3 screens. Blue = beginnings/fame, red = peaks/tours, cream = the reading pace. The hero and footer are blue, so the page opens and closes in the same ink.
- Theory: a **primary triad pushed to print inks** (red/blue + a yellow accent) on an off-white paper instead of pure white — it reads like a screenprinted Puerto Rican street poster, and also echoes the Puerto Rico flag (red, blue, white) without showing it. Red and blue have near-equal value, so the cuts between them feel like a beat drop, not a flash. Yellow is used only on blue (complement-ish, maximum vibration) and as frames on red; never on cream.
- Photo grade: warm, saturated, mostly shot on flat studio colour (teal, white) so they sit on the inks like pasted prints.

## Typography
- Display: **ABC Diatype Compressed, weight 900** (Dinamo foundry, commercial licence), uppercase. 1440: 420 px font-size, line-height 0.8 (336 px), tracking −2 % (−8.4 px). 390: 143.6 px, lh 114.9 px, −2.9 px — i.e. fluid ≈ 29–37 vw. Headlines are stacked, centred, 2–7 lines, each line can be a different width (natural rag).
- Text: **Inter Tight 500** (free, Google Fonts) 14 px / 24 px, −0.48 px tracking; short paragraphs ~45–60 characters per line, max 5 lines.
- Accent: **Ayer 600 italic** (Commercial Type, commercial) — tiny italic labels: date above the hero title, year ranges after era names, "by" before TIME, the "(The Latin Recording Academy)" credit. Album names inside paragraphs are italic Inter Tight.
- Letter-spaced micro word ("R E G G A E T Ó N", ~16 px, tracking ~1 em) between two giant lines.
- Hero has a small italic date above the title and a single-word italic "by" inside a headline: an eyebrow line and a font switch inside the headline (the italic "by": not for us, owner's rule).
- How type moves: (a) lines of the stacked headlines rise in one by one with a mask (each line clipped, translateY 100 % → 0, ~0.6–0.8 s, staggered ~80 ms, scroll-triggered); (b) year numerals **roll digit by digit** — only the changing digits slide vertically (old digit exits up, new comes from below, ~0.45 s); (c) the artist name splits: two words fly in from left/right edges toward a centre image; (d) syllables of an album title arranged around a centre.

## Transitions between sections
1. Gate → hero: ink-blot dissolve (noise threshold mask on a canvas), ~1.2 s, ease-out, triggered by ENTER click.
2. Hero → name section: video **frame-expand then shrink** — the hero video detaches into a red-keyline rectangle, scales to near full screen, then down to a ~25 % width portrait frame; scroll-scrubbed over ~1.5 screens.
3. Cream ↔ red/blue: **torn-paper edge** (irregular mountain-like silhouette with flying paper specks) sweeps up over the previous sheet; scroll-scrubbed, ~0.6 screen of travel. Used ~10 times — it is the signature cut.
4. 1995 milestone: **growing ink blob** — a small blue blob around the year scales up (organic SVG/canvas shape, wobbly outline) until it floods the screen; a cream hand-drawn ring rotates inside it. Scrubbed ~1 screen.
5. Poster → full-bleed photo: hard horizontal wipe — the photo rises as a band from the bottom while the sheet above stays pinned, like the next print being slid on top.
6. Timeline year → year: digit roll, 0.45 s, cubic-bezier(0.32, …) (measured 0.45 s transitions on 17 elements; also 0.3 s cubic-bezier(0.7, …) on 22, 0.75 s on 8).
7. Last poster → hero repeat → footer: the album video scales to full-bleed and becomes the footer background.

## Animations and interaction catalogue
- **Ink-blot reveal** (gate exit). Recipe: draw the next scene underneath; on top a canvas with the gate image; mask with `smoothstep(t-0.05, t, noise(uv*4))` where t animates 0→1 in 1.2 s; add a few round "drops" ahead of the front.
- **Rolling year counter.** Recipe: render each digit as its own `overflow:hidden` cell with a vertical strip 0–9; on scroll-enter of the next year block, animate only cells whose digit changed by `translateY(-n*1em)`, 0.45 s, ease cubic-bezier(.32,.72,0,1).
- **Masked line rise** for poster headlines. Split into lines, wrap each in `overflow:hidden`, from `yPercent:110` to 0, stagger 0.08 s, duration 0.8 s, ease expo.out, trigger at 80 % viewport.
- **Torn edge wipe.** A full-width SVG silhouette (irregular top, plus 6–10 small specks) attached to the top of the next coloured section; the section is `position:sticky` under the previous one and moves up with scroll; specks get a faster parallax (1.3×).
- **Framed snapshots.** Small photos with a 3–4 px red or yellow border float at different scroll speeds (0.8–1.4×) around headlines; some appear with a quick scale 0.9→1.
- **Split name**: the two words translateX from ±60 vw to their resting spot, scrubbed.
- **Sticky timeline rule**: a thin vertical line at ~52 % width that the paragraphs and images hang on; the chapter name sits tiny italic at the left edge as a running head.
- **Sound toggle**: round navy button bottom-right with an animated equaliser glyph; the site plays music after ENTER (audio not verified in our capture).
- Header stays fixed, 11–12 px uppercase, never changes colour (stays dark on all three inks — slight contrast loss on blue).
- Smooth scroll via Lenis (detected); no GSAP global detected (animation likely Webflow Interactions/IX2 or bundled GSAP — not verified).

## Imagery and 3D
- No 3D. Two canvases (likely the ink-mask and blob effects) and one hero video.
- Hero video: two figures smeared by heavy motion blur/datamosh walking on a beach, plus a photoreal cumulus — surreal collage, album-cover art direction.
- Archive photos (album covers, early press) shown small, framed like snapshots pinned on a poster; modern portraits shown full-bleed on flat studio backgrounds (teal, white, grey) with warm skin, high saturation, no vignette.
- Staging: photos either tiny (≈ 8 % of width, framed) or full-bleed — no medium sizes. That contrast is what makes it feel edited.

## Phone (390 × 844)
- Same gate; hero title scales to full width (~75 px cap height), cloud and video centred; header reduced to logo, EN/ES, MENU (STORE/STAY TUNED hidden).
- Page height 24,153 px vs 40,698 px on desktop — fewer pinned zones, but the same sequence of sheets and torn edges.
- Display type 143.6 px, still 0.8 line-height; stacked headlines simply wrap into more lines (7–9 lines), which looks intentional because the type is condensed.
- Timeline becomes single column: year numeral, then text, then framed photo; full-bleed portraits become tall crops of the face.
- Sound button stays bottom-right.

## What our studio should learn
1. Pick **one ticking variable** that the whole page counts (here: the year). Put it in giant type and let every section be a value of it.
2. Use **three inks + paper**, not "a brand colour on white": two equal-value strong hues for full-screen sheets, one off-white (#ECE8DC-like) for reading, one tiny neon accent used only on one background.
3. Give every section change a **physical cut** that belongs to the concept (torn paper for a poster; for a bakery maybe flour dust, for a law firm a ruled line). Use the same cut 8–10 times; repetition makes it a signature.
4. Alternate **reading pages (paper) and impact pages (ink)** at a steady rhythm (~1 impact per 2–3 screens).
5. Condensed display at 0.8 line-height and −2 % tracking, fluid ~30 vw, stacked and centred: whole sentences can be posters.
6. Body copy tiny (14/24) and short (≤5 lines) next to giant type — scale contrast of ~30:1.
7. Images either tiny framed snapshots or full-bleed — never mid-size cards.
8. Animate only the changing digits of a number (split-flap roll) — cheap and very satisfying.
9. Make the end mirror the start (hero composition returns before the footer) so the story closes.
10. A gate screen with a counter is only justified if it unlocks something (sound here); otherwise skip it.
11. Footer on the moving hero video, white text, no grey box.

Slop if imitated badly: torn-paper PNGs slapped between sections of an unrelated site; condensed caps on everything including buttons; random "film grain" instead of real print logic; tiny italic labels sprinkled above every headline (and italic words inside headlines, which the owner's rule forbids); a loader gate with nothing behind it; using the Puerto-Rico-like red/blue scheme without a reason in the client's story.
