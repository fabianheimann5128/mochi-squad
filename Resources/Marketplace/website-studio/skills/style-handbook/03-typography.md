# Chapter 3 — Typography

> A practitioner's handbook for the art director, the builder and the writer. It goes deeper than
> `CRAFT-FLOOR.md §2` and `vendor/awwwards/typography.md`. Those files set the floor and list fonts; this chapter is
> about **how type becomes the image**: choosing, sizing, setting, moving, and shipping it, with German as the default
> language. All numbers come from measuring real sites in headless Chrome on 03.12.2026 (1440 × 900 and 390 × 844;
> screens archived internally), unless a line says otherwise. Perceptual rules that are studio opinion rather than
> measurement are marked **(studio rule)**. House constants (09 §0.1) win where a measured site does otherwise: every
> headline is one face, one weight, one style (owner's rule, 03.12.2026, see §5). Measured sites that break this are
> kept as measurements, labelled "documented, not a recipe". A label above a headline and a word or second line in
> another colour are tools: deliberate for the concept, never a template reflex (CRAFT-FLOOR §2).

---

## 0. Quick reference

| Decision | Default for a small-business one-pager | Measured on award sites |
|---|---|---|
| Families | 1 display with character + 1 calm text face (+ optional mono for labels) | Wodniack: 3 (condensed display, light serif, mono); The Line: 1 variable family |
| Display size at 1440 | hero H1 ≥ 96 px (96–176); section display ≥ 72 px; one "mega" moment per page | 216 (Wodniack), 175 (The Line), 105 (Praxel), 97.5 (Lando), 87 (basement) |
| Display size at 390 | hero ≥ 42 px (42–56, 0.40–0.45 × desktop) | Praxel 41.6 (0.40×), Lando 43.3 (0.44×), Dinamo 44.2 (0.60×) |
| Display line-height | 0.80–0.95, never below 0.80 (caps/condensed 0.80, mixed case 0.90–0.95) | 0.80 (Wodniack, The Line), 0.81 (Lando), 0.90 (basement), 0.94 (Praxel) |
| Display tracking | −2 % to −5 % for grotesks; ~0 for condensed caps | −4 % (The Line, basement), −5 % (Praxel), −3 % (Lando), −0.2 % (Wodniack, condensed) |
| Headline voice | one face, one weight, one style per headline; emphasis by words, breaks, size, scale against the image; a grey or coloured second line where it adds a real second thought (§5) | family/italic mixes measured on Lando, Daylight: documented, not a recipe; colour two-tone on Praxel, Mochi |
| Body | 17–18 px, line-height 1.5–1.6, measure 55–68ch; a separate **spoken** role 24–42 px for story paragraphs | Praxel 17/1.6 and spoken paragraph 41.8 px; Wodniack 32/1.5 light serif as "big body" |
| Labels | 11–13 px mono or caps, tracking +0.08 to +0.14 em; for real information (data, place, time, chapter), the hero included; never stamped above every heading | Praxel 12 px +0.14 em; Wodniack 12 px +0.10 em; The Line 10 px caps |
| Size contrast | display ÷ label ≥ 12 at 1440 (studio rule) | The Line 17.5; Wodniack 18; Praxel 8.75 (timid for its concept, studio rule) |
| Kinetic default | line mask reveal 0.8–1.2 s, `--ease-out` (05 §0), stagger 0.06–0.1 s/line | Obys 0.8 s and 1.6 s on `(.16,…)`; Cuberto 0.8/1.2 s on `(.16,…)` (= `--ease-out`) |
| Glyphs | ẞ „ “ ‚ ‘ € U+202F present in every shipped file (§9.5) | not tested for the recommended faces |
| German | `lang="de"`, `hyphens:auto` on text, manual `&shy;` on display, „…“, U+202F before units | none of the measured non-German sites would survive German compounds at 390 px |

---

## 1. How to read this chapter

Each entry follows the same shape: **What it is · When it fits (and when not) · How to build it · Measured
references · Slop vs. crafted**. Code recipes are original and minimal; tune per font. Never copy code, copy or
glyph artwork from a reference site — we take *measurements and ideas*, nothing else.

Measured sites (all 03.12.2026, headless Chrome, cookie banners declined where offered):

| Site | Recognition (verify before citing publicly) | Display family (observed) | Notes |
|---|---|---|---|
| Wodniack (wodniack.dev) | many Awwwards/FWA/CSSDA SOTDs listed on the site itself | condensed heavy caps + light serif + mono | 216/0.80, type as wallpaper |
| The Line (thelinestudio.com) | Awwwards SOTD (per earlier studio notes) | one variable grotesk, 300–800 | 175/0.80/−4 %, 10 px labels |
| Lando Norris (landonorris.com) | Awwwards Site of the Year 2025 (per CRAFT-FLOOR) | condensed caps + serif caps mixed, Mona Sans text | 97.5/0.81; 43.3 at 390 |
| basement.studio | Awwwards honours (unverified count) | Geist 600 | 87/0.90/−4 %, WebGL |
| Cuberto (cuberto.com) | many Awwwards SOTDs (unverified count) | Suisse Intl 500 | 81/1.0/−1 %, centred |
| Locomotive (locomotive.ca) | agency of record for many SOTDs (unverified) | custom condensed serif + Helvetica Now | glyph pictograms in the address |
| Obys (obys.agency) | many SOTDs (unverified count) | custom grotesk, one size | everything 11 px; **3 px on phones** |
| Dinamo (abcdinamo.com) | type foundry | Monument Grotesk only, uppercase | vw-scaled sizes, 73.8 → 44.2 |
| Pangram Pangram (pangrampangram.com) | type foundry | Neue Montreal + specimen faces | specimens 120–169/1.0 |
| Praxel (praxel-deutschland.de) | the user's reference | Funnel Display 500 + Funnel Sans + mono | 105/0.94/−5 %; 41.6 at 390 |
| Fontshare, Velvetyne | font services (licence research) | Passenger Sans; Interlope/Karrik | used for licence checks only |

Rejouice failed to load headless (timeout) and is not used.

---

## 2. Choosing a display face with character

### 2.1 The selection method

**What it is.** A three-question filter that turns "pick a nice font" into an art-direction decision.

**When it fits.** Every project, before any layout. The art director writes the answer into `CONCEPT.md`.

**How to build it.**
1. **Material question** — what is the business made of? Crust and flour, steel and sparks, linen and wax, paper and
   stamps. Shapes follow material: a bakery's crust is round and irregular (soft serifs, ink traps, warm grotesks); a
   metalworker is cut and stamped (condensed, square counters, stencil); a law firm is engraved (high-contrast serif,
   tight caps).
2. **Voice question** — loud or quiet, old or new, hand or machine. Place the client on two axes and pick the face
   from the matching quadrant in §2.3.
3. **Proof test** — set the client's real name and the real hero line in German at 160 px and 44 px, black on the real
   ground colour. Check: ä ö ü ß in caps, the longest compound word on the page, the numerals of the phone number and
   the opening hours. If any of these look wrong, the font is out, however good the Latin "Aa" specimen looked.

**Measured references.** Every measured award site has a face you can recognise from a 200 px crop: Wodniack's
condensed caps (216 px), The Line's variable grotesk at 175 px, Lando's serif caps cutting into condensed caps.
Cuberto is the counter-example: Suisse Intl at 81 px, centred, −1 % tracking — clean, but nothing in the crop says
"Cuberto"; the site relies on imagery for identity.

**Slop vs. crafted.** Slop: Inter/Poppins/Montserrat at 48–64 px, weight 700, centred, tracking 0. Crafted: a face
whose shapes rhyme with the subject, set at a size where those shapes become visible (≥ 96 px at 1440).

### 2.2 Licence rules (non-negotiable)

| Source | Licence | What it allows us | Caveats |
|---|---|---|---|
| Google Fonts | mostly SIL OFL 1.1 (some Apache 2.0 / UFL) | commercial web use, self-hosting, subsetting | OFL: renamed derivatives if you modify; read the `OFL.txt` per family |
| Fontshare (ITF) | **ITF Free Font License** (closed source) for most families; a few are OFL | free personal and commercial use, web and desktop kits with WOFF2 for self-hosting | not open source; redistribution more restricted — ship only inside the site, never as a downloadable file; keep the licence file in `site/assets/fonts/LICENSES/` |
| Velvetyne | SIL OFL (libre foundry) — confirm in each download's licence file | commercial use, self-hosting | credit the designer in `CONTENT-SOURCES.md` as courtesy |
| Collletttivo | SIL OFL (verified on their licensing page 03.12.2026) | commercial use, self-hosting | they ask for credit to designer and foundry; you may not sell or sub-license the fonts |
| Open Foundry | mostly SIL OFL — **verify per family**, not verified for this chapter | — | — |

Never use: "free for personal use" fonts from aggregator sites, fonts ripped from a reference site's CSS, or trial
fonts from commercial foundries (Pangram Pangram's "free to try" is a *trial* licence — not usable for client work).

### 2.3 Recommended faces by mood (30 faces)

Licence key: **OFL** = SIL Open Font License via Google Fonts or the foundry; **ITF** = Fontshare ITF Free Font
License. Glyph coverage for German (ẞ, „“, ‚‘, €, U+202F) has **not** been tested for any face in these tables;
run the check in §9.5 on the actual files before a face goes into a concept.

**A. Warm craft — bakery, café, deli, florist, ceramics**

| Face | Source / licence | Why | Pairing |
|---|---|---|---|
| Young Serif | Google / OFL | single heavy weight, soft wedge serifs, reads like a hand-painted shop sign | + Instrument Sans 400 |
| Gambarino | Fontshare / ITF | display serif with bouncy curves, one weight, very "made" | + General Sans 400 |
| Bricolage Grotesque | Google / OFL | optical-size axis: ink traps and quirky shapes at 96 opsz, calm at 12 | itself (opsz 96 display / opsz 14 text) |
| Erode | Fontshare / ITF | soft contemporary serif with good italic | + Switzer |
| Apfel Grotezk | Collletttivo / OFL | round, slightly naive grotesk, friendly without being childish | + Erode for longer text and quotes |
| Basteleur | Velvetyne / OFL | sharp, calligraphic serif with real wildness — for an artisan with attitude | + Switzer 400 |

**B. Precise and calm — medical practice, physiotherapy, tax advisor, architect**

| Face | Source / licence | Why | Pairing |
|---|---|---|---|
| Funnel Display | Google / OFL | grotesk with idiosyncratic joins; measured at Praxel 500 weight | + Funnel Sans (same skeleton) |
| Switzer | Fontshare / ITF | Swiss neutral, the free stand-in for Neue Montreal / Suisse | + Zodiak for pull quotes |
| Schibsted Grotesk | Google / OFL | newspaper solidity, trustworthy, great numerals | + Newsreader for long text |
| Instrument Sans | Google / OFL | width axis, condensed-ish tech-editorial | + Martian Mono labels |
| Supreme | Fontshare / ITF | tall x-height, legible at small sizes for older readers | + itself |
| Ronzino | Collletttivo / OFL | sober grotesk with subtle character | + Sentient for quotes |

**C. Loud and physical — craftsman, gym, bike shop, street food, garage**

| Face | Source / licence | Why | Pairing |
|---|---|---|---|
| Big Shoulders Display | Google / OFL | condensed industrial caps, many weights, stamped-steel feel | + Host Grotesk |
| Tanker | Fontshare / ITF | heavy condensed poster face, one weight | + Satoshi 400 |
| Anton | Google / OFL | ultra-condensed caps; only at ≥ 120 px | + Schibsted Grotesk |
| Archivo (wdth 62–125) | Google / OFL | one family from condensed to expanded — animate width | itself at normal width for text |
| Sinistre | Collletttivo / OFL | spiky display with gothic edge — tattoo, record shop, bar | + Absans (Collletttivo) |
| Panchang | Fontshare / ITF | ultra-wide architectural caps for short words (≤ 8 letters) | + General Sans |

**D. Elegant and editorial — restaurant, hotel, wine bar, law firm, jeweller**

| Face | Source / licence | Why | Pairing |
|---|---|---|---|
| Bodoni Moda | Google / OFL | optical sizes; real hairlines at display sizes | + Instrument Sans |
| Gloock | Google / OFL | heavy high-contrast display serif, dramatic numerals for menus | + Hanken Grotesk |
| Zodiak | Fontshare / ITF | sharp serif with excellent italics for quotes and book titles in running text | + Switzer |
| Boska | Fontshare / ITF | high-contrast display serif with calligraphic tension | + Satoshi |
| Gambetta | Fontshare / ITF | classical text-and-display serif for long menus | itself |
| Newsreader | Google / OFL | optical sizes 6–72, best free serif for long German text | + Schibsted Grotesk |
| Libre Caslon Display | Google / OFL | bookish elegance; law, publishing | + Libre Caslon Text |

**E. Expressive / cultural — studio, gallery, music venue, concept store**

| Face | Source / licence | Why | Pairing |
|---|---|---|---|
| Syne | Google / OFL | wide, art-school, extra-bold gets strange in a good way | + Inter Tight 400 |
| Unbounded | Google / OFL | wide rounded techno, readable caps | + Geist |
| Clash Display | Fontshare / ITF | contemporary display, popular — use only with a concept reason | + Satoshi |
| Le Murmure | Velvetyne / OFL | tall condensed display with odd details; art, fashion | + Switzer |
| Compagnon | Velvetyne / OFL | typewriter-ish family with script and italic cuts; publishing, letterpress | + itself |
| Mona Sans / Hubot Sans | Google / OFL | variable width + weight; Lando uses Mona Sans for all UI | + a serif for quotes and long text |

**F. Labels, data, prices**

| Face | Source / licence | Use |
|---|---|---|
| Martian Mono | Google / OFL | wide mono with width axis, great for price lists |
| JetBrains Mono / IBM Plex Mono | Google / OFL | neutral tabular data |
| Geist Mono | Google / OFL | crisp UI meta |
| Fragment Mono | Google / OFL | Helvetica-ish mono, calm |

Fonts the studio avoids as *reflex* (fine only with a written reason): Inter, Roboto, Poppins, Montserrat, Open Sans as
display; Playfair Display, Fraunces, Instrument Serif as "the elegant serif" (every generator reaches for them);
Satoshi + Clash Display as the default pair.

---

## 3. Type scales with exact numbers

### 3.1 The two-step scale for 1440 and 390

**What it is.** A scale built from extreme contrast, not a gentle 1.25 ratio: a few huge sizes, a few small sizes,
almost nothing in between.

**When it fits.** All award-style one-pagers. When not: content-heavy pages (menus with 60 items, legal) need more
mid-steps in the 20–32 px range.

**How to build it.** Values at 390 → 1440, linear between (formulas computed for these two anchors):

```css
:root {
  --t-mega:  clamp(3.5rem,   0.7143rem + 11.43vw,  11rem);    /* 56 → 176 px  hero word, wallpaper */
  --t-h1:    clamp(2.75rem,  1.171rem  + 6.476vw,  7rem);     /* 44 → 112 px  hero line            */
  --t-h2:    clamp(2.125rem, 1.243rem  + 3.619vw,  4.5rem);   /* 34 → 72 px   section statements   */
  --t-h3:    clamp(1.5rem,   1.129rem  + 1.524vw,  2.5rem);   /* 24 → 40 px   list items, cards    */
  --t-lead:  clamp(1.188rem, 1.071rem  + 0.4762vw, 1.5rem);   /* 19 → 24 px   intro paragraph      */
  --t-body:  clamp(1.0625rem, 1.0393rem + 0.0952vw, 1.125rem); /* 17 → 18 px                       */
  --t-small: clamp(0.875rem, 0.8518rem + 0.09524vw, 0.9375rem); /* 14 → 15 px captions, legal       */
  --t-label: 0.75rem;                                         /* 12 px mono/caps labels, fixed      */
}
```
How to recompute for other anchors: `slope = (max − min) / (1440 − 390)`, `intercept = min − slope × 390`; write
`clamp(min, intercept/16 rem + slope×100 vw, max)`. Keep the `rem` part non-zero so browser zoom still scales text
(pure `vw` type ignores zoom — an accessibility failure, WCAG 1.4.4).

Ratios to check (studio rules): mega ÷ body ≥ 9 at 1440 (176/18 ≈ 9.8); h1 ÷ label ≥ 9 (112/12). Mobile ratio
display(390) ÷ display(1440) should land at 0.38–0.50. Floors that are house constants, not taste: hero ≥ 96 px at
1440 and ≥ 42 px at 390 (`--t-h1` above gives 44 → 112), section display ≥ 72 px at 1440 (`--t-h2` reaches 72 at
1440), body 17–18 px. For story paragraphs add a **spoken** role rather than raising body size:
`--t-say: clamp(1.5rem, 2.9vw, 2.625rem)` (24 → 42 px, display face, weight 400, line-height 1.15, −0.03 em), used
for the one or two paragraphs a person "says" (01 §2.3, 01 §7.6).

**Measured references.**
- The Line (measured 03.12.2026): 175 px H1, 80 px H2, 18.3 px nav caps, 10 px labels — four sizes do the whole site;
  display ÷ label = 17.5.
- Wodniack (measured 03.12.2026): 216–225 px condensed caps, 32 px light-serif paragraph, 12–14 px mono — three
  sizes plus a 20 px intro.
- Praxel (measured 03.12.2026): 105 / 80 / 66 / 60 / 41.6 / 17 / 12 px at 1440 — seven steps, and the H2s drift
  between 60 and 95 px. Mobile 41.6 / 36.8 / 33.6 / 27.2 / 17 / 12. The H2 spread (60–95) reads as unplanned
  (studio rule); pick two H2 sizes and hold them.
- Dinamo (measured 03.12.2026): sizes are pure viewport-relative (H1 73.8 px = 5.12 vw at 1440; 44.2 px at 390),
  body 9.15 px at 1440 — micro-type as a stylistic choice that only a type foundry can afford.
- **Obys (measured 03.12.2026) is the warning**: every text is 11 px at 1440 and computes to **2.98 px at 390** —
  scaled by viewport with no floor. The phone screenshot is unreadable. Always put a `rem` floor in `clamp()`.

**Slop vs. crafted.** Slop: H1 48, H2 36, H3 24, body 16 — a 1.33 ladder where every heading looks like the next one.
Crafted: one size that stops the scroll, one that carries statements, small disciplined text, nothing ambiguous.

### 3.2 Container-fitted type

**What it is.** A word sized to fill its box exactly (wordmark across the full width, "WORK" in a pill).

**When it fits.** Client name as hero, footer sign-off, section titles that act as walls. Not for sentences.

**How to build it.**
```css
.fit-wrap { container-type: inline-size; }
.fit      { font-size: calc(100cqi / var(--fit-chars, 6) * var(--fit-k, 1.65)); line-height: .8;
            white-space: nowrap; letter-spacing: -0.02em; }
```
Set `--fit-chars` to the letter count and tune `--fit-k` once per font (advance width ÷ em). For exact fitting in JS:
measure `scrollWidth` at 100 px, then `size = 100 × box / width`; recompute on `ResizeObserver` and after
`document.fonts.ready`.

**Measured references.** The Line's wordmark spans the full 1440 viewport at the bottom of the first screen;
Wodniack sets one short section word vertically inside a rounded pill (225 px, line-height 1.0). Both: one word, no
wrap.

**Slop vs. crafted.** Slop: `font-size: 20vw` that overflows at 1280 and wraps at 390. Crafted: fitted with a
measured factor, optical side-bearing corrected (`margin-inline: -0.04em`), checked at 360 px width.

---

## 4. Tracking and line-height by size

### 4.1 The table

**What it is.** Optical compensation: large type looks too loose, small type too tight, caps too dense.

**How to build it.** Starting values for a neo-grotesk; serifs need about 60 % of the negative tracking; condensed
faces need almost none.

| Size (px) | Mixed case tracking | ALL CAPS tracking | Line-height | Note |
|---|---|---|---|---|
| ≥ 160 | −0.05 to −0.07 em | −0.02 to 0 em | 0.80–0.86 | check that ascenders/descenders do not touch |
| 96–160 | −0.04 to −0.05 em | −0.01 em | 0.86–0.92 | Praxel 105 px: −0.05 em / 0.94 |
| 56–96 | −0.03 em | 0 | 0.92–1.0 | basement 76–87 px: −0.04 em / 0.89–0.90 |
| 32–56 | −0.02 em | +0.01 em | 1.0–1.1 | |
| 20–32 | −0.01 em | +0.02 em | 1.2–1.35 | Wodniack 32 px light serif: −0.0125 em / 1.5 |
| 15–19 | 0 | +0.04 em | 1.5–1.65 | body |
| 11–13 | +0.01 em | +0.08 to +0.14 em | 1.3–1.6 | labels; Praxel 12 px mono +0.14 em |

```css
.t-display { letter-spacing: -0.045em; line-height: .88; font-kerning: normal;
             font-optical-sizing: auto; text-rendering: optimizeLegibility; }
.t-caps    { text-transform: uppercase; letter-spacing: .1em; font-feature-settings: "case" 1, "cpsp" 1; }
```
`case` shifts hyphens, brackets and colons up to cap height — essential for "MO–FR 7–18 UHR".

**Measured references (03.12.2026).** The Line 175 px: −7 px = −0.04 em, lh 0.80. Wodniack 216 px condensed caps:
−0.4 px ≈ −0.002 em, lh 0.80 — condensed faces are already tight. Lando 97.5 px serif/condensed caps: −0.03 em,
lh 0.81; on mobile 43.3 px: −0.025 em, lh 0.81 (kept the same density). Cuberto 81 px: −0.01 em, lh 1.0 — the looser
setting is part of why it reads "corporate". mochi-squad.com (CRAFT-FLOOR): −0.055 em at 121 px.

**Slop vs. crafted.** Slop: `letter-spacing: 0; line-height: 1.2` on a 96 px headline (gaps between lines as big as
the letters). Crafted: lines locked into a block, the counters doing the breathing.

### 4.2 Umlauts and tight line-height (German trap)

**What it is.** At line-height ≤ 0.85, the dots of Ä Ö Ü and the ring of Å collide with descenders of the line above,
and mask reveals (`overflow:hidden` per line) cut them off.

**How to build it.** For caps at ≤ 0.85: test the string "ÄÖÜ GQJ" stacked; if they touch, raise line-height to
0.88 or add `padding-block: 0.12em 0.08em` to each mask line and pull it back with an equal negative margin. Test
Ü at the start of line 2, under a line ending in "g" or "y".

**Measured references.** None of the measured English/French sites set German; this is the studio's own check.

**Slop vs. crafted.** Slop: decapitated "ÜBER UNS" in the hero reveal. Crafted: masks sized for the dots.

---

## 5. Emphasis in headlines

**The owner's rule (03.12.2026, absolute, CRAFT-FLOOR §2).** No headline in which a word or phrase switches to
italic, to another family or to another weight ("Mischschrift"). It has become the template of every generated
landing page. A headline is **one face, one weight, one style**. Emphasis comes first from **the words, the line
breaks, the size, and the scale against the image.** Allowed tools beyond that (owner's decision 03.12.2026): a word
or second line in another **colour** (mochi-squad.com's grey second line) when it adds a real second thought, a
label above the headline (the hero included) when it carries real information, and, rarer, an image that takes the
place of a word (§5.5). Never as a reflex on every section; the art director judges in critique whether each one is deliberate.

### 5.1 The words do the work

**What it is.** The stressed idea is carried by the wording itself: a concrete noun, a number, a verb, placed where
the eye lands (the end of a line, the end of the sentence).

**When it fits.** Always; it is the first tool, before any typographic one. The writer writes the line, the art director checks it
aloud: if a word needs a different font to be noticed, the sentence is wrong.

**How to build it.**
1. Replace the abstract word with the fact: not "Brot mit Leidenschaft" but the hour, the flour, the days of rest.
2. Put the payload last. German stresses the end of the clause; "Um vier ist das erste Blech draußen." lands on
   „draußen“, which needs no italic.
3. Cut until the line is ≤ 8 words for a hero, ≤ 12 for a section statement.
4. Read it at 390 px: if the stressed word ends up mid-line, rewrite or re-break (§5.2), do not restyle.

**Slop vs. crafted.** Slop: a vague line rescued by an italic word ("Brot, das *wartet*"). Crafted: a sentence
whose last word is the fact, set in one voice.

### 5.2 Line breaks that carry meaning

**What it is.** The break is placed where the meaning turns, so each line is a unit of thought and the stressed
word sits alone or at a line end.

**When it fits.** Every display line of two to four lines. Not for body text.

**How to build it.** Write the breaks into the markup per line, let the browser balance only inside a line, and
give phones their own breaks when the desktop ones do not survive:
```html
<h1 class="t-hero">
  <span class="ln">Um vier</span>
  <span class="ln">ist das erste Blech</span>
  <span class="ln">draußen.</span>
</h1>
```
```css
.t-hero .ln { display: block; }
@media (max-width: 600px) { .t-hero .ln--join { display: inline; } }  /* merge two short lines on phones */
```
The `.ln` spans are also the masks for the line reveal (§7.1), so the motion repeats the meaning. Keep German
compounds whole on a line or break them at a morpheme joint with `&shy;` (§9.1). Screen readers read the `<h1>` as
one sentence; do not insert `<br>` mid-word.

**Measured references.** mochi-squad.com sets every chapter headline as two short lines with a forced break
(01 §2.2); the break, not a style switch, is what makes those lines land.

**Slop vs. crafted.** Slop: `text-wrap: balance` deciding where the stress goes, leaving "das" alone at a line end.
Crafted: breaks chosen by the writer, checked at 1440, 1024 and 390.

### 5.3 Size: one line that is bigger than everything else

**What it is.** Emphasis by scale contrast: the hero line is the largest thing on the page by far, and nothing
else competes with it. Inside a two-part headline, the payoff line may be set larger than the set-up line, in the
same face, weight and colour.

**When it fits.** The hero; one section statement per page. The in-headline size step at most once per page.

**How to build it.** Hero ≥ 96 px at 1440 and ≥ 42 px at 390, section display ≥ 72 px; everything else at least
one step down the scale (§3.1). For a set-up/payoff pair:
```css
.pair .setup  { font-size: var(--t-h2); line-height: .95; }
.pair .payoff { font-size: var(--t-mega); line-height: .86; display: block; } /* same family, weight, colour */
```
Ratio between the two ≥ 1.8 (studio rule): a small step looks like a mistake, a big one looks decided.

**Measured references.** The Line (03.12.2026): 175 px against 10 px labels, display ÷ label 17.5, one family,
one weight; its emphasis is entirely size.

**Slop vs. crafted.** Slop: H1 at 56 px with one word made bold. Crafted: the line is so large that the page is
built around it.

### 5.4 Scale against the image

**What it is.** The line's size and position relative to the scene or photo create the stress: type that crosses
the subject, a short word set as wide as the image, a small line placed against a huge object.

**When it fits.** Every hero (the hero is a scene, CRAFT-FLOOR §5) and every section that pairs one image with one
statement.

**How to build it.** Put image and type on the same grid cell and let them overlap on purpose:
```css
.stage      { display: grid; }
.stage > *  { grid-area: 1 / 1; }
.stage img  { width: 78%; justify-self: end; }
.stage h2   { align-self: end; font-size: var(--t-mega); line-height: .86;
              margin-inline-start: calc(var(--gutter) * -0.2); position: relative; z-index: 1; }
```
Choose one relation per section: *type over subject* (the word crosses the object's edge, contrast checked on the
darkest and lightest pixel under it), *type as wall* (the word wider than the image, §6), or *small against large*
(a 72 px line beside an object filling 80 % of the screen; the quiet line reads as confidence).

**Measured references.** The Line (03.12.2026) crops a 175 px section title at the left edge with slanted project
cards; Wodniack lets screenshots float inside giant letter rows (§6).

**Slop vs. crafted.** Slop: a 50/50 split, text left, photo right, neither touching. Crafted: one relation between
type and image, chosen and held.

### 5.5 One image in place of a word

**What it is.** A small drawing or photo cut-out stands in the line where a noun would be, sized to the cap height.
It is the only "second voice" a headline may have, because it adds content rather than decoration.

**When it fits.** A section headline, once per page, when the object is the business's own (a loaf, a key, a
glass). In the hero only if that object *is* the hero scene. Not for abstract ideas, not as an emoji substitute.

**How to build it.** The word stays in the accessible name, the image is decorative:
```html
<h2>Jeden Morgen
  <span class="inword"><span class="vh">ein Laib</span><img src="laib.svg" alt="" width="120" height="80"></span>
  um vier.</h2>
```
```css
.inword img { height: .78em; width: auto; vertical-align: -.06em; margin-inline: .08em; }
.vh { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
```
Draw it in the line weight of the page's drawings and the ink colour of the headline, so it reads as part of the
line, not as an icon. Check that the sentence still reads correctly to a screen reader and in search snippets.

**Slop vs. crafted.** Slop: an emoji or a stock icon in a headline. Crafted: one drawn object in the headline's
colour that the page later shows at full size.

### 5.6 Measured mixed headlines

These sites mix voices inside a headline. Family, italic and weight mixes (Lando, Daylight) are documented, not a
recipe: the studio does not reproduce them, and the art director blocks them in critique (CRAFT-FLOOR §2). Colour two-tone
(Praxel, mochi-squad.com) is a tool when the second colour carries a second thought.

| Site (measured 03.12.2026) | What it does |
|---|---|
| Lando Norris (1440 and 390) | centred caps lines in which condensed sans words alternate with thin serif caps in the accent colour; survives at ~32 px on mobile |
| Daylight (CRAFT-FLOOR) | light serif headlines with italic accent words |
| Praxel (owner's site, 390) | hero and section openers end in a payoff in signal red (rgb 255 61 31) on near-black |
| mochi-squad.com (CRAFT-FLOOR, 01 §2.2) | two-tone in value: line one white, line two grey |
| Wodniack | condensed heavy caps headline next to a 200-weight serif paragraph; the contrast sits between two blocks, not inside one headline, which is allowed |

### 5.7 Outline / stroke type

**What it is.** Letter contours only, often alternating with filled lines in a stack.

**When it fits.** Large sizes (≥ 120 px), heavy weights, on calm grounds — marquees, repeated words, layered behind
imagery. Not at < 80 px (strokes turn to noise) and not for anything that must be read in one glance. Never inside
a headline sentence (an outlined word in a filled line is a style switch, §5): outline type is for decorative walls
and marquees whose real text lives in a heading elsewhere.

**How to build it.**
```css
.outline { color: transparent; -webkit-text-stroke: max(1px, .012em) var(--ink);
           paint-order: stroke fill; }
```
Problems: variable fonts show internal overlaps as stroked lines in Chrome/Safari. Use a static instance of the
font (or an SVG `<text>` with `stroke`), and check every letter with overlapping contours (R, K, & ß).
Alternative crafted path: `text-shadow` can't outline cleanly; use SVG text with `vector-effect: non-scaling-stroke`
for constant 1.5 px lines at any size.

**Measured references.** Not seen on the measured sites (unverified elsewhere); Wodniack uses the opposite: filled
condensed caps repeated as a pattern (see §6).

**Slop vs. crafted.** Slop: 64 px outlined Montserrat with overlap artefacts. Crafted: 200 px heavy caps, static
font, hairline stroke matching the rule lines of the layout.

---

## 6. Oversized type as image

**What it is.** Letters that stop being read and start being seen: cropped by the viewport, layered behind a cut-out
photo, repeated as a pattern, carrying a video or photo inside them.

**When it fits.** The client name, one strong word ("Backstube", "Werkstatt", "Mittag"), the section that needs a
wall. Not for the H1 sentence that must be read for SEO and accessibility — keep that as real text elsewhere.

**How to build it.** Four crafted variants:
1. **Crop** — word at `--t-mega` × 1.4, `overflow: clip` on the section, aligned to the bottom edge so the descender
   zone is cut: reads as signage.
2. **Behind cut-out** — word in a layer, photo with transparent background (`<img>` WebP alpha) above it, the top of
   the subject overlapping the letters. Parallax word 0.85×, photo 1.0×.
3. **Pattern wall** — letters repeated in a grid that scroll at different speeds per row.
4. **Image in letters** — `background-clip: text` with a photo or `<video>` drawn to canvas; or an SVG `<mask>`/`<clipPath>`.

```css
.knockout { font: 900 var(--t-mega)/.8 var(--f-display); text-transform: uppercase;
            background: url(crust.avif) center/cover; -webkit-background-clip: text; background-clip: text;
            color: transparent; }
@media (prefers-contrast: more) { .knockout { background: none; color: var(--ink); } }
```
Pattern wall (original recipe):
```js
// rows of one letter scroll horizontally at speed proportional to row index; letters decorative
const rows = [...document.querySelectorAll('.wall-row')];
const io = new IntersectionObserver(([e]) => run = e.isIntersecting); let run = false;
io.observe(document.querySelector('.wall'));
addEventListener('scroll', () => { if (!run) return;
  const y = scrollY; rows.forEach((r, i) => r.style.transform =
    `translate3d(${(i % 2 ? -1 : 1) * y * (0.08 + i * 0.03)}px,0,0)`); }, { passive: true });
```
Mark the wall `aria-hidden="true"`; put the real word in a visually-hidden heading.

**Measured references.** Wodniack (measured 03.12.2026): after the hero, the page becomes a field of huge red
glyph rows (the letters of one short section word) on near-black, project images floating inside — type is the
background *and* the navigation of the section. The Line (measured): wordmark filling 100 % of the viewport width on
a red field, then a 175 px section title cropped at the left edge by the slanted project cards. Velvetyne (measured): 233 px headline as a
full-page notice.

**Slop vs. crafted.** Slop: a 20vw word with 10 % opacity behind every section ("watermark"). Crafted: once per page,
cropped with intent, interacting with one real image.

---

## 7. Kinetic type

General rules (complementing `MOTION.md`, which covers GSAP SplitText): animate **after fonts load**, animate
transform/opacity/clip-path only, and always provide `prefers-reduced-motion` (final state, no movement). Use the
motion tokens of **05 §0** by name, never raw curves: `--ease-out` for line and word reveals, `--ease-curtain` for
masks and hover rolls, `--ease-quint` for small UI states, `--ease-soft` for opacity only; durations `--t-ui`,
`--t-reveal`, staggers `--stagger-char` / `--stagger-line`. Measured on top sites (03.12.2026), for the record:
`cubic-bezier(.16,1,.3,1)` (= `--ease-out`) at 0.8 / 1.2 / 1.6 s (Obys: 39 + 38 elements; Cuberto: 22 + 30),
`cubic-bezier(.19,1,.22,1)` at 0.6–0.8 s (The Line, 53 elements; mapped to `--ease-out`), `cubic-bezier(.65,.05,0,1)`
(= `--ease-curtain`) at 0.75 s (Lando, 101).

### 7.1 Line mask reveal (dependency-free)

**What it is.** Each visual line slides up from behind its own mask.

**When it fits.** H1 and H2 statements, once per element. Not on body text, not on every heading of the page.

**How to build it.** Original vanilla splitter — splits into words, groups by `offsetTop`, wraps lines:
```js
export async function splitLines(el) {
  await document.fonts.ready;                           // never split before the real font
  const text = el.textContent.trim(); el.setAttribute('aria-label', text);
  el.innerHTML = text.split(/\s+/).map(w => `<span class="w" aria-hidden="true">${w}</span>`).join(' ');
  const lines = []; let top = null;
  el.querySelectorAll('.w').forEach(w => {
    if (w.offsetTop !== top) { lines.push([]); top = w.offsetTop; } lines.at(-1).push(w.outerHTML); });
  el.innerHTML = lines.map((l, i) =>
    `<span class="line" aria-hidden="true"><span class="in" style="--i:${i}">${l.join(' ')}</span></span>`).join('');
}
```
```css
.line { display: block; overflow: clip; padding-block: .1em .06em; margin-block: -.1em -.06em; } /* room for Ü and g */
.in   { display: inline-block; transform: translateY(105%); }
.is-in .in { transform: none; transition: transform var(--t-reveal) var(--ease-out) calc(var(--i) * var(--stagger-line)); }
@media (prefers-reduced-motion: reduce) { .in { transform: none !important; transition: none !important; } }
```
Re-split on `ResizeObserver` width change (debounced 150 ms), because line breaks move. Keep the original text in
`aria-label` (done above) so screen readers read one sentence, not fragments. Note: `&shy;` soft hyphens are lost
when splitting by `textContent`; split from `innerHTML` text nodes if the headline relies on them.

**Measured references.** Obys transition durations 0.8 s and 1.6 s on `(.16,1,…)` for its list/stage changes;
Cuberto 1.2 s on the same curve. Praxel uses 1.1 s and 1.8 s on a `(.2,…)` curve.

**Slop vs. crafted.** Slop: whole headline `opacity 0→1, translateY(30px)`, 0.5 s `ease`. Crafted: per-line masks
that follow the written line breaks (§5.2), 70–80 ms stagger, `--t-reveal` on `--ease-out`, descender room, fired
once at 15–25 % into the viewport.

### 7.2 Word and character cascades

**What it is.** Words or letters arriving individually, with rotation, blur or y-offset.

**When it fits.** Characters: the client name or one 1–2 word hero, never longer than ~14 letters (stagger × letters
must stay < 0.6 s). Words: short punchlines. Not for sentences longer than 8 words.

**How to build it.** Char stagger 18–30 ms, duration 0.7–0.9 s, from `translateY(0.6em) rotate(6deg)` with
`transform-origin: 0 100%`. Use `Intl.Segmenter` to split characters safely (keeps "ẞ", combining marks and emoji
intact):
```js
const seg = new Intl.Segmenter('de', { granularity: 'grapheme' });
el.innerHTML = [...seg.segment(el.textContent)].map(({ segment: c }, i) =>
  c === ' ' ? ' ' : `<span class="c" aria-hidden="true" style="--i:${i}">${c}</span>`).join('');
```
Kerning breaks when every letter is an inline-block. Use `display:inline-block` only during the animation, then
remove the spans (`el.textContent = text`) on `transitionend` of the last char so kerning returns.

**Slop vs. crafted.** Slop: typewriter effect on a paragraph. Crafted: a name assembling in 0.5 s on `--ease-out`
with `--stagger-char`, then resting forever.

### 7.3 Scroll-driven type (no JS)

**What it is.** Type properties tied to scroll position: horizontal drift, weight/width change, clip reveal.

**When it fits.** Section titles, marquees, a pinned statement. Chrome/Edge support `animation-timeline`; Safari
support arrived later and may be partial — feature-detect and fall back to the static state (unverified for the
current Safari version).

```css
@supports (animation-timeline: view()) {
  .drift { animation: drift linear both; animation-timeline: view(); animation-range: entry 0% exit 100%; }
  @keyframes drift { from { transform: translateX(8vw); } to { transform: translateX(-18vw); } }

  .grow  { animation: grow linear both; animation-timeline: view(); animation-range: entry 20% cover 50%; }
  @keyframes grow  { from { font-variation-settings: "wght" 300, "wdth" 75; }
                     to   { font-variation-settings: "wght" 800, "wdth" 125; } }
}
```
Animating `font-variation-settings` triggers text layout every frame: keep it to ≤ 20 characters on screen, and
reserve the widest state's space (`min-height`, `white-space: nowrap`) so the page does not jump.

**Measured references.** The Line ships one variable family (axis range 300–800 per loaded FontFace). Lando loads
Mona Sans Variable 200–900. Praxel loads Funnel Display/Sans 300–800 as variable files. Whether these sites animate
axes on scroll was not verified by the measurement tool.

**Slop vs. crafted.** Slop: every heading drifts sideways. Crafted: one wide word that physically "stretches" like
dough as it crosses the viewport, on a bakery page.

### 7.4 Hover type

**What it is.** Letters responding to the pointer on links and buttons: roll (text duplicated and shifted), weight
swell under the cursor. Not on headlines (a weight change inside a headline is a style switch, §5).

**How to build it.** Roll: duplicate the label in a `::after` with `content: attr(data-label)`, stack both in a
1-line clip, on hover `translateY(-100%)` `--t-ui` on `--ease-curtain`. Weight swell: per-char spans, JS sets
`--d` (distance to pointer, 0–1) at most once per frame; CSS `font-variation-settings: "wght" calc(400 + 400 * (1 - var(--d)))`.
Touch devices: skip entirely (`@media (hover: hover) and (pointer: fine)`).

**Measured references.** TRENDS.md already flags "letter-roll hover on every button" as a cliché; measured
transitions on hover-heavy sites: Dinamo 0.25 s `cubic-bezier(.55,…)` on 147 elements, Fontshare 0.15 s.

**Slop vs. crafted.** Slop: letter-roll on every link. Crafted: one interaction on the one word that deserves it.

---

## 8. Numerals and tabular figures

**What it is.** Choosing figure styles: lining vs. old-style, proportional vs. tabular, plus slashed zero, fractions
and superiors.

**When it fits.** Opening hours, prices, phone numbers, years, counters — every small business page has more
numbers than it seems.

**How to build it.**
```css
.price, .hours, table { font-variant-numeric: tabular-nums lining-nums; }   /* columns align */
.year-in-text         { font-variant-numeric: oldstyle-nums proportional-nums; } /* blend into serif text */
.big-number           { font-variant-numeric: lining-nums proportional-nums; letter-spacing: -.03em; }
.fraction             { font-variant-numeric: diagonal-fractions; }         /* ½ kg */
```
Check the font's feature list first (`tnum`, `onum`, `frac`, `zero`); many display faces lack `tnum`. If missing,
set prices in the paired text face or the mono. A counter that animates *must* be tabular or it jitters.
Large display numbers (a founding year at 200 px) need individual kerning: `1` usually needs negative side space —
wrap it: `<span style="margin-inline:-.06em">1</span>`.

**Measured references.** Wodniack sets award counts and dates in a mono (Fraktion Mono, 12–14 px, +0.05–0.10 em);
The Line sets its opening status and hours in 10 px caps; Locomotive (measured 03.12.2026) sets its street
address and coordinates in a condensed serif at ~32 px with custom pictogram glyphs between numbers — the address
becomes a typographic object at the page end. (Pictogram glyphs are part of their custom font; we would draw our
own SVG marks, never copy.)

**Slop vs. crafted.** Slop: "Mo–Fr 7:00 - 18:00" with hyphen-minus and proportional digits wobbling in a list.
Crafted: tabular digits, en dashes, `case` feature for caps, aligned on the colon.

---

## 9. German specifics

German text runs ~20–35 % longer than English, with single words of 20+ letters. Every headline must be tested at
360 px width with the real copy.

For a German type proof (1I, 0/O, „Anführungszeichen“, decimal-comma prices, double surnames) and the sources behind it (Forssman & de Jong, *Detailtypografie*), see 19 §3 and 16 (CF12).

### 9.1 Language and hyphenation

**What it is.** Browser hyphenation driven by the document language.

**How to build it.**
```html
<html lang="de">
```
```css
p, li, .lead { hyphens: auto; -webkit-hyphens: auto;
               hyphenate-limit-chars: 10 4 4; }   /* only words ≥ 10 chars, ≥ 4 before/after; progressive */
h1, h2, .display { hyphens: manual; overflow-wrap: anywhere; } /* break only where we put &shy; */
```
For display lines, place soft hyphens by hand at morpheme joints: `Sauer&shy;teig&shy;brot`,
`Physio&shy;therapie`, `Zahn&shy;arzt&shy;praxis`. `hyphenate-limit-chars` is supported in Chromium; Safari/Firefox
support was not verified here — without it, `hyphens:auto` may split short words (keep it off on narrow columns
< 30ch if the result looks choppy).

**Slop vs. crafted.** Slop: "Zahnarztpra-" overflowing the 390 px screen, or a hero that horizontal-scrolls. Crafted:
compounds broken at their joints, lines balanced.

### 9.2 Quotes, dashes, spaces

| Need | Character | Entity / code |
|---|---|---|
| German quotes | „Brot“ | `&bdquo;` U+201E … `&ldquo;` U+201C |
| Inner quotes | ‚so‘ | U+201A … U+2018 |
| Guillemets (Swiss/book style, optional) | »Brot« | U+00BB … U+00AB (pointing inward in German) |
| Apostrophe | ’ | U+2019 (never `'`) |
| Range / bis | 7–18 Uhr | en dash U+2013, no spaces |
| Gedankenstrich | Brot – frisch | en dash with spaces (German uses en, not em) |
| Number + unit | 4,50 € · 500 g · 3 km | narrow no-break space U+202F (`&#8239;`) |
| Thousands | 1.000 / 1 000 | dot or thin space; never comma |
| Date | 3. Dezember 2026 | `&nbsp;` after "3." |

`q { quotes: "„" "“" "‚" "‘"; }` makes `<q>` produce German quotes automatically.
Hanging quote in a display pull quote: `text-indent: -0.42em` on the block (Safari also supports
`hanging-punctuation: first`).

### 9.3 ß and ẞ in caps

**What it is.** `text-transform: uppercase` converts ß to "SS" (per Unicode case mapping) in all major browsers.
Since 2017 the official orthography allows capital ẞ (U+1E9E) as well.

**How to build it.** If the client's name or a key word contains ß (Straße, Süßes, Fleischerei Groß) and it is set
in caps: type the capital ẞ in the source (`GROẞ`) and set `text-transform: none` on that element — but only if the
font has the glyph. Check: `document.fonts.check('16px Display', 'ẞ')` returns true even for fallbacks, so test
visually or inspect the font's cmap (`fc-query font.ttf | grep 1e9e`, or fonttools `ttx -t cmap`). If missing, use
"SS", or choose another font. Never let a fallback font render one glyph in the middle of a display word.

### 9.4 Rag, widows and balance for German

```css
h1, h2, h3, .lead { text-wrap: balance; }     /* ≤ 6 lines; evens line lengths */
p, li             { text-wrap: pretty; }      /* avoids one-word last lines; Chromium-first, progressive */
```
Balance is limited to short blocks by browsers (Chromium: ~6 lines), so it will not help long paragraphs. For German
display lines, check that balance does not push a long compound alone onto a line; if it does, prefer manual `<br>`
inside a `<span class="nowrap-desktop">` and let mobile wrap naturally. Keep a no-break space between short words
that must stay together at line ends: "z.&nbsp;B.", "Dr.&nbsp;med.", "S.&nbsp;12", "am&nbsp;Markt".

### 9.5 Glyph coverage check (before a face enters a concept)

**What it is.** German pages need a handful of characters that many display faces, especially single-weight faces
from small foundries, may lack. A missing glyph is drawn by the fallback font: a Helvetica-like „ or € in the
middle of a 160 px serif line.

**Status in this handbook.** Coverage has **not been tested** for any of the faces recommended in §2.3 and §14.
Every one of them must be checked for these code points before first use, on the exact files that ship (each
weight and style file separately, and again after subsetting, §12):

| Glyph | Code point | Why it matters |
|---|---|---|
| ẞ | U+1E9E | German caps with ß (STRASSE vs. STRAẞE, §9.3) |
| „ “ | U+201E, U+201C | German double quotes |
| ‚ ‘ | U+201A, U+2018 | German inner quotes (and ’ U+2019 as apostrophe) |
| € | U+20AC | prices |
| narrow no-break space | U+202F | between number and unit (4,50 € · 500 g) |

Highest priority, because they are single-weight or display-only cuts from smaller foundries or very wide/condensed
designs: Young Serif, Gambarino, Basteleur, Apfel Grotezk, Ronzino, Sinistre, Tanker, Panchang, Anton, Big Shoulders
Display, Gloock, Boska, Le Murmure, Compagnon, Syne, Unbounded, Clash Display. The larger families (Bricolage
Grotesque, Funnel Display/Sans, Switzer, Schibsted Grotesk, Instrument Sans, Supreme, Archivo, Bodoni Moda, Zodiak,
Gambetta, Newsreader, Libre Caslon, Mona/Hubot Sans, Erode, the monos of group F) still need the check; do not assume.

**How to build it.** With fontTools (`pip install fonttools brotli`; brotli is needed to open WOFF2):
```python
# check_glyphs.py — usage: python3 -I check_glyphs.py fonts/*.woff2 fonts/*.ttf
import sys
from fontTools.ttLib import TTFont
NEED = {0x1E9E: "ẞ", 0x201E: "„", 0x201C: "“", 0x201A: "‚", 0x2018: "‘", 0x2019: "’",
        0x20AC: "€", 0x202F: "U+202F", 0x2013: "–", 0x00C4: "Ä", 0x00D6: "Ö", 0x00DC: "Ü", 0x00DF: "ß"}
for path in sys.argv[1:]:
    font = TTFont(path, fontNumber=0, lazy=True)
    cmap = font.getBestCmap() or {}
    missing = [name for cp, name in NEED.items() if cp not in cmap]
    print(f"{path}: {'OK' if not missing else 'MISSING ' + ' '.join(missing)}")
```
A code point in the cmap means the font *maps* it; open the glyph once at 200 px to confirm it is drawn (some fonts
map U+202F to an empty glyph of the wrong width, or ẞ to a lowercase-looking ß). `document.fonts.check()` is no
substitute: it returns true when a fallback can render the character.

**If something is missing.** ẞ → set "SS" or choose another face (§9.3). Quotes or € → take the face only for
headlines that never contain them, and set prices and quotes in the text face; never let a fallback render one glyph
inside a display word. U+202F → use U+00A0 (`&nbsp;`) for that face, or wrap number and unit in
`<span class="nowrap">` with a CSS `margin-inline-start: .16em` gap.

**Record it.** Write the result (face, file, date, OK / missing list) into `CONTENT-SOURCES.md` next to the licence
line, so the next project does not re-run it blind.

---

## 10. Measure and rag

**What it is.** Line length (measure) and the shape of the ragged right edge (rag).

**How to build it.** Body 55–68ch for German (`max-width: 62ch` on the `p`, not the container); intro/lead
40–52ch; captions 30–42ch; display ≤ 14–18 words per line at 1440. Use `ch` on the element itself, because `ch`
follows its own font. Left-aligned, ragged right, always; never justify on the web (no proper H&J), except mono
blocks.

Rag check: at 1440 and 390, look at the right edge of each paragraph: no line shorter than ~60 % of the measure in
the middle of a paragraph, no staircase of three lines decreasing, no single-syllable last line.

**Measured references.** Praxel body 17 px / 1.6 (27.2 px), its 390 px paragraphs run ~38–42 characters — fine for
phones. Wodniack sets 32 px light serif paragraphs at 1.5 — the "big body" pattern: few words, huge size, short
measure (~40ch). Obys: 11 px paragraph in a ~250 px column, ~45ch — measure fine, size not.

**Slop vs. crafted.** Slop: 16 px text spanning 1200 px (150 characters per line) centred. Crafted: 62ch, flush left,
pretty-wrapped, one size per role.

---

## 11. Labels and micro-type

**What it is.** The tiny system around the big type: eyebrows, section numbers, captions, metadata, legal.

**When it fits.** Every page — this is where "control-panel" sites and generic sites differ most.

**How to build it.** 11–13 px, mono or caps grotesk, tracking +0.08–0.14 em, colour at ≥ 4.5 : 1 contrast (small
text needs AA). Use them as **real data** (opening times, place, year, section index "02 / 05"), never as decoration
("✦ Our Story ✦"). A label above a headline, the hero included, is a tool when it carries information; stamped
above every heading it is the template tell (08 S34); data labels inside sections (hours, prices, weights, form
fields) are not limited. Where a label does sit above a heading, use the same baseline grid as the big type: label
exactly one label-line above the headline cap height; gap = 0.5–0.8 × label line-height.

**Measured references.** Praxel 12 px mono uppercase +0.14 em (its hero eyebrow lists audiences), The Line 10 px caps at
−0.01 em (DenimWeb, tight caps — works because the face is wide), Wodniack 12–14 px mono +0.05–0.10 em, basement
12–13 px Geist 600 nav, Lando 12 px (desktop) dropping to 9.75 px on mobile — below the 12 px floor of
PRINCIPLES P15. Obys 11 px with inactive items in rgb(201,201,201) on white (≈ 1.6 : 1, fails contrast).

**Slop vs. crafted.** Slop: grey 10 px Poppins captions at 40 % opacity. Crafted: legible micro-type that carries
facts, contrast-checked, one family.

---

## 12. Font loading

**What it is.** Getting the right glyphs on screen fast, without layout shift, without third-party requests.

**How to build it.**
1. **Self-host** everything in `site/assets/fonts/` (GDPR: LG München I, 20.01.2022, 3 O 17493/20 on Google Fonts
   hot-linking — see SLOP #29). WOFF2 only.
2. **Subset** to Latin + German + typographic punctuation (fonttools):
   ```bash
   pyftsubset Display.ttf --flavor=woff2 --output-file=display-latin.woff2 \
     --unicodes="U+0020-007E,U+00A0-00FF,U+0152-0153,U+1E9E,U+2013-2014,U+2018-201E,U+2026,U+2039-203A,U+202F,U+20AC,U+2212" \
     --layout-features="kern,liga,calt,case,tnum,lnum,onum,frac,ss01,ss02" --desc
   ```
   (Subsetting is permitted under OFL; for ITF fonts, keep the result inside the site only.) Typical result: a
   variable display font drops from ~120 KB to 25–45 KB.
3. **Declare with metrics-matched fallbacks** to stop the reflow when the font arrives:
   ```css
   @font-face { font-family: "Display"; src: url(/assets/fonts/display-latin.woff2) format("woff2");
                font-weight: 300 800; font-display: swap; unicode-range: U+0000-00FF, U+1E9E, U+2013-20AC; }
   @font-face { font-family: "Display Fallback"; src: local("Arial");
                size-adjust: 104%; ascent-override: 92%; descent-override: 24%; line-gap-override: 0%; }
   :root { --f-display: "Display", "Display Fallback", sans-serif; }
   ```
   Derive the override numbers from the real font: `ascent-override = hhea.ascender / unitsPerEm`, same for
   descender; tune `size-adjust` until a paragraph in both fonts has the same width.
4. **Preload only the first-screen files** (max 2): `<link rel="preload" href="/assets/fonts/display-latin.woff2" as="font" type="font/woff2" crossorigin>`.
5. **`font-display`**: `swap` for body (text visible immediately); for a display face that is split-animated, hide
   the hero headline until `document.fonts.load('800 1em Display')` resolves *or* 1.2 s pass, then animate — the
   reveal masks the swap. Never leave text invisible longer than ~1.5 s.
6. **Budget**: ≤ 4 font files, ≤ 150 KB total on the first load.

**Measured references.** Praxel loads three variable families (Funnel Display 300–800, Funnel Sans 300–800, a mono
100–800) — 3 files cover all weights. The Line: one variable family for the whole site. Lando: two families (Brier
700 + Mona Sans Variable 200–900). Dinamo loads 20+ families because it is a foundry showing its catalogue — not a
model for a client site. Locomotive and Cuberto: two static families.

**Slop vs. crafted.** Slop: Google Fonts `<link>` with 9 weights, FOUT jump in the hero, Arial-rendered ẞ.
Crafted: two subset variable WOFF2 files, preloaded, metric-matched fallback, zero CLS.

---

## 13. Page-level type systems (how the references compose)

**What it is.** How many families, sizes and colours a whole page uses — the system, not the headline.

| Site (measured 03.12.2026) | Families | Distinct sizes seen (1440) | Colour of type | System in one line |
|---|---|---|---|---|
| The Line | 1 (variable) | 175 / 80 / 18 / 10 | near-black on light grey, white on red | one grotesk, four sizes, all character from size jumps |
| Wodniack | 3 | 216–225 / 32 / 20 / 12–14 | dark ink rgb(22,0,0) on red rgb(244,12,63) | condensed shout, light serif whisper, mono data |
| Lando | 2 (+ accent colour) | 97.5 / 38 / 32 / 16.7 / 12 | ink on cream rgb(244,244,237), lime accents | caps mix of two families (documented, not a recipe), small calm text |
| Praxel | 3 | 105 / 95 / 80 / 66 / 60 / 41.6 / 17 / 12 | cream on rgb(12,11,10), signal red payoff | grotesk + mono labels + two-tone payoffs; too many H2 sizes |
| basement | 1 (+ mono) | 87 / 76 / 24 / 20 / 12 | white on black | heavy tight grotesk, everything 600 weight |
| Cuberto | 1 | 81 / 72 / 38 / 29 / 22 / 14 | black on white, white on black cards | neutral, centred — identity comes from images |
| Locomotive | 2 | 70 / 26 / 15 | black on white with hairline rules | condensed serif list items between rules, big address |
| Obys | 1 | 11 (+ logo) | black, inactive grey | everything micro, image does the work; fails on phones |

Takeaways for the studio:
- **One family is enough** when it has range (The Line, basement). A second family is for a second *role*
  (running text, data), never for a second voice inside one headline.
- **Four sizes at 1440 are enough** for a one-pager; more than six reads as unplanned (studio rule).
- **Colour of type is part of the type system**: one ink, one ground, one accent. The accent belongs to objects and
  actions (button, signature line, the one flood), not to words in the hero; inside other headlines only when the
  concept needs it, never as the default emphasis.
- **Rules (hairlines) are typography**: Locomotive's project list is condensed serif centred between 1 px rules — a
  table of contents as a design object.

---

## 14. Recipes by business type

| Business | Display | Text | Signature type move |
|---|---|---|---|
| Bakery | Young Serif or Gambarino, 120–160 px, lh 0.9 | Instrument Sans 17/1.6 | the bake time as the last word of the hero line, broken onto its own line (§5.2); one drawn loaf in place of a word in a section headline (§5.5); "Backzeiten" table in tabular mono; name cropped at page bottom |
| Medical practice | Funnel Display 500 or Switzer 600, 96–112 px, −4 % | Funnel Sans / Switzer 17.5/1.6 | short two-line statements broken where the meaning turns, one colour; mono labels for Sprechzeiten; large readable 18 px body for older patients |
| Craftsman | Big Shoulders Display 800 caps, 140–200 px, lh 0.82 | Host Grotesk 17/1.55 | type as wall behind a cut-out of the workshop; numbers (Baujahr, Meisterbrief) as giant figures |
| Restaurant | Bodoni Moda (opsz high) or Gloock, 110–150 px | Newsreader 18/1.55 | menu set as a typographic page: dish names in serif, prices tabular, allergens in small caps |
| Hotel | Zodiak 300, 100–140 px (italic only for quotes in running text) | Switzer 17/1.6 | room names as huge words set against the room's photo (§5.4), one face per line; the night's hours as a quiet second line |
| Law firm | Libre Caslon Display, 96–120 px, lh 0.95 | Libre Caslon Text 18/1.6 | engraved caps for partner names, +0.08 em, hairline rules |
| Studio / gallery | Le Murmure or Syne 800 | Inter Tight 17/1.5 | width animation on the studio name as a standalone word (never inside a headline); oversized index numbers |
| Local shop | Archivo expanded 800 | Archivo 100 width 400 | one family across widths; prices as tabular stickers |

---

## 15. The art director's type checklist (run before every hand-off)

1. Can you recognise the site from a 200 × 200 crop of its type? If not: the display face or its size is too timid.
2. Hero ≥ 96 px at 1440 and ≥ 42 px at 390; section display ≥ 72 px at 1440; line-height 0.80–0.95 (never below
   0.80); negative tracking matched to the face.
3. At most 6 sizes at 1440; display ÷ label ≥ 9.
4. Every headline is one face, one weight, one style: no word switches to italic, another family or another weight.
   Emphasis comes from the words, the line breaks, size and scale against the image (§5); every label above a
   headline carries real information and every grey or coloured line adds a real second thought, none by reflex.
5. German: `lang="de"`, hyphenation on text, `&shy;` in display compounds, „ “ quotes, U+202F before units,
   en dashes, ẞ glyph present or avoided, Ä/Ö/Ü not clipped in masks — tested at 360 px.
6. Numbers tabular where they align or animate; `case` on caps with punctuation.
7. Body 17–18 px, 1.5–1.6, 55–68ch, flush left, `text-wrap: pretty`; headings `balance` only inside written breaks;
   story paragraphs in the spoken role (24–42 px), not in a bigger body.
8. Labels ≥ 12 px on phones, ≥ 4.5 : 1 contrast, carrying real data; above a heading (the hero included)
   only where they carry information, never on every section.
9. Fonts self-hosted, subset WOFF2, ≤ 4 files, preloaded ≤ 2, fallback metrics matched, no CLS from fonts.
10. Kinetic type: after `fonts.ready`, one technique per role, motion tokens of 05 §0 (`--ease-out` for reveals),
    `aria-label` keeps the sentence, reduced-motion path.
11. Licences recorded in `CONTENT-SOURCES.md` with source URL and licence name for every family.
12. Glyph coverage (ẞ „ “ ‚ ‘ € U+202F) checked with fontTools on every shipped file, after subsetting, and recorded
    (§9.5).

---

## 16. The slop list for type (quick scan)

| Slop | Why it hurts | Crafted alternative |
|---|---|---|
| Inter/Poppins 700 hero at 56 px centred | invisible voice, looks generated | characterful face ≥ 96 px, hard left edge |
| `line-height: 1.2` on display | lines float apart | 0.80–0.95 |
| gradient text on the last word | the #1 generator tell | one-colour line; the stressed word placed last and broken onto its own line |
| an eyebrow above every heading | template move of generated landing pages | a label only where it carries information; otherwise the line starts the section |
| italic, second family or second weight on one headline word | the same template move in another costume; owner's rule | words, line breaks, size, scale against the image (§5); a grey or coloured second line only where it adds a second thought; at most one drawn object in place of a word (§5.5) |
| every heading split-animated | noise, no hierarchy | one kinetic moment per screen |
| letter-roll hover on every link | cliché (TRENDS.md) | felt press state; one special hover |
| grey 10 px captions | unreadable, fails AA | 12–13 px, ≥ 4.5 : 1 |
| vw-only font sizes | breaks zoom, 3 px text on phones (Obys) | `clamp()` with rem floor |
| "Mo-Fr 8:00 - 18:00" | hyphen-minus, wobbly digits | „Mo–Fr 8–18 Uhr“, tabular, `case` |
| English quotes "…" in German | foreign, careless | „…“ |
| Google Fonts hot-link | GDPR risk, extra DNS | self-hosted subset WOFF2 |
| 3+ display families | collage, no system | 1 display + 1 text (+ mono) |
| watermark word at 5 % opacity behind every section | wallpaper | one cropped mega word, once |

---

*Sources measured on 03.12.2026 (screens archived internally, not shipped with the handbook): wodniack.dev, thelinestudio.com, landonorris.com (1440 and 390), basement.studio,
cuberto.com, locomotive.ca, obys.agency (1440 and 390), abcdinamo.com (1440 and 390), pangrampangram.com,
praxel-deutschland.de (390; 1440 values from the studio's measurement of the same day), fontshare.com, velvetyne.fr.
Licence facts: Collletttivo licensing page (OFL, read 03.12.2026); Fontshare ITF Free Font License from ITF's
announcement and secondary sources — read the licence file in each kit before use. Award counts marked "unverified"
were not checked against the award sites.*
