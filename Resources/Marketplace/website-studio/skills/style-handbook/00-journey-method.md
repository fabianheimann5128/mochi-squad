# Chapter 00 · The journey method

> For the art director (writes the method's output into `CONCEPT.md` and signs it off) and the builder (builds from the score, not from
> a list of effects). The writer supplies every number the variable shows. This chapter is the order of work for an
> immersive one-pager, top to bottom: **concept angle → the one visible variable → the motion score → section
> hand-overs → the ending.** The vocabulary lives elsewhere; this chapter tells you which word comes when.
>
> Sources inside the handbook: 01 §1 (house bar: one protagonist), 01 §8 (how sections hand over), 04 §3.5 and
> §4 (lengths, beats, hand-over table), 05 §0 (motion tokens), 05 §12 (pinned scene), 05 §19 (persistent
> elements), 05 §37 (the motion score), 06 §3 (hand-overs, canonical ground scrub §3.1), 06 §7 (endings),
> 07 §1 (the L0–L4 ladder), 09 §0.1 (house constants), IMMERSION §1–§3, CRAFT-FLOOR §2–§5.
> Where a chapter disagrees with this one, 09 §0.1 wins.

---

## Quick reference

| Step | Output (one line each in `CONCEPT.md`) | Blocks if |
|---|---|---|
| 1 · Angle | one sentence a customer understands and no neighbour could say | it fits any business in the same street |
| 2 · Variable | name, unit, start value → end value, where it is seen | it is invisible in the hero or does not end in the footer |
| 3 · Score | one row per screen: beat, family, variable value, entry, hold, hand-over, ground L | two neighbouring rows have the same entry, or nothing changes for > 1.5 screens |
| 4 · Hand-overs | one named hand-over per border, one flood per page | a border is a hard horizontal edge with nothing crossing it |
| 5 · Ending | the variable's end state + address, phone, hours, main action as the largest elements | the footer is a grey link grid |

House constants used throughout (09 §0.1): 10–16 desktop screens; each pin ≤ 300 vh (phones ≤ 180 vh); pinned +
horizontal ≤ 35 % of the page; accent ≤ 4 % of seen pixels outside exactly one flood; hero = one line + one-sentence
lead + one action, hero display ≥ 96 px at 1440 and ≥ 42 px at 390, line height ≥ 0.80; section display ≥ 72 px;
body 17–18 px plus the spoken role (24–42 px) for story paragraphs; gutter `clamp(16px, 5vw, 80px)`; easing only by
token (`--ease-out`, `--ease-curtain`, `--ease-quint`, `--ease-snap`, `--ease-soft`, 05 §0).

**Owner's rule (03.12.2026, absolute).** No headline in which a word or phrase switches to italic, another family or
another weight. A label above a headline (the hero included) and a grey or coloured word or second line are tools:
deliberate for the concept, never a reflex (CRAFT-FLOOR §2). Emphasis comes
from size, line breaks, scale against the image and the words themselves. Nothing in this chapter, its examples or
its worksheet does otherwise.

---

## 1 · The concept angle

**What it is.** The one idea only this trade, and ideally only this business, owns. It is written as a sentence a
customer would understand, not as a design term ("warm and modern" is not an angle).

**How to find it (in this order).**
1. The writer's facts first: read `CONTENT-SOURCES.md` for what the business does that is physical, timed or countable
   (the bake, the lead time, the opening hour, the number of steps in a first appointment).
2. List five gestures, tools or materials that belong to the trade's hands, not to its marketing (a blade cut, a
   frosted door, a plane, a pencil line, a key tag). 09 gives one per trade; treat it as the one to beat.
3. Pick the one that can **change**. A gesture that cannot change over scroll is a logo, not an angle.
4. Write the sentence. Test it with the street test (09 §9.16 item 1): could the competitor two doors down say it
   too? Then make it narrower.

**Slop vs. crafted.** Slop: "Quality and passion since 1998" turned into a hero with a stock photo. Crafted: one
material behaviour of the trade that the visitor watches change from the first frame to the footer.

---

## 2 · The one visible variable

**What it is.** The single quantity the visitor sees change from hero to footer (CRAFT-FLOOR §5, IMMERSION §2). It
is the spine of the score: every section either moves it or rests on its current value.

**Criteria (all five, studio rule).**

| Criterion | Test |
|---|---|
| Visible in the hero | two frames of the hero one second apart, or at 0 % and 100 % of the first screen, differ at a glance |
| Has a unit or a clear end state | mm, °C, breaths per minute, rings, roughness, frost; or night → morning |
| Belongs to the trade | the variable explains something true about the work (09 §9.4: breathing rate; 09 §9.6: surface roughness) |
| Changes in ≥ 3 scenes | it advances in the hero, at least one pinned scene and the ending |
| Has an honest source | every number it shows is in `CONTENT-SOURCES.md` (05 checklist item 10); estimates say so |

