# Chapter 01 · House reference: praxel-deutschland.de and mochi-squad.com

> The owner built praxel-deutschland.de himself. It is the bar every studio site is measured against. This chapter takes
> it apart number by number, adds mochi-squad.com as the second house reference, sets both against award-winning
> small-business sites, and then lists exactly what separates the Kornwerk bakery test site from the bar.
>
> All values were measured on 03.12.2026 in headless Chrome (1440 × 900 and 390 × 844) with the studio measuring tool,
> and checked against the live stylesheets, which were read for analysis only; screens are archived internally. The
> code in §7.4–§7.6 is **house code (owner's own site)**: minimal reconstructions of techniques from praxel-deutschland.de,
> which the owner built himself. Code from third-party sites is never copied. Anything not verified is marked **(unverified)**; perceptual rules that are studio opinion are marked
> **(studio rule)**.
>
> **Measurements vs. house rules.** This chapter documents what Praxel and Mochi *do*. Where a measurement differs from
> the house constants (09 §0.1, CRAFT-FLOOR §2 and the owner's rule of 03.12.2026), the measurement stays as a record
> and is labelled **documented, not a recipe**; the recipes, fixes (§12) and checklist (§13) follow the house constants.
> In particular: no italic / second family / second weight inside a headline. Praxel's mono eyebrows and red payoff
> lines and Mochi's grey second line are allowed tools when deliberate (owner's decision 03.12.2026).

---

## 0 · Quick reference

| # | House rule | Praxel (measured 03.12.2026) | Kornwerk test site (measured 03.12.2026) |
|---|---|---|---|
| 1 | **One signature object crosses the whole page** | a red thread runs through all 9 sections and changes form in each one | the 0–48 ruler appears twice (hero foot, footer) and is absent in between |
| 2 | **The page is long and its sections are uneven** | 19 811 px = 22 screens; sections 900 / 3600 / 4274 / 4772 / 1324 / 1669 / 979 / 1343 px | 6 638 px = 7.4 screens; sections 836 / 900 / 1007 / 965 / 900 / 900 px |
| 3 | **Three colours, strict proportions** | ink ≈ 60 % · bone 33 % · signal red 6 % (+2 % red tint) of painted area | brown photo ground 43 % · dark 31 % · cream 18 % · night blue 6 % · accent 0.2 % |
| 4 | **Display: one family, weight 500, tight** | Funnel Display 105 px / lh 0.94 / −0.05 em | Gambetta 600, 96 px / lh 0.90 / −0.03 em |
| 5 | **One easing for the whole site** | `cubic-bezier(.2,.8,.2,1)` on every reveal, 0.4–1.8 s | three curves, all motion in GSAP, CSS states 0.18–0.45 s |
| 6 | **Generous, viewport-relative space** | section padding 16–22 vh (144–198 px), side gutter 5 vw (72 px) | section padding fixed 96 px, side margin 48 px |
| 7 | **No stock photography** | 1 image on the whole page (the owner's portrait); everything else is drawn live | 9 Unsplash photos from different shoots |
| 8 | **The hero converts at once** | inline 2-field form plus button in the first screen | button plus phone link |
| 9 | **Chrome that gets out of the way** | transparent fixed nav, hides on scroll down, recolours per section | solid sticky bar with a 1 px rule, always visible |
| 10 | **The ending is a scene** | the thread becomes a full red surface, then a 360 px wordmark rises letter by letter | dark photo footer with a large wordmark (good) but no hand-over into it |

**Where the house constants differ from Praxel's measurements (09 §0.1 wins):**

| Row | Praxel measured | House constant for studio sites |
|---|---|---|
| 2 | 22 screens; tangle + horizontal journey ≈ 42 % of the page | **10–16 desktop screens**; each pin ≤ 300 vh (≤ 180 vh on phones); pinned + horizontal together ≤ 35 %. Praxel is the bar for the *signature object*, not for its pin share |
| 3 | red 6 % including the CTA flood | accent **≤ 4 % of seen pixels outside exactly one flood**; the flood is counted separately |
| 4 | 105 px hero, last line coloured red | hero ≥ 96 px @1440 / ≥ 42 px @390, **one face, one weight, one style** (a coloured line only if it carries a second thought); section display ≥ 72 px |
| 5 | one curve `.2,.8,.2,1` | the token set of 05 §0 (`--ease-out`, `--ease-curtain`, `--ease-quint`, `--ease-snap`, `--ease-soft`) |
| 6 | gutter `clamp(2rem, 5vw, 5rem)` | gutter `clamp(16px, 5vw, 80px)`; vertical padding in `vh` with 04 §1.1's three moods (tight / normal / airy) |
| 7 | one portrait, everything else drawn | imagery follows the 09 §0.2 ladder (own photos → drawn world → material/place photos only → declared abstract generation) |
| 8 | eyebrow, 3-line H1, lead, 2-field capsule, microline, three guarantees | **one line + one-sentence lead + one action** (an inline capsule counts as the action); a label only if it carries information; no guarantees row; the hero is a scene ≥ L1 (IMMERSION §1) |

---

## 1 · What the house bar is (in one paragraph)

Praxel is a dark, warm, almost photo-free page that feels immersive because **one drawn object behaves differently in every
section**. A red line hangs like a rope in the hero and reacts to the pointer. It knots itself into chaos while the
visitor reads three pain points, comes loose again, runs down past four services, turns horizontal and becomes a
timeline in a light section, ties knots at four process steps, slides past the FAQ, and at the end spreads out
into a full red screen with the contact form. The footer closes with the wordmark rising out of the floor. Typography,
colour and spacing are deliberately reduced so that this one idea carries the experience. Mochi-squad.com gets
the same effect with a different object: a squad of 3D characters on a fixed stage who act out each chapter.
**House principle: one protagonist, many scenes, everything else quiet.**

---

## 2 · Type system

### 2.1 Praxel type scale (measured, 1440 × 900 and 390 × 844)

All display text is Funnel Display, weight 500 (600 for logo, footer mark and buttons). Text is Funnel Sans 400. Labels
use a monospace face at 500. All three are self-hosted variable woff2 files (300–800 weight axis), `font-display: swap`.

| Role | Rule (from the stylesheet) | 1440 px | 390 px | Line height | Tracking |
|---|---|---|---|---|---|
| Hero H1 | `clamp(2.6rem, 7.3vw, 7.8rem)` | **105.1 px** | 41.6 px | 0.94 | −0.05 em (−5.26 px) |
| Finale H2 (contact) | `clamp(2.8rem, 6.6vw, 6.4rem)` | 95.0 px | 44.8 px | 0.96 | −0.045 em |
| Section H2 (opener) | `clamp(2.3rem, 5.6vw, 5.2rem)` | 80.6 px | 36.8 px | 1.02 | −0.035 em |
| H2 in pinned horizontal scene | `clamp(2rem, 4.6vw, 4.4rem)` | 66.2 px | 32 px | 1.02 | −0.035 em |
| H2 next to a list (sticky head) | `clamp(2.1rem, 4.2vw, 3.9rem)` | 60.5 px | 33.6 px | 1.02 | −0.035 em |
| Statement in pinned scene | `clamp(1.6rem, 3.3vw, 3.1rem)`, weight **400** | 47.5 px | ≈ 26 px | 1.16 | −0.03 em |
| Service H3 | `clamp(1.7rem, 3vw, 2.6rem)` | 41.6 px | 27.2 px | 1.08 | −0.03 em |
| Spoken paragraph (about) | `clamp(1.5rem, 2.9vw, 2.8rem)` | 41.8 px | ≈ 24 px | 1.16 | −0.03 em |
| Station H3 (timeline) | `clamp(1.4rem, 2.1vw, 1.9rem)` | 30.2 px | 22.4 px | 1.12 | −0.03 em |
| Lead | `clamp(1.08rem, 1.35–1.4vw, 1.3rem)` | 19.4–20.2 px | 17.3 px | 1.5–1.55 | 0 |
| Body | `1.0625rem / 1.6` | **17 px** | 17 px | 1.6 (27.2 px) | 0 |
| Nav links | `.92rem` | 14.7 px | hidden < 860 px | 1.6 | 0 |
| Button label | `1.02rem`, display 600 | 16.3 px | 16.3 px | 1 | −0.01 em |
| Eyebrow / labels | mono `.75rem`, uppercase | **12 px** | 12 px | 1.4 | **+0.14 em** (1.68 px) |
| Footer wordmark | `clamp(5rem, 25vw, 24rem)`, 600 | **360 px** | ≈ 98 px | 0.8 | −0.045 em |

**How it is built (the logic, not the numbers):**

- **Tracking scales with size.** −0.05 em at 105 px, −0.035 em at 60–80 px, −0.03 em at 30–48 px, −0.01 em on
  buttons, 0 on body, +0.14 em on 12 px mono caps. Big type is pulled together, small caps are opened up. Never one
  global `letter-spacing` value.
- **Line height falls as size rises.** 1.6 body → 1.5 lead → 1.16 statements → 1.02–1.08 headings → 0.94 hero → 0.8
  wordmark.
- **One display weight.** Everything heading-like is 500. The voice comes from size and colour, not from bold.
  Weight 400 is used once, for the large pinned statements, so that they read as speech instead of headlines.
- **Two-tone headline (measured).** Praxel colours the key words of a headline red (`<em>` restyled
  as colour; studio builds use a `<span>`, since `slop_check.py` blocks `<em>` in headlines). Hero: the last line.
  Section openers: the second half. On light ground the red is darkened slightly (#e8300f) to hold contrast. A colour
  difference is a tool, not a default (owner's decision 03.12.2026): use it where the coloured part carries a second
  thought. Italic, family or weight never switch inside a headline (owner's rule); emphasis otherwise comes from
  size, line breaks, scale against the image and the words (03 §5).
- **Mono labels carry structure (measured).** Every Praxel section starts with a 12 px mono eyebrow, numbers are
  mono (`01 / 03`, `STATION 02`), notes and form labels are mono. Mono = metadata, display = voice, sans = reading.
  House rule: mono labels where they carry **data** (hours, numbers, steps, form fields); a label directly above a
  heading (the hero included) only where it carries information, never on every section by reflex (08 S34).
- **`text-wrap: balance`** on H2 and titles, **`pretty`** on leads. No orphan words in headlines.
- Measures: hero lead max 34 rem (≈ 76 characters at 20 px), lead max 38 em, about answer max 40 em.

### 2.2 Mochi-squad.com type (measured 03.12.2026)

Geist 700 for display, Geist 400 for text, Geist Mono for labels (self-hosted).

| Role | 1440 px | 390 px | Line height | Tracking |
|---|---|---|---|---|
| H1 | 95.0 px | 44.9 px | 0.95 | −0.065 em (−6.18 px) |
| Chapter H2 | 97.9 px | 46.8 px | 0.92 | −0.055 em |
| Finale H2 | 121.0 px | n/a | 0.92 | −0.055 em |
| Lead | 18 px | 15 px | 1.5 | 0 |
| Body | 17 px | 15 px | 1.5 | 0 |
| Eyebrow | 12.5 px mono caps | 12.5 px | normal | +0.12 em |
| Nav | 14 px / 500 | 14 px | normal | 0 |

Mochi's headlines are **two-tone in value**, not in hue: line one white, line two 55 % grey (a tool for studio sites
when the grey line is a real second thought, CRAFT-FLOOR §2). What also transfers: every chapter headline is two short lines with a forced
break, so the break itself carries the emphasis. Heavier (700) and tighter (−5.5 to −6.5 %) than Praxel because the 3D
characters are colourful and the type has to hold its own against them.

### 2.3 The type recipe we take from both

Tuned to the house constants: hero ≥ 96 px at 1440 and ≥ 42 px at 390, section display ≥ 72 px, body 17–18 px, a
separate **spoken** role (24–42 px) for the one or two paragraphs a person "says", line height never below 0.80.

```css
:root {
  --display: "Funnel Display", system-ui, sans-serif;   /* or the concept's display face */
  --text: "Funnel Sans", system-ui, sans-serif;
  --mono: "Our Mono", ui-monospace, monospace;
  --t-hero:  clamp(2.625rem, 7.2vw, 7.8rem); /* 42 px @390 → 104 px @1440 */
  --t-final: clamp(2.8rem, 6.6vw, 6.4rem);   /* 45 → 95 px */
  --t-h2:    clamp(2.3rem, 5.6vw, 5.2rem);   /* 37 → 81 px: section display ≥ 72 px */
  --t-h2s:   clamp(2.1rem, 5vw, 4.5rem);     /* H2 beside a list or form: 34 → 72 px */
  --t-say:   clamp(1.5rem, 2.9vw, 2.625rem); /* spoken role, weight 400: 24 → 42 px */
  --t-h3:    clamp(1.7rem, 3vw, 2.6rem);
  --t-lead:  clamp(1.08rem, 1.4vw, 1.3rem);
  --t-body:  clamp(1.0625rem, 1rem + .15vw, 1.125rem); /* 17 → 18 px */
}
.t-hero  { font: 500 var(--t-hero)/.94 var(--display); letter-spacing: -.05em; text-wrap: balance; }
.t-h2    { font: 500 var(--t-h2)/1.02 var(--display);  letter-spacing: -.035em; text-wrap: balance; }
.t-say   { font: 400 var(--t-say)/1.16 var(--display); letter-spacing: -.03em; }
.t-h3    { font: 500 var(--t-h3)/1.08 var(--display);  letter-spacing: -.03em; }
.t-lead  { font-size: var(--t-lead); line-height: 1.5; color: var(--fg-dim); max-width: 36em; text-wrap: pretty; }
.t-body  { font: 400 var(--t-body)/1.6 var(--text); }
.t-label { font: 500 .75rem/1.4 var(--mono); letter-spacing: .14em; text-transform: uppercase; color: var(--fg-dim); }
/* .t-label is for data (hours, steps, weights, form fields, chapters); above a heading only when it carries information */
/* No italic, family or weight switch inside headings (owner's rule); a colour-only <span> is allowed when deliberate. */
```

**Slop vs. crafted.** Slop: one `letter-spacing: -0.02em` on all headings, line height 1.2 everywhere, bold 700 on
every heading, a different font size per section because "this one should be bigger", an accent-coloured or italic
word in the hero. Crafted: a scale of 6–8 roles whose tracking and line height move together with size, one display
weight, and emphasis from size, line breaks and the words themselves.

---

## 3 · Colour system

### 3.1 Praxel palette and proportions (measured painted area, 1440 × 900)

| Token | Value | Painted area | Use |
|---|---|---|---|
| `ink` | #0c0b0a (warm near-black, red-brown bias) | 19.3 M px² → **≈ 60 %** | ground of 6 of 9 sections |
| `bone` | #ece5d8 (warm paper, not white) | 10.6 M px² → **33 %** | text on dark; ground of the two light sections |
| `red` | #ff3d1f (saturated vermilion) | 2.0 M px² → **6 %** (including the CTA flood) | thread, key words, primary button, CTA screen |
| `ink-2` | #171512 | small | surfaces one step above ink (cards, diagrams) |
| dim text | bone at 66 % / ink at 68 % | — | secondary text, always alpha of the main colour |
| rules | bone or ink at 16 % | — | hairlines, chip borders |
| red tint | red at 7 % fill + 30 % border | 0.6 M px² | the "what you get" boxes |

**Why it works:**

- **Neutrals are warm, the accent is hot.** Ink and bone both lean red-yellow, so the vermilion reads as the same
  family turned up to full chroma. There is no cold grey anywhere.
- **The accent is used as a material, not as decoration.** It is the thread, the CTA screen, the button. It never
  appears as a random icon colour, a gradient or a shadow tint (except the glow around the thread tip). (Praxel also
  colours headline key words; studio sites do not do that in the hero, see §2.1.)
- **A little accent is enough (studio rule).** One saturated colour on a few percent of the page area reads louder
  than three colours on 30 %. Praxel's 6 % includes its full-screen flood; the house budget is **≤ 4 % of seen pixels
  outside exactly one flood**, with the flood counted separately (02 §3, 09 §0.1).
- **Dim text is alpha, not a new grey.** `rgba(bone, .66)` on ink keeps the warm cast; an independent grey would go
  cold.
- **Hero glow.** The hero ground is a radial gradient from #2a1712 (ink warmed by red) at the top right, where the
  rope enters, to ink at 55 %. The light seems to come from the thread.
- **Grain (measured).** A 160 px canvas-generated noise tile at 7 % opacity, `mix-blend-mode: overlay`, fixed over the
  whole page. House rule: grain only when the concept has a reason for it (film, print, paper, dust), **static**
  (animated only for a "film" concept), **≤ 7 %**; overlay grain without a reason is a generator tell (08 S56).

### 3.2 Section pacing (dark / light / red)

```
hero        ink   ████  100 svh
tangle      ink   ████████████████  400 vh pinned (measured; house limit ≤ 300 vh)
services    ink   ████████████████████
journey     BONE  ░░░░░░░░░░░░░░░░░░░░  horizontal, pinned
process     ink   ██████
about       BONE  ░░░░░░░
faq         ink   ████
contact     RED   ▓▓▓▓▓▓  (grows out of ink as a circle)
footer      ink   ████
```

Rule we take from it: **long dark stretches, short bright interruptions.** The two light sections come exactly where
the content changes mode (from "what I do" to "how it fits together", from "how" to "who"). The red screen comes once,
at the end. The navigation reads the section theme under its baseline (36 px from the top) and switches its own
colours, including the logo's red X (red on dark and light, bone on red).

### 3.3 Mochi-squad.com colour (measured)

Ground #0a0a0a, text #f5f5f5, everything else is the characters' own colours (ten saturated pastels) plus **one
coloured glow per chapter** at the bottom of the screen: violet, deep green, amber-brown, navy. The page stays black;
the light in the stage changes. That is colour pacing without a single light section.

### 3.4 Recipe: themed sections plus a nav that follows

```css
:root { --ink:#0c0b0a; --paper:#ece5d8; --signal:#ff3d1f;
        --fg:var(--paper); --fg-dim:color-mix(in oklch, var(--paper) 66%, transparent);
        --rule:color-mix(in oklch, var(--paper) 16%, transparent); }
[data-theme=light] { --fg:var(--ink); --fg-dim:color-mix(in oklch, var(--ink) 68%, transparent);
                     --rule:color-mix(in oklch, var(--ink) 16%, transparent); background:var(--paper); color:var(--fg); }
[data-theme=signal]{ --fg:var(--ink); background:var(--signal); color:var(--ink); }
```

```js
// the nav takes the theme of whatever section sits under its baseline
const nav = document.querySelector('.nav');
const themed = [...document.querySelectorAll('[data-theme]')];
function syncNav() {
  const hit = themed.find(s => { const r = s.getBoundingClientRect(); return r.top <= 36 && r.bottom > 36; });
  nav.dataset.theme = hit ? hit.dataset.theme : 'dark';
}
```
The section themes set the *nav* and the text tokens. The ground change itself between two themed sections is not a
hard cut: use the canonical hand-over of 06 §3.1 (one fixed ground layer, scrubbed over 40–60 vh,
`color-mix(in oklch, …)`, text flips once when the ground's OKLCH lightness crosses 0.60).

**Slop vs. crafted.** Slop: cream page, brown text, an orange button, and five more "brand colours" for tags, icons
and badges; every section alternates light/dark like a zebra. Crafted: two warm neutrals and one hot accent, the
accent spent on one material object and the final call to action, dark/light switches only where the story changes
mode.

---

## 4 · Space, grid and rhythm

### 4.1 Praxel spacing (from the stylesheet, resolved at 1440 × 900)

| Token / place | Rule | 1440 × 900 | 390 × 844 |
|---|---|---|---|
| Side gutter `--pad` | `clamp(2rem, 5vw, 5rem)` | **72 px** (04 §1.1 measured a 112 px inset on text sections: gutter plus an inner column offset; re-probe before quoting one number) | 32 px |
| Content width | `min(100%, 1360px)` | 1360 px | full |
| Section padding (services) | `clamp(6rem,16vh,12rem)` top, `clamp(5rem,12vh,9rem)` bottom | 144 / 108 px | 135 / 101 px |
| Section padding (process) | 18 vh top, 22 vh bottom | 162 / 198 px | 152 / 186 px |
| Section padding (about, faq) | 18 vh top, 18–20 vh bottom | 162 / 162–180 px | — |
| Heading block → content | `clamp(4rem,12vh,9rem)` | 108 px | — |
| One service row | `padding-block: clamp(3.5rem, 9vh, 7rem)` | 81 px each side | — |
| Text ↔ visual in a row | `gap: clamp(4rem, 14vw, 13rem)` | **202 px** | 40 px (stacked) |
| Steps in process | `gap: clamp(4rem, 12vh, 9rem)` | 108 px | — |
| Hero top / bottom padding | 7 rem / `clamp(4.5rem, 10vh, 7rem)` | 112 / 90 px | — |
| Hero headline → lead row | `clamp(2rem, 5vh, 3.5rem)` | 45 px | — |
| Grid splits | services 1:1, about 4:8, faq 5:7, contact 6:5 | — | all 1 column < 860 px |

**Principles behind the numbers:**

- **Vertical space is tied to the viewport height (`vh`), horizontal space to its width (`vw`).** A section on a tall
  monitor breathes more, on a laptop less, and the proportions of a screen stay the same.
- **The gap between text and image is enormous (≈ 14 vw).** Two halves of a service row are 200 px apart. This is
  what makes the page look expensive (studio rule): the eye reads them as two objects on a stage, not as a
  two-column layout.
- **Section padding 144–198 px.** Generated sites typically sit around 80–96 px (studio experience, not measured in
  this run), so Praxel's padding is roughly twice that.
- **Sticky side headings.** In process and FAQ the left column (H2 + lead) is `position: sticky; top: 7rem` while
  the right column scrolls. One heading accompanies a long list.
- **Variable section heights.** Measured heights: 900 (hero), 3600 (pinned), 4274, 4772 (horizontal), 1324, 1669, 979,
  1343 px. Variance is the rhythm.

### 4.2 Mochi rhythm

Every chapter is a near-constant 1710 px (≈ 1.9 screens), with the 3D stage fixed behind. Mochi gets its rhythm from
the stage changing (formation, lighting, props), not from section height. A chapter counter (01–10) on the right edge
with a short progress tick shows where you are. **Equal heights are fine only when something else changes strongly
per section.**

### 4.3 Recipe: viewport-tied spacing tokens

House gutter is `clamp(16px, 5vw, 80px)` (72 px at 1440, 20 px at 390). Vertical padding is in `vh`, in the three
moods of 04 §1.1 (tight / normal / airy); the values below are the "normal" and "airy" moods.

```css
:root {
  --gutter: clamp(16px, 5vw, 80px);
  --sec-y-tight: clamp(4rem, 11vh, 8rem);    /* dense lists, FAQ */
  --sec-y:  clamp(6rem, 17vh, 12.5rem);      /* normal */
  --sec-y-lg: clamp(7rem, 21vh, 14rem);      /* airy: before a finale or after a pinned scene */
  --head-gap: clamp(4rem, 12vh, 9rem);       /* heading block to content */
  --split-gap: clamp(2.5rem, 14vw, 13rem);   /* text vs. visual in a row */
}
.section { padding-block: var(--sec-y); }
.split   { display:grid; grid-template-columns: 1fr 1fr; gap: var(--split-gap); align-items:center; }
.sticky-head { position: sticky; top: 7rem; align-self: start; }
@media (max-width: 860px) { .split { grid-template-columns: 1fr; } .sticky-head { position: static; } }
```

**Slop vs. crafted.** Slop: `padding: 96px 0` on every section, `gap: 48px` between text and image, every section one
screen tall. Crafted: padding in `vh` and gaps in `vw`, 150–200 px between halves, section heights that range over a
factor of 5.

---

## 5 · Page architecture (Praxel, top to bottom)

| # | Section | Height @1440 | Theme | Mode | What the thread does |
|---|---|---|---|---|---|
| 01 | Hero | 900 px (100 svh) | ink + warm glow | statement + inline form | hangs as a physical rope from the top right, sways, avoids the pointer |
| 02 | Everyday problems | 3600 px (400 vh pinned) | ink | three sentences swap in place, counter `01 / 03` | knots itself tighter with every sentence, then comes loose for the resolution line |
| 03 | Services (4) | ≈ 4270 px | ink | alternating rows: text ↔ line drawing | runs down between the rows, a knot at each row |
| 04 | How it fits together | ≈ 4770 px (pinned, horizontal) | **bone** | five stations on a horizontal journey | drops in, turns 90°, becomes the timeline, drops out |
| 05 | Process (4 steps) | ≈ 1320 px | ink | sticky heading + steps | each step is a knot that lights up |
| 06 | About | ≈ 1670 px | **bone** | portrait + paragraph read word by word | passes along the left edge |
| 07 | FAQ | ≈ 980 px | ink | sticky heading + accordion | passes through |
| 08 | Contact | 100 svh | **red** | headline + numbered promise + form | ends, and its colour floods the screen |
| 09 | Footer | ≈ 1340 px | ink | link columns + 360 px wordmark | gone; the mark rises out of the floor |

*Open measurement conflict:* 04 §4.3 records FAQ before the portrait section and counts services as pinned
(4.75 screens). This table follows the 03.12.2026 run of this chapter (about before FAQ, services not pinned). Re-run
the probe once on Praxel and keep one number per fact before quoting either order.

**The order follows the visitor's questions:** Who is this for and what do I get (hero, with the offer already in
the first screen) → is my problem understood (02) → what exactly can you do (03) → how does it fit together (04) →
how do we work (05) → who are you (06) → what else (07) → do it now (08). Proof comes late and is personal (one
portrait, a first-person paragraph), not logos.

**Mochi's architecture** is a sequence of ten chapters on one stage: hero line-up → names (each character labelled
with name and job) → they talk to each other (speech bubbles) → they sleep (closed eyes, "zzz") → phone (a 3D phone
joins them) → safety (they sit inside a glass box) → five promises (one character steps forward per promise, a
price tag floats above) → three steps (app window) → questions (one character watches) → finale (all ten in a row,
confetti). Each chapter is one sentence the characters perform.

---

## 6 · Hero construction

### 6.1 Praxel hero (measured; documented, not a recipe)

- **Layout:** full viewport (`min-height: 100svh`), content aligned to the **bottom** (`align-items: flex-end`),
  112 px top padding. Order: mono eyebrow with three audiences separated by red dots → 3-line H1 (105 px), last line
  red → row with lead (left, max 34 rem) → inline form (two mono-labelled fields + red button in one 999 px-radius
  capsule) → one microline saying the reply comes by messenger → three mono guarantees with red dots.
  *What transfers:* full-bleed scene, bottom-aligned text, the inline capsule as the one action. *Judge per concept:* the
  eyebrow and the red last line (tools, CRAFT-FLOOR §2). *What does not:* the guarantees row (CRAFT-FLOOR §4). Recipe: §6.4.
- **Scene:** a 2D canvas behind the text draws the thread as a **Verlet rope** of 54 points: fixed at the top
  right (90 % of width, 30 px above the edge) and at a knot at 72 % / bottom edge, 16 % slack, 10 constraint
  iterations per frame, light noise wind, pointer repulsion within 150 px. Stroke 2 px, red, 18 px glow.
  The last three points run vertically so the rope joins the page-long thread seamlessly below the hero.
- **Scroll-out:** hero content moves up 80 px and fades out by the time one viewport has been scrolled
  (`opacity = 1 − 1.3 × progress`).
- **Intro:** headline words rise from 115 % with a 4° tilt, 1.1 s, 55 ms per word; eyebrow and lead row fade up
  20 px over 1.1 s after a 0.1 s / 0.7 s delay.
- **Hint:** a small mono label inviting the visitor to follow the line sits at the rope's exit point and bobs 6 px
  every 2.4 s. Hidden on mobile.
- **Mobile (390 × 844):** H1 41.6 px, the form stacks into a card, the button fills the width; the rope sits at
  60 % opacity and enters from beyond the right edge (102 % of width). The headline, lead and form all fit above
  the fold.

### 6.2 Mochi hero (measured)

Centred two-tone H1 (95 px, white + grey), 18 px lead (3 lines, centred, max ≈ 46 ch), two pill buttons (white
primary with a download icon, dark secondary), three mono ticks — all in the top 35 % of the screen. The bottom
65 % is the **3D stage**: ten characters in a row with real soft light, one bigger in the middle. A tiny mono hint
bottom left. One fixed full-screen WebGL canvas (three.js) serves all chapters. *What transfers:* the hero is a real
three.js scene (L3–L4) that keeps playing through the page. The second button and the tick row are documented, not
a recipe: a studio hero is one line, one sentence of lead, one action; the grey second line is a tool (CRAFT-FLOOR §2).

### 6.3 Award comparators (measured 03.12.2026)

| Site | Hero | Display | Note |
|---|---|---|---|
| Casa Momo (Awwwards SOTD 2.12.2026) | full-bleed real interior photo; the name split into two words placed top left and bottom right of the frame | EL Pacre 180 px, lh 1.2 | one consistent warm photo shoot for 30 images; Lenis; dark olive #0e1201 sections between cream #fff0ca |
| Gini Vini (Awwwards SOTD 29.3.2025) | full-bleed real vineyard video still, two-word condensed serif title centred, tiny caps in between | Longinus 207 px, lh 0.8, caps | scroll-driven experience; cookie banner could not be declined headless (Italian label), so only the hero was measured **(partial)** |
| Escape Coffee (Awwwards SOTD 15.5.2024) | full-bleed landscape photo, 4-line condensed headline left, sticker-like button | Garaje, ≈ 120 px (visual estimate) | vertical side rail for notices; eases `cubic-bezier(.37,…)` 0.6–0.8 s |
| Bernice Bakery (Awwwards HM 28.2.2025) | the intro did not render within 9 s headless **(unverified)** | Apfel Grotezk 173 px caps, lh 0.6 (as measured by 04/08; below the house floor of 0.80) | own product photography on one grey ground, arched image frames, rotated type marquee |

Award statuses in this table were not re-checked on Awwwards in this run **(unverified)**. Bernice: 01, 02 and 06
could not render the intro; 04 and 08 measured the full page. Re-probe before quoting.

**Common pattern:** the hero is a **poster**: one huge line (95–207 px), at most one sentence of lead, one action, and
either a live scene (Praxel, Mochi) or one full-bleed image from a real shoot (Casa Momo, Gini Vini, Escape). None
uses a 50/50 split with a feathered photo edge. For studio sites a full-bleed photo alone is not enough: the hero must
be a scene ≥ L1 that passes IMMERSION §1 (a photo with parallax or pointer light does not count, CRAFT-FLOOR §5).

### 6.4 Recipe: a bottom-aligned poster hero with an inline action

Three things and a scene, nothing else: **one line** (the H1, one face, one weight, one style; a label or coloured line only when deliberate),
**one sentence of lead**, **one action** (a button, or an inline capsule with at most two fields and one button,
which counts as one action). The scene behind it is ≥ L1 and passes IMMERSION §1 (a live object that belongs to the
business, not a photo with parallax). Emphasis inside the line comes from where it breaks and how big it is against
the scene, not from a coloured or italic word.

```html
<section class="hero" data-theme="dark">
  <canvas class="hero__scene" aria-hidden="true"></canvas>   <!-- the scene: ≥ L1, poster frame in CSS/HTML -->
  <div class="hero__inner">
    <h1 class="t-hero" data-split>The promise,<br>broken where it lands.</h1>
    <div class="hero__row">
      <p class="t-lead">One sentence: what, for whom, the concrete offer.</p>
      <form class="capsule">…one or two fields… <button class="btn btn--signal">Verb + goal</button></form>
    </div>
  </div>
</section>
```

```css
.hero { min-height: 100svh; display: flex; align-items: flex-end; position: relative;
        background: radial-gradient(120% 80% at 80% 0%, color-mix(in oklch, var(--signal) 14%, var(--ink)), var(--ink) 55%); }
.hero__scene { position: absolute; inset: 0; width: 100%; height: 100%; }
.hero__inner { position: relative; padding: 7rem var(--gutter) clamp(4.5rem, 10vh, 7rem); width: 100%; }
.hero__row { display: grid; grid-template-columns: minmax(0, 34rem) auto; gap: 2rem 4rem;
             align-items: end; justify-content: space-between; margin-top: clamp(2rem, 5vh, 3.5rem); }
.capsule { display: flex; align-items: center; border: 1px solid var(--rule); border-radius: 999px; padding: .5rem; }
@media (max-width: 860px) { .hero__row { grid-template-columns: 1fr; } .capsule { flex-direction: column; border-radius: 24px; } }
```

No reassurance row, no second button, no tick list in the hero; a guarantee belongs next to the form further down or
in the finale. Check at 390 × 844: H1 ≥ 42 px, the line, the lead and the action above the fold, the scene visible
behind or above them.

---

## 7 · Motion and transitions (every one we could infer)

### 7.1 The motion grammar

- **One easing (measured):** `cubic-bezier(.2, .8, .2, 1)` (fast start, very long soft landing) on every reveal, every
  state change with a transform, the nav hide, the underlines, the accordion. Measured counts: 1.8 s ×34, 1.1 s ×31,
  0.9 s ×17, 0.7 s ×9, 1.2 s ×11, 0.4 s ×11. Plain `ease` 0.3–0.35 s only for **colour and opacity** changes (link
  colour, nav colour, button text colour).
  *House translation:* studio sites use the token set of 05 §0, not raw curves. Praxel's curve is closest to
  `--ease-out` (reveals); masks and wipes take `--ease-curtain`, hovers and UI `--ease-quint`, page cuts and menu
  panels `--ease-snap`, opacity and colour `--ease-soft` (instead of plain `ease`). The principle that transfers: one
  reveal verb per screen (05 Rule 0.2).
- **No libraries.** No GSAP, no Lenis, no three.js. One `requestAnimationFrame` loop drives everything from a
  smoothed scroll value: `sy += (scrollY − sy) × 0.16` per frame. All scroll scenes read `sy`, so they glide
  together while native scrolling stays intact.
- **Reduced motion:** every animation and transition is cut to 0.01 ms; the scroll value is used unsmoothed; the
  thread is drawn to its final state; the CTA has no circle mask; the custom cursor is hidden.

### 7.2 Catalogue (measured on the owner's site)

All rows are measurements. Where a row conflicts with a house rule, the house rule is noted in the row.

| Effect | Where | Numbers |
|---|---|---|
| **Page-long thread** | absolutely positioned SVG over the whole page | path built from invisible "knot" anchors placed in each section (`left: 72 %`, `48 %`, `20 %`, `3 vw`…); between knots a cubic curve, or, when the next knot is far sideways but close vertically, a straight run with 56 px rounded corners; drawn with `stroke-dashoffset` up to the point 62 % down the viewport; lerp 0.18; a glowing 10 px tip dot rides the drawing point |
| Hero rope | canvas | Verlet, 54 points, 10 iterations, 150 px pointer repulsion, 18 px glow |
| **Tangle** | 400 vh section, sticky 100 svh pin (house limit: ≤ 300 vh, ≤ 180 vh on phones) | the line is a sum of 3 sine waves (3, 7, 13 cycles horizontally; 4, 9, 17 vertically) whose amplitude grows with progress and collapses at 83–96 %; three sentences cross-fade in place: 0.7 s, ±40 px, `blur(10px) → 0`; mono counter `01 / 03` |
| Word rise | all `[data-split]` headings | each word in an overflow-hidden span; inner span from `translateY(115%) rotate(4deg)`, origin bottom left, 1.1 s, 55 ms per word |
| Block reveal | `[data-reveal]` | 26 px up + fade, 0.9 s, IntersectionObserver at 15 % with −12 % bottom margin, once |
| Service diagram | each service row | frame opens with `clip-path: inset(0 0 100% 0 round 20px) → inset(0 round 20px)`, 1.3 s; line drawing via `pathLength=1` dash, 1.8 s after 0.5 s; labels fade at 1.6 s; bars grow `scaleY 0→1` 1.2 s staggered 1.4/1.5/1.6/1.7 s; a red scan line loops 3.6 s; pulse dots at 2 s |
| **Horizontal journey** | pinned bone section | track `translate3d(−x)`; section height = track distance + one screen; red line `scaleX(0→1)` over the first 86 %, then a vertical drop fills over the last 12 %; stations go from 25 % opacity + 18 px down to full when they pass 72 % of the width, 0.7 s; station dot scales 1.25 and turns red |
| Process knots | steps | each step 22 % → 100 % opacity, 0.9 s, toggled at 38 % from the bottom; dot fills red with an 8 px halo ring at 14 % red; giant outlined step numbers (`-webkit-text-stroke: 1px`, 72–120 px) behind |
| **Word-by-word reading** | about paragraph | words go from 14 % to 100 % opacity as the paragraph crosses the viewport (scroll-linked, 0.35 s per word) |
| Accordion | FAQ | native `<details>`; height animates via `::details-content` + `interpolate-size: allow-keywords`, 0.55 s; the plus icon rotates 180° and fills red; summary hover shifts 0.6 rem right |
| **CTA flood** | contact | the red section is masked by `clip-path: circle(r at 50% 0)`; `r` grows with progress² until the section top reaches 62 % of the viewport, then the mask is removed |
| Footer wordmark | footer | 360 px letters rise from 110 %, 1.2 s, 70 ms apart, once |
| Nav | fixed | hides (`translateY(−110%)`, 0.5 s) when scrolling down past 60 % of a screen, returns on any scroll up; recolours per section |
| Link underline | text links | 1 px background-image line, on hover shrinks to 0 towards the right, 0.4 s, colour → red |
| Nav link underline | nav | `scaleX(0→1)`, origin swaps right → left, 0.4 s |
| **Button fill** | all buttons | a pseudo-element slides up from 101 % to 0, 0.45 s; arrow moves 5 px right; text colour 0.35 s |
| Cursor | fine pointers only | 10 px red dot, `mix-blend-mode: difference`, lerp 0.22; grows to 56 px bone over links, buttons, summaries, labels. **Measured, not recommended:** a dot following everything with `difference` blending is what 05 §26 calls slop; a studio cursor exists only when it says something the system cursor cannot (drag, play, a lens) |
| Grain | whole page | 160 px noise tile, 7 %, overlay. House: only with a concept reason, static, ≤ 7 % (§3.1) |

### 7.3 Mochi motion (measured)

`cubic-bezier(.16, 1, .3, 1)` (= house `--ease-out`) at 0.9 s (×29) and 1.1 s (×19) for reveals, 0.25/0.45/0.55 s for UI. Chapter headlines
arrive **out of blur** (captured mid-transition: heavy Gaussian blur and low opacity). The 3D characters change
formation per chapter (row, circle, sleeping heap, inside a box, one stepping forward). A sticky bottom pill (app
icon + name + white download button) stays on screen from chapter 2 on. The right-edge chapter counter advances.

### 7.4 Recipe: a page-long signature line from section anchors

**House code (owner's own site):** a minimal reconstruction of the Praxel thread (knot anchors, length-at-y lookup
table, smoothed drawing), no library. Put `<i class="knot" data-knot></i>` elements into sections where the line
should pass; position them with CSS.

```js
const page = document.querySelector('.page');
const svg = page.querySelector('svg.line'), path = svg.querySelector('path'), tip = svg.querySelector('circle');
let total = 0, lut = [], shown = 0, smoothY = scrollY;

function build() {
  const box = page.getBoundingClientRect(), W = page.clientWidth, H = page.scrollHeight;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`); svg.style.width = W + 'px'; svg.style.height = H + 'px';
  const pts = [...page.querySelectorAll('[data-knot]')].map(k => {
    const r = k.getBoundingClientRect(); return { x: r.left - box.left, y: r.top - box.top };
  });
  let d = `M${pts[0].x},${pts[0].y}`;
  for (let i = 1; i < pts.length; i++) {
    const a = pts[i - 1], b = pts[i], mid = (b.y - a.y) / 2;
    d += ` C${a.x},${a.y + mid} ${b.x},${b.y - mid} ${b.x},${b.y}`;      // soft S between anchors
  }
  path.setAttribute('d', d);
  total = path.getTotalLength();
  path.style.strokeDasharray = total;
  lut = []; let maxY = -Infinity;                                       // length → furthest y reached so far
  for (let s = 0; s <= total; s += 8) { maxY = Math.max(maxY, path.getPointAtLength(s).y); lut.push(maxY); }
}
function lengthAt(y) {                                                  // binary search in the lookup table
  let lo = 0, hi = lut.length - 1;
  while (lo < hi) { const m = (lo + hi + 1) >> 1; lut[m] <= y ? lo = m : hi = m - 1; }
  return lut[0] > y ? 0 : lo * 8;
}
function tick() {
  smoothY += (scrollY - smoothY) * 0.16;
  const target = lengthAt(smoothY + innerHeight * 0.62);
  shown += (target - shown) * 0.18;
  path.style.strokeDashoffset = total - shown;
  const p = path.getPointAtLength(shown); tip.setAttribute('cx', p.x); tip.setAttribute('cy', p.y);
  requestAnimationFrame(tick);
}
document.fonts.ready.then(() => { build(); tick(); });
new ResizeObserver(() => build()).observe(page);
```

```css
.page { position: relative; overflow-x: clip; }
svg.line { position: absolute; inset: 0 auto auto 0; pointer-events: none; z-index: 1; overflow: visible; }
svg.line path { fill: none; stroke: var(--signal); stroke-width: 2; stroke-linecap: round; }
svg.line circle { r: 5; fill: var(--signal); filter: drop-shadow(0 0 10px var(--signal)); }
@media (prefers-reduced-motion: reduce) { /* draw fully: set shown = target without lerp */ }
```

What the line is depends on the business: a thread (Praxel), a ruler of hours (bakery), a pipe (plumber), a route
(taxi), a stitch (tailor), a heartbeat trace (cardiology). **It must also change form at least three times**:
something it does in the hero, a pinned transformation, and an ending where it becomes a surface or an object.

### 7.5 Recipe: CTA that floods out of the signature colour

**House code (owner's own site).** This is the page's one flood; it is counted separately from the ≤ 4 % accent budget.

```js
const cta = document.querySelector('.cta'), fill = cta.querySelector('.cta__fill');
function flood() {
  const r = cta.getBoundingClientRect(), h = innerHeight;
  if (r.top > h) { fill.style.clipPath = 'circle(0 at 50% 0)'; return; }
  const p = Math.min(1, Math.max(0, (h * 0.62 - r.top) / (h * 0.62)));
  const maxR = Math.hypot(innerWidth / 2, r.height) * 1.05;
  fill.style.clipPath = p >= 1 ? 'none' : `circle(${p * p * maxR + (p > 0 ? 6 : 0)}px at 50% 0)`;
}
```

The 6 px minimum radius makes the circle appear as the line's tip "landing" on the section edge. Remove the mask at
p = 1 so the form is never clipped.

### 7.6 Recipe: word-by-word reading

**House code (owner's own site).** Set the paragraph in the spoken role (`.t-say`, 24–42 px).

```js
const para = document.querySelector('[data-read]');
para.innerHTML = para.textContent.split(/(\s+)/).map(w => /\s/.test(w) ? w : `<span class="wd">${w}</span>`).join('');
const words = [...para.querySelectorAll('.wd')];
function read() {
  const r = para.getBoundingClientRect(), h = innerHeight;
  const p = Math.min(1, Math.max(0, (h * 0.82 - r.top) / (r.height + h * 0.3)));
  const n = Math.round(p * words.length);
  words.forEach((w, i) => w.classList.toggle('on', i < n));
}
```
```css
.wd { opacity: .14; transition: opacity var(--t-ui) var(--ease-soft); } .wd.on { opacity: 1; }
@media (prefers-reduced-motion: reduce) { .wd { opacity: 1; transition: none; } }
```

Use once per page, on the one paragraph that is spoken by a person (owner, doctor, baker). Keep the full text in the
DOM so screen readers and search engines read it normally.

**Slop vs. crafted (motion).** Slop: `fade-up 0.6s ease` on every block, a parallax hero photo, a counter that counts
up an invented number, Lenis plus GSAP loaded for three fades. Crafted: the motion tokens of 05 §0, one protagonist that
behaves differently in each section, three or four distinct scroll scenes, word-level type reveals, and colour
changes that happen as masks or floods instead of hard cuts.

---

## 8 · How sections hand over to each other

| Hand-over | Technique | Why it feels continuous |
|---|---|---|
| Hero → tangle | hero content lifts 80 px and fades; the rope's last points run vertically into the page thread | the object you just played with keeps going |
| Tangle → services | the knot dissolves at 83–96 % of the pin, the thread exits downward at the same x | release of tension = next chapter |
| Services → journey (dark → light) | the thread crosses the colour edge and immediately turns horizontal | the colour change is "carried" by a line that does not break |
| Journey → process (light → dark) | the vertical drop at 50 % of the width fills red after the horizontal ride ends | a deliberate down-stroke leads into the dark |
| About → FAQ → contact | the thread runs at the edge (3 vw), then centres (50 %) | it lines up for the finale |
| FAQ → contact | red circle grows from the top centre, where the thread arrives | the line becomes a surface |
| Contact → footer | the footer wordmark rises letter by letter | a curtain call |

Mochi hands over by **re-staging the same cast**: the stage never cuts, the characters walk, regroup or change
lighting while the headline of the next chapter arrives out of blur.

**Rule:** never hand over with a hard horizontal edge alone. Something must cross the edge (a line, an image, an
object, a colour flood, a pinned element) or the stage must stay and change. Where the ground colour itself changes,
use the canonical recipe of **06 §3.1**: one fixed ground layer, scrubbed over 40–60 vh, mixed with
`color-mix(in oklch, …)` (never hex values transitioned in sRGB), text flips once when the ground's OKLCH lightness
crosses 0.60 (02 §7).

---

## 9 · CTA treatment

| Element | Praxel | Mochi |
|---|---|---|
| Nav CTA | outline pill, 14.4 px / 600, 1 px current-colour border; hover fills red | none in nav; text links only |
| Hero CTA | **inline form** (URL + WhatsApp) with a red pill inside the capsule; button label is verb + concrete gain | white pill "download" + dark secondary pill |
| Mid-page | dark pill to message on WhatsApp at the end of the horizontal journey | **sticky bottom pill** (app name + download) on every chapter |
| Finale | full red screen; 95 px headline whose last two lines are underlined in bone (documented, not a recipe); a numbered three-point promise list; a form card with underline-only fields and selectable chips; full-width dark button | big two-line title over the full cast + confetti; two pills |
| Reassurance | mono microlines with red dots under the hero form (three guarantees); house: not in the hero, move to the finale form | mono ticks under the hero buttons; same house note |
| Fallback | if sending fails, the form opens WhatsApp with the message prefilled | — |

Button anatomy (Praxel): padding 16.8 × 25.6–28.8 px, radius 999 px, label 16.3 px / 600 display, 14.4 px gap to a
19 px stroked arrow, fill slides up from below in 0.45 s, arrow +5 px. On light sections the fill is red, on dark
sections bone, on red sections ink. **The hover always reveals a second colour, never a darker version of the same.**

**Slop vs. crafted.** Slop: "Get started" / "Learn more" pair, the same orange pill repeated six times. Crafted: the
first screen already accepts the real input (a link, a date, a phone number), the finale is a scene in the signature
colour, a sticky or repeated action appears only where scrolling is long.

---

## 10 · Copy voice (described, not copied)

- **Praxel:** first person singular, formal address (Sie), calm and specific. The hero promise names three products
  and one concrete offer (a free draft within three days). The problem section speaks in the visitor's everyday
  situations, introduced by a mono question label. Services are framed as "what you get" boxes with tick lists.
  The headline wordplay connects the name to the signature object ("with a red thread" in the hero; the footer's
  back-to-top link continues the metaphor). It admits limits openly (where AI is not appropriate). Mono notes
  mark illustrations as examples, not client reports.
- **Mochi:** short, confident two-line claims in English, one idea per chapter, playful but literal; supporting text
  one or two sentences.
- **Shared:** no superlatives, no invented numbers, verbs in buttons, the metaphor of the signature object appears
  in copy 3–5 times (hero line, one section heading, the CTA, the footer).

---

## 11 · Mobile (390 × 844, measured)

| | Praxel | Mochi | Kornwerk |
|---|---|---|---|
| Page height | 21 922 px (26 screens) | 17 259 px | 7 296 px |
| H1 | 41.6 px / lh 0.94 / −2.08 px | 44.9 px / 0.95 | 52 px / 0.90 |
| H2 | 32–44.8 px | 46.8 px | 33.6–44.9 px |
| Body | 17 px / 1.6 | 15 px / 1.5 | 18.4 px lead |
| Signature on phone | thread moves to a 12 px left edge rail; tangle canvas at 50 %; hero rope 60 % | the 3D stage scales down and sits under the text | ruler appears under the headline and in the footer |
| Above the fold | eyebrow, full H1, lead, both form fields and the button | H1, lead, two buttons, ticks, top of the cast | photo takes the top 55 %; H1 starts at ≈ 480 px |

(Phone heights are measurements; the house target on phones is set by the desktop limit of 10–16 screens and pins
≤ 180 vh, not by Praxel's 26 screens.)

Praxel's phone version keeps **every** scene (pinned tangle, horizontal journey, flood), only simplified in
position and opacity. It does not drop the experience on small screens.

---

## 12 · Gap analysis: Kornwerk test site vs. the house bar

Kornwerk (the studio's second test run) has a good concept on paper ("Hour 48": a ruler from 0 to 48 hours of dough rest), real
facts, a custom type pairing (Gambetta 600 + Switzer), three custom easings and a working order slip. The owner's
verdict "not that great yet" is right, and the reasons are measurable.

### G1 · The signature does not cross the page (most important)

- **Measured:** the ruler appears in the hero foot (a strip under the photo) and returns at the footer; in the
  four sections between it is gone (measured 03.12.2026, screens archived internally). Praxel's thread is visible
  on nearly every desktop screen from hero to contact.
- **Fix:** make the ruler the page's spine. A fixed vertical hour rail on the left edge (or the right on mobile)
  from hero to footer, with the hour value driven by scroll: hero = 0 h, dough scene = 0→24, oven = 24→47,
  breads = 48, course = "your own 48", order slip = "pick-up hour", footer = 18:00 closing. The rail must
  transform at least three times: (1) in the hero it is a horizontal ruler under the headline, (2) in the pinned
  dough scene it runs fast and the photo's light shifts from night to morning, (3) at the order form it becomes the
  pick-up time picker, (4) in the footer it becomes the closing hour. Use recipe 7.4 with knots per section.

### G2 · The page is too short and too even

- **Measured:** 6 638 px (7.4 screens), section heights 836–1007 px (spread factor 1.2). Praxel: 19 811 px (22
  screens), spread factor 5.3 (900–4772 px), tangle + horizontal journey ≈ 42 % of the page.
- **Fix:** target **10–16 screens** on desktop, with section heights that differ by at least ×3. One pinned scene
  of ≤ 300 vh (the 48 hours) and, if the story needs it, one horizontal or layered scene (the four breads as a journey
  through a day), each ≤ 300 vh and ≤ 180 vh on phones; pinned and horizontal together ≤ 35 % of the page (≈ 4.5
  screens on a 13-screen page). The rest: several short sections of 0.5–1.5 screens. Praxel sets the bar for the
  signature object, not for its pin share.

### G3 · Stock photography instead of a made world

- **Measured:** 9 photos from Unsplash (credited in the footer), several shoots: wheat ears in golden haze
  (generic), loaf on a sunny windowsill with orange wall, bread slices on a brown studio ground, seeds flat from
  above on grey wood, dough on floured table. The grade script unified tint (sepia 12 %, saturation 85 %) but not
  light direction, lens, or background. Praxel uses **one** photo on 19 800 px; everything else is drawn.
- **Fix:** follow the imagery ladder of 09 §0.2: (1) the owner's own photos from one session; (2) a drawn world
  like Praxel: line drawings of loaves, banneton rings, the oven mouth, flour dust as particles, in the palette on
  dark ground; (3) free-licence photos of **materials and places only** (flour, dough texture, a stone floor), at
  most 2–3 that truly share light, graded to one look and credited — never a stock baker, a stock loaf passed off as
  the shop's product or a stock room passed off as the shop; (4) generated imagery only for abstract matter, declared.
  Drop the wheat field entirely (the most generic bakery image there is). Never feather a photo into the background
  (the hero's left edge fades into cream: a generator tell).

### G4 · Hero is a template, not a poster

- **Measured:** 50/50 split, text left (96 px H1, 23 px lead, pill + phone link), photo right with a soft gradient
  edge; ruler strip at the bottom. Mobile shows the photo first and the H1 below 480 px.
- **Fix:** full-bleed scene, text bottom-aligned (recipe 6.4): one line, one sentence of lead, one action. Candidate scene (≥ L1, must pass IMMERSION §1): a dark ground with one warm light source (oven glow) and
  flour dust particles that thicken as the hour rail advances. The H1 sits on top in bone, one face, one weight, one
  style; if "48 Stunden" must land, give it its own line so the break and the size carry it (a second colour for that
  line is allowed if deliberate), never an italic. If the owner supplies one full-bleed real image (like Casa Momo), the scene still lives on it (light,
  dust, steam), because a photo with parallax alone is not a hero scene. On mobile, headline first, scene behind it.

### G5 · Colour: the accent drowns in brown

- **Measured painted area:** photo ground #8A6A4C 43 %, kruste #1C1611 31 %, mehl #F6F1E8 18 %, night blue #222B3E
  6 %, accent #D9692E **0.2 %**. The accent orange sits next to orange-brown photos and has almost no chroma contrast
  with them. Praxel: warm neutrals 94 %, hot accent 6 % with nothing else saturated on the page.
- **Fix:** remove the mid-brown ground (#8A6A4C) as a surface; keep kruste and mehl as the two neutrals; pick an
  accent that is hotter and slightly cooler than crust (e.g. a vermilion or a glowing ember red near #ff4a1c, or a
  deep rye-blue if the concept wants calm) and spend it on the hour rail, the order button and one final
  full-screen order scene (recipe 7.5), not on hero words. Target: accent **≤ 4 % of seen pixels outside that one
  flood**; the flood is counted separately.

### G6 · Type: right family, wrong tuning

- **Measured:** H1 96.5 px / lh 0.90 / −0.03 em; H2 sizes 51.8 / 60.5 / 77.8 / 93.6 px with identical tracking
  (−0.03 em) at every size; h3 in the "Mara und Jonas" block at 21 px with normal tracking; body 19.2 px / 1.55.
  Display 600 everywhere; italics used in every headline as the accent move.
- **Fix:** keep Gambetta but tune per role (§2.3): −0.04 em at ≥ 90 px, −0.03 em at 50–80 px, −0.02 em at 30–48 px;
  hero ≥ 96 px at 1440 and ≥ 42 px at 390, section display ≥ 72 px, line height ≥ 0.80. **Remove the italic from
  every headline** (owner's rule, 03.12.2026): each headline is one face, one weight, one style, and the stress comes
  from size, the line break and the wording (03 §5); a coloured line only where it carries a second thought. Add a mono or
  small-caps label layer for **data** (hours, prices, weights) in 12 px with +0.12–0.14 em tracking: currently labels
  are 14 px Switzer 500, so structure and reading text look the same. A label above a heading (the hero included) only
  where it carries data. Body 17–18 px; 19.2 px reads like a blog (studio rule). Paragraphs that should feel
  spoken (the founders) go into the spoken role (`--t-say`, 24–42 px), not into a bigger body size.

### G7 · Space is fixed and tight

- **Measured:** section padding 96 px (`--r3`) on desktop regardless of viewport; side margin 48 px; text–image gaps
  around 48 px. Praxel: 144–198 px vertical, 72 px gutter, 202 px between halves.
- **Fix:** switch to viewport-tied tokens (§4.3): `--sec-y: clamp(6rem, 17vh, 12.5rem)` (with the tight and airy
  moods of 04 §1.1), `--gutter: clamp(16px, 5vw, 80px)`, `--split-gap: clamp(2.5rem, 14vw, 13rem)`. Add sticky side headings for the
  bread list and the order section.

### G8 · Chrome is too present

- **Measured:** sticky header with solid cream background and a 1 px bottom rule, visible on every screenshot, the
  same orange pill in nav and hero; the header cuts into the giant "Mara" headline (noted in CRITIQUE-8 too).
- **Fix:** transparent fixed nav that hides on scroll down and recolours per section (§3.4); nav CTA as an outline
  pill, so the filled accent pill exists only in content.

### G9 · Hand-overs are hard cuts

- **Measured:** cream → dark → cream → photo-dark → cream → dark with straight horizontal edges; one "wipe" attribute
  exists (`data-wipe`) but no element crosses an edge.
- **Fix:** let the hour rail cross every colour edge; change grounds with the scrubbed OKLCH hand-over of 06 §3.1
  (text flips at ground L 0.60); use the flood mask once (order section grows out of the rail's tip); end the breads
  section with an image that slides into the course section (an element handed over).

### G10 · Motion lacks a protagonist and mid-page scenes

- **Measured:** CSS transitions are all UI states (0.18–0.45 s); GSAP drives split-line reveals, image cuts
  (`cubic-bezier(.65,.05,0,1)`, i.e. `--ease-curtain`), a scrubbed hero night/day change and a ruler; no pinned transformation between the
  hero and the footer is visible in the 1440 run.
- **Fix:** the three scenes from G1 and G2, plus one word-by-word paragraph for the founders (recipe 7.6), plus line
  drawings of each bread that draw themselves (dash offset 1.8 s, as in Praxel's service diagrams) instead of
  stock slices.

### G11 · CTA does not use the first screen

- **Measured:** hero = pill button + phone link; the order slip (good idea) lives at the bottom.
- **Fix:** put a compact slip into the hero as its one action (bread + pick-up day in one capsule, one button
  "Brot vorbestellen"; drop the phone link from the hero), and make the finale the page's one full-screen accent
  flood with the full slip.

### G12 · What Kornwerk already does well (keep)

The concept and its facts, the order slip that writes itself as you add breads, real opening hours rendered as bars,
the evening footer with the giant wordmark over a dark loaf, a well-made serif family (Gambetta), `prefers-reduced-motion`
support, self-hosted fonts, zero slop-check findings.

### 12.1 Fix order (for the builder and the art director)

1. G1 + G2 (spine and architecture) — without them nothing else matters.
2. G3 + G4 (world and hero) — decide drawn world vs. own photos before any polish.
3. G5 + G6 + G7 (colour, type tuning, space) — one pass over tokens.
4. G8 + G9 + G10 + G11 (chrome, hand-overs, scenes, CTA).
5. Re-measure with the tool at 1440 × 900 and 390 × 844; compare the table in §0 row by row.

---

## 13 · House checklist (use before every review)

| Check | Pass when |
|---|---|
| Signature object | visible on ≥ 80 % of scroll screens and changes form ≥ 3 times |
| Length and rhythm | 10–16 desktop screens; tallest section ≥ 3 × shortest; each pin ≤ 300 vh (≤ 180 vh on phones); pinned + horizontal ≤ 35 % of the page |
| Hero | a scene ≥ L1 that passes IMMERSION §1; one line + one-sentence lead + one action (an inline capsule counts); a label only if it carries information; no guarantees row, no second button |
| Headlines | one face, one weight, one style per headline; no italic, second family or second weight for a word (owner's rule); a grey or coloured line only where it carries a second thought; emphasis from size, line breaks, scale against the image, wording |
| Palette | 2 warm (or deliberately cool) neutrals + 1 accent; accent ≤ 4 % of seen pixels outside exactly one flood; no other saturated colour |
| Display type | hero ≥ 96 px at 1440 and ≥ 42 px at 390; section display ≥ 72 px; line height ≥ 0.80; tracking and line height scale with size |
| Text sizes | body 17–18 px / 1.5–1.6; story paragraphs in the spoken role (24–42 px), not in a bigger body |
| Labels | 12 px mono or caps with +0.12–0.14 em, only where they carry data, the hero included; never on every heading by reflex |
| Spacing | gutter `clamp(16px, 5vw, 80px)`; section padding in `vh` using 04 §1.1's three moods (normal ≥ 140 px at 900 h); split gap ≥ 10 vw |
| Easing | tokens of 05 §0 only (`--ease-out` / `--ease-curtain` reveals, `--ease-quint` UI, `--ease-snap` cuts, `--ease-soft` opacity and colour); one reveal verb per screen; no raw `ease`, `ease-in-out` or `linear` on reveals |
| Scenes | hero scene + ≥ 3 distinct scroll scenes (pin, horizontal or stage change, reading or drawing) |
| Hand-overs | every colour edge crossed by something; ground changes per 06 §3.1 (scrubbed, `color-mix(in oklch)`, text flips at ground L 0.60) |
| CTA | real input in the first screen as the hero's one action; finale as the one flood in the accent colour |
| Imagery | the 09 §0.2 ladder: own photos → drawn world → free photos of materials and places only (one grade, credited) → declared abstract generation; never stock people, product or room passed off as the client's |
| Images in motion | inner image scale ≤ 1.2; stacking cards dim with an overlay, not `filter: brightness()` |
| Texture and cursor | grain only with a concept reason, static, ≤ 7 %; custom cursor only per 05 §26 (it must say something), system cursor kept |
| Loader | none by default; if the concept needs one, ≤ 2.5 s and no numeric counter |
| Chrome | nav ≤ 15 px links, hides on scroll, recolours |
| Mobile | every scene survives in simplified form; H1 + action above the fold |
| Reduced motion | everything readable, final states shown |

---

## Measured sites (03.12.2026)

Screens of every site below are archived internally; none are shipped with this handbook.

- praxel-deutschland.de (owner's own site) — 1440 × 900 and 390 × 844, plus stylesheet and script read for analysis
- mochi-squad.com — 1440 × 900 and 390 × 844
- Kornwerk test site (studio test build, local file) — 1440 × 900 and 390 × 844, plus CSS/JS read
- Casa Momo (casamomo.at) — 1440 × 900
- Bernice Bakery (bernicebakery.com) — 1440 × 900 (hero intro not captured, unverified)
- Escape Coffee (escape.cafe) — 1440 × 900
- Gini Vini (ginivini.com) — 1440 × 900, hero only (cookie banner could not be declined, scroll locked; partial)
