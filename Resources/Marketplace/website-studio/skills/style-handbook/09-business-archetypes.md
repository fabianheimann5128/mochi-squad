# Chapter 09 · Business archetypes: fourteen art-direction recipes

> For the art director (picks the angle and signs it off), the builder (builds the scenes) and the writer (writes the words and finds the facts).
> Chapters 01–08 are the vocabulary; this chapter is fourteen sentences written with it. Each recipe is a **starting
> concept**, not a template: the art director must still run the genericness test in `CONCEPT.md` against the real client, and
> every fact, price, hour and name comes from `CONTENT-SOURCES.md`. Nothing here was taken from a reference site;
> the concepts are new, the techniques are referenced by chapter and section number.
>
> Palette values were computed on 03.12.2026 with the studio's own OKLCH → sRGB script (WCAG 2.x
> ratios). Hex is the rounded sRGB value; the OKLCH value wins in CSS.

---

## 0 · How to read a recipe

Every recipe answers the same eleven questions, in this order:

| Field | What it fixes | Chapter it draws on |
|---|---|---|
| **Concept angle** | the one idea only this trade owns, written as a sentence a customer would understand | 01 §1, 04 §4 |
| **The one variable** | the single quantity the visitor sees change from hero to footer (CRAFT-FLOOR §5) | 01 §7.4, 02 §7, 05 §19 |
| **Hero scene** | named from the catalogue (07 §3.x, 05 §x, IMMERSION §1) with its level L0–L4 | 07 §1, 07 §3 |
| **Palette** | paper, ink, deep, on-deep, mid, accent, each with its material source and the measured contrast | 02 §1–§8 |
| **Type** | display + text (+ labels), free licences only, none from the reflex lists (03 §2.3, 08 S57) | 03 |
| **Architecture** | the rhythm row with heights in screens at 1440 (P poster, S statement, D dense, C collage, X pinned scene, H horizontal, F footer) | 04 §3.4, §4 |
| **Two artistic moments** | the two places where the page is closer to art than to information | IMMERSION §3, 05, 07 |
| **Transitions** | the named hand-over at each important border, and the one flood | 06 §3, 01 §8 |
| **Imagery without a shoot** | what fills the page honestly before the owner's own photos exist | CRAFT-FLOOR §1, 02 §13–§15, 08 S68 |
| **Copy voice** | address form, sentence shape, the facts the copy must carry | 01 §10, 08 §3 G |
| **Slop traps** | what a generator (or a tired designer) would do for this trade | 08 |

### 0.1 House constants every recipe obeys

Where chapters 01–08 disagree, these recipes use the resolutions proposed in `REVIEW.md §1`:

- **Hero headline:** one face, one weight, one style: no italic, second family or second weight for a word (owner's
  rule, CRAFT-FLOOR §2, 03.12.2026). A label above it or a grey or coloured second line only when deliberate. Display ≥ 96 px at 1440, ≥ 42 px
  at 390, line height 0.86–0.95, tracking from the 03 §4.1 table.
- **Motion tokens:** `--ease-out: cubic-bezier(.16,1,.3,1)` for reveals, `--ease-curtain: cubic-bezier(.65,.05,0,1)`
  for masks and wipes, `--ease-quint: cubic-bezier(.23,1,.32,1)` for UI. `linear` only inside scrubbed timelines.
- **Accent budget:** ≤ 4 % of seen pixels outside one flood moment; exactly one flood per page.
- **Length:** 10–16 desktop screens; calm trades (practice, law, tax) at the lower end. Pinned and horizontal
  scenes together ≤ 35 % of the page, each ≤ 300 vh (phones ≤ 180 vh).
- **Ground changes** are scrubbed in OKLCH over 40–60 vh; text flips once when ground L crosses 0.60.
- **Every scene** has a poster frame in the HTML, a reduced-motion state and a phone version (05 §35, 07 §2.5).
- **Labels** (12 px mono or caps, +0.1 em) only where they carry data: hours, weights, dimensions, dates.

### 0.2 The imagery ladder when there is no shoot yet

1. **The owner's own photos and video** (always the goal; reserve the slots and list them in `DONE.md`).
2. **A world that needs no photos:** line drawings in the palette, procedural materials (07 §3.12), data drawn as
   image (hydration, slope, angle, deadlines), typography as image (03 §6).
3. **Free-licence photography of materials and places only**, never of "the team", "the owner", "our product"
   or "our room"; graded to one look (02 §12) and credited in `CONTENT-SOURCES.md`.
4. **Generated imagery only for abstract matter** (a texture, a sky, fog) and declared (08 S68). Never the client's
   product, place or people.

A recipe below names the rung it relies on. If a page would show an empty box where a real photo belongs, it is a
wireframe and says so (CRAFT-FLOOR §1).

---

## 9.1 Bakery — "Der Einschnitt" (the score)

**Concept angle.** Every baker signs the loaf with one blade cut before it goes into the oven; in the heat the cut
tears open into an "ear". The page is that one cut: a single curved stroke that is drawn in the hero and opens
wider all the way down. It belongs to bakers alone, it is a gesture rather than a photo, and it is not the hour
ruler Kornwerk already tried.

**The one variable.** The opening of the score in millimetres, 0 → 14 mm (oven spring), shown as the gap between
the two lips of the stroke and as a small mono readout beside it. The ground follows the bake: raw dough → proof →
oven → crust → night.

**Hero scene.** L2 shader plane (07 §3.12 procedural dough: low-frequency swells, fine pores in the normal, a
dusting of flour as a noise mask) under an SVG blade stroke that draws itself once in 0.9 s (05 §10) and widens by
1–2 mm when the pointer comes within 120 px (vertex displacement along the cut). Flour particles only along the
cut's edge, 1,500 points max (07 §3.1, lit only where the cut catches light). Headline bottom-left on the dough.

**Palette — "dough to crust"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.955 0.016 82 | `#F6EFE4` | unbaked wheat dough |
| ink | 0.215 0.026 52 | `#23160E` | darkest rye crust |
| mid | 0.50 0.06 60 | `#7D5B40` | crust edge |
| deep | 0.235 0.03 46 | `#2A1A12` | oven interior |
| on-deep | 0.93 0.028 80 | `#F2E6D3` | flour in lamplight |
| accent | 0.64 0.20 36 | `#EC5022` | ember at the oven mouth |

Contrast: ink/paper 15.4 · mid/paper 5.3 · on-deep/deep 13.6 · accent/deep 4.6 · ink label on accent 4.8 ·
accent/paper 3.2 (display only). The accent lives in the oven section, on the order button and on the stroke's
inner edge while it opens. Pacing: paper .955 → proof .88 → oven deep .235 → crust .30 → night .215 (footer).

**Type.** Bricolage Grotesque (Google, OFL) at optical size 96, weight 700, for display: its ink traps read as
dough pulled apart at size. Text: Bricolage at opsz 14, 400, 17 px / 1.6. Labels: Fragment Mono (OFL) 12 px for
weights, temperatures and times.