**Where the variable is seen (pick two carriers, one big, one small).**

| Carrier | Example | Chapter |
|---|---|---|
| the hero scene's own parameter | shader uniform `uFrost`, opening of a cut, ring count | 07 §3.2, §3.12 |
| ground colour | the day runs from proof to oven to night | 02 §7, 06 §3.1 |
| a persistent element | a clock, a gauge, a counter in a fixed corner, 11–13 px tabular figures | 05 §19, 04 §5.4 |
| a shared object | a line, a thread, a stroke that crosses every border | 01 §7.4, 06 §3.9 |
| type | weight or width of one word tied to scroll | 03 §7.3 |

**Shape of the curve.** Most variables run one way (0 → max). Some arc (calm → tense → calm). Write which. A
variable that reaches its end before 70 % of the page leaves the second half without a driver (IMMERSION §2).

**Never:** a generic progress bar as the variable (05 §19 slop); a variable that only lives in a label; a number
invented to have something to count.

---

## 3 · The motion score

**What it is.** A timeline table of the page with one row per screen (1 screen = 100 vh at 1440 × 900). It extends
05 §37 (entry · hold · handover per section) with the variable, the ground and the phone version, so the whole page
can be read as a film before anything is built.

**Columns.**

| Column | Content |
|---|---|
| Screens | from–to, cumulative (0.0–1.0, 1.0–1.6 …) |
| Beat | opening, tension, proof, people, offer, ending (04 §4.1) |
| Family | P poster, S statement, D dense, C collage, X pinned, H horizontal, F footer (04 §3.4) |
| Variable | the value at the end of the row |
| Entry | how the section arrives: the technique by chapter § (05 §1 line rise, 05 §3 shaped mask, 06 §3.2 sheet …) |
| Hold | what moves while the visitor reads; usually nothing |
| Hand-over | what crosses into the next row (§4 below) |
| Ground (OKLCH L) | the ground lightness; text flips where it crosses 0.60 |
| Phone | what changes at 390: pin length, horizontal → vertical, cursor effects off |

**Density rules (05 §37, restated as targets).**
- One thing moves at a time in the reader's focus; parallel motion only at different depths.
- Rest after action: at least 0.5 screen of calm reading after each pinned scene (studio rule).
- ≥ 5 entry families on the page, no two neighbouring rows with the same entry.
- Nothing static for more than 1.5 screens in a row; the variable or a hand-over must move (studio rule).
- Reveals by token only: `--ease-out` or `--ease-curtain` per screen, never both on the same screen (05 Rule 0.2);
  UI on `--ease-quint`; page cuts and menu panels on `--ease-snap`; opacity on `--ease-soft`; `linear` only inside
  scrubbed timelines and marquees.
- Pins: each ≤ 300 vh (phones ≤ 180 vh, at most one pin on phones, no horizontal pin on phones); pinned +
  horizontal ≤ 35 % of the page.
- Accent: ≤ 4 % of seen pixels outside the one flood; the flood is planned in the score, not discovered in the build.

