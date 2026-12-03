# Chapter 11 · What award sites do that ours don't

> For the art director (reads it at concept and in every critique, runs the taste test of §11) and the builder (builds the transitions
> and type moves of §3–§4 from the recipes here, not from the sites' code). The writer uses §1.5 for in-world UI copy.
>
> Source: the 19 site studies in [gallery/](gallery/README.md), sixteen sites captured on 03.12.2026, most of them
> Awwwards Sites of the Day between 14.11. and 03.12.2026 (scores and dates as verified in each study). Every
> number here is from those studies; where a study says "estimated" or "not verified", so does this chapter. All
> recipes are original; nothing was copied from the sites.
>
> **House constants win** (SKILL.md, 09 §0.1). Many gallery sites break them: one word in
> italic or another face, numeric loader counters, accents at 10–20 % of the area, overshoot easing, scroll
> hijacking. Each pattern below says what we take and what stays out. Owner's headline rule (03.12.2026) is absolute:
> no word or phrase switched to italic, another family or another weight. Labels above headlines and a word or line
> in another colour are allowed tools when deliberate (CRAFT-FLOOR §2).

---

## Quick reference · the eight patterns, ranked by how much they change the impression

| Rank | Pattern | What award sites do | What our drafts do | Strongest examples | § |
|---|---|---|---|---|---|
| 1 | Concept carried top to bottom | one metaphor becomes the UI, the loader, every hand-over and the footer | a concept in `CONCEPT.md`, then normal sections | Kiss, ZRK, Two26, Overworld, La boite | §1 |
| 2 | Colour system | achromatic frame + one hue family; colour has a meaning and an arc | a palette applied evenly | Casa Momo, Two26, Huxley, Polpharma | §2 |
| 3 | Type with two voices | one display face with character + one mono/micro sans; extreme scale contrast | one sans at polite sizes | Daddy Yankee, Prägen, Huxley, Preymaker | §3 |
| 4 | Transition vocabulary | one named signature cut, repeated 8–10 times | a different effect per border, or fades | Daddy (torn edge), La boite (arc), Preymaker (slice) | §4 |
| 5 | Imagery and staging | one grade for all media; tiny or full-bleed, no mid sizes; real objects | ungraded photos in equal cards | Kiss, ZRK, Daddy, Walton | §5 |
| 6 | Rhythm of a scroll | reading pages and impact pages alternate every 2–3 screens; silence; bookends | evenly spaced sections | Daddy, Walton, La boite, Preymaker | §6 |
| 7 | Loaders and intros | the loader becomes the header, logo or hero | none (correct) or a spinner | Chande, Polpharma, Casa Momo | §7 |
| 8 | Phone | recomposed axis, redrawn paths, numbered chips, thumb-zone anchors | stacked desktop | ZRK, Two26, Prägen, Walton | §8 |

Then: §9 fit by trade · §10 the gap list (20 build instructions) · §11 the taste test · §12 what not to copy.

---

## 0 · The sample in one table

| Site (study) | Ground | Display face · size at 1440 | Signature move | WebGL | Height (screens) |
|---|---|---|---|---|---|
| [Arc Marumo](gallery/arc-marumo.md) | CRT glass #131313 | PP Neue Montreal Mono 13.7 px (no display) | tape carousel, saturation = selection | yes | 1 (no scroll) |
| [Artemii Lebedev](gallery/artemii-lebedev.md) | #0A0A0A + film | Fragment Mono ~13 px | row timer bar, channel zap | loaded | 1 (no scroll) |
| [Carter Ogunsola](gallery/carterogunsola.md) | #1E1E1E + grain | Oracle 32 px max | infinite plane loop, velocity bend | yes (6) | loop |
| [Casa Momo](gallery/casa-momo.md) | olive-black #0E1201 → cream #FFF0CA | serif wordmark 180 px; grotesk 72 px | dusk-to-lamplight ground lerp | no | 21.5 |
| [Chande Bootcamp](gallery/chande-bootcamp.md) | #0F1513 / cream #F4F3EB | Phudu 80 px, lh 0.72 | pixel-tile field at every seam | yes (18) | 22 |
| [Daddy Yankee](gallery/daddy-yankee.md) | cream #ECE8DC + blue/red sheets | Diatype Compressed 900, 420 px, lh 0.8 | torn-paper edge, rolling year | no | 45 |
| [Huxley Saga](gallery/huxley-saga.md) | #000 + graded film | NB Architekt Light 78 px; heavy wordmark | letter flicker, stamp-label wipe | yes | 12 |
| [Kiss Branding](gallery/kiss-branding.md) | #000 / red #E70000 / cream #F3EDDF | PP Migra 72–128 px; condensed 200 px | wedge from the logo floods the screen | no | 1 home; ~11 inner |
| [La boite à slides](gallery/la-boite-a-slides.md) | white rest slides + violet/green/cyan | FK Screamer 98–221 px, lh 0.75–0.8 | rising curved colour arc; glass shards | yes | ~40 |
| [Overworld Audio](gallery/overworldaudio.md) | blue-black #13151F | Ivar Headline 38 px, lh 0.9 | logo extrudes into a terrain | yes | 1 (camera) |
| [Polpharma](gallery/polpharma-biologics.md) | teal #005453 ↔ white | Concrettem 80–160 px, −4 % | two glass forms merge; logo shapes as stage | yes (6) | 29 |
| [Prägen Hätlen](gallery/pragen-hatlen.md) | sky gradient, onyx #0C1114 | Manrope 48 px; Red Hat Mono 12 px | blueprint → metal, exploded sequence | sequences | 18.5 |
| [Preymaker](gallery/preymaker.md) | #000 + films | New Grotesk 600, 40 px | slide-over panels slice the fixed title | no | ~15 (est.) |
| [Two26](gallery/two26-studio.md) | cream #F8EEE8, blush, orange #FF5400 | MD Nichrome 128 px, lh 0.8 | one hand-drawn line draws the page | no | 7.5–17 (studies disagree) |
| [Where Opportunity](gallery/where-opportunity-takes-root.md) | cream #FFFCF7 / near-black | SerrifCompressed 212 px, lh 0.9 | thumbnail "seed" grows to full bleed | no | 44 |
| [ZRK](gallery/zrk.md) | #0D0D0D + grain | Inter Display 72 px, −0.05 em | scope HUD, counted specs, signal loss | sequences | 40 |

Count across the sample (from the studies): all 16 can be summed up in one idea that explains most of their
elements; 14 keep the UI achromatic or inside one hue family (the exceptions are Daddy Yankee's print triad and La
boite's colour slides); 10 of the 12 scrolling sites return to the opening image, colour or wordmark at the end;
none uses a plain white ground with Inter and centred fade-ups.

---

## 1 · Concept carried top to bottom (rank 1)

The biggest difference. Our concepts live in `CONCEPT.md` and in the hero; theirs live in the nav, the cursor,
the loader, the progress bar, the button labels and the footer. A juror recognises the concept on any screenshot,
not only on the first one.

### 1.1 The metaphor becomes the interface (diegetic UI)

| Site | Metaphor | Where it shows besides the hero |
|---|---|---|
| [Arc](gallery/arc-marumo.md) | late-night CRT and VHS shelf | timecode, "SOURCE", B&W toggle, channel-snow page cuts, tick-ruler loader |
| [Artemii](gallery/artemii-lebedev.md) | TV you zap through | row timer bar, live clock, wheel = next channel |
| [Huxley](gallery/huxley-saga.md) | machine terminal | stamped labels, decoding numbers, block cursor on dates, corner crosshairs |
| [ZRK](gallery/zrk.md) | interceptor sensor | crosshair cursor with X/Y, barcode progress, scope rings, signal-loss cut |
| [Overworld](gallery/overworldaudio.md) | game overworld map | menu = camera flight, projects = lights on ridges |
| [La boite](gallery/la-boite-a-slides.md) | slideshow | each section a full-colour slide, white rest slides between |
| [Carter](gallery/carterogunsola.md) | shared workroom | presence cursors, HUD status bar, ⌘K palette |

**How to build it.** Write the metaphor as a place or a device the trade already owns (09's angle), then list ten
UI parts (nav, progress, cursor, loader, button, label, counter, divider, empty state, footer) and give each an
in-world form. If fewer than six get one, the metaphor is too weak or too far from the trade. Keep the reading
parts (body copy, forms, address) plain; diegesis is for chrome, never for the text a customer must read.

**Trades (09).** Electrician 9.7 (schematic as the page: nav as circuit labels, progress as a breaker row),
architect 9.13 (drawing set: title block as footer, sheet numbers as chapter markers), joiner 9.6 (workshop
drawing: dimension lines as dividers), restaurant 9.3 (ticket rail: orders as cards, the pass as progress), café
9.2 (extraction timer in the corner). Not for practices 9.4 or law 9.11 beyond quiet details: there it reads as a
costume.

### 1.2 One device used everywhere

The most transferable move. One shape, stroke or texture appears as loader, divider, button state and footer.

| Site | Device | Appears as |
|---|---|---|
| [Two26](gallery/two26-studio.md) | one orange monoline stroke | logo draw, hero loops, tilted ribbon, services road, footer wallpaper |
| [Chande](gallery/chande-bootcamp.md) | stepped lime pixel-tile field | loader bar, every seam, button fills, footer |
| [Kiss](gallery/kiss-branding.md) | curved wedge from the logo | intro flash, menu flood, "soul" beam in a content section |
| [Polpharma](gallery/polpharma-biologics.md) | rounded square + circle from the logo | loader, glass frames, buttons, 3D footer objects |
| [Daddy Yankee](gallery/daddy-yankee.md) | torn paper edge | ~10 section changes |
| [La boite](gallery/la-boite-a-slides.md) | glass shard field | re-forms per slide: storm, dominoes, arrows, frame |

**How to build it.** Pick the device from the trade's hands (09 §1 "five gestures"), draw it once as an SVG
symbol or a shader parameter, and write in the motion score (00 §3) a "device" column: which rows it appears in
and in which form. Target: present on ≥ 60 % of the score's rows, in ≥ 4 different roles. It also becomes the
shared object of 00 §4 ("shared object crosses").

**Trades.** Bakery 9.1 (the blade score as divider, underline, loader stroke), salon 9.8 (the cut line), tailor or
joiner (the pencil line, 10 §2 moment 11), florist 9.14 (the diagonal stem cut on every border), tax 9.12 (the
receipt's perforated edge).

### 1.3 The logo is the world

[Overworld](gallery/overworldaudio.md) extrudes its ring logo into the terrain; [Polpharma](gallery/polpharma-biologics.md)
stages everything inside its two logo shapes; [Two26](gallery/two26-studio.md) draws its wordmark with the line
that later becomes the road; [Kiss](gallery/kiss-branding.md) shoots its wedge out of the cupid mark. For small
businesses the logo is often weak; then take the device from the trade (§1.2) and let the wordmark be set in it.

### 1.4 One object, many states

[Prägen](gallery/pragen-hatlen.md): line drawing → metal → exploded → part → macro → configurable product.
[ZRK](gallery/zrk.md): one continuous drone sequence runs through five specs without a cut. [Polpharma](gallery/polpharma-biologics.md):
one helix of tubes re-arranges for four pillars. This is 00 §2's visible variable with a body; it is also the
cheapest way to give a long page continuity. Joiner 9.6 (board → plank → joint → piece), bakery 9.1 (dough → loaf),
café 9.2 (bean → crema), florist 9.14 (bud → bunch).

### 1.5 In-world copy

Arc writes "SOURCE", Huxley writes stamped readouts, ZRK writes telemetry. The writer's version for our trades: the UI
says what the trade would say on its own paper (a baker's proofing log, a joiner's cut list, a practice's
appointment card). Rule: in-world words only in chrome ≤ 13 px; headings and body stay plain German.

**Our gap in one line:** our concept appears in the hero and at most one more scene; theirs appears on every
screenshot. The art director's test: cover the hero, take five random screenshots from the build; the concept must be
recognisable on at least four.

---

## 2 · Colour systems (rank 2)

### 2.1 Measured palettes

| Site | Dark ground | Light ground | Signal / accent | Other | Scheme | Accent area (as measured) |
|---|---|---|---|---|---|---|
| [Casa Momo](gallery/casa-momo.md) | #0E1201 olive-black | #FFF0CA cream | #BC6F45 terracotta | mid-lerp ~#6E6B52 | analogous warm, value is the drama | ~10 %, saved for the end |
| [Chande](gallery/chande-bootcamp.md) | #0F1513 green-black | #F4F3EB cream | #68F12B lime | #236C3C forest, #E9E2C8 beige | monochrome green ramp + cream | ~10 % |
| [Daddy Yankee](gallery/daddy-yankee.md) | navy ~#1E3F8A (type) | #ECE8DC paper | #E8F032 lemon (on blue only) | #244A98 cobalt, #E4332A red sheets | primary triad as print inks | lemon ~2 % |
| [Two26](gallery/two26-studio.md) | #000 (punctuation) | #F8EEE8 cream, blush #F9E2E1 | #FF5400 orange | peach ~#F8C8A8 | one hue at three values + black | 10 % → 100 % (crescendo) |
| [Kiss](gallery/kiss-branding.md) | #000 | #F3EDDF cream | #E70000 red | thermal footage yellow-orange | monochromatic hot + two neutrals | 15–40 %, 100 % in menu |
| [Polpharma](gallery/polpharma-biologics.md) | ~#0A2E2E teal-black | #FFFFFF, mint #C6ECEB | coral ~#F2645A | teal #005453 | teal ramp + complement for action | < 1 % |
| [Prägen](gallery/pragen-hatlen.md) | #0C1114 onyx | #ECEBEA warm grey | product dial (blue/green) | #52667E steel, #BDC4D4 sky CTA | cool mono value scale + one warm neutral | product only |
| [Huxley](gallery/huxley-saga.md) | #000 | — | red (robot eyes, hover) | films graded red/amber/violet/steel | achromatic UI + mono-graded film | tiny |
| [Overworld](gallery/overworldaudio.md) | #13151F blue-black | #E9ECEE (type) | marker neons; portal ~#F5A63A | fog #1F3550–#A9C8E2 | cool mono world + complementary points | < 1 % each |
| [Where Opportunity](gallery/where-opportunity-takes-root.md) | #171310, footer #050505 | #FFFCF7, sand #F7EFE4 | #E7E72B chartreuse (data only) | logo chips #D69B3E #5F8763 #337C83 | warm neutral + earth photos + acid accent | < 1 % |
| [ZRK](gallery/zrk.md) | #0D0D0D + grain | — (type #DDDDDD) | #FC4F00 orange | one blue cursor dot | achromatic + one hot signal | 6 px square → 80 % late |
| [La boite](gallery/la-boite-a-slides.md) | #120042 indigo (type) | #FFFFFF rest slides | #6630FF violet | #70F74A green, #29DAFF cyan slides | full-colour slides + white rests | ~22 % violet |
| [Preymaker](gallery/preymaker.md) | #000 | #F0F4F7 (loader only) | — | all colour from films | achromatic gallery wall | 0 % |
| [Artemii](gallery/artemii-lebedev.md) | #0A0A0A | #F1F1F1 card | — | per-project film grades | achromatic frame | 0 % |
| [Carter](gallery/carterogunsola.md) | #1E1E1E | #F7F7F7 (type) | pastel cursor tags | grain tokens 1.6–5.5 % | achromatic + content | ~1 % |
| [Arc](gallery/arc-marumo.md) | #131313 glass | — | one tape hue at a time | SMPTE bars on cuts | neutral + saturation as state | ~20 %, one hue at a time |

### 2.2 The six colour moves we do not make yet

1. **Achromatic frame, chromatic content** (Preymaker, Artemii, Carter, Huxley, Arc). UI is black, off-white and
   one grey; every hue comes from the pictures. For trades whose pictures are the product (restaurant 9.3, florist
   9.14, architect 9.13, salon 9.8) this beats a brand colour on every button.
2. **One hue, many values** (Two26, Chande, Polpharma, Prägen, Kiss, Overworld). Build a 6–8 step OKLCH ramp at
   one hue (02 §2), take the darkest as ink, the lightest as paper, one step as accent. Text is never neutral black:
   it is the darkest step of the hue (La boite's #120042, Prägen's #0C1114).
3. **Tinted darks and lights, never `#000`/`#fff`** (Casa, Overworld, Carter, Walton, Two26). Darks at L 0.10–0.18
   with chroma 0.01–0.03 toward the brand hue; lights at L 0.95–0.98 tinted warm. Already a house rule (02 §6);
   the gallery shows how far they go: Casa's black is visibly olive.
4. **Colour as state** (Arc: grey = not chosen, colour = chosen; Overworld: warm portal = selected; Prägen: the
   chosen watch re-tints the whole gradient). Recipe: render non-active items with `filter: grayscale(.85)` and
   `opacity: .6`, the active item at full chroma, transition on `--ease-quint` 450 ms. Fits menus (9.2, 9.3),
   product variants (9.14), rooms (9.9).
5. **A colour arc across the page** (Two26 10 % → 100 % orange; ZRK square → full gradient; Casa dark 0–60 %, dawn,
   light, terracotta end). House translation: accent ≤ 4 % until the **one flood**, which is the arc's peak and
   usually the offer or the footer (02 §8, 06 §3.4). Write the accent area per row in the motion score.
6. **Grade every image into the concept's temperature** (Kiss: thermal red; ZRK: orange duotone; Huxley: one hue
   per section; Casa: honey and olive). Mixed sources become one film. Use `../creative-development/scripts/grade.py`
   with one LUT per page; duotone (02 §11) for documentary material the client did not shoot.

### 2.3 How to build a gallery-grade palette (OKLCH, 20 minutes)

1. Take the hue from the business's material (02 §1): crust, crema, oak, slate, brass.
2. Ramp at that hue: L 0.14 / 0.24 / 0.36 / 0.55 / 0.78 / 0.92 / 0.97, chroma peaking at L 0.55–0.70.
3. Ink = step 1 (or 2), paper = step 7, ground for "night" chapters = step 1 with chroma +0.01.
4. Accent: either the complement at high chroma (Polpharma's coral against teal, Overworld's orange against blue)
   or the same hue pushed to max chroma (Two26, Kiss). Complement when the accent means "act"; same hue when the
   accent means "more of the brand".
5. Neutral second ground: a warm off-white at hue 60–80 for the human chapter (Prägen's #ECEBEA), even on a cool
   page.
6. Write the arc: accent area per score row; dark/light per row; where the flood is.

**Trades.** Bakery 9.1 (crust ramp, flour paper, oven-glow flood), café 9.2 (crema ramp), joiner 9.6 (oak ramp +
pencil red), winery 9.10 (must-to-ink ramp), practice 9.4 (one cool hue + warm off-white; no flood beyond the
booking moment), law 9.11 (ink ramp + sealing-wax complement for the one action).

---

## 3 · Type with two voices (rank 3)

### 3.1 The pairs

| Site | Voice 1 (display) | Size · lh · tracking at 1440 | Voice 2 (system) | Size |
|---|---|---|---|---|
| Daddy Yankee | Diatype Compressed 900, caps | 420 px · 0.8 · −2 % | Inter Tight 500 | 14/24 |
| La boite | FK Screamer 700, caps | 98–221 px · 0.75–0.8 | Inter 600 / 400 | 45.7 / 14 |
| Two26 | MD Nichrome 700, caps | 128 px · 0.8 | Neue Montreal 400 | 12–16 |
| Chande | Phudu 600, caps (free) | 80 px · 0.72 · −4 % | Geist Mono 500 (free) | 12 caps |
| Where Opportunity | SerrifCompressed, caps | 212 px · 0.9 · −1.8 % | Mona Sans (free) for numbers | 47 / 11 |
| Kiss | PP Migra 400 (serif) | 72–128 px · 1.0 · −1 px | TT Commons 700 caps | 10 |
| Polpharma | Concrettem 400 (serif) | 80–160 px · 1.0 · −4 % | Seasonsans 500 | 20 / 11 |
| Overworld | Ivar Headline 500 (serif) | 38 px · 0.9 | PP Frama caps, +0.4 em | 8–9 |
| Huxley | NB Architekt Light 300, caps | 78 px · 0.9 · +1.6 px | same, Regular, +12 % | 12 caps |
| ZRK | Inter Display 500 (free) | 72 px · 0.88 · −0.05 em | Geist Mono 400 (free) | 10 caps |
| Prägen | Manrope 500 (free) | 48 px · 1.0 | Red Hat Mono 400 (free) | 12 caps |
| Preymaker | New Grotesk 600 | 40 px · 1.05 · −0.02 em | same, 400 | 12 |
| Casa Momo | serif wordmark + Lay Grotesk 400 | 180 / 72 px · 1.0 · −1.25 % | Inter 400 | 12–16 |

### 3.2 What the pairs teach

- **Two voices, never three.** One face with character (condensed caps, a sharp serif, or a tight display
  grotesk) and one system voice (mono or a micro sans in caps). A third face appears only inside images (Arc's
  sleeve posters).
- **Scale contrast of 10:1 to 30:1** between the largest and the body text: Daddy 420/14, La boite 221/14, Two26
  128/12. Or the opposite, total restraint when the scene is loud: Carter's largest type is 32 px, Overworld 38 px,
  Prägen 48 px. **Never the middle** (a 56 px headline over a 3D scene): that is the AI-site size.
- **Condensed caps at line height 0.72–0.85 with −2 to −4 % tracking** make a sentence a poster block
  (Daddy, Two26, Chande, La boite). For German: test the longest compound at 390 px; condensed faces survive
  "Steuerberatungskanzlei" where wide ones break (03 §9).
- **Micro type is tracked and caps**: 10–13 px, +5 to +40 % tracking (Overworld +0.4 em, Huxley +12 %). That is
  what makes 10 px read as engineered instead of as fine print. Only for chrome, never for information a customer
  needs (hours and phone stay ≥ 16 px, 04 §6).
- **One weight per voice** (Casa 400 throughout, Polpharma 400, Walton 400) or extreme weight contrast (Huxley:
  ultra-heavy wordmark vs Light 300). Middle weights (500–600 on everything) read as template.
- **Free faces seen in the sample**: Phudu, Geist Mono, Fragment Mono, Manrope, Red Hat Mono, Inter Display, Inter
  Tight, Mona Sans. Check umlauts, ß and tabular figures before choosing (03 §2, §8).

### 3.3 How type moves (timings measured or estimated in the studies)

| Move | Sites | Timing | Our recipe and token |
|---|---|---|---|
| Masked line rise | Daddy, La boite, Two26, Walton, Arc | 0.5–0.8 s, stagger 80–120 ms | 05 §1, `--ease-out` 0.9–1.2 s, 60–90 ms per line |
| Slot roll (title swaps in a 1-line window) | Carter, Arc, Kiss wheel | out 0.42 s, in 0.8 s | `overflow:hidden; height:1lh`; out `--ease-snap` 450 ms, in `--ease-out` 800 ms |
| Only the changing digits roll | Daddy (year), ZRK (odometer) | 0.45 s per digit | §4.1 digit roll; `tabular-nums`; sourced numbers only (05 §7) |
| Read-along word fill | Casa, Walton, La boite, ZRK, Chande, Two26 | scrubbed over the block | opacity .25 → 1 per word by scroll; tint → ink; a coloured front only if it means something, never a word left in accent by accident |
| Blur-to-sharp list | Kiss services | per row at 60 % viewport | blur 12 px + opacity .3 → sharp, `--ease-soft`; rows stay sharp |
| Scale hand-off | Polpharma lead word 60 → 20 px | ~0.8 s scrubbed | FLIP the word into the paragraph start; `--ease-curtain` inside the scrub |
| Stepped flicker / stamp wipe | Huxley, Arc | 0.08–0.15 s `steps(3)` | machine concepts only, see §4 T13 |
| Decode / scramble | Prägen labels, Huxley numbers, Chande loader | 0.3–0.8 s | labels ≤ 13 px only, never headlines or body (05 §9), never on bakery, practice, law, tax |
| Type sliced by image | Preymaker | 1:1 with scroll | §4 T4: the title belongs to its panel and is clipped with it |
| Wordmark split and reposition | Casa, Daddy (name halves) | 1.2 s drift + 0.6 s mask | §7 recipe I2 |

**Owner's rule filter.** In the sample, Walton sets one word per headline in italic and Kiss mixes script and
condensed in one footer line: that does not come over (owner's rule). La boite and Chande colour single words,
Prägen and Two26 put half a headline in grey or orange, ZRK and Polpharma put a tag above the headline: these are
tools, taken over only where the colour or the label carries something (CRAFT-FLOOR §2), never on every heading.

---

## 4 · The transition vocabulary (rank 4)

The rule they share: **one signature cut, used 8–10 times, plus at most two supporting cuts.** Daddy uses the torn
edge about ten times, La boite the arc for every colour change, Preymaker the slide-over eleven times. Repetition
reads as authorship; variety reads as a sampler (00 §4 already says "never the same one three times in a row";
the gallery adds: the same one **often**, with other hand-overs between).

Every recipe below is ours; timings in brackets are the sites' measured or estimated values, the token is what we
use (05 §0). "Scrub" means tied 1:1 to scroll progress (eased only by Lenis); a scrubbed cut that crosses a
threshold may complete itself on its token (Kiss's wedge completes after ~200 px: we copy that behaviour).

| # | Name | Sites (timing) | Token · length | Fits (09) | Never for |
|---|---|---|---|---|---|
| T1 | Rising arc | La boite (~0.8 screen scrub) | scrub 60–80 vh | any page with colour "slides": café, florist, events | practices (too playful) |
| T2 | Material edge | Daddy torn paper (~0.6 screen) | scrub 50–70 vh | bakery (bread-crust edge), joiner (saw kerf), florist (cut stem) | law, tax |
| T3 | Blinds | Chande (10–12 bands, 30 ms stagger) | scrub, or `--ease-curtain` 900 ms | studios, hotels (shutters), events | more than twice per page |
| T4 | Slice-over | Preymaker (1:1, ~1.3 screens per panel) | scrub 100 vh per panel | restaurant dishes, architect projects, salon looks | text-heavy sections |
| T5 | Seed grows | Walton (~1.5–3 screens pinned) | scrub 150–250 vh | proof → place: hotel, winery, architect | phones without a portrait crop |
| T6 | Window closes | Walton chapter break (~1 screen) | scrub 80–100 vh | end of a pinned chapter | the first border on the page |
| T7 | Card to bleed | Casa (radius 40 → 0, ~0.8 screen), Huxley | scrub; inner scale ≤ 1.2 | rooms, dishes, workshop | used on every image |
| T8 | Mask between words | Casa intro (pill opens, ~0.6 s) | `--ease-curtain` 1100 ms | hero intro for names of two words | hero lines that must stay readable |
| T9 | Wedge from the mark | Kiss (scrub ~200 px, then 0.6 s) | scrub, completes on `--ease-snap` 600 ms | the one flood, menu open | anything except the flood |
| T10 | Ink dissolve | Daddy gate exit (~1.2 s) | `--ease-out` 1200 ms, noise threshold | café (milk), tattoo, print shop, winery (wine) | practices |
| T11 | Growing blot | Daddy 1995 (~1 screen) | scrub 80–100 vh | the one flood (organic variant of 06 §3.4) | twice |
| T12 | Through black, same spot | Kiss page cuts (0.2 + 0.3 + 0.6 s) | `--ease-snap` 450 ms in, `--ease-soft` 600 ms out | multi-page sites, menus | one-pagers |
| T13 | Signal cut | ZRK static + blocks, Arc channel snow, Artemii 2–3 frames | `steps(4)` 80–300 ms (exception, see note) | only a machine/media concept (electronics shop, cinema, studio) | every calm trade |
| T14 | Zoom through a glyph | ZRK reticle (~2 screens), La boite headset lens | scrub 150–200 vh | 06 §3.8: oven door 9.1, window 9.9, keyhole 9.11 | more than once |
| T15 | Letterbox opens | Prägen (inset 37.5 % → 0, ~1 screen), Huxley strip | scrub 80–100 vh | macro footage, the workshop film | stills (use T7) |
| T16 | Defocus out | Polpharma (blur 0 → 20 px, opacity .4) | scrub 40–60 vh | object chapters, practice, product | text |
| T17 | Stepped ground | Prägen (+4–6 L per chapter, ~400 ms) | `--ease-soft` 400 ms on a hard rising edge | going deeper: process chapters, any pinned scene | mixing with 06 §3.1 on the same border |
| T18 | Lights on | Casa (~1.5 screens, text flips at mid) | 06 §3.1 scrub ≥ 1.5 screens | hotel, bar, bakery night → morning | short pages |
| T19 | Fogged glass | Polpharma (hero greys while a panel rises) | scrub 60 vh, overlay to L 0.55 | practice 9.4, lab, spa | photos of people |
| T20 | Pixel flip | Chande (6 rows, 40 ms stagger) | scrub; stepped at 2–4 fps | digital trades, events | crafts |
| T21 | Re-formation | La boite shards (1.5 s), Polpharma helix (~1 s, 20 ms stagger) | `--ease-out` 1400 ms per layout | florist petals, café beans, tax receipts (07 §3.13) | > 4 layouts |
| T22 | Flight to a place | Overworld (1.6 s camera arc), dive behind a panel (~0.8 s) | `--ease-out` 1400–1600 ms | hotel map, winery slope, architect model | pages without a 2D fallback |

**Note on T13.** `steps()` is not a house token. The gallery uses it consistently as the "machine" vocabulary
(Huxley: `steps(3)` on 77 elements and 0.08 s micro-transitions on 332; Arc: `steps(2)` flicker). Proposal for the owner, not yet a rule:
allow `steps(n)` only where the concept is a machine or a medium (screen, terminal, film) and never on a reveal of
a headline. Until confirmed, the art director blocks it.

### 4.1 Recipes for the six signature cuts

**T1 Rising arc.** The next section's colour enters as a wide convex arc.

```css
.arc-next { position: relative; margin-top: -40vh; }
.arc-next::before {           /* the arc that leads the section */
  content: ""; position: absolute; inset: 0 -25vw auto; height: 60vh;
  background: var(--next-ground);
  border-radius: 50% 50% 0 0 / 100% 100% 0 0;
  transform: translateY(var(--arc-y, 40vh));   /* scrubbed 40vh → 0 */
}
```

Scrub `--arc-y` from 40 vh to 0 over 60–80 vh of scroll; the previous headline clips upward line by line while the
arc passes (05 §1 reversed). Phone: the arc flattens to a 12 vh curve (La boite went straight on phones).

**T2 Material edge.** A full-width SVG silhouette drawn from the trade's material (crust, kerf, torn label) sits on
top of the next section, which is `position: sticky` under the previous one and rises with scroll; 6–10 small
specks (crumbs, shavings) ride a 1.3× parallax ahead of the edge. Draw three variants of the edge and rotate them
so the repetition does not look stamped. Use as the page's signature (8–10 times on a 14-screen page is too many
for a small business: 4–6).

**T4 Slice-over.** Each panel is `section { height: 200vh }` with a sticky 100 vh frame whose
`clip-path: inset(var(--t) 0 0 0)` runs 100 % → 0 over the first 100 vh. The panel's title sits inside the frame at
`top: 50%`, so the incoming edge cuts through the old title. No shadow, no radius. Phone: portrait crops of the
same media; the title stays at 50 %.

**T5 Seed grows.** A small image in a scattered field is measured (FLIP), pinned, and scaled with
`clip-path: inset()` plus transform from its rect to the viewport over 150–250 vh, neighbours sliding out of its way.
Ease the progress with smoothstep. The seed must belong to the field from the start (Walton's scatter only works
because a seed later grows).

**T9 Wedge from the mark.** An SVG path anchored at the logo, its two curved edges meeting at the screen centre,
morphs from a sliver to the full viewport; under it the scene takes a multiply layer of the accent. Scrub the
first 200 px, then complete on `--ease-snap` 600 ms. This is our "one flood" with authorship: the flood leaves from
the brand mark, not from a random point.

**Digit roll (supporting move, not a section cut).** Each digit is an `overflow:hidden` cell holding a 0–9 strip; on entering the next
value, only cells whose digit changes translate by `-n × 1em`, 450 ms `--ease-out`, the rest stay still.

### 4.2 Choosing the vocabulary for a page

1. Choose the signature from the concept device (§1.2): a line → T2/T6 drawn by the line; a material → T2; a colour
   story → T1 or T18; a set of equal items → T4; a growth story → T5.
2. Add one supporting cut of a different family (mask vs. scale vs. ground).
3. Plan the single flood (T9, T11 or 06 §3.4).
4. Write all three into the score's hand-over column before building.

---

## 5 · Imagery, 3D and staging (rank 5)

| Pattern | Sites | Build note | Trades |
|---|---|---|---|
| One grade for every source | Kiss (thermal), ZRK (orange duotone), Huxley (one hue per section), Casa (honey/olive), Carter (same lens on all planes) | one LUT per page, `grade.py`; duotone for documentary material | all |
| Tiny or full-bleed, no mid sizes | Daddy (8 % framed snapshots or full bleed) | two image sizes on the page; mid-size cards only when they carry data (Walton) | restaurant, hotel, salon |
| Three scales of the same photos | Walton (confetti 60–120 px, card 300–400, full bleed) | one shoot covers a whole page | practice, winery, hotel |
| Macro first, then context | Preymaker (each panel opens on an eye, a grille), Prägen (hands before renders) | choose crops before layouts | bakery, joiner, café, salon |
| Hands before renders | Prägen (watchmaker's hands, then cold metal) | warmth first, precision second | any 3D hero (07) |
| The work in the world | Artemii (client sites on devices in staged sets) | for our own studio site and case studies | studio only |
| Real objects cut out, three depths | Casa (flea-market objects at 0.6×/1×/1.6×) | clean alpha cut-outs, soft side light; must be the client's own objects | hotel, café, shop |
| WebGL for physics of real things | Chande (paper curl, a butterfly), La boite (glass refraction) | 07 §3.12/§3.13; never abstract blobs | bakery (dough), florist (petals), print shop (paper) |
| Pre-rendered image sequences | Prägen (150–250 frames, pinned 400 vh), ZRK (~1 000 webp in total) | 05 §14; 40–80 KB per frame, two size sets, preload only the next shot; render background = page hex exactly | joiner, product shops, architect |
| Real glass | Polpharma (transmission 1, IOR 1.45, thickness 0.5–1.5, slight dispersion, coloured environment), La boite (~40 instanced prisms) | never opacity glass; pre-rendered video fallback for phones | practice (calm), optician, lab |
| Wear on textures | Arc (scuffed sleeves, torn edges) | add scratches and edge wear to any 3D surface so it is not plastic | joiner, metalworker |
| Data drawn on photos | Walton (white 1.5 px arcs, nodes, one accent pill per number) | one glyph per number, drawn on scroll; no chart library look | tax 9.12, practice, winery |
| Living chrome | Arc timecode, Artemii clock, ZRK clock, Carter status, Chande local time | one live detail; for us: open now / opening hours count-down (honest, from real hours) | all with opening hours |

**Staging rules from the sample.** Objects sit inside the brand's own geometry (Polpharma's logo shapes); the
focal point of every shot sits on the same line (Kiss's "kiss line" at 50 % height, Preymaker's 50 % column); the
bottom 15 % is kept dark or empty for UI (Overworld); 3D object backgrounds match the page hex so nothing floats in
a box (Prägen #0C1114).

---

## 6 · The rhythm of a scroll (rank 6)

### 6.1 Measured lengths

| Site | Height at 1440 | Phone | Pins | Rhythm unit |
|---|---|---|---|---|
| Daddy Yankee | 45 screens | 28.6 screens | many short | 1 impact sheet per 2–3 reading screens |
| Where Opportunity | 44 | 42 | seed-grows 1.5–3, panels 2.5 | question → answer → explanation → institution, ×4 |
| ZRK | 40 | 39 | 5 specs × ~3 | pin, release, pin |
| La boite | ~40 | — | headset dive ~2 | colour slide → white rest slide |
| Polpharma | 29 | 30 | bubbles ~4, pillars ~4 | science (gradient) ↔ business (flat white) |
| Chande | 22 | 23.5 | — | cream ↔ green-black every 2–3 screens |
| Casa Momo | 21.5 | 18 | object scene 3 | one set piece in the middle, dark 0–60 % |
| Prägen | 18.5 | 16 | exploded view 2–4 | one layout repeated for each chapter |
| Two26 | 7.5–17 (studies disagree) | — | services road 3–4 | the longest dwell is the centrepiece |
| Huxley | 12 | 14.5 | — | one film per section |

These are showcase lengths. House length stays 10–16 desktop screens with pinned + horizontal ≤ 35 % (09 §0.1).
What transfers is the **unit**, not the length.

### 6.2 What transfers

1. **Reading pages and impact pages alternate** at a steady beat: one impact (full colour, full bleed, flood or
   pin) per 2–3 reading screens (Daddy, La boite, Chande). Write the beat into the score's family column: P/X/F
   (impact) never more than two rows apart, never neighbours.
2. **Silence screens.** One small sentence alone on an empty ground for a full screen before the loudest scene
   (Kiss before the particle burst; Walton between chapters). 04 §4.2 "hard cut with silence", now with a measure:
   0.6–1.0 screen, ≤ 14 words, ≤ 2 per page.
3. **One set piece in the middle** (Casa's flying objects at ~55 %, Two26's road at ~60 %, La boite's headset at
   ~65 %). The longest dwell belongs between 50 and 70 % of the page, not in the hero.
4. **One mechanic repeated 3–4 times** (Casa's card-to-bleed, Prägen's 3-column chapter, Walton's seed-grows).
   Repetition with new content is rhythm; a new effect per section is noise.
5. **Bookends.** The ending rhymes with the opening (Preymaker's feather, Daddy's album composition, La boite's
   violet shards, Prägen's sky, Casa's wordmark marquee). 00 §5 asks for this; the gallery shows it is the norm.
6. **Different speaker, different ground.** Walton gives the institution's own programmes a near-black panel; the
   people's answers live in photos. For a business: the offer and prices on one ground, stories on another.
7. **A visible path ahead.** Two26 pre-prints the undrawn line in pale peach; Walton shows "02 / 08". Progress
   is drawn in the concept's device (05 §19), never as a generic bar.

### 6.3 Non-scrolling sites

Arc, Artemii, Overworld, Carter and the Kiss home do not scroll: the wheel moves a carousel, a channel or a camera.
That works for a portfolio of equal items. For our clients (address, hours, menu, booking) it is out, with one
exception: a sub-page of equal items (rooms, dishes, projects) may use a wheel-driven stage if keyboard, swipe and
a plain list fallback exist and the address stays one tap away.

---

## 7 · Loaders and intros (rank 7)

House rule stays: **no loader by default; if one, ≤ 2.5 s, no numeric counter** (06 §2). Eight of sixteen gallery
sites break the counter rule (Arc, Carter, Chande, Daddy, Overworld, Preymaker, ZRK, Prägen), five take 4 s or more
(Two26 ~4.5 s, Prägen ~5 s, Preymaker ~5 s, ZRK ~5.5 s, Overworld's gate ~9 s). What we take is not the waiting but the **becoming**:
the loader's shape turns into something that stays.

| # | Intro | Site (duration) | Becomes | House verdict |
|---|---|---|---|---|
| I1 | Loader bar becomes the header | Chande (3.5 s) | the nav cells | take the becoming, drop the % |
| I2 | Wordmark splits and a mask opens between the words | Casa (2.5 s) | the hero film and the corner wordmark | yes, ≤ 2.5 s |
| I3 | Logo shapes merge into a dot that floods | Polpharma (2.5 s) | the hero ground | yes |
| I4 | The line writes the logo | Two26 (3.5–4.5 s) | the hero loops and the services road | yes, cut to ≤ 2.5 s (draw only the signature letter) |
| I5 | Logo docks as monogram | Walton (~1.5 s) | the header logo | yes |
| I6 | Square grows, lifts as a shutter | ZRK (5.5 s) | the hero reveal | the shutter yes, the % no |
| I7 | Mark lit by a sweep, then extrudes | Overworld (gate) | the 3D world | only with a real reason (sound); ≤ 2.5 s idle |
| I8 | Letters flicker in at random | Huxley (no loader, 2.5 s build) | the hero wordmark | machine concepts only |
| I9 | Blueprint of the product | Prägen (5 s) | the first chapter (drawing → metal) | the drawing yes, as the poster frame of the hero, not as a wait |
| I10 | Diagonal wedge wipe into the hero | Preymaker (0.7 s) | the hero film | yes, `--ease-snap` 700 ms |

**Recipe I2 (wordmark split).** Two spans in a flex row, centred; over 1.2 s on `--ease-curtain` animate
`translateX(∓28vw)`; at 1.0 s start `clip-path: inset(22% 21% round 999px)` → `inset(0 round 0)` on the hero
layer, 1.1 s `--ease-curtain`; FLIP each word to its final corner. Total ≤ 2.4 s. Reduced motion: the hero
appears with the words already in place.

**Recipe I1 without a counter.** Render the real header markup centred in the viewport; one cell's width tracks
real loading (fonts + poster frame), no number; on ready, FLIP the header to `top: 0` on `--ease-snap` 600 ms.
If loading is done in < 300 ms, skip straight to the header.

---

## 8 · Phone (rank 8)

| Move | Sites | Recipe |
|---|---|---|
| Rotate the layout's axis | ZRK (label top, dial centre, index bottom) | rebuild horizontal instruments as vertical ones; never shrink a three-column row |
| Redraw paths for portrait | Two26 (services road as a vertical S-curve, labels alternate sides) | a separate SVG path for < 768 px |
| Labels become numbered chips | Prägen (callouts → 01–06 on the parts) | `[n]` chips on the object, text below |
| Data moves to the thumb zone | Walton (stats bottom-centre), Prägen (full-width sticky CTA bar) | the main action as a 56 px bar at the bottom, colour per ground |
| Drop the heavy 3D, keep the colour story | La boite (no shards on phone, colour slides stay) | the concept must survive without WebGL (07 phone test) |
| Fewer pins, same sequence | Daddy (28.6 vs 45 screens) | one pin ≤ 180 vh on phones (house) |
| Pinned identity | Kiss (logo stays left-middle), Casa (corner wordmark) | one fixed brand element, recoloured per ground |
| Display stays big | Daddy 143.6 px, Two26 72 px, Walton 59 px, Chande 58 px at 390 | hero ≥ 42 px is the floor (house); the gallery sits at 58–144 px |

Weak spots seen: La boite's body text at 11.2 px, Carter's grain too heavy on phones, Two26's fixed badge covering
content. Body stays 17–18 px at 390 (house).

---

## 9 · Fit by trade

Which gallery patterns suit which 09 recipe (✓ = strong fit, · = possible, blank = avoid).

| Pattern | Bak 9.1 | Café 9.2 | Rest 9.3 | Prac 9.4 | Phys 9.5 | Join 9.6 | Elec 9.7 | Salon 9.8 | Hotel 9.9 | Wine 9.10 | Law 9.11 | Tax 9.12 | Arch 9.13 | Flor 9.14 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Diegetic UI (§1.1) | · | ✓ | ✓ |  | · | ✓ | ✓ | · | · | · |  | · | ✓ | · |
| One device everywhere (§1.2) | ✓ | ✓ | · | · | ✓ | ✓ | ✓ | ✓ | · | ✓ | ✓ | ✓ | ✓ | ✓ |
| One object, many states (§1.4) | ✓ | ✓ |  |  | · | ✓ | · |  |  | ✓ |  | ✓ | ✓ | ✓ |
| Achromatic frame (§2.2.1) |  |  | ✓ | · |  | · | · | ✓ | · |  | ✓ |  | ✓ | ✓ |
| One hue, many values (§2.2.2) | ✓ | ✓ | · | ✓ | ✓ | ✓ | · | · | ✓ | ✓ | ✓ | ✓ | · | · |
| Colour arc to the flood (§2.2.5) | ✓ | ✓ | ✓ | · | · | ✓ | ✓ | · | ✓ | ✓ |  | · | · | ✓ |
| Condensed caps poster type | ✓ | · | ✓ |  | · | · | ✓ | ✓ |  |  |  |  | · | ✓ |
| Serif display, one weight | · | · | · | ✓ | · | ✓ |  | · | ✓ | ✓ | ✓ | ✓ | · | · |
| T2 material edge | ✓ | · | · |  |  | ✓ |  |  |  | · |  |  |  | ✓ |
| T4 slice-over | · |  | ✓ |  |  |  |  | ✓ | ✓ |  |  |  | ✓ | · |
| T5 seed grows | · | · |  | · |  | · |  |  | ✓ | ✓ |  |  | ✓ | ✓ |
| T18 lights on | ✓ | · | ✓ |  |  |  |  |  | ✓ | ✓ |  |  |  |  |
| T19 fogged glass |  |  |  | ✓ | ✓ |  |  |  | · |  | · | · |  |  |
| Image sequence object | · | · |  |  |  | ✓ | · |  |  |  |  |  | ✓ |  |
| Data drawn on photos |  |  |  | · | · |  |  |  | · | ✓ |  | ✓ | · |  |
| Living chrome (open-now, hours) | ✓ | ✓ | ✓ | ✓ | · | · | · | ✓ | ✓ | · | · | · | · | ✓ |

---

## 10 · The gap list

Compared with a generic AI site (white background, Inter or system font, centred hero, fade-ups on every block),
these are the 20 differences that matter most, written as build instructions. The builder builds them; the art director checks them.

1. **Write the device before the layout.** One shape, stroke, material or texture from the trade; in the score it
   appears on ≥ 60 % of rows in ≥ 4 roles (loader or intro, divider, button state, footer) (§1.2).
2. **Give the chrome an in-world form.** At least six of ten UI parts (nav, progress, cursor, loader, button,
   label, counter, divider, empty state, footer) speak the concept; body copy stays plain (§1.1, §1.5).
3. **No `#fff`, no `#000`.** Paper at L 0.95–0.98 tinted toward the brand hue or warm; ink is the darkest step of
   the brand ramp, never neutral black (§2.2.3).
4. **Build the palette as one OKLCH ramp at one hue** (7 steps) plus either the complement for action or the same
   hue at max chroma; nothing else on the page except what the photographs bring (§2.3).
5. **Plan the accent area per score row** so it climbs to the one flood; ≤ 4 % before it (§2.2.5).
6. **Grade every image with one LUT**; documentary or client snapshots in duotone of the ramp's ends (§2.2.6, §5).
7. **Two voices, two families.** A display face with character (condensed caps, a sharp serif, or a tight display
   grotesk) and a mono or micro sans for chrome at 10–13 px caps tracked +5 to +40 %. Inter alone is the tell.
8. **Push the scale contrast** to ≥ 10:1 between the largest display and body, or hold it ≤ 3:1 deliberately when
   a 3D scene carries the screen. Never a 48–64 px headline over a polite hero (§3.2).
9. **Set display tight**: line height 0.72–0.90, tracking −2 to −4 % for condensed caps, −1 to −1.8 % for
   serifs; test German compounds at 390 px.
10. **Left-, right- or staircase-aligned blocks, not centred stacks.** Casa's right-aligned staircase, Preymaker's
    single 50 % column, Walton's centred column only for short questions. Centre at most one statement per page.
11. **Replace fade-ups with masked line rises and scrubbed reveals.** Opacity-plus-translate on every block is
    banned; headlines rise from a mask (05 §1), images arrive by wipe or card-to-bleed (T7), paragraphs only by
    read-along fill on at most two statements (§3.3).
12. **Pick one signature cut and use it 4–6 times**, with one supporting cut of another family and the one flood
    (§4.2). Name all three in the score.
13. **Make the loader or intro become something** (header, monogram, hero mask, the device), ≤ 2.5 s, no number
    (§7). Or no loader at all.
14. **Alternate reading and impact rows** with one impact per 2–3 screens; never two impacts adjacent (§6.2.1).
15. **Put one silence screen before the loudest scene**: ≤ 14 words, 0.6–1.0 screen, nothing else moving (§6.2.2).
16. **Place the set piece at 50–70 % of the page** and give it the longest dwell (≤ 300 vh) (§6.2.3).
17. **Repeat one mechanic 3–4 times** with new content instead of a new effect per section (§6.2.4).
18. **Close with a bookend**: the opening image, colour or device returns in its end state, next to address,
    phone, hours and the main action at display size (§6.2.5, 00 §5).
19. **Images either small and framed or full-bleed**; mid-size cards only when they carry a number. Open image
    sequences on a macro crop (§5).
20. **Recompose for 390**: rotate instruments vertically, redraw paths, turn callouts into numbered chips, put the
    main action in a bottom bar, keep the display ≥ 58 px where the line allows (§8).

---

## 11 · The taste test (the art director, at concept sign-off and in every critique round)

**Question:** put the studio's screenshots next to three gallery sites. Would a juror mistake ours for one of them?

### 11.1 Set-up (15 minutes)

1. Pick three gallery sites: one of the same mood as our concept (§9 table and 09's neighbour list), one of the
   opposite mood, and one at random from the gallery (roll a die over the 16 sites).
2. From each gallery study take its strongest six moments as described (first six seconds, signature cut, set
   piece, ending), and look at the live site for those moments at 1440 × 900. From our build take the same six
   moments at the same size, each a real screenshot of the running page (studio-playbook look loop).
3. Lay them out as a 4 × 6 grid: four rows (ours, A, B, C), six columns (0 s, 3 s, signature cut mid-way, set
   piece, a reading screen, the footer). Strip the logos and nav text from all rows (blur the top 60 px).
4. Add one phone row per site at 390 × 844 (hero, set piece, footer).

### 11.2 The five questions (each yes / no, written into `CRITIQUE.md`)

| # | Question | Pass |
|---|---|---|
| 1 | Shuffle the 24 tiles. Can someone who has not seen the brief re-sort our six into one row by look alone? | yes: our row has one system |
| 2 | Does our row look like it belongs to the grid, i.e. would a juror who sees the four rows think all four are award entries? | yes |
| 3 | Is our row distinguishable from the three, i.e. it is not a copy of A, B or C? | yes |
| 4 | On every one of our six tiles, is the concept device visible without the hero? | ≥ 5 of 6 |
| 5 | Is any tile of ours a generic AI tile (white ground, centred Inter headline, three equal cards, fade-up)? | no |

**Verdict.** Pass = 1, 2, 3 yes, 4 ≥ 5 of 6, 5 no. A "no" on 2 is the most common failure and sends the build back to
§10 items 1–11. A "no" on 3 means we copied: change the device or the palette until a juror would not confuse us.

### 11.3 Scoring sheet (copy into `CRITIQUE.md`)

```text
TASTE TEST · build ........ · date ........ · art director
Gallery sites: A ............ (same mood)  B ............ (opposite)  C ............ (random)
Q1 one system ........  Q2 belongs ........  Q3 not a copy ........  Q4 device on tiles ../6  Q5 AI tile ........
Weakest tile of ours: ....................  What a gallery site does at that moment: ....................
Gap-list items that fix it (§10 #): ..........
Verdict: [ ] pass  [ ] back to the builder with items ..........
```

The builder answers each failed item with a change and a new screenshot of the same moment; the test is run again on the
changed tiles only.

---

## 12 · What not to copy (house filter)

| Seen in the gallery | Why it stays out | Our replacement |
|---|---|---|
| One word italic or in another face (Walton, Kiss footer) | owner's rule | emphasis by line break, scale or colour; IMMERSION §3 image-for-word below the hero only |
| Numeric loader counters (8 sites) | house: no numeric counter | becoming-loader (§7 I1) or none |
| Accent at 10–20 % of the area from the first screen (Chande, Two26) | house: ≤ 4 % outside one flood | the arc of §2.2.5: low, then one flood |
| Overshoot easing on pops (Chande `.3,1.4,.5,1`, Walton `.34,1.56,.64,1`, Two26 back-out) | not a house token | `--ease-out`; proposal for small stickers only, pending the owner |
| `steps()` flicker (Huxley, Arc) | not a house token | proposal in §4 note; blocked until confirmed |
| Scroll hijacking on a long page (Arc, Artemii, Overworld) | address and hours must stay reachable | §6.3 sub-page exception only |
| Fake liveness (presence counts, telemetry) | honesty rule | live data only from real sources: today's hours, next free slot |
| Trial-licensed or unverified fonts (Two26's test build) | licence | free faces of §3.2 or a licence on file |
| Their devices (torn poster, feather, kiss wedge, reticle, shards) | they are their brands | a device from the client's own trade (§1.2) |
| 40–45 screen pages | house 10–16 screens | the rhythm unit of §6.2, not the length |

**Checklist before the art director signs a concept against this chapter.** (1) Device named and placed on ≥ 60 % of score rows.
(2) Palette as one ramp with the accent area per row. (3) Two type voices with sizes, line heights and tracking
written down. (4) Signature cut, supporting cut and flood named. (5) Silence screen and set piece placed. (6) Bookend
written. (7) Phone recomposition per row. (8) Taste test scheduled for the first full build.