**Architecture (≈ 12 screens).** P hero 1.0 → S "what the cut does", one sentence 0.5 → **X "Ofentrieb"** pinned
2.6 (three beats: 250 °C, steam, crust; the stroke opens 0 → 14 mm, ground scrubs paper → deep) → D "today on the
shelf" dense list with price, weight and baking days 1.4 → **H cross-sections** 2.2 (each bread cut open, see
moment 1) → C "who cuts" collage of tools and hands (drawn) 1.2 → S the baker's own sentence, read word by word
(01 §7.6) 0.6 → D pre-order slip 1.2 → F night 1.0.

**Two artistic moments.**
1. *Crumb portraits.* Each bread's cross-section is drawn procedurally from its real recipe data: hydration sets the
   pore size, rye share sets density and colour, so the open crumb of a 78 % wheat loaf and the tight crumb of a
   rye bread look different for a true reason. One shader, one data row per bread.
2. *The cut becomes the name.* In the footer the stroke closes, straightens and becomes the underline of the
   wordmark, which rises letter by letter (06 §7.3).

**Transitions.** The stroke is the shared object across every border (01 §7.4 knots, 06 §3.10). One OKLCH ground
scrub into the oven. The pre-order slip rides up as a sheet over the shelf list (06 §3.2). The flood: the order
section opens as an ember-coloured circle from the stroke's tip (01 §7.5).

**Imagery without a shoot.** Rung 2: drawn loaves and tools in ink line, procedural crumb, procedural dough.
Rung 3: at most two macros of flour or dough texture, graded to the paper. Reserve slots for the owner's loaf at
the oven door and the shop window; never a stock baker.

**Copy voice.** Sie, unless the shop itself says du on its board. Sentences carry a fact each: the time the first
tray comes out, the flour's mill, the days a bread exists. Product names exactly as on the shelf card.

**Slop traps.** Wheat field at golden hour; the moody scored boule on slate (S71); "mit Liebe gebacken"; cream +
forest green + terracotta (S50); an italic bread name inside the headline (owner rule); counting up "seit 1987";
the Kornwerk ruler again.

---

## 9.2 Café — "28 Sekunden" (extraction)

**Concept angle.** A shot of espresso changes colour while it runs: almost black at the start, hazel in the middle,
pale blond at the end when the barista stops it. The page scrolls through one extraction, so the colour script of
the whole site is the stream itself.

**The one variable.** Extraction time 0 → 28 s, in a fixed mono readout bottom-left (05 §19 "meaningful progress"),
with the ground following the stream's colour.

**Hero scene.** L2 framed circular canvas, 42–48 vh, a cup seen from directly above: procedural crema (fbm tiger
striping in hazel and blond) with a lite pointer fluid (07 §3.8, one ping-pong pair at half resolution,
dissipation 0.97) so the pointer pours a thread of milk that swirls and fades. Headline on the left at display
size, the cup bleeding off the right edge.

**Palette — "the stream"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| deep (ristretto) | 0.20 0.03 45 | `#21110A` | first seconds of the shot |
| hazel | 0.55 0.08 60 | `#946640` | mid-extraction (image bands only) |
| blond | 0.80 0.08 75 | `#DCB783` | end of the shot |
| paper (milk) | 0.955 0.012 85 | `#F4F0E7` | steamed milk |
| ink | 0.21 0.03 45 | `#24140C` | ground coffee |
| on-deep | 0.93 0.03 78 | `#F3E6D2` | crema in the light |
| accent (cherry) | 0.52 0.17 22 | `#B63039` | ripe coffee cherry |

Contrast: ink/paper 15.6 · on-deep/deep 14.8 · ink/blond 9.5 · accent/paper 5.3 (accent may be text on paper) ·
paper label on accent 5.3 · accent/deep 3.0 (display only). Hazel carries no text at all (4.0 with on-deep, 3.6
with ink): it is a crossfade stage and an image ground. Pacing: deep → hazel → blond → paper → deep footer.

**Type.** Apfel Grotezk (Collletttivo, OFL) bold for display: round, a little naive, never twee. Switzer
(Fontshare, ITF) 400 for text at 17 px. Fragment Mono for grams, seconds and prices.

**Architecture (≈ 12 screens).** P hero 1.0 → **X "28 Sekunden"** pinned 2.4 (a vertical stream drawn by scroll,
three beats: 18 g in, the stream, 36 g out) → D the menu, tabular prices 1.3 → H origins as a horizontal strip
of farms and roasters (only what the owner can name) 2.0 → D lunch, if they serve it 1.0 → C the counter, drawn
1.2 → S one sentence about the room 0.5 → D hours with a live "jetzt offen" computed from them (08 S35) 0.8 →
F 1.0.

**Two artistic moments.**
1. *Crema portraits.* Each coffee on the menu gets a top-down crema disc generated from its roast level and
   process (washed / natural): darker, tighter striping for darker roasts. Sixteen kilobytes of shader instead of
   sixteen stock latte photos.
2. *The ring.* In the footer the cup is empty; its coffee ring stain is the map pin around the café's address, and
   the address sits inside the ring in the display face.

**Transitions.** Hero → pinned scene: a soft liquid curtain (07 §3.23, ochre edge, used once). Ground scrubbed in
OKLCH through the extraction colours. Menu categories switch with a same-document view transition (06 §4.2). The
flood: the "jetzt offen" panel fills with cherry when the visitor taps "Wegbeschreibung".

**Imagery without a shoot.** Rung 2: procedural crema, porcelain silhouettes in ink line, the counter drawn. Rung 3:
macro of beans or grounds graded warm (one set, one light direction). Slots for the owner's room and bar.

**Copy voice.** Usually du; short sentences that carry grams, seconds, origin and price. Name the roaster.

**Slop traps.** Latte-art stock; laptop workers in a window seat; steam particles over everything; chalkboard
script fonts; the AI menu ("lavender honey latte", S87); "third wave" jargon with nothing behind it.

---

## 9.3 Restaurant — "Der Pass" (the kitchen pass)

**Concept angle.** Every plate crosses one place: the steel pass under the heat lamps, where the chef calls the
table. The site is the evening seen from the pass: the order tickets arrive on the rail, the light changes, the
kitchen closes.

**The one variable.** The service clock 17:30 → 23:00. The ticket rail fills (one ticket per course of the real
current menu), and the room light falls from early-evening warmth to late-night ember.

**Hero scene.** L2 shader: two or three heat-lamp cones (07 §3.9 adapted: the occlusion mask is the lamp shades,
amber rays at 15–25 % visibility) over a procedural brushed-steel pass. One ticket prints into the frame from the
top (mono type, 0.9 s `--ease-curtain`) and its text is the action: date, time, number of guests → a compact
reservation capsule (01 §6.4 inline action, without eyebrow).