**How to write it.** Fill the Screens and Beat columns first (the architecture, 04 §4.4 and 09's rhythm rows), then
the Variable column (it must climb), then Entry and Hand-over, then Ground. Only then pick techniques from the
effect index (chapter 10). Writing effects first produces a sampler, not a film.

**Pause test (05 §37).** Before sign-off the art director screenshots the build at every 10 % of each pinned scene and every
300 ms of each reveal; every frame must be a composed image.

---

## 4 · Section hand-overs

**What it is.** What the last 10 % of one section gives the first 10 % of the next (04 §4.2). The rule from 01 §8:
never hand over with a hard horizontal edge alone; something crosses the edge or the stage stays and changes.

**The menu (pick one per border, never the same one three times in a row).**

| Hand-over | Reference | Best for |
|---|---|---|
| Ground scrub | **06 §3.1, canonical**: scrubbed over 40–60 vh, `color-mix(in oklch, …)`, text flips once when ground L crosses 0.60 | the variable is light or temperature |
| Shared object crosses | 01 §7.4, 06 §3.9 | the variable has a body (line, stroke, thread) |
| Sheet rises over | 06 §3.2, 04 §4.2 overlap | calm trades; offer and booking sections |
| Curtain / wipe | 06 §3.3, on `--ease-curtain` | a cut in tone (story → offer) |
| Circle from a point | 06 §3.4 | the single flood |
| Image grows into next | 06 §3.5, 05 §20 (inner scale ≤ 1.2) | proof → people |
| Type becomes next headline | 06 §3.6 | statement → section |
| Stacking cards | 06 §3.7, 05 §16 (darken with an overlay, never `filter`) | steps, services |
| Silence | 04 §4.2 hard cut with silence | before or after the loudest scene |

**Rules.**
- 04 §4.2's sRGB mix and 05 §18's time-triggered `background-color` transition are superseded by 06 §3.1.
- Exactly one flood per page; it is the strongest accent moment and usually leads into the offer or contact.
- A hand-over must keep the hero headline and main action readable at every progress value.

---

## 5 · The ending

**What it is.** The last screen is the second most remembered after the first (06 §7.1). It closes the variable and
hands over the practical data.

**Recipe.**
1. The variable reaches its end state and stops visibly (the night falls, the frost is gone, the last ring closes).
2. Address, phone, hours and the main action are the largest elements of the footer, in the brand type (06 §7.3).
3. One rhyme with the opening: the hero object returns in its end state, or the wordmark rises as a bookend.
4. No newsletter nobody asked for, no four columns of 13 px links; Impressum and Datenschutz reachable and designed.

---

## 6 · Worked example A · General practice "Milchglas"

> An original concept, written for this chapter; it is a near neighbour of 09 §9.4 ("Atemzug") and uses that
> recipe's palette and contrast values. Numbers in quotes are placeholders for facts from `CONTENT-SOURCES.md`.

**Angle.** Behind the frosted glass of the treatment-room door there is no mystery: the page clears the glass while
the visitor learns, step by step, what happens at a first appointment. Every German practice has that door; the
glass is privacy, and clearing it is information, not exposure (the room behind it is drawn and empty).

**Variable.** Frost of one pane of etched glass, 100 % → 0 %, carried by the hero shader's `uFrost` uniform (blur
radius and etch-grain amplitude) and by a small mono readout "noch 4 Fragen" → "keine Fragen mehr" in the margin
(the four questions are the four steps of the first visit, so the count is true by construction). Shape: one way.

**Hero.** L2 (07 §1) fragment shader over a line drawing of the treatment room (rung 2 imagery, 09 §0.2): etched
glass as noise-driven frosted blur; under the pointer a soft clear circle of 90 px follows on `--ease-quint`
(07 §3.20, pointer lens), and over the first screen the frost drops 100 → 85 %. Passes IMMERSION §1: two frames a
second apart differ (the etch grain drifts slowly). Pause toggle visible (07 §2.6). Headline bottom-left, one face,
one weight, one style; it needs no label here:

```html
<h1 class="t-hero">Was hinter der Tür passiert, wissen Sie vorher.</h1>
<p class="t-lead">Hausarztpraxis in »Ort«, Termine auch am selben Tag.</p>
<a class="btn" href="#termin">Termin buchen</a>
```

**Palette and type.** Tokens and computed contrast from 09 §9.4 (paper L 0.972, deep L 0.33, coral accent only on
"Termin buchen" and the open-now dot). Display ≥ 96 px at 1440 with line height 0.90; body 18 px (older patients);
the spoken role at 28 px for the doctor's letter.

**Motion score (≈ 11 screens, pin 2.4 = 22 %, no horizontal pin).**

| Screens | Beat · family | Variable | Entry | Hold | Hand-over | Ground L | Phone |
|---|---|---|---|---|---|---|---|
| 0.0–1.0 | opening · P | frost 100 → 85 % | scene fades from poster frame, line rise 05 §1 on `--ease-out` | etch grain drifts | the pane's clear circle becomes a dot that drops into the next section (shared object) | 0.97 | lens follows touch on press only |
| 1.0–1.6 | tension · S | 85 → 75 % | statement in the spoken role, line rise | still | silence 0.3 screen | 0.97 | same |
| 1.6–2.7 | people · C | 75 → 65 % | portrait slot via shaped mask (05 §3, door-shaped arch) | still | image grows into the steps (06 §3.5) | 0.97 | portrait full width |
| 2.7–5.1 | proof · X "Ihr erster Termin" | 65 → 10 % (4 questions → 0) | pinned 240 vh (05 §12), four steps as sheets (06 §3.2) | pane clears one quarter per step | sheet rises over the treatments | 0.97 → 0.33 (06 §3.1 scrub over 50 vh at the last step; text flips at 0.60) | pin 160 vh, steps stacked |
| 5.1–5.7 | rest · S | 10 % | type becomes headline (06 §3.6) | still | ground scrub back 0.33 → 0.97 | 0.33 → 0.97 | same |
| 5.7–7.1 | offer · D treatments | 10 → 5 % | expandable index, items on `--ease-quint` | still | list hover with following drawing (05 §28), off on phones | 0.97 | accordion |
| 7.1–8.3 | offer · C floor plan | 5 → 2 % | SVG plan draws (05 §10) | dot walks street door → waiting room, scrubbed | the dot stops at the reception desk, which becomes the hours table | 0.97 | plan rotated to portrait |
| 8.3–9.2 | offer · D hours + emergencies | 2 % | stacking cards (05 §16, overlay darkening) | still | **the flood**: coral circle from the reception desk (06 §3.4) | 0.97 → coral tint 12 % | same |
| 9.2–10.0 | ending · D booking | 0 % | form fields line rise | still | sheet rises into the footer | 0.97 | same |
| 10.0–11.0 | ending · F | 0 % | wordmark bookend (06 §7.3) | the pane is clear; behind it the drawn room with the morning window | — | 0.33 | same |

**Ending.** The last frame shows the clear pane with the drawn room behind it; beside it, at display size, the phone
number, the address, today's hours and "Termin buchen". The readout says "keine Fragen mehr".

**Slop traps avoided.** ECG line, blue cross, stock doctor, particles of any kind (07 §4 avoid list), a custom
cursor (05 §26: a dot-and-ring follower is slop on a practice site), loader (default none).

---

## 7 · Worked example B · Joinery "Jahresringe"

> Original concept for this chapter; a near neighbour of 09 §9.6 ("Maß"), using its palette, the darker pencil fill
> `#BE3029` (paper label 4.9 : 1) and its type. Ring count and lead time come from the workshop.

**Angle.** The workshop builds from boards whose trees took longer to grow than any piece takes to make. The page
grows a cross-section of the workshop's own board ring by ring, and the last, thinnest ring is drawn in pencil: the
piece the visitor will order.

**Variable.** Growth rings of one end-grain section, 0 → "N" (N = the counted rings of a real board in the
workshop, photographed or counted by the owner; if unknown, the variable becomes rings drawn without a number and
the readout is dropped). Carried by the hero shader's `uRings` uniform and a margin counter in tabular figures.
Shape: one way, with the pencil ring added after the bark in the footer.

**Hero.** L2 procedural end grain (07 §3.12: rings from `fract(length(uv) * uRings)` plus fbm for wobble, rays for
the medullary rays of oak); a raking workshop light follows the pointer at a low angle so the saw marks show
(02 §9a pointer light, damped 0.6 s). Over the first screen 0 → 30 rings grow from the pith. Headline:

```html
<h1 class="t-hero">Gewachsen in »140« Jahren. Gebaut in »sechs« Wochen.</h1>
<p class="t-lead">Möbel nach Maß aus der Werkstatt in »Ort«.</p>
<a class="btn" href="#anfrage">Stück anfragen</a>
```

The two sentences break onto two lines; emphasis comes from the line break and the scale against the end grain,
nothing else.

**Motion score (≈ 13 screens; pin 2.8 + horizontal 1.6 = 34 %).**

| Screens | Beat · family | Variable | Entry | Hold | Hand-over | Ground L | Phone |
|---|---|---|---|---|---|---|---|
| 0.0–1.0 | opening · P | rings 0 → 30 | scene from poster frame, line rise on `--ease-out` | raking light | the outermost ring's edge becomes a pencil line running down the margin (shared object) | 0.945 | light follows device tilt off; slow auto sweep |
| 1.0–2.6 | proof · C three pieces | 30 → 50 | collage, images by clip wipe (05 §2, `--ease-curtain`) | parallax 0.9/1.1 (05 §17) | image grows into the pin (06 §3.5) | 0.945 | two images, stacked |
| 2.6–5.4 | tension · X "Vom Stamm zur Bohle" | 50 → "N−10" | pinned 280 vh (05 §12): log → quarter-sawn boards → stacked to dry → planed | rings keep growing in a corner inset | ground scrub 0.945 → 0.23 over 50 vh (06 §3.1), text flips at 0.60 | 0.945 → 0.23 | pin 170 vh, three beats |
| 5.4–5.9 | rest · S | "N−10" | statement in the spoken role, word by word (01 §7.6 on `--ease-soft`) | still | silence | 0.23 | same |
| 5.9–7.5 | proof · H joints | "N−10" → "N−3" | horizontal gallery 160 vh (05 §15) of joint drawings | still | the last joint (a dovetail) closes and the gallery ends on it | 0.23 | vertical list, no pin |
| 7.5–8.4 | offer · D services and region | "N−3" | table rows, `--ease-quint` | still | ground scrub 0.23 → 0.945 | 0.23 → 0.945 | same |
| 8.4–9.6 | people · C the workshop, drawn | "N" (bark) | SVG drawing (05 §10) | pencil line pauses at the bench | type becomes headline (06 §3.6) | 0.945 | same |
| 9.6–11.0 | offer · D enquiry | "N" | form as a dimension drawing (09 §9.6 moment 1) | drawing rescales live | **the flood**: pencil-red circle from the send button (06 §3.4) | 0.945 → red flood | same, inputs stacked |
| 11.0–12.0 | ending · S | "N + 1" (pencil ring) | the pencil ring draws itself round the section (05 §10) | still | curtain footer (06 §7.3) | 0.23 | same |
| 12.0–13.0 | ending · F | stop | wordmark bookend rises | end grain at rest | — | 0.23 | same |