**Palette — "the room after nine" (02 §17.4, plus steel)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.95 0.02 75 | `#F7EDE0` | the tablecloth |
| ink | 0.22 0.04 20 | `#2B1213` | red wine in the glass |
| mid | 0.45 0.09 25 | `#803F3B` | oxblood tiles |
| deep | 0.24 0.05 15 | `#331417` | the dining room after dark |
| on-deep | 0.92 0.04 75 | `#F5E1C8` | candle-lit linen |
| accent | 0.80 0.14 75 | `#F2AF48` | heat-lamp amber |
| steel | 0.36 0.012 250 | `#383E43` | the pass (surface only) |

Contrast: ink/paper 15.1 · mid/paper 6.7 · on-deep/deep 13.2 · accent/deep 8.8 · ink label on accent 9.2 ·
accent/paper 1.6 (never on paper) · on-deep/steel 8.5. Pacing: deep hero → paper for the menu (reading) → deep for
the evening and reservation → night footer.

**Type.** Gloock (Google, OFL) for display and for dish names: high contrast, dramatic numerals for prices and
table numbers. Newsreader (OFL) 18 px for text. JetBrains Mono (OFL) for tickets, times, covers.

**Architecture (≈ 11 screens).** P hero 1.0 → S what the kitchen cooks, one sentence 0.5 → **X "Service"**
pinned 2.6 (five tickets arrive, light dims 17:30 → 22:00) → D the menu set as a printed card, tabular prices,
allergens in small caps 1.6 → D lunch menu if any 1.0 → C kitchen and floor team as a typographic list of names and
roles 0.9 → S where the produce comes from 1.0 → D reservation (bottom sheet on phones, 06 §6) 1.0 → F 1.0.

**Two artistic moments.**
1. *The rail.* The tickets are real HTML (the current menu, readable, selectable), set in mono on thermal-paper
   white with a slight CSS 3D curl; as the evening passes they stack and the oldest ones go grey.
2. *Abräumen.* At the end of service a straight steel squeegee edge wipes the pass clean (06 §3.3, knife-straight
   edge, 0.8 s curtain curve) and the footer appears: kitchen closed at 22:00, tomorrow from 17:30.

**Transitions.** The ticket is the shared object (it becomes the reservation capsule, the menu card header and
the footer note). Ground scrub deep → paper → deep. Menu courses as a same-document view transition. Flood: the
reservation confirmation fills the screen with amber light for 600 ms, then settles.

**Imagery without a shoot.** Food needs real photos (02 §15); until the owner supplies them, the page is
typographic (menu as image) with plate outlines in ink line and the procedural lamps. No stock food ever stands
in for the kitchen's own dishes. Slots: three plates, the room at 20:00, the pass.

**Copy voice.** Sie. Dish names exactly as on the menu, prices with a narrow no-break space before €, sources of
produce by name. No adjectives the plate has to live up to.

**Slop traps.** "Kulinarische Reise"; black and gold "fine dining"; candle and wine-glass stock; a 3D plate on a
turntable; three priced "experience" tiers; a closing CTA band "Reservieren Sie jetzt!".

---

## 9.4 Medical or dental practice — "Atemzug" (one breath)

**Concept angle.** Most people arrive at a practice slightly tense. The page does what a good receptionist does:
it slows the visitor down. One soft line breathes across the page, and its rhythm gets calmer as the visitor learns
what will happen. For a dental practice the same line follows the gentle curve of the bite (a drawn arch, never a
photo of teeth).

**The one variable.** Breathing rate, 14 → 6 breaths per minute, shown as the wavelength and speed of a single line
that runs down the left margin. It never flattens (a flat line reads as a monitor flatline).

**Hero scene.** L2 palette-locked gradient (07 §3.2) in linen and eucalyptus, brightness swelling once per breath
(10 s at the calm end), plus the SVG breathing line. A visible "Bewegung anhalten" toggle (07 §2.6, WCAG 2.2.2).
Text-first: the page must be fully readable before the scene loads.

**Palette — "a calm morning room" (02 §17.2)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.972 0.008 140 | `#F3F7F2` | linen in morning light |
| ink | 0.27 0.035 200 | `#0E2C2D` | eucalyptus leaf, darkest |
| mid | 0.48 0.04 190 | `#436563` | sage wall |
| deep | 0.33 0.045 195 | `#143D3C` | the treatment room door |
| on-deep | 0.95 0.015 150 | `#E8F1E9` | towel white |
| accent | 0.66 0.14 40 | `#D8714C` | the one coral chair in the waiting room |

Contrast: ink/paper 13.8 · mid/paper 5.9 · on-deep/deep 10.4 · ink label on accent 4.5 (use weight ≥ 600 at
≥ 16 px; 02 §17.2 states 5.5 for a "dark label", which the palette's own ink does not reach) · accent/paper 3.0
(display only). Accent = "Termin buchen" and the open-now dot. No night section: a practice must not feel dramatic.

**Type.** Ronzino (Collletttivo, OFL) 500 for display: sober with a quiet character. Supreme (Fontshare, ITF) at
18 px / 1.6 for text, because many patients are older. IBM Plex Mono (OFL) 12–13 px for consulting hours.

**Architecture (≈ 10 screens, people before proof, 04 §4.4 B).** P hero 1.0 → S what this practice does and for
whom 0.6 → C the doctor's letter with her portrait slot, read word by word 1.1 → **X "Ihr erster Termin"** four
steps as sliding sheets (06 §3.2) 2.2 → D treatments as an expandable index 1.4 → C the rooms as a drawn floor plan
1.6 → D hours table, emergency numbers set apart 0.9 → S access: lift, ramp, parking, public transport 0.8 → F 1.0.

**Two artistic moments.**
1. *The route.* The floor plan is walked: a dot follows the real route from the street door to the waiting room
   (a 2D version of 07 §3.16, scrubbed), labels for the lift, the ramp, the toilet. Accessibility becomes the art.
2. *The pause.* One near-empty screen where the line breathes at six per minute with a single sentence beside it
   about the first appointment. Nothing else moves.

**Transitions.** Sheets slide over sheets with flattening corners (06 §3.2), soft ground steps only between paper
and deep. The flood: the booking drawer's backdrop tints coral at 12 %, not black (06 §6).

**Imagery without a shoot.** Rung 2: floor plan and room elevations in ink line, linen texture. No stock doctors,
no stethoscopes, no teeth. Slots: the team (with consent), the reception, one treatment room.

**Copy voice.** Sie, plain German (offer a Leichte-Sprache paragraph for the first visit). No promises of results,
no fear appeals, no before/after images of treatments (Heilmittelwerbegesetz; check `LEGAL-DE.md` before launch).

**Slop traps.** Blue cross, ECG line, smiling doctor with tablet, tooth icon in a rounded square (S73), "Ihre
Gesundheit liegt uns am Herzen", particles of any kind, a chatbot pill.

---

## 9.5 Physiotherapy — "Bewegungsumfang" (range of motion)

**Concept angle.** Physiotherapy is measured in degrees: how far a shoulder lifts, a knee bends. The page is one
movement getting freer, drawn as an arc that opens.

**The one variable.** Joint angle 30° → 170°, drawn as a goniometer arc in the margin with a mono degree readout.
A second, slower variable: the resistance band colour of each chapter (yellow → red → green → blue), the way
patients progress through bands.

**Hero scene.** L1 canvas without a library: an abstract joint (two line segments and a hinge, no human figure)
that the pointer lifts; the arc fills behind it. Beside it an elastic band between two pegs, simulated as a Verlet
rope of 30 points (the technique of Praxel's rope, 01 §6.1, written fresh), which the pointer can pluck; it
vibrates and settles in about 1.2 s. On touch, scroll lifts the arm.

**Palette — "clean air and coloured bands"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.965 0.008 240 | `#EFF4F8` | treatment room air, cool white |
| ink | 0.24 0.03 255 | `#15202D` | navy gym mat |
| mid | 0.50 0.03 250 | `#576574` | rubber flooring |
| deep | 0.27 0.04 252 | `#182839` | the mat, under a lamp |
| on-deep | 0.95 0.01 240 | `#E9F0F5` | towel |
| band 1 yellow | 0.87 0.16 95 | `#F5D240` | lightest band (lives on deep only) |
| band 2 red | 0.54 0.18 28 | `#C1332C` | second band |
| band 3 green | 0.52 0.13 150 | `#1D7D3E` | third band |
| band 4 blue | 0.50 0.15 258 | `#2460B7` | fourth band |

Contrast: ink/paper 14.9 · mid/paper 5.4 · on-deep/deep 13.0 · yellow/deep 10.2 · red, green, blue on paper 5.0 /
4.7 / 5.5 (darkened from the first draft, where red on paper was only 3.9). One band colour per chapter, never two
on one screen; the primary button is always ink with a 4 px band-coloured edge, so its label never depends on
which band is current.

**Type.** Archivo (Google, OFL) with its width axis: display at width 100, weight 800; section titles stretch from
width 62 to 125 as they cross the viewport (03 §7.3), never the hero line. Text Archivo 400 at 17 px. Labels IBM
Plex Mono for degrees, times and course codes.

**Architecture (≈ 10 screens).** P hero 1.0 → S what hurts and what helps, one sentence 0.5 → **X "Vom Schmerz
zur Bewegung"** pinned 2.4 (three beats: 30°, 90°, 170°) → D courses as a timetable with real times 1.4 → C the
room and its equipment, drawn 1.2 → C therapists with real qualifications 1.0 → D prescription, statutory and
private insurance, what to bring 0.9 → S the first appointment 0.6 → F 1.0.

**Two artistic moments.**
1. *The band you can pluck.* The hero band is the page's toy; it reappears in the footer, where plucking it sends
   the visitor to the booking form.
2. *Posture.* A vertical chain of 24 short segments (a spine drawn as a line, not anatomy) goes from slumped to
   upright as the visitor scrolls through the back-pain course.

**Transitions.** The arc is the shared object; each chapter starts where the arc's angle left off. Band colour
changes are a 0.6 s fill sweep along the band, not a crossfade. Flood: the booking section fills in the current
band colour once.

**Imagery without a shoot.** Rung 2: jointed lines, arcs, drawn wall bars and mats. No stock athletes, no body
silhouettes with red pain glows. Slots: the room, the team at work (consent).

**Copy voice.** Sie for a medical practice, du for a sports practice; decide once. Concrete times, what a
prescription covers, how long a session takes.

**Slop traps.** Woman on an exercise ball; "ganzheitlich"; blue-and-green medical gradients; a stat row of
"1000+ zufriedene Patienten"; a pain-point body map with glowing red spots.

---

## 9.6 Carpenter / joiner — "Maß" (measure twice)

**Concept angle.** A joiner's work starts and ends with measurement: pencil lines, dimension arrows, the square.
The page is drawn on, the way a workbench is: every image and section gets its dimensions in red pencil, and the
contact form is itself a dimension drawing.

**The one variable.** The board's surface, from rough-sawn to oiled: roughness 0.9 → 0.35, shown in the hero's
material and echoed by a planed-shaving counter in the margin.

**Hero scene.** L3: procedural oak (07 §3.12, growth rings from `fract(length(...))` plus fbm) lit by a
RoomEnvironment and one low workshop window light. The pointer drags a plane across the board: a lighter, smoother
stripe stays behind and a curled shaving (an instanced ribbon, 07 §3.13) peels off and settles with a contact
shadow. Dimension lines of the board draw themselves in red pencil (05 §10).

**Palette — "graphite on oak" (02 §17.3, with a darker fill)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.945 0.022 80 | `#F5ECDD` | sawdust on the bench |
| ink | 0.25 0.008 260 | `#1F2226` | graphite |
| mid | 0.52 0.07 65 | `#85603C` | oiled oak |
| deep | 0.23 0.01 255 | `#1A1D22` | the workshop at night |
| on-deep | 0.92 0.025 80 | `#EDE3D2` | pale maple |
| accent (lines) | 0.58 0.19 28 | `#D33C33` | carpenter's pencil |
| accent (fills) | 0.53 0.18 28 | `#BE3029` | same pencil, pressed harder |

Contrast: ink/paper 13.6 · mid/paper 4.8 · on-deep/deep 13.3 · line accent on paper 4.0 (lines and ≥ 24 px
numbers only) · paper label on fill accent 4.9. 02 §17.3 lists "paper label on accent 4.4"; with its own values it
computes to 4.0, below AA for button text, hence the darker fill token.

**Type.** Big Shoulders Display (Google, OFL) 700 caps for the hero and for dimension numerals. Host Grotesk (OFL)
17 px for text. Martian Mono (OFL) for dimensions and timber specifications.

**Architecture (≈ 12 screens, work first, 04 §4.4 C).** P hero 1.0 → C three finished pieces with label-value
facts (place, timber, year) 1.6 → **X "Vom Brett zum Möbel"** pinned 2.6 (rough → planed → joined → oiled) →
S what the workshop believes, one sentence 0.5 → H a gallery of joints and details 2.0 → D services and region as
a table 0.9 → C the workshop, drawn 1.0 → D the dimension-drawing enquiry form 1.2 → F 1.0.

**Two artistic moments.**
1. *Bemaßung.* The enquiry form is a line drawing of a cabinet with three dimension lines; the inputs sit on the
   lines (width × depth × height), and the drawing rescales live as numbers are typed.
2. *Dovetail.* One section border is a dovetail joint: the two sections' edges are SVG clip-paths with tails and
   pins that slide together as the visitor scrolls, closing exactly at the border.

**Transitions.** Red pencil lines cross borders (they are measuring the next thing). The dovetail border once.
Flood: the enquiry's sent state turns the whole drawing pencil-red for 700 ms.

**Imagery without a shoot.** Rung 2 and 3: procedural wood, drawn tools, one set of free-licence end-grain macros
graded to the paper. The finished pieces must be the workshop's own; until then those three slots are labelled
placeholders in `DONE.md`, and the collage shows drawings of the pieces instead.

**Copy voice.** Sie; a master's calm. Materials by species, dimensions in mm or cm, lead times in weeks.

**Slop traps.** Stock hands with a chisel; "Handwerk mit Leidenschaft"; wood texture as page background; slab
serifs with fake distress; hammer icons; sawdust particles that ignore light.

---

## 9.7 Electrician — "Stromlauf" (the circuit)

**Concept angle.** A house's wiring is invisible once the plaster is on. The page shows it: a schematic that the
visitor follows from the service entrance to the last socket, and at the end the visitor turns the light on.

**The one variable.** How much of the circuit is live: current pulses travel further along the conductors with
every section, and the rooms they reach light up. The ground goes from unlit to lit, the reverse of a "day" arc.

**Hero scene.** L1 SVG + canvas: a drawn single-line schematic with standard symbols (drawn by us, after the
DIN EN 60617 conventions) in on-deep line on the deep ground; small glowing pulses (accent, 3–4 px, additive) run
along the conductors at a slow, even speed; hovering a symbol names it in a 12 px mono label. The headline sits in
the "distribution board" rectangle of the drawing.

**Palette — "before and after the switch"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| deep | 0.20 0.015 255 | `#11161D` | an unlit room in the evening |
| on-deep | 0.93 0.02 85 | `#EEE7D9` | fresh plaster in lamplight |
| paper | 0.955 0.006 95 | `#F1F0EC` | finished plaster wall |
| ink | 0.22 0.012 260 | `#171B20` | graphite pencil on plaster |
| mid | 0.50 0.012 260 | `#5F636A` | conduit grey |
| accent | 0.85 0.13 82 | `#F8C562` | a 2700 K bulb |
| wire colours | brown `#78472A`, blue `#1F74BF`, green-yellow `#BBC92A` | | conductor insulation (diagram content only) |

Contrast: on-deep/deep 14.7 · ink/paper 15.2 · accent/deep 11.3 · ink label on accent 10.8 · accent/paper 1.4
(never on paper). The wire colours are content colours inside the diagram (02 §8 allows them), never UI.

**Type.** Barlow Condensed (Google, OFL) 700 caps for display; Barlow 400 for text. IBM Plex Mono for circuit
labels ("F3 · 16 A · Küche").

**Architecture (≈ 11 screens).** P hero 1.0 → S what the business does in one sentence 0.5 → **X "Vom Anschluss
zur Steckdose"** pinned 2.4 → D services as circuits (inspection, wallbox, solar, smart home) 1.3 → D emergency
service: phone number as the largest type on the page, hours 0.7 → C references with real places 1.2 → C how a job
runs, from survey to handover 1.2 → S the master's registration facts 0.6 → D enquiry 1.0 → F lit 1.0.

**Two artistic moments.**
1. *Licht an.* The final call to action is a real switch (a toggle with a satisfying 80 ms press). Flipping it
   floods the page from the switch's position (06 §3.4, circle from a point) from deep to lit paper. This is the
   page's one flood.
2. *The wall chase.* A section where the plaster is cut open along the conduit route: a scrubbed clip reveal that
   follows a path through a drawn wall, showing the cable inside.

**Transitions.** Conductors cross every border. Ground steps get lighter as more rooms are "live". The flood above.

**Imagery without a shoot.** Rung 2: the schematic world, drawn rooms. Rung 3: a graded copper-wire macro. Slots:
the team, the van, a finished distribution board.

**Copy voice.** Sie; emergency first, plain words for technical things, call-out fees stated if they exist.

**Slop traps.** Lightning-bolt logos; blue-yellow "energy" gradients; a printed-circuit-board background (that is
electronics, not house wiring); thumbs-up electrician stock; "Ihr Partner rund um Strom".

---

## 9.8 Hair salon — "Die Linie" (the cut line)

**Concept angle.** A haircut is decided by one straight line: where the blade goes. The page has that line, a hard
horizontal edge that moves down the page as the cut gets shorter, with hair above it and clean ground below.

**The one variable.** Length in centimetres, 30 → 12 cm, read from a fine comb scale at the right edge.

**Hero scene.** L1/L2 canvas: 600–900 strands hanging from the top edge, each a short Verlet chain of 8 points, in
ink with subtle sheen; the pointer combs them (strands part around it and spring back), and they end exactly on a
razor-straight cut line. The headline stands below the line on plaster. Phones: 250 strands, scroll sways them.

**Palette — "plaster and one cobalt chair" (02 §17.6)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.93 0.03 40 | `#FBE2D9` | blush plaster wall |
| ink | 0.22 0.02 30 | `#231715` | espresso |
| mid | 0.52 0.05 35 | `#835F55` | terracotta floor |
| deep | 0.20 0.018 30 | `#1E1311` | the back room |
| accent | 0.50 0.21 265 | `#2653D8` | the cobalt chair |

Contrast: ink/paper 14.0 · mid/paper 4.5 · accent/paper 5.1 (accent may be text) · paper label on accent 5.1 ·
accent/deep 2.9 (never on deep). The flood is cobalt, once.

**Type.** Le Murmure (Velvetyne, OFL) for display: tall, condensed, odd details, fashion without glamour clichés.
Switzer 400 for text. Prices in Switzer with tabular figures.

**Architecture (≈ 10 screens, type as navigation, 04 §4.4 H).** P hero 1.0 → S one sentence about the salon 0.5 →
C cuts as drawn profile silhouettes (outline only, no faces) 1.4 → **X "Der Termin"** pinned 2.2 (wash, cut,
finish; the line descends) → C colour 1.2 → D price list, two columns, by length 1.0 → C team names and
specialities 1.0 → D booking with real slots 1.0 → F cobalt 1.0.

**Two artistic moments.**
1. *Combing.* The hero strands, and the fact that they respond like hair.
2. *Colour travels.* In the colour section a swatch strand dyes from root to tip as it crosses the viewport (a
   gradient stop moving along the strand), one strand per colour service, colours named as the salon names them.

**Transitions.** The cut line is the shared object: every section begins below it. A "big word as door" (04 §4.2)
opens the price list and the team. Flood: the footer is the cobalt chair's colour.

**Imagery without a shoot.** Rung 2: strands, silhouettes, swatches. No models; the salon's own work photos only
with the clients' consent (Instagram posts count only with permission).

**Copy voice.** du in most salons; prices including length surcharges; time per service.

**Slop traps.** Pink and gold with a script font; glamour model stock; scissors icons; "Your beauty, our passion";
before/after with strangers.

---

## 9.9 Hotel or guesthouse — "Eine Nacht" (one night)

**Concept angle.** A stay is one night: arrival in the afternoon, the room, the evening, the view at blue hour,
breakfast. The page follows that night, carried by the brass key tag with the room number.

**The one variable.** The clock of a stay, 15:00 → 08:00, shown by the light in the view (afternoon, blue hour,
night, dawn) and by a small mono time beside the key tag.

**Hero scene.** L2/L3 procedural landscape at the hotel's real horizon line (a silhouette drawn from the actual
view, or from open elevation data): layered fog (07 §3.17, fog colour = CSS ground), still water with a slow
reflection, one lit window. Pointer moves the fog a few percent. Poster in HTML.

**Palette — "stone, pine and brass" (02 §17.5, plus blue hour)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.955 0.006 230 | `#ECF1F3` | morning mist |
| ink | 0.24 0.025 165 | `#14231C` | pine forest |
| mid | 0.52 0.03 220 | `#566D75` | granite |
| deep | 0.28 0.035 170 | `#162F26` | the forest at dusk |
| on-deep | 0.95 0.012 90 | `#F1EEE6` | warm room light |
| blue hour | 0.35 0.06 255 | `#243C59` | the lake at 18:30 in winter |
| accent | 0.72 0.11 80 | `#C99D4E` | brass key tag |

Contrast: ink/paper 14.3 · mid/paper 4.8 · on-deep/deep 12.4 · on-deep/blue hour 9.8 · accent/deep 5.7 · ink
label on accent 6.5 · accent/paper 2.2 (never on paper). The only palette with two temperatures, because they are
the story: cold outside, warm inside.

**Type.** Zodiak (Fontshare, ITF) 400 roman for display and room numbers (no italic in headlines). General Sans
(Fontshare, ITF) 400 for text.

**Architecture (≈ 12 screens, offer early, 04 §4.4 E).** P hero 1.0 → D rooms as an offset grid with facts
(m², guests, view, price from) 2.8 → C the host's letter 1.0 → **X "Eine Nacht"** pinned 2.6 (afternoon, blue
hour, night, dawn) → D breakfast and house times 1.0 → C surroundings with walking times on a drawn map 1.3 →
D booking hand-off 0.8 → F night 1.0.