**Ending.** The finished cross-section with its pencil ring sits beside the address, phone, workshop hours and
"Stück anfragen" at display size. The counter shows N + 1 and stops.

**Slop traps avoided.** Wood texture as page background, hammer icons, "Handwerk mit Leidenschaft", sawdust
particles that ignore light, stock hands with a chisel, grain overlay without a reason (static grain only if the
concept is print or film, ≤ 7 %; here it is not).

---

## 8 · Checks before the art director signs the journey

1. Angle passes the street test; variable passes all five criteria of §2.
2. The score has a row per screen, the variable column climbs, and the last row is its end state.
3. Hero: scene ≥ L1 that passes IMMERSION §1 (a photo with parallax or pointer light alone does not count), one
   line + one-sentence lead + one action, one face, one weight, one style (label/colour only if deliberate), ≥ 96 px at 1440.
4. ≥ 3 scroll scenes beyond the hero, ≥ 2 artistic moments that belong to the trade (chapter 10 §2 catalogue).
5. Length 10–16 screens; pins ≤ 300 vh (≤ 180 vh phone); pinned + horizontal ≤ 35 %.
6. Every border has a named hand-over, ground changes go through 06 §3.1, exactly one flood.
7. Reveals on token curves only; ≥ 5 entry families; no two neighbours alike.
8. Loader: none by default; if there is one, ≤ 2.5 s and without a numeric counter (06 §2).
9. Custom cursor only if it tells the visitor something (05 §26); inner image scale ≤ 1.2; stacking cards darken
   with an overlay.
10. Phone column filled for every row; reduced-motion state written for every scene (05 §35).

---

## 9 · Worksheet (the art director fills this in during concept; one page in `CONCEPT.md`)

```text
CLIENT / TRADE ......................................  DATE ............  VERA ............

1  ANGLE (one sentence a customer understands):
   ..................................................................................
   Street test: could the neighbour say it?   [ ] no   → if yes, narrow it.
   Nearest 09 recipe: 9.__  — how this beats it: ......................................

2  VARIABLE
   Name ................  Unit ........  Start ........ → End ........   Shape: [ ] one way  [ ] arc
   Big carrier (scene/ground/object): ..................  Small carrier (readout/marker): ..........
   Source of every number (CONTENT-SOURCES.md line): .................................

3  HERO   Level L__ (≥ L1)   Scene (07 §3.x / IMMERSION §1): ..............................
   Headline (one face, weight, style; label/colour deliberate?): .........................
   Lead (one sentence): ...............................  Action: ....................
   Two-frame test passed? [ ]   Poster frame in HTML? [ ]   Pause control? [ ]

4  SCORE  (copy one row per screen)
   Screens | Beat | Family | Variable | Entry (§) | Hold | Hand-over (§) | Ground L | Phone
   0.0–1.0 | opening | P | ...... | ...... | ...... | ...... | .... | ......
   .......

   Total screens ....  Pins ....vh each (≤ 300)  Pinned+horizontal ....% (≤ 35)
   Entry families used (≥ 5): ...............................................
   The one flood: where ........ from what point ........

5  ARTISTIC MOMENTS (two, from the trade; chapter 10 §2 as a start)
   1 ......................................  2 ......................................

6  ENDING
   Variable end state: .......................  Rhyme with opening: ......................
   Footer largest elements: address / phone / hours / action  [ ] all four

7  IMAGERY RUNG (09 §0.2): [ ]1 own  [ ]2 drawn/procedural  [ ]3 free material/place  [ ]4 generated abstract
   Empty slots listed in DONE.md? [ ]

8  NEVER ON THIS PAGE (three slop traps of the trade, read aloud by the writer):
   ...........................  ...........................  ...........................
```