**Two artistic moments.**
1. *The key tag.* A brass tag hangs from the top of the rooms section as a small pendulum (Verlet, 2 points + ring)
   that swings when nudged; choosing a room engraves its number; the tag becomes the booking button.
2. *The window.* A full-screen view out of "your" room in which only the light changes with scroll: fog lifts,
   the water turns blue-hour, stars appear, dawn comes. No text except the time.

**Transitions.** Image hand-off from the room grid into the window scene (06 §3.5, the window opens). Ground
scrubbed through blue hour into night. Flood: the booking hand-off fills with brass light behind the button.

**Imagery without a shoot.** Rooms must be the hotel's own; until then, plan views of each room in ink line
(not isometric clip art, 08 S75) and the procedural landscape. Free-licence landscape photos only of the named
region, captioned as the region, never as "our view".

**Copy voice.** Sie; check-in and check-out times, walking minutes, what breakfast includes.

**Slop traps.** Infinity-pool stock; "Ihr Zuhause auf Zeit"; gold serif luxury; a date picker as the whole hero;
drone flyover stock clips.

---

## 9.10 Winery — "Ein Jahr am Hang" (a year on the slope)

**Concept angle.** Wine is a place and a year. The page is the winery's real slope, drawn as contour lines with the
vine rows along them, and it scrolls through one vintage, from the first buds to the bottle.

**The one variable.** The vintage calendar, April → the following spring: the slope's colour and the vine rows
change with the season (bud green, summer, harvest gold, bare winter), and a mono date runs in the margin.

**Hero scene.** L2 contour field (07 §3.19) computed from the vineyard's real elevation model (German states
publish open terrain data; check the licence, often dl-de/by-2-0, and credit it), with short parallel strokes for
the vine rows. The pointer acts as the sun: a hillshade term turns the contours lighter on the slope facing it.

**Palette — "limestone and grape skin"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.952 0.016 92 | `#F3EFE3` | limestone soil |
| ink | 0.23 0.045 345 | `#2C1422` | grape skin |
| mid | 0.50 0.05 340 | `#77586C` | must |
| deep | 0.22 0.03 20 | `#271515` | the cellar |
| on-deep | 0.93 0.025 85 | `#F0E7D6` | label paper |
| accent | 0.74 0.13 78 | `#D7A03D` | vine leaves in October |

Contrast: ink/paper 14.9 · mid/paper 5.4 · on-deep/deep 14.2 · accent/deep 7.5 · ink label on accent 7.3 ·
accent/paper 2.0 (never on paper). The accent arrives with the harvest beat and stays in the cellar.

**Type.** Bodoni Moda (Google, OFL) at a high optical size, 500, for display: the engraved label tradition. Hanken
Grotesk (OFL) 400 for text. Tabular Hanken for analysis values (alcohol, residual sugar, acidity).

**Architecture (≈ 11 screens).** P hero 1.0 → S one sentence about the estate 0.5 → **X "Ein Jahr am Hang"**
pinned 3.0 (four seasons) → D the wines with analysis and price 1.6 → **H the sites** (Lagen) as a horizontal
strip, each with its soil 2.2 → C the family's letter 0.9 → D tastings and farm shop hours 1.0 → F dusk on the
slope 1.0.

**Two artistic moments.**
1. *The real slope.* The contour lines are true elevation data of the named site; on phones the slope is a
   pre-rendered still with the same lines.
2. *Digging down.* A soil profile in section: scrolling digs from the vines through topsoil into slate, loess or
   limestone to root depth, each layer a small procedural shader texture and a depth readout in metres.

**Transitions.** Season changes are OKLCH scrubs. The vine-row strokes continue across borders. Flood: the
harvest beat floods the slope gold once.

**Imagery without a shoot.** Rung 2: contours, soil sections, label artwork. Free-licence vineyard photos only from
the same region, captioned as the region. Slots: the family, the cellar, the bottles.

**Copy voice.** Sie, or du for a young estate; hectares, site names, soil, grape varieties, analysis. No youth
targeting in alcohol advertising.

**Slop traps.** Wine splashing in a glass; grape bunch stock; burgundy and gold; cork textures; "edle Tropfen";
"Tradition seit Generationen" with nothing behind it.

---

## 9.11 Law firm — "Schwärzung" (redaction lifted)

**Concept angle.** Legal problems feel like a page you cannot read. The firm's job is to make it readable. The page
starts as dense statute text and the firm's plain answer surfaces from it.

**The one variable.** Clarity: the share of the page's text that is legible, rising from a blurred mid-grey wall to
plain ink. A margin number (Randnummer, as in legal commentaries) counts the chapters.

**Hero scene.** L0/L1 typographic scene: a full screen of real statute text (German statutes are public-domain
official works, § 5 UrhG; choose the sections of the firm's practice area) set at 14 px in mid grey, slightly
blurred. A soft reading lens follows the pointer and sharpens what it passes (CSS mask, 07 §3.20 idea, no WebGL).
The headline stands in ink above the wall. On touch the lens follows scroll along a fixed line.

**Palette — "ivory, ink and a wax seal" (02 §17.7)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.958 0.012 90 | `#F4F1E8` | laid paper |
| ink | 0.21 0.03 260 | `#101826` | fountain-pen ink |
| mid | 0.50 0.02 255 | `#5C646F` | pencil notes |
| deep | 0.28 0.04 155 | `#182F20` | leather-bound commentary |
| on-deep | 0.94 0.015 90 | `#EFEBE0` | ivory |
| accent | 0.46 0.14 25 | `#972E2D` | sealing wax |

Contrast: ink/paper 15.7 · mid/paper 5.3 · on-deep/deep 12.1 · accent/paper 6.8 (text allowed) · paper label on
accent 6.8 · accent/deep 1.9 (never on deep). No grain, or ≤ 4 %.

**Type.** Libre Caslon Display (OFL) for display, Libre Caslon Text 18 px for reading, Schibsted Grotesk (OFL)
for interface text and margin numbers.

**Architecture (≈ 10 screens, calm, 04 §4.4 G).** P hero 1.0 → D practice areas as numbered chapters on
hairlines 1.3 → C partners at equal size with admission year and specialist titles they actually hold 1.2 →
**X "Wie ein Mandat beginnt"** three steps 2.0 → D typical cases, anonymised, from the client's own summaries 1.0 →
S fees explained (statutory fees or hourly) 0.6 → C the office and how to get there 1.0 → D secure contact 0.9 →
F deep green 0.9.

**Two artistic moments.**
1. *Redaction lifts.* In the mandate scene, black bars over a paragraph lift word by word (a variant of 01 §7.6)
   to reveal the plain-language answer to one typical question.
2. *The seal.* The only accent moment: when the contact form is sent, a wax-red seal presses onto it (scale
   1.08 → 1, 120 ms) with a small ink-spread mask around the edge.

**Transitions.** Hairlines carry across borders; no colour scrubs except into the deep partners section and the
footer. Flood: none in red. The deep green footer is the page's single full-colour ground (02 §3 allows the flood
in the darkest ramp step).

**Imagery without a shoot.** Typography is the image; partners' real portraits later. No Justitia, no gavel, no
scales, no rows of law books.

**Copy voice.** Sie, precise, short. No guarantees of outcome; advertising for lawyers must stay factual, and
specialist titles only if held (check `LEGAL-DE.md`).

**Slop traps.** Navy and gold; marble textures; handshake stock; "Ihr gutes Recht in besten Händen"; "kompetent,
zuverlässig, persönlich" (08 §3 G).

---

## 9.12 Tax advisor — "Vom Schuhkarton zum Bescheid" (from shoebox to assessment)

**Concept angle.** Clients arrive with a box of receipts; they leave with order. The page performs that sorting.

**The one variable.** Order: from a loose heap of receipts to aligned columns to one finished document. A
highlighter stroke marks what matters at each stage.

**Hero scene.** L3: 300–600 receipt slips (thin instanced planes with a procedural thermal-print texture and a
slight curl) lie loose on a desk plane with contact shadows (07 §3.13, §2.3). The pointer blows them a little; the
first scroll starts sorting them into columns. Poster: the heap, still.

**Palette — "receipt paper and a highlighter"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.965 0.006 100 | `#F4F4EF` | receipt paper |
| ink | 0.25 0.03 255 | `#182230` | ballpoint blue-black |
| mid | 0.50 0.025 255 | `#5A6472` | carbon copy |
| deep | 0.26 0.03 255 | `#1A2532` | the folder |
| on-deep | 0.95 0.008 100 | `#EFEFE9` | the assessment notice |
| accent | 0.91 0.17 105 | `#F3E749` | highlighter |

Contrast: ink/paper 14.5 · mid/paper 5.4 · on-deep/deep 13.4 · ink on accent 12.4 · accent/paper 1.2. The accent
is never text and never a button colour on paper: it is only the highlight stroke *under* ink text and the
button fill on deep with an ink label.

**Type.** Schibsted Grotesk (OFL) 800 for display, 400 for text: newspaper solidity and good figures. Martian Mono
(OFL) for amounts and dates, tabular, slashed zero.

**Architecture (≈ 10 screens).** P hero 1.0 → S for whom the office works 0.5 → **X "Vom Schuhkarton zum
Bescheid"** pinned 2.6 → D services by client type with fee basis 1.3 → D deadlines calendar 1.0 → C team with
qualifications 1.0 → D how documents are exchanged (only the tools actually used) 0.8 → D contact 0.8 → F 1.0.

**Two artistic moments.**
1. *Self-sorting receipts.* The pinned scene: heap → columns → a single sheet, the highlighter drawing over the one
   number that matters at the end.
2. *The next deadline.* A calendar strip computed from today's date marks the next real filing deadline with a
   hand-drawn highlighter stroke (an SVG path with a rough edge, drawn on view). Deadlines come from
   `CONTENT-SOURCES.md` and are checked each year.

**Transitions.** Sorting columns become the grid of the next section. Ground stays paper except the deep folder
sections. Flood: the contact section fills with highlighter yellow behind ink type, once.

**Imagery without a shoot.** Rung 2: procedural receipts and documents; team portraits later. No calculators,
glasses on spreadsheets, piggy banks, upward arrows.

**Copy voice.** Sie; plain, numbers sourced, no promises of savings; professional advertising must stay
factual (check `LEGAL-DE.md`).

**Slop traps.** Blue corporate gradients; "Ihr Partner in Steuerfragen"; stat rows of clients served; three
pricing tiers.

---

## 9.13 Architecture studio — "Sonnenstand" (the sun study)

**Concept angle.** Architects test a design by moving the sun across a white model. The page is that test: the
studio's buildings as white massing, shadows sweeping from morning to evening.

**The one variable.** Sun position, 06:00 → 20:00 (azimuth and elevation for the studio's latitude), shown by the
shadows and by a mono time and angle readout.

**Hero scene.** L3 three.js: white card-like massing models (extruded from the studio's real project footprints, or
neutral massing until supplied), a ground plane, one directional "sun" with soft shadows (the scene's only
shadow-casting light, 07 §5), RoomEnvironment for fill, AgX tone mapping, telephoto camera (fov 24°). The pointer
moves the time of day; scroll continues it.

**Palette — "model card and concrete"**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.965 0.004 90 | `#F4F3F0` | model card |
| ink | 0.20 0.005 260 | `#151618` | graphite |
| mid | 0.52 0.01 260 | `#66696F` | tracing paper over a drawing |
| deep | 0.30 0.01 60 | `#322D29` | board-marked concrete in shade |
| on-deep | 0.94 0.006 90 | `#EDEBE7` | daylight on concrete |
| accent | 0.78 0.15 65 | `#F8A13F` | low evening sun |

Contrast: ink/paper 16.4 · mid/paper 5.0 · on-deep/deep 11.5 · accent/deep 6.6 · ink label on accent 8.8 ·
accent/paper 1.9 (never on paper). The accent exists only as sunlight in the scene and on the contact button.

**Type.** Hubot Sans (Google, OFL) with its width axis: display at wide width, 600; text at normal width, 400.
JetBrains Mono for coordinates, areas, phases.

**Architecture (≈ 12 screens, work is the hero, 04 §4.4 F).** P hero 1.0 → D project index with a following image
(05 §28) 1.6 → **X "Ein Tag auf dem Grundstück"** pinned 2.6 → C one project in depth with its section drawing
2.0 → S the studio's position in one paragraph 0.6 → C studio and team 0.9 → D service phases as one line from
first sketch to handover 1.0 → D contact 0.8 → F 1.0.

**Two artistic moments.**
1. *The sun study.* The pinned scene: shadows rotate and lengthen while three sentences about light and site pass.
2. *The section cut.* In the project chapter a cutting plane moves through the building's drawing (a clip-path line
   travelling vertically), revealing the section behind the elevation.

**Transitions.** Shadows cross borders (the next section starts in the last frame's shadow). Plan → model morph
between index and hero is optional. Flood: evening light turns the contact section amber once.

**Imagery without a shoot.** The studio's own drawings and renders are the imagery; architects always have plans.
Without them: neutral massing and line drawings. Never free-licence architecture photos presented as their work.

**Copy voice.** Sie, or du for a young studio. Project, place, year, size, phase, client (with permission).

**Slop traps.** Glass-and-concrete stock with lens flare; a Swiss grid template with Helvetica clones; "Räume, die
begeistern"; isometric clip art.

---

## 9.14 Local shop / florist — "Heute im Eimer" (what's in the buckets today)

**Concept angle.** A florist's shop is its buckets: what came from the market this morning. The page is a daily
shop window that changes like the real one, and one flower opens across the page.

**The one variable.** The bloom: a single flower opens from bud to full as the visitor scrolls. Its species and the
accent colour change with the season.

**Hero scene.** L3 parametric flower: petals as curved, slightly translucent planes (`MeshPhysicalMaterial` with
sheen 0.4 and a fake back-light term), stamen as instanced points; the pointer is a breeze. The bloom opens with
scroll. Species by season: tulip (spring), poppy (summer), dahlia (autumn), amaryllis (winter). For a non-florist
shop, the same recipe holds with the shop's emblematic object.

**Palette — "greenhouse with a seasonal flower" (02 §17.8)**

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.965 0.012 110 | `#F4F4EB` | greenhouse glass, morning |
| ink | 0.23 0.04 150 | `#0E2213` | dark leaf |
| mid | 0.50 0.06 145 | `#4D6D4E` | stem |
| deep | 0.27 0.05 152 | `#112D1A` | wet leaves in shade |
| on-deep | 0.95 0.02 110 | `#EFF0E1` | white petal |
| accent spring | 0.65 0.20 0 | `#E94B8A` | peony |
| accent summer | 0.65 0.19 35 | `#EB5833` | poppy |
| accent autumn | 0.55 0.18 15 | `#C4334F` | dahlia |
| accent winter | 0.50 0.17 25 | `#B02A2D` | amaryllis |

Contrast: ink/paper 15.1 · mid/paper 5.3 · on-deep/deep 12.8 · ink label on spring/summer accent 4.7 / 4.8 ·
paper label on autumn/winter accent 4.8 / 5.9 (the label colour flips with the season, because the darker
accents fail with ink: 3.1 and 2.5).

**Type.** Gambarino (Fontshare, ITF) for display: bouncy curves that grow. Instrument Sans (OFL) 400 for text.
Prices in Instrument Sans tabular figures.

**Architecture (≈ 11 screens, offer early, 04 §4.4 I).** P hero 1.0 → D "heute im Eimer": today's stems and prices,
updated by the owner from a simple data file 1.2 → **X "Vom Großmarkt bis zur Vase"** pinned 2.2 (market at 5 am,
the cut, the bouquet) → C bouquets as botanical drawings 1.4 → C the seasonal ring 1.2 → S one sentence about the
shop 0.5 → D ordering and delivery zones with cut-off times 1.0 → D occasions, including funerals in a quiet tone
1.0 → F deep leaf 1.0.

**Two artistic moments.**
1. *The diagonal cut.* Florists cut stems at an angle. Section borders are one straight diagonal cut (a clip-path
   at 28°, 06 §3.3 knife edge) that slices through as the visitor scrolls; the same angle is the logo's cut.
2. *The seasonal ring.* A ring of 52 weeks with each week's flower in its own colour; the current week is open,
   the rest are buds.

**Transitions.** The diagonal cut at every major border; the bloom persists as a small fixed object at the margin
between scenes. Flood: the order confirmation fills in the season's accent.

**Imagery without a shoot.** Rung 2: botanical illustration from one hand, or the procedural flower. No stock
bouquets presented as the shop's. Owner's own photos later (they usually have hundreds on their phone).

**Copy voice.** du in most shops, Sie for funeral flowers. Stems, prices, delivery cut-offs, the market day.

**Slop traps.** Watercolour floral clip art; pastel pink everything; script fonts; falling petal particles;
"Blumen sagen mehr als Worte".

---

## 9.15 · Choosing between near neighbours

| If the brief is… | And the owner has… | Start from | Change |
|---|---|---|---|
| a bakery-café | a strong coffee programme | 9.2 extraction | add the bakery's shelf list as the dense section |
| a café that bakes | ovens on site, early hours | 9.1 the score | add the coffee menu as a D section |
| a wine bar | a cellar list, no vineyard | 9.3 the pass | swap tickets for bottle tags, keep the evening clock |
| a dental practice | modern equipment, anxious patients | 9.4 breath | the line follows the bite curve; floor-plan route stays |
| an osteopath or massage | no gym equipment | 9.4 breath | keep the calm, drop the timetable, add session lengths |
| a sports physio | a gym and courses | 9.5 range of motion | du voice, louder type, band progression stays |
| a plumber or heating engineer | emergency service | 9.7 circuit | pipes instead of conductors, water temperature as the variable |
| a guesthouse with a café | breakfast as the selling point | 9.9 one night | make breakfast the pinned scene's last beat and the CTA |
| a notary | real-estate focus | 9.11 redaction | swap the lens for a deed being signed and sealed |
| an interior designer | finished rooms | 9.13 sun study | sun moves through one interior instead of massing |
| a deli or wine shop | a changing range | 9.14 buckets | "heute im Regal", the producer map as the pinned scene |

---

## 9.16 · Recipe check before the art director signs the concept

1. The angle is one sentence that no competitor in the same street could also say about themselves.
2. The variable is visible in the hero, changes in at least three scenes, and ends somewhere in the footer.
3. The hero headline obeys 0.1 (one face, one weight, one style; any label or coloured line deliberate).
4. Every palette token has a material source sentence, and every text/ground pair used on the page is in the
   contrast line (computed, not estimated).
5. The type pairing is free-licensed, self-hosted, and not on the reflex lists.
6. The rhythm row has its heights written; pinned + horizontal ≤ 35 %; tallest ÷ shortest ≥ 4.
7. Both artistic moments are named and belong to the trade; neither is a generic effect.
8. Each border has a named hand-over; the page has exactly one flood.
9. The imagery rung is named; every empty photo slot is listed in `DONE.md`.
10. The slop traps of the trade were read aloud by the writer against the draft copy.
