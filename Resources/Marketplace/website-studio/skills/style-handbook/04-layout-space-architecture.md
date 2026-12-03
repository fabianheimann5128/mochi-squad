# Chapter 4 — Space, grid, composition and page architecture

*For the art director, the builder and the writer (copy and order). This is a working handbook: each entry says what the
technique is, when it fits, how to build it with numbers, which measured site shows it, and how the slop version
differs from the crafted one. It builds on `CRAFT-FLOOR.md §4`, `IMMERSION.md §2`, `PRINCIPLES.md P6–P11, P32, P43`
and `vendor/awwwards/layout.md`, and does not repeat them. Where this chapter once disagreed with another one, the
house constants of 09 §0.1 now apply (owner's headline rule, page length and pin budget, one gutter, ground
hand-overs per 06 §3.1, motion tokens from 05 §0).*

All measurements: headless Chrome, 1440 × 900 unless marked 390 × 844, taken **03.12.2026** with the playbook
measuring tool plus a layout probe (top-level block heights, paddings, content insets, grid tracks, header and footer
boxes). Numbers are computed values, rounded. "vh" below means *multiples of the viewport height* (1.0 vh = one
screen). Where a site would not scroll or a pop-up covered it, that is said.

---

## Quick reference

| Decision | Default for a small-business one-pager | Measured spread (award sites) |
|---|---|---|
| Outer margin (gutter to screen edge) | `clamp(16px, 5vw, 80px)`: 72 px at 1440 · 20 px at 390 (house constant; a concept may go tighter, never wider than 80 px) | 12–28 px (Casa Momo, Rendezvous) to 112–137 px (Praxel, Daylight) |
| Grid | 12 columns at ≥ 1024, 6 at 600–1023, 4 at < 600; column gap 24 / 16 / 12 px | Escape 12 c / 20 px; Richard George 12 c / 2 %; Oura 28 micro-columns |
| Section padding (top) | in vh, three moods: tight ≈ 11 vh · normal ≈ 18 vh · airy ≈ 28 vh at 1440 × 900 (≈ 100 / 160 / 250 px); phones ≈ 0.4–0.5 × | 128 (Rendezvous) · 144–162 (Praxel) · 148–160 (Richard George) · 256 (Casa Momo) |
| Page length | **10–16 screens** at 1440 (calm trades at the lower end), 12–20 at 390 | 7.2 (Zimmerl) to 22 (Praxel) screens |
| Section height ratio (tallest ÷ shortest) | ≥ 4 | 2.7 (Richard George) · 4.4 (Bernice) · 13.7 (Casa Momo) · 15.6 (Daylight) |
| Hero | 100 svh poster: a **scene ≥ L1** (IMMERSION §1), one line (≥ 96 px at 1440, ≥ 42 px at 390, one face/weight/style; a label or coloured line only if deliberate), a one-sentence lead, one action | 900–1070 px at 1440; 633–869 px at 390 |
| Header | 64–90 px tall, transparent, ≤ 5 items + one pill | 29 (Mùn) to 128 px (Richard George); 4–21 items |
| Pinned scroll scene | each ≤ 300 vh (≤ 180 vh on phones); pinned + horizontal together ≤ 35 % of the page | 450 vh (Casa Momo), 400–530 vh (Praxel), up to 920 vh (Daylight) |
| Footer | about one screen tall, giant wordmark or last scene + real data | 566 (Mùn) to 1276 px (Richard George); median ≈ 930 px |
| Mobile | re-compose: new crops, new order of 1–2 blocks, docked action; padding ≈ 0.4–0.5 × desktop | Casa Momo 256 → 96 px (0.375); Bernice h1 173 → 66 px (0.38) |
| Subpages and consent | Impressum, Datenschutz and 404 in the site's world; consent with equal buttons (§9) | — |

---

## 1. The space system

### 1.1 One spacing scale, three moods

**What it is.** A fixed set of distances, and nothing else. Every margin, gap and padding on the page is one of them.
On top of the scale sit three section *moods* — tight, normal, airy — plus "full screen".

**When it fits.** Always. The only question is how wide the jumps are: a calm hotel or law firm uses wide jumps
(fewer, bigger values); a shop with product grids needs the small steps.

**How to build it.** This is the handbook's **one** spacing token set (01 §4.3's gutter and paddings map onto it).
Base 8 with deliberate jumps at the top end, because large gaps must differ by at least ~1.5× to read as different
(studio rule, not measured):

| Token | px | Use |
|---|---|---|
| `--s-1` | 4 | icon to label, tabular nudges |
| `--s-2` | 8 | label to value, inline gaps |
| `--s-3` | 12 | mobile column gap, caption to image |
| `--s-4` | 16 | paragraph spacing, mobile minimum margin |
| `--s-5` | 24 | desktop column gap, data label to its value block |
| `--s-6` | 32 | headline to body |
| `--s-7` | 48 | block to block inside a section |
| `--s-8` | 64 | between groups inside a long section |
| `--s-9` | 96 | fixed gaps inside very long sections (≈ tight padding at 1440) |
| `--s-10` | 160 | negative offsets for broken-grid elements (≈ normal padding at 1440) |
| `--s-11` | 256 | the "breath" before a statement (≈ airy padding at 1440) |

The scale covers distances *inside* sections. Two things are not on it, because they must follow the screen: the
**outer margin** (a vw clamp) and the **section paddings** (vh clamps, so a section's air stays proportional to
the screen the visitor actually has):

```css
:root{
  --margin: clamp(16px, 5vw, 80px);                /* 20 @390 · 72 @1440 · 80 from 1600 (house constant) */
  --gap:    clamp(12px, 7.5px + 1.14vw, 32px);     /* 12 @390 → 24 @1440 */
  --pad-tight:  clamp(48px, 11vh, 112px);          /* ≈ 99 px @900 high */
  --pad-normal: clamp(80px, 18vh, 192px);          /* ≈ 162 px */
  --pad-airy:   clamp(112px, 28vh, 288px);         /* ≈ 252 px */
}
@media (max-width:599px){                          /* phones: ≈ 0.4–0.5 × desktop, measured norm */
  :root{ --pad-tight: clamp(40px, 6vh, 64px); --pad-normal: clamp(64px, 10vh, 96px); --pad-airy: clamp(88px, 14vh, 128px); }
}
.section{padding-block:var(--pad-normal)}
.section--tight{padding-block:var(--pad-tight)}
.section--airy{padding-block:var(--pad-airy) var(--pad-normal)} /* asymmetric on purpose */
.section--screen{min-height:100svh;padding-block:0}
```

Asymmetric padding is the measured norm, not symmetric: Casa Momo uses **256 top / 64 bottom**, Praxel **162 / 198**
and **144 / 108**, Richard George **148 / 100**, Rendezvous **128 / 94** and **128 / 154**. The bigger value sits on
the side where the section *starts a thought*; the smaller one lets it hand over quickly to the next.

**Measured references.**
- Casa Momo (measured 03.12.2026): 256 px top padding on five sections, 64 px bottom; 48 px outer margin at 1440,
  12 px at 390; 96 px top padding at 390 (ratio 0.375).
- Rendezvous Barbers (measured 03.12.2026): 128 px padding on 7 of 9 sections, 28 px outer margin — a deliberately
  tight edge that lets 340 px display words run almost to the bezel.
- Praxel (measured 03.12.2026): 112 px inset on every text section, paddings 144–198 px. (01 §4.1 reports a 72 px
  gutter for the same site; the two probes most likely measured different boxes — page gutter vs. text column —
  but that is not verified. Re-run the probe once before quoting either number.)
- Daylight (measured 03.12.2026): 137 px inset in the dark lower half, 168 / 168 and 132 / 132 px paddings.

**Slop vs. crafted.** Slop: `py-24` (96 px) on every section, `max-w-7xl mx-auto`, so the page is a stack of equal
boxes in a centred column. Crafted: three paddings assigned by role, asymmetric, the house margin (or a tighter one,
12–28 px, for a loud, poster-like brand; calm, editorial brands get their quiet from a narrower text measure and a
hanging line, not from a wider margin than 80 px), and one or two sections that break out of the margin entirely.

### 1.2 Whitespace as a luxury signal

**What it is.** Empty area that is clearly *chosen*: a statement alone on a screen, an image floating in a field of
ground colour, a section that is 60 % empty.

**When it fits.** Hotels, restaurants, tailors, practices, law firms, anything priced above the street average. Not
for shops where visitors compare items — there, density is service (Bernice's product grid is dense for a reason).

**How to build it.** Three moves, each measurable:
1. **Line length:** body text at 30–42 em wide (≈ 480–640 px at 17 px); measured `p` widths: Casa Momo 587–599 px,
   Bernice 509–525 px, Richard George 581–648 px, Praxel 545–608 px. Never full width.
2. **Emptiness ratio:** in an airy section, content occupies ≤ 40 % of the section area. Check by screenshot: if the
   eye can draw a rectangle of ≥ 1/3 screen without hitting anything, the section breathes.
3. **One thing per screen** at the luxury moments: a single sentence in the spoken role (24–42 px) or in section
   display (≥ 72 px), centred or hung on a column line,
   with ≥ 256 px above it.

**Measured references.** Richard George (03.12.2026): client stories as one centred paragraph with small portraits
scattered at the edges, 160 / 160 px padding, 762 px tall. Daylight (03.12.2026): one sentence in the middle of an
otherwise empty, sun-shadowed screen, repeated as pinned beats.

**Slop vs. crafted.** Slop whitespace is *leftover* — a centred column with dead gutters either side. Crafted
whitespace is *composed*: the empty area is on one side, the content is anchored to a corner or a column line, and the
emptiness has a ground (colour, light, texture) so it reads as a surface, not as a missing element.

---

## 2. Grids

### 2.1 The 12-column base grid

**What it is.** The invisible ruler. Twelve equal columns inside the outer margin, with a fixed gap.

**When it fits.** As the base of every site. Twelve divides into 2, 3, 4 and 6, so asymmetric splits (7/5, 8/4, 5/7)
and quarters both work.

**How to build it.**

```css
.grid{
  display:grid;
  grid-template-columns:repeat(12,minmax(0,1fr));
  column-gap:var(--gap);
  padding-inline:var(--margin);
}
@media (max-width:1023px){.grid{grid-template-columns:repeat(6,minmax(0,1fr))}}
@media (max-width:599px){.grid{grid-template-columns:repeat(4,minmax(0,1fr))}}

/* a full-bleed child inside the grid without leaving it */
.bleed{grid-column:1/-1;margin-inline:calc(var(--margin)*-1)}
```

Keep a dev overlay (`?grid` in the URL toggles a `body.show-grid` with a repeating-linear-gradient of 12 tinted
stripes) and screenshot every section with it on during review.

**Measured references.** Escape Coffee (03.12.2026): 12 columns / 20 px gap at 1440, 6 columns / 15 px at 390.
Richard George (03.12.2026): 12 columns with a 2 % gap. Lusion (03.12.2026): 12 columns / 28.8 px gap. Oura
(03.12.2026): a 28-track micro-grid, a commerce system built for many component widths.

**Slop vs. crafted.** Slop uses the grid only as `max-width` + `flex` rows of equal thirds. Crafted uses the grid
lines as *addresses*: a headline starts at column 2, the body at column 7, an image runs from column 5 to the bleed.

### 2.2 Hanging lines (the asymmetric grid in practice)

**What it is.** Two or three vertical lines chosen per site — e.g. column 1, column 5, column 9 — from which every text
block hangs, across all sections. The rest of the grid is used only for images.

**When it fits.** Editorial, calm, premium brands; every page that would otherwise end up centred.

**How to build it.** Name the lines and never place text anywhere else:

```css
.grid{grid-template-columns:[full-start] var(--margin) [a] repeat(4,1fr) [b] repeat(4,1fr) [c] repeat(4,1fr) [d] var(--margin) [full-end];
      column-gap:var(--gap);padding-inline:0}
.label,.h2{grid-column:a / c}
.body{grid-column:b / d;max-width:38em}
.figure--right{grid-column:c / full-end}  /* bleeds right */
```

Rule of thumb: the headline line and the body line are **different** (headline at `a`, body at `b`), so every section
has a built-in step — the cheapest asymmetry there is. (`.label` is for data labels — hours, dimensions — not an
eyebrow above every heading; see §5.3.)

**Measured references.** Praxel (03.12.2026): headlines and body hang from the same 112 px inset line throughout; the
red thread canvas supplies the asymmetry. Daylight (03.12.2026): the lower half hangs everything on a 137 px line;
"What people are saying" is split across two lines with the second half dropped and shifted right.

**Slop vs. crafted.** Slop: every heading centred over its content. Crafted: a visible left edge that runs from hero
to footer, broken on purpose two or three times.

### 2.3 The modular grid (cells, not columns)

**What it is.** The page area divided into square-ish cells (columns *and* rows), filled with images and text of
different spans, with some cells left empty on purpose.

**When it fits.** Galleries, menus, product ranges, a "the place" section for hotels and restaurants, portfolios of
craftsmen. Not for a single statement or a booking flow.

**How to build it.**

```css
.wall{display:grid;grid-template-columns:repeat(12,1fr);grid-auto-rows:calc((100vw - 2*var(--margin))/12);
      gap:var(--gap);padding-inline:var(--margin)}
.wall .a{grid-column:1/6;grid-row:1/5}
.wall .b{grid-column:7/10;grid-row:2/4}   /* offset down one row */
.wall .c{grid-column:9/13;grid-row:4/8}
.wall .note{grid-column:2/5;grid-row:6/7;align-self:end}  /* text in a cell */
```

Spans should differ by at least 1.5× between neighbours (5 columns next to 3, not 4 next to 4; studio rule). Leave ≥ 2 empty cells
per 12 × 6 block.

**Measured references.** Casa Momo (03.12.2026): apartments as a 2-column grid with offset tops and small label-value
chips (size, guests, parking) — 4,340 px long, the longest content block on the page. Zimmerl (03.12.2026): dish
photos at three sizes around a giant numeral.

**Slop vs. crafted.** Slop: a 3 × 3 grid of equal images with 16 px radius. Crafted: unequal spans, a numeral or a
caption living in a cell, empty cells that make the full ones feel placed.

### 2.4 The broken grid

**What it is.** One element per section that refuses the grid: it bleeds off an edge, sits half in one section and
half in the next, rotates, or overlaps another element.

**When it fits.** At most once per section and about three to five times per page. More, and nothing is broken any
more — it is just messy.

**How to build it.** Break it *from* the grid, not instead of it: place the element on grid lines, then push it with a
transform or a negative margin that is a multiple of the scale.

```css
.breaker{grid-column:8/-1;margin-right:calc(var(--margin)*-1);   /* bleed right */
         margin-top:calc(var(--s-10)*-1);                         /* rise into the previous section */
         position:relative;z-index:2}
.tilt{rotate:-4deg}  /* rotations: -6..6 deg, never 45 */
```

**Measured references.** Bernice Bakery (03.12.2026): bestseller cards sit over two rotated outlined type bands that
cross the full width; the newsletter panel straddles the boundary into the footer. Escape Coffee (03.12.2026): the
product table overlaps the bottom edge of the hero.

**Slop vs. crafted.** Slop breaking: random rotation and floating blobs. Crafted breaking: one deliberate violation
that carries meaning (the product rises into the hero; the invitation reaches down into the footer).

---

## 3. Composition

### 3.1 The poster hero

**What it is.** The first screen as a poster: a **scene**, one line at display size, a one-sentence lead, one
action. Nothing else (CRAFT-FLOOR §4, resolution REVIEW §1.7).

**When it fits.** Every one-pager. The only variants are *what* the scene is made of (a photo plate with real-time
light or particles, a shader plane, a typographic scene, a 3D object — always ≥ L1 and passing IMMERSION §1; a photo
with parallax or a pointer light does not count, a video loop alone is L0) and *where* the line sits.

**The owner's headline rule (03.12.2026, absolute).** No word or phrase that switches to italic, another family or
another weight. Emphasis comes from size, line breaks, scale against the image and the words themselves. Measured
heroes that do otherwise are listed below as measurements — **documented, not a recipe**. A label above the hero
line and a word or second line in another colour are tools: deliberate for the concept, never a reflex
(CRAFT-FLOOR §2).

**How to build it.**
- Height: `min-height:100svh` (not `100vh`, which jumps on phones). Measured hero heights: 900–1,070 px at 1440;
  at 390: Bernice 633 px (0.75 screen), Casa Momo 869 px (1.03), Escape 738 (0.87).
- The line: ≥ 96 px at 1440, ≥ 42 px at 390, line height 0.86–0.95 (never below 0.80; caps only after the Ä Ö Ü test,
  03 §4.2), one face, one weight, one style, broken by hand into 1–3 lines.
- The lead: one sentence, 17–24 px, at most two lines on desktop. The action: one, ≥ 44 px tall.
- Type position: bottom-left third is the measured default (Bernice, Casa Momo's "MOMO", Escape's stacked caps);
  centred works only with a symmetrical image (Zimmerl's room, Mùn's moon).
- The name split across the poster: Casa Momo puts the first half of the name top-left and the second bottom-right,
  so the wordmark *frames* the photo instead of covering it.
- No corner facts, guarantees row or second button in the hero: hours, address and proof move to the dock, the
  header or the first section. (Gini Vini's flanking hero labels are documented, not a recipe.)
- The action sits in the bottom third or in the dock; an inline capsule (one input + button) counts as one action.

```css
.hero{min-height:100svh;display:grid;grid-template:auto 1fr auto / repeat(12,1fr);
      padding:var(--s-5) var(--margin);position:relative;isolation:isolate}
.hero__media{position:absolute;inset:0;z-index:-1;object-fit:cover}
.hero__name-a{grid-area:1/1/2/7;align-self:start}
.hero__name-b{grid-area:3/7/4/13;justify-self:end;align-self:end}
.hero__lead{grid-area:3/1/4/6;align-self:end;font-size:clamp(17px,1.4vw,22px);max-width:34ch}
.hero__scene{position:absolute;inset:0;z-index:-1}   /* canvas over the poster frame, ≥ L1 (07 §1) */
```

**Measured references** (documented, not a recipe where they break the headline rule). Bernice (03.12.2026): h1
172.8 px / line-height 0.6 (103.7 px) in three lines bottom-left, a round pink sticker as the only other object —
the 0.60 line height is below the house floor of 0.80. Casa Momo (03.12.2026): split name over a video, a 16 px
meta line and a small booking chip bottom-left. Rendezvous (03.12.2026): no photo at all — a 124 px serif statement
mixing italic and roman on flat orange with 217 px top padding (a banned move, documented only). Gini Vini
(03.12.2026): 207 px condensed serif, two words, crest and tiny flanking labels.

**Slop vs. crafted.** Slop: a reflex eyebrow, a centred H1 with one italic word, a grey subline and two buttons
over a dimmed stock photo. Crafted: a scene that only this business has, one huge line in one voice, one sentence,
the action in a fixed place — and nothing else on the screen.

### 3.2 Collage composition (overlap, scale contrast, z-depth)

**What it is.** Two to five images of very different sizes placed so they overlap or nearly touch, at different
heights, with type between or across them. It replaces the "row of cards".

**When it fits.** The story sections — the place, the craft, the people, the produce. Not for practical information.

**How to build it.** Rules that make a collage look composed:
- **Scale contrast ≥ 3:1** between the largest and the smallest image in the group (e.g. 7 columns vs. 2; studio rule).
- **Overlap 8–20 %** of the smaller image, never centred on the larger one — overlap at a corner.
- **Three depths:** back (large, slower parallax 0.9), middle (text, 1.0), front (small, faster 1.1–1.15). The text
  layer itself never moves against its block (05 §17).
- **One axis line** that at least two elements share (a top edge or a column line), so the collage has order.

```css
.collage{display:grid;grid-template-columns:repeat(12,1fr);grid-template-rows:repeat(8,8vw);gap:0 var(--gap)}
.c-back {grid-area:1/1/7/8}
.c-front{grid-area:5/6/9/9;z-index:2;box-shadow:0 30px 60px -30px rgb(0 0 0/.35)}
.c-text {grid-area:2/9/5/13;align-self:start}
.c-small{grid-area:7/10/9/12}
```
```js
// depth parallax: speed 0.9 / 1.0 / 1.12, transform only
const items=[...document.querySelectorAll('[data-depth]')];
addEventListener('scroll',()=>{const y=scrollY;for(const el of items){
  const d=+el.dataset.depth;el.style.transform=`translate3d(0,${(1-d)*(y-el.offsetTop)*.25}px,0)`}},{passive:true});
```

**Measured references.** Zimmerl (03.12.2026): numeral "23" at display size beside a staggered pair of dish photos of
different heights; chef portrait above, partly behind text. Richard George (03.12.2026): portrait collage with a
pull quote set between two offset photos (765 px section). Casa Momo (03.12.2026): a 3D pinned scene where furniture
objects drift at different depths around a single sentence.

**Slop vs. crafted.** Slop: three equal images in a row, or random overlapping cards. Crafted: a strong scale
hierarchy, one shared edge, overlap at a corner, the smallest image doing the most detailed job (a hand, a texture).

### 3.3 Type crossing image edges

**What it is.** A headline that starts on the ground colour and runs over a photo (or the reverse), so text and image
lock together.

**When it fits.** One or two times per page, at a statement or a chapter opening, never the hero line. Needs section display size
≥ 72 px so the crossing is readable as intent. The two copies share one face, weight and style; only the colour
changes, and only where the image edge forces it.

**How to build it.** Two reliable recipes:

1. **Colour switch by clipping** (exact, accessible): render the headline twice in the same grid cell; the second copy
   is clipped to the image rectangle and coloured for the photo.

```css
.cross{display:grid}
.cross>*{grid-area:1/1}
.cross__img{grid-column:1;justify-self:end;width:55%}
.cross__h{color:var(--ink);z-index:1}
.cross__h--on-img{color:var(--paper);clip-path:inset(0 0 0 45%);z-index:2}  /* 45% = 100% - image width */
```
Both copies share `aria-hidden` on the second one.

2. **Blend** (quick, less control): `mix-blend-mode:difference; color:#fff`. Only on monochrome photos; check contrast
   at the darkest and lightest point of the crossing.

**Measured references.** Rendezvous (03.12.2026): 340 px chapter words (the section names for places and clients)
whose descenders sit over the top row of portrait photos. Casa Momo (03.12.2026): the hero name halves overlap the video edge and the header.
Daylight (03.12.2026): the closing wordmark is set over a dusk photo, its letters crossing the figure in the image.

**Slop vs. crafted.** Slop: white text on a dark-overlaid photo across the whole width. Crafted: the type crosses an
*edge*, so both the ground and the image are visible and the boundary becomes a graphic event.

### 3.4 Rhythm of dense and empty

**What it is.** The alternation of full and empty sections, and of short and tall ones, along the scroll.

**When it fits.** Always; it is the cure for "every section the same height" (SLOP 9).

**How to build it.** Write the rhythm as a row of letters before designing: **P** poster (1 screen), **S** statement
(airy, 0.4–0.8 screen), **D** dense (product, list, facts; 1–2 screens), **C** collage (1.2–1.8 screens), **X** scene
(pinned, 1.8–3 screens, ≤ 300 vh), **H** horizontal track (≤ 300 vh of vertical scroll), **F** footer (≈ 1 screen).
Rules:
- No two **D** or two **X** in a row.
- After every **X** or **D** comes an **S** or a full-bleed image (a breath).
- Tallest section ÷ shortest ≥ 4 (measured: Bernice 4.4, Rendezvous 4.7, Praxel 5.3, Casa Momo 13.7, Daylight 15.6;
  Richard George only 2.7 and its middle reads flatter).

Measured rhythms (block heights in screens at 1440):
- Bernice (03.12.2026): P 1.0 · S 0.39 · D 1.32 · band 0.85 · D 1.71 · S 0.45 · C 1.29 · F 0.76 → P S D (band) D S C F.
- Casa Momo (03.12.2026): P 1.03 · image 0.95 · title 0.36 · D 4.82 · person 1.51 · X 5.0 · S 0.83 · image 1.0 ·
  title 0.36 · facts 0.81 · proof 1.5 · place 1.28 · F 1.03.
- Rendezvous (03.12.2026): P 1.19 · video 1.43 · D 2.18 · S 0.54 · C 1.22 · app 2.55 · journal 1.47 · FAQ 1.72 · F 2.1
  (incl. full-bleed photo ending).

**Slop vs. crafted.** Slop: eight sections, each 700–900 px, each "heading + text + image". Crafted: a written rhythm
where the reader *feels* the page breathe in and out, with one long held moment (the scene) and two or three very
short ones.

### 3.5 Section length variety and pinned scenes

**What it is.** Choosing for each section how much scroll it costs. Pinned scenes cost scroll without moving the
page; they are the most expensive time on the site.

**When it fits.** One to three pinned scenes per one-pager (see `IMMERSION.md §2`). Long only when something
visibly *changes* the whole time.

**How to build it** (house constants, REVIEW §1.3):
- Pinned length = number of beats × 0.6–0.9 screen per beat. A 3-beat scene: 2–2.7 screens. **Cap: 300 vh per scene
  on desktop, 180 vh on phones** (cut beats on phones, do not just shorten them).
- **Pinned and horizontal scenes together ≤ 35 % of the page.** On a 12-screen page that is ≤ 4.2 screens in all.
- Page length 10–16 screens at 1440.
- At least one beat change every 700 px of scroll (the eye needs an event; studio rule).

**Measured references.** Daylight (03.12.2026): sections of 2.0, 5.0, 9.2 and 4.0 screens — the sun-to-amber colour
journey earns its length because the ground colour changes continuously. Casa Momo (03.12.2026): a 5-screen 3D scene
with one sentence assembling — beautiful, but at 390 px it shows long stretches of near-empty dark screen. Praxel
(03.12.2026): three consecutive long blocks of 4.0, 4.75 and 5.3 screens (≈ 64 % of the 22-screen page, by this
chapter's probe; 01 §5 reads the services block as not pinned — re-run before quoting); the service list arrives only
after ~10 screens. That is the measured case for the 35 % cap. Praxel stays the house bar for its **signature
object** (the thread), not for its pin share.

**Slop vs. crafted.** Slop: a pinned section because GSAP can, with one fade inside. Crafted: a pinned scene with a
visible variable (light, temperature, time, a counter) changing on every 100 px of scroll, short enough to never feel
stuck, with a skip affordance (the progress indicator, §5.4).

---

## 4. Page architecture — the one-pager as a journey

### 4.1 The six beats

Every sequence below is a version of: **opening → tension → proof → people → offer → ending.**

| Beat | Visitor question | Section families that answer it |
|---|---|---|
| Opening | What is this, is it for me? | poster hero, scene hero, statement hero |
| Tension | Why should I care, what is different? | statement, pinned scene, problem → resolution, before/after |
| Proof | Can I trust it? | collage of real work, numbers with source, named quotes, awards, process |
| People | Who will I deal with? | portrait + letter, team strip, hands at work |
| Offer | What exactly, what does it cost, how do I get it? | menu/product list, services index, prices, booking, hours + map |
| Ending | What do I do now? | invitation section + footer as last scene, all contact data |

Order is not fixed: shops put **offer** second (Bernice's bestsellers at section 3), practices and law firms put
**people** before proof. What is fixed: the opening shows the business in 3 s, the offer is reachable from any point
(docked pill), and the ending repeats the main action.

### 4.2 Hand-overs between sections

A hand-over is what the last 10 % of a section gives the first 10 % of the next. Pick one per boundary; never the
same one three times in a row.

| Hand-over | How (numbers) | Seen at |
|---|---|---|
| **Ground-colour scrub** | scrubbed by scroll over 40–60 vh, `color-mix(in oklch)`, text flips once at ground L 0.60 — recipe **06 §3.1** | Daylight (white → peach → amber → black) |
| **Overlap / rising panel** | next section has `margin-top:-12vh` and a higher z-index; corner radius 24–40 px on the rising edge only | Gini Vini (cream panel rises over the video), Bernice (newsletter panel over the footer) |
| **Shared object** | an element pinned across the boundary (thread, line, product) that changes role | Praxel (red thread), Zimmerl (vertical line with dots) |
| **Marquee band** | a 60–120 px band of moving type between two sections, rotated −3 to −6° | Bernice (rotated outline bands), Richard George (name marquee under hero), Mùn (word ribbon on sage) |
| **Image hand-off** | last image of section A is first image of section B, its frame growing 0.6 → 1.0 width (the picture inside the frame scales ≤ 1.2) | Casa Momo (room image grows into the apartments chapter) |
| **Hard cut with silence** | a section of pure ground colour, 0.3–0.5 screen, one line (a chapter title in display type) | Casa Momo's 328 px title sections |
| **Big word as door** | the next section's name at 240–340 px enters first, content after; the word *is* the heading (one face), not a label above one | Rendezvous (one huge word per chapter: places, clients, journal) |

**Ground colour: there is one recipe, and it is 06 §3.1.** It scrubs a fixed ground layer by scroll progress with
`color-mix(in oklch, from p%, to)` over 40–60 vh per boundary. Do not mix hex or RGB channels in JS and do not
transition `background-color` between hex values on an IntersectionObserver: both interpolate in sRGB and pass
through muddy grey halfway (02 §7). The layout side of the contract is only this:

```html
<!-- each section declares its ground in OKLCH and that ground's lightness -->
<section data-ground="oklch(0.21 0.030 50)" data-l="0.21">…</section>
<section data-ground="oklch(0.88 0.035 70)" data-l="0.88">…</section>
```

Text flips once, when the *interpolated* ground lightness crosses 0.60 (02 §7), not at scroll progress 0.5. Inside
the 06 §3.1 `onUpdate`, the flip is one line:

```js
const prev = sec.previousElementSibling ?? sec;                              // sec = the trigger section in 06 §3.1
const L = +prev.dataset.l + (+sec.dataset.l - +prev.dataset.l) * s.progress; // color-mix in oklch moves L linearly
document.documentElement.dataset.tone = L < 0.60 ? 'dark' : 'light';          // CSS fades --fg 200–250 ms, var(--ease-soft)
```

Reduced motion: no scrub; each section paints its own ground (`style="--g: oklch(…)"` plus
`[data-ground]{background:var(--g)}`) and its text takes that section's tone.

### 4.3 Measured architectures (sketches)

Notation: `[family · height in screens]`, arrows are hand-overs. These are measurements; where a measured hero
mixes italic and roman or another family or weight, it is **documented, not a recipe** (owner's rule, §3.1).

1. **Bernice Bakery** (measured 03.12.2026; 8.7 screens at 1440, 12 at 390; chapters 02 and 06 could not load it
   in their runs, so treat it as one probe's result)
   `[poster photo + 3-line caps + sticker · 1.0]` → `[short statement · 0.39]` → `[3 bestseller cards over rotated
   type bands · 1.32]` → `[arch-photo gallery band · 0.85]` → `[tabbed shop grid with quantity steppers · 1.71]` →
   `[press quotes as coloured cards · 0.45]` → `[circular type around a cake + ordering text · 1.29]` →
   `[newsletter panel rising into]` `[teal footer, full-width wordmark · 0.76]`.
   Lesson: offer at beat 2; colour (teal, pink, ink) does the hand-overs; footer wordmark spans edge to edge.

2. **Casa Momo** (03.12.2026; 21.5 screens at 1440, 18 at 390)
   `[video poster, name split in corners · 1.03]` → `[room photo · 0.95]` → `[chapter title alone · 0.36]` →
   `[apartments, 2-col offset grid with fact chips · 4.8]` → `[host portrait + first-person letter · 1.5]` →
   `[pinned 3D objects around one sentence · 5.0]` → `[right-aligned statement + arched photo · 0.83]` →
   `[philosophy: three colour tiles · 1.0]` → `[reviews row + three source-named numbers · 1.5]` → `[location split
   · 1.28]` → `[terracotta footer, cropped giant wordmark · 1.03]`.
   Lesson: offer early, *then* person, *then* scene; proof is numbers with platform names.

3. **Restaurant Zimmerl** (03.12.2026; 7.2 screens)
   `[dining-room poster, wide-tracked wordmark · 1.0]` → `[chef portrait + text]` → `[giant numeral of courses beside
   staggered dishes]` → `[numeral of tables + room photo]` → `[room concept text]` → `[produce story with macro
   photo]` → `[team strip, monochrome portraits]` → `[framed visit panel: address, three evenings, reserve]` →
   `[slim footer row]`. Persistent: copper dock bottom-right (reserve, voucher, menu) and a thin vertical line with
   dots that tracks progress.
   Lesson: numbers as image (two numerals carry the whole proof); the dock makes the scroll risk-free.

4. **Rendezvous Barbers** (03.12.2026; 12.2 screens)
   `[orange statement, serif 124 px mixing italic and roman (documented, not a recipe) · 1.19]` → `[video of a cut ·
   1.43]` → `[the places chapter: one 340 px word + five portrait cards · 2.18]` → `[statement · 0.54]` → `[the clients
   chapter: one huge word + quotes · 1.22]` → `[orange app section with phone · 2.55]` → `[journal chapter: one huge
   word + cards · 1.47]` → `[black FAQ, 2 columns · 1.72]` → `[full-bleed portrait with one line · 2.1 incl. footer]`.
   Lesson: each chapter opens with one huge word — the type is the navigation.

5. **Richard George Tailoring** (03.12.2026; 8.3 screens; a newsletter pop-up covered the lower half of most shots)
   `[split hero: green panel with serif line | portrait · 1.0]` + `[name marquee]` → `[statement · 0.59]` →
   `[men's / women's tailoring collage · 1.58]` → `[pull quote collage · 0.85]` → `[full-bleed video · 1.0]` →
   `[journal strip · 0.96]` → `[client stories: centred text, scattered portraits · 0.85]` → `[green footer with arched
   image, appointment link, two locations · 1.42]`.

6. **Daylight** (03.12.2026; 21 screens)
   `[product in sunlight, pinned · 2.0]` → `[manifesto lines, pinned · 5.0]` → `[feature film-strip, pinned · 9.2]` →
   `[light-to-dark sequence: peach → amber → black · 4.0]` → `[dark feature grid · 0.7]` → `[testimonials · 1.94]` →
   `[press logos + mission · 0.73]` → `[giant wordmark + order button · 0.59]` → `[footer · 1.12]`.
   Lesson: the whole architecture is one variable (time of day). Docked newsletter card bottom-right throughout.

7. **Mùn Rooftop** (03.12.2026; 10.6 screens)
   `[moon poster, centred caps]` → `[sage band with moving words]` → `[menu statement + small CTA]` → `[cocktails on
   an arc carousel]` → `[index list: five chapter names in 40 px caps on hairlines]` → `[photo + text split]` →
   `[sage statement]` → `[two event columns divided by a hairline]` → `[reservation + cream contact card]` →
   `[moon horizon footer]`. Lesson: the footer *returns* to the hero motif — the moon rises at the start and sets at
   the end.

8. **Gini Vini** (03.12.2026; home is a single 905 px screen — the tool could not scroll further, and an Italian cookie
   banner stayed open) `[video, crest, 207 px two-word headline, flanking labels, numbered index strip]` → on first
   scroll a cream panel rises with five numbered portrait cards (002–006). Lesson: the homepage *is* the table of
   contents.

9. **Escape Coffee** (03.12.2026; 8.6 screens; a discount pop-up covered every shot after the first)
   `[landscape photo, stacked condensed caps]` + `[90 px vertical rail on the right: menu, cart, rotated shipping
   note]` → `[product table overlapping hero]` → `[ticker]` → `[coffee finder]` → `[collections]` → `[mission]` →
   `[3-step subscription]` → `[dark footer]`. Lesson (also negative): the right-hand rail is a strong nav idea; the
   modal on arrival destroys the poster.

10. **Praxel** (03.12.2026; 22 screens, house reference)
    `[dark poster, 105 px headline with accent-coloured words, red thread canvas · 1.0]` →
    `[problem statement, pinned · 4.0]` → `[four services, pinned · 4.75]` → `[light section, how it connects · 5.3]` →
    `[process · 1.47]` → `[FAQ · 1.85]` → `[owner portrait + text · 1.09]` → `[red invitation section · 1.49]` →
    `[footer with giant wordmark · 1.05]`. (01 §5 measured a different order — about before FAQ — and the services
    as not pinned; one of the two probes is wrong. Re-run once on Praxel before quoting either order.)
    Lesson: the thread is an excellent shared object across hand-overs; the three long blocks in a row delay the
    offer (see §3.5).

### 4.4 Ten sequences for small businesses

Heights in screens at 1440. Each line names the hand-over to the next section. Use these as starting points and
rewrite the beats from the client's real material. Every sequence obeys the house constants: total **10–16
screens**, each pinned scene ≤ 3 screens (≤ 1.8 on phones), pinned + horizontal ≤ 35 % (the share is given per
sequence). Every poster is a **scene ≥ L1** with one line (one face, one weight, one style; a label or coloured line only if deliberate), a
one-sentence lead and one action; the scene named in each poster line is a suggestion from 07 §3 and 09.

**A · Bakery / café (offer early)** · ≈ 10.4 screens · pinned 23 %
1. Poster: flour dust drifting through a beam over the morning bread (L1), the bakery's line, one sentence,
   "Vorbestellen" · 1.0 → *steam fades into the ground colour*
2. Tension: the night shift as a pinned scene (time variable 02:00 → 06:00), 3 beats · 2.4 → *ground scrub night →
   dawn (06 §3.1)*
3. Breath: one sentence alone on the dawn ground · 0.6
4. Offer: today's range as a dense list with prices and pick-up days · 1.6 → *rotated name band*
5. People: the baker's hands + a first-person line · 1.2 → *image hand-off*
6. Proof: the place (collage of shop, oven, queue) + 1–2 real quotes · 1.8
7. Ending: invitation with hours, address, map, pre-order · 0.8; footer wordmark · 1.0

**B · Medical practice (people before proof)** · ≈ 10.2 screens · pinned 24 %
1. Poster: slow morning light crossing a calm room (L1–L2), one sentence of what the practice does, the doctor's
   name in the lead, "Termin buchen" · 1.0
2. People: doctor portrait + letter, short · 1.2 → *shared object (a line that becomes the timeline)*
3. Offer: treatments as an index list, each row expandable · 1.6
4. Tension resolved: "your first visit" in 4 steps, pinned, 0.6 per step · 2.4 → *ground scrub to light*
5. Breath: one reassuring sentence on an empty screen · 0.6
6. Proof: qualifications and memberships as label-value pairs, team strip · 1.2
7. Ending: hours table, phone, route, accessibility notes · 1.2; footer · 1.0

**C · Craftsman / workshop (work first)** · ≈ 10.6 screens · pinned 25 %
1. Poster: one finished piece in its place under moving workshop light, scale shown by a human hand · 1.0
2. Proof: three projects as a collage with label-value facts (place, material, year) · 2.0 → *big word as door*
3. Tension: the process scrubbed (raw → finished), pinned · 2.7
4. Breath: the one measurement that mattered, alone · 0.6
5. People: the team at work, monochrome strip · 1.2
6. Offer: what we do / region / how to start, a 3-row table · 1.1
7. Ending: "Projekt anfragen" form with 3 fields + phone · 1.0; footer · 1.0

**D · Restaurant (dock from the first pixel)** · ≈ 10.6 screens · pinned 19 %
1. Poster: the room in its evening light with candle flicker and drifting steam, wordmark-sized line, dock
   "Tisch reservieren" · 1.0
2. Tension: the kitchen's idea as one statement on an empty screen · 0.6
3. Proof as numbers-as-image: courses, seats, origin of produce, each a numeral beside a photo · 2.2
4. People: chef and team · 1.2 → *rising panel*
5. Offer: menus and prices (or a clear "changes weekly") · 1.6
6. The evening as a pinned scene, 18:00 → last order, ground scrubs to night · 2.0
7. Ending: visit panel (address, evenings, reserve) · 1.0; footer returns to the room at night · 1.0

**E · Hotel / apartments (the stay as a day)** · ≈ 12.2 screens · pinned 23 %
1. Poster: arrival scene, the name framing the image, light moving across the water or façade · 1.0
2. Offer early: rooms as an offset grid with facts (m², guests, view) · 3.0
3. People: host letter · 1.2
4. Tension/emotion: pinned scene, the day from morning to night (colour scrub) · 2.8
5. Proof: reviews with platform and count, three numbers · 1.2
6. Breath: a full-bleed photo of the place at blue hour · 0.6
7. Ending: location split (map + walking times), book · 1.4; footer · 1.0

**F · Studio / agency (work is the hero)** · ≈ 10.4 screens · horizontal 23 %
1. Poster: the work itself inside a live scene (a strip or wall that reacts to the pointer and scroll) · 1.0
2. Index list of work with hover previews (touch: inline thumbnails) · 2.0
3. Statement: what the studio believes, one paragraph in the spoken role (24–42 px) · 0.8
4. One project as a horizontal track · 2.4
5. Proof: clients, awards with year and source · 0.8
6. People + process · 1.4
7. Ending: contact as a giant line + e-mail · 1.0; footer · 1.0

**G · Law firm / tax advisor (calm, precise)** · ≈ 10.0 screens · pinned 18 %
1. Poster: a typographic scene (a redaction bar lifting off the one sentence of what the firm solves) · 1.0
2. Offer: practice areas as numbered chapters (01–06) on hairlines · 1.8
3. Breath: one sentence, airy · 0.6
4. People: partners, portraits at equal size, short bios with admission year · 1.6
5. Proof: typical cases as anonymised 3-line summaries (only what the client supplies) · 1.4
6. Tension resolved: "how a mandate starts" in 3 steps, pinned · 1.8
7. Ending: office address, phone, secure contact · 0.8; footer with Impressum and Datenschutz (§9) · 1.0

**H · Salon / barber (type as navigation)** · ≈ 11.0 screens · pinned 16 %
1. Poster: the cut line drawing itself across a portrait plate (L1–L2); one huge line in **one face, one weight, one
   style**, broken by hand, on the brand colour; dock "Termin buchen" · 1.0
2. Video of the craft, full bleed · 1.2
3. The cut as a pinned scene: one line from sketch to finished shape, 3 beats · 1.8
4. Chapters that open with one huge word as their heading (places, team), portrait cards · 2.0
5. Breath: one sentence · 0.6
6. Offer: services and prices in a two-column list · 1.4
7. Proof: named reviews · 1.0
8. Ending: full-bleed portrait with one line · 1.0; footer · 1.0

**I · Local shop / deli (shop inside the story)** · ≈ 10.2 screens · pinned 22 %
1. Poster: the shelf or the counter with light moving over it, name, "Sortiment ansehen" · 1.0
2. Offer: 6–8 products with price and quantity stepper · 2.0 → *rotated band*
3. Tension: where it comes from (map line from producer to shop), pinned · 2.2
4. Breath: one producer's sentence, airy · 0.6
5. People: owner portrait · 1.2
6. Proof: press or neighbourhood quotes · 1.2
7. Ending: hours, delivery and pick-up, address · 1.0; footer · 1.0

**J · Winery / farm (homepage as table of contents)** · ≈ 11.6 screens · pinned 21 %
1. Poster: the land as a slow scene (mist or light crossing the slope), crest, numbered index (01–05) at the bottom
   edge, not above the line · 1.0
2. Rising panel with the five chapters as portrait cards · 1.0
3. Four chapters: collage + short text, alternating left/right lines · 1.2 each (4.8)
4. One chapter as a pinned year on the slope (season scrub) · 2.4
5. Offer: tastings and visits with price, duration, booking · 1.2
6. Ending: footer returns to the land at dusk · 1.2

**K · Physiotherapy / fitness studio (body as variable)** · ≈ 10.2 screens · pinned 24 %
1. Poster: movement as a scene (a line tracing the range of motion over the photo), "Probetraining buchen" · 1.0
2. Tension: from pain to movement, pinned, 3 beats · 2.4
3. Breath: one sentence · 0.6
4. Offer: courses as a timetable grid, real times · 1.6
5. People: therapists with qualifications · 1.4
6. Proof: memberships, cooperations, named reviews · 1.0
7. Ending: address, parking, hours, booking · 1.2; footer · 1.0

### 4.5 Architecture checks the art director runs

- Page length 10–16 screens at 1440.
- Hero: a scene ≥ L1, one line, one sentence, one action; no italic/second-family/second-weight
  word in it (owner's rule); any label above it carries information, any coloured line a second thought.
- Offer reachable in ≤ 4 screens of scroll *or* a docked action from the first screen.
- Main action appears at least three times: hero, dock, ending.
- No beat repeats its section family directly (e.g. two "image left, text right").
- Pinned + horizontal ≤ 35 % of page length; no pinned scene > 300 vh (> 180 vh on phones).
- A label directly above a heading (the hero included) only where it carries information, never on every section.
- The last screen before the footer is the invitation, not a FAQ.
- Impressum, Datenschutz and 404 are designed in the site's world; consent has equal choices (§9).

---

## 5. Navigation and orientation

### 5.1 The quiet nav

**What it is.** A header that recedes: small type, few items, transparent ground, no box.

**When it fits.** Every one-pager. A one-pager needs ≤ 5 anchors; more means the page should be split.

**How to build it.** Height 64–90 px at 1440, 54–64 px at 390. Items 13–15 px, weight 400–500, letter-spacing 0 to
+0.02 em. Logo 20–28 px tall. Hide on scroll down after 200 px, reveal on scroll up (translateY(−100 %) 0.45 s
`var(--ease-curtain)`, 05 §0), but keep the action pill visible (§5.2).

**Measured references.** Header heights: Mùn 29 px (just a line of tiny caps), Gini Vini 69 px with 4 items, Praxel
81 px / 7 items, Daylight 84 px / 8 items, Bernice 100 px / 12 items (shop), Casa Momo 110 px / 5 items (at 390: 54 px,
"Menu" + logo), Rendezvous 126 px / 21 items in an overlay, Richard George 128 px. All transparent.

**Slop vs. crafted.** Slop: a white sticky bar with shadow, logo left, six links centred, two buttons right. Crafted:
three or four tiny words in a corner, the logo in the other, one action that is clearly the most important thing.

### 5.2 Single pill action and the dock

**What it is.** One persistent action, docked to a corner. The pill can live in the header (top-right) or as a dock
(bottom-right on desktop, full-width bottom on phones).

**When it fits.** Any business that converts through one action (reserve, book, call, order).

**How to build it.** Pill: 40–48 px tall, padding 0 20 px, the only accent-coloured element in the chrome. Dock:
`position:fixed; right:var(--margin); bottom:var(--s-5)`; on phones `inset-inline:12px; bottom:max(12px, env(safe-area-inset-bottom))`,
height 52–56 px. Hide while the ending section with the same action is in view (avoid two identical buttons).

```js
const dock=document.querySelector('.dock'),end=document.querySelector('#visit');
new IntersectionObserver(([e])=>dock.classList.toggle('is-hidden',e.isIntersecting),{threshold:.25}).observe(end);
```

**Measured references.** Zimmerl (03.12.2026): copper dock with two actions + menu, bottom-right at 1440, full-width
at 390. Casa Momo: a booking chip in the header, the only cream-on-dark element. Daylight: an orange order pill in
the nav plus a dismissible newsletter card bottom-right. Rendezvous: a booking chip bottom-right on every screen.

**Slop vs. crafted.** Slop: a contact button in the header *and* a floating chat bubble *and* a cookie bar over the
dock. Crafted: one pill, one place, one colour, and it gets out of the way at the ending (and of the consent
banner, §9.4).

### 5.3 Chapter markers

**What it is.** Numbers or names that tell the reader which chapter they are in: "02 — Die Backstube".

**When it fits.** Pages ≥ 10 screens, or any page with a pinned scene.

**How to build it.** 11–13 px uppercase or mono with +0.06 to +0.12 em tracking. **Not above every heading:** a
label directly above a heading (the hero included) only where it carries information, never as a reflex (08 S34).
Often the chapter number works better where it carries orientation instead: a sticky marker in a corner that updates, the
nav, a progress line, or beside (not above) a data block such as opening hours:

```js
const label=document.querySelector('.chapter-now');
const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting)label.textContent=e.target.dataset.chapter}),
  {rootMargin:'-45% 0px -50% 0px'});
document.querySelectorAll('[data-chapter]').forEach(s=>io.observe(s));
```

**Measured references.** Gini Vini: 002–006 numbered portrait cards and an index strip on the hero (documented,
not a recipe for the hero). Casa Momo: small
numbered chips (1, 2, 3) in the philosophy tiles and in the footer columns. Mùn: an index list of chapter names in
capitals on hairlines.

**Slop vs. crafted.** Slop: "01 / 02 / 03" on cards that are not chapters. Crafted: numbers that map to real chapters
and are reused by the nav, the sticky marker and the footer.

### 5.4 Progress indicators

**What it is.** A visible measure of how far the reader is: a line, a dot on a thread, a counter, a changing object.

**When it fits.** Pages with pinned scenes; it is the "you are not stuck" signal.

**How to build it.** A 1–2 px line, about 30 vh tall, at the margin, with a dot that moves; or a scroll-driven CSS
animation where supported:

```css
.progress{position:fixed;left:calc(var(--margin)/2);top:35vh;height:30vh;width:1px;background:color-mix(in oklab,var(--ink) 25%,transparent)}
.progress::after{content:"";position:absolute;left:-3px;width:7px;height:7px;border-radius:50%;background:var(--accent);
  animation:prog linear both;animation-timeline:scroll(root)}
@keyframes prog{from{top:0}to{top:100%}}
@supports not (animation-timeline:scroll()){.progress{display:none}}
```

**Measured references.** Zimmerl (03.12.2026): a thin vertical line with copper dots along the left third, matching
the dot in the hero. Praxel (03.12.2026): the red thread is a progress line that also draws figures.

**Slop vs. crafted.** Slop: a 4 px gradient bar across the top. Crafted: a line that belongs to the concept (a thread,
a horizon, a rising sun) and is quiet enough to forget.

---

## 6. Footers as endings

**What it is.** The footer closes the story: it repeats the action, carries every practical fact, and is designed as a
last scene.

**When it fits.** Always. Measured footer heights: Mùn 566 px, Bernice 687, Praxel 949, Casa Momo 931, Daylight
1,004, Richard George 1,276 — i.e. **0.6–1.4 screens, median ≈ 1 screen**. A 200 px footer row is the slop default.

**How to build it.**
- Top part: 3–4 columns of real data (address with route link, hours, phone as `tel:`, e-mail, socials) in 14–16 px.
- Middle: the action once more, or the invitation line.
- Bottom: the name at full width — the wordmark sized to fill the container minus margins — plus Impressum,
  Datenschutz and "Cookie-Einstellungen" links in 12–13 px (the last one reopens consent, §9.4); each leads to a
  designed subpage (§9).
- Ground: a brand colour that has not been used as a full-section ground yet (Bernice teal, Casa Momo terracotta,
  Richard George green).
- Optional: return to the hero motif (Mùn's moon sets; Daylight's day ends).

Fit-to-width wordmark with container units:

```css
.footer__mark{container-type:inline-size;padding-inline:var(--margin)}
.footer__mark span{display:block;font-size:21cqi;line-height:.8;letter-spacing:-.04em;white-space:nowrap}
/* 21cqi fits ~6–7 heavy capitals; tune once per wordmark, verify at 390 and 1440 */
```
Cropping it (Casa Momo cuts the name at both edges on mobile) is a valid choice; the brand must still be legible
from the remaining letters.

**Slop vs. crafted.** Slop: grey footer, four columns of "Company / Resources / Legal", social icons, © line. Crafted:
a full-screen ending in brand colour, the name as a monument, every contact fact a tap away, no dead links.

---

## 7. Mobile composition — re-compose, do not stack

**What it is.** Designing the 390 px page as its own layout: new crops, new order of one or two elements, new type
scale, the action docked at the thumb.

**When it fits.** Always; most visitors of a local business arrive on a phone.

**How to build it.**
- **Ratios measured** (desktop → 390): display type × 0.38–0.64 (Bernice 173 → 66 px; Zimmerl 47 → 30; Casa Momo
  72 → 36 section titles); section padding × 0.375 (Casa Momo 256 → 96); outer margin 12–16 px (Casa Momo 12,
  Bernice 16, Escape 20 via 6 col / 15 px). Page length in screens: Bernice 8.7 → 12, Casa Momo 21.5 → 18 (pinned
  scene shortened), Zimmerl 7.2 → 6.2, Escape 8.6 → 5.9.
- **Re-crop, don't shrink:** landscape hero images get a separate portrait crop via `<picture>` with a `media`
  source; the subject moves to the upper 60 % so the type has the lower part.
- **Re-order one thing:** proof that sat lower on desktop can move up — Zimmerl puts its award row directly under the
  hero name on phones.
- **Rows become strips:** 3–5 cards become a horizontal scroll-snap strip with 80–86 % card width so the next card
  peeks.
- **Pinned scenes get shorter:** each beat 0.5–0.7 screen at 390, each scene ≤ 180 vh; Casa Momo's 5-screen desktop
  scene leaves long, nearly empty dark screens on a phone — cut beats instead.
- **Hero line ≥ 42 px** at 390, broken by hand; the lead stays one sentence.
- **Dock full width** at the bottom, 52–56 px, safe-area aware.
- **Dense lists stay dense** but not endless: Bernice's shop grid becomes one column 3,734 px long (4.4 screens) at
  390 — two columns with smaller images, or "show 6 + more", would halve that.

```css
@media (max-width:599px){
  .pair{grid-template-areas:"img" "text";}           /* desktop: "text img" */
  .pair__img{aspect-ratio:4/5;margin-inline:calc(var(--margin)*-1)}  /* bleed on mobile */
  .strip{display:grid;grid-auto-flow:column;grid-auto-columns:84%;gap:12px;overflow-x:auto;
         scroll-snap-type:x mandatory;padding-inline:var(--margin);scroll-padding-inline:var(--margin)}
  .strip>*{scroll-snap-align:start}
  .collage .c-small{display:none}                     /* drop the least important layer, keep two depths */
}
```

**Measured references.** Casa Momo at 390 (03.12.2026): name split kept (top-left and bottom-right), header reduced to
logo + "Menu" chip, rooms single column with full-width photos and fact chips, footer wordmark deliberately cropped.
Zimmerl at 390 (03.12.2026; the tool captured only the first ~2 screens): hero half-height, award logos moved under
the name, full-width copper dock. Bernice at 390: arch-topped product cards replace the desktop rectangles.

**Slop vs. crafted.** Slop: the desktop page squeezed into one column, hero headline wrapping into 6 lines, cards stacked
into a 5-screen list, the action somewhere at the bottom. Crafted: a portrait crop, a headline re-broken by hand
(`<br class="m">` or `text-wrap:balance`), strips instead of stacks, the dock under the thumb, one surprise kept.

---

## 8. A review sheet for space and architecture

Score each 0–2 before shipping; anything at 0 is a blocker.

| Check | 0 | 2 |
|---|---|---|
| Spacing scale | arbitrary values | every value is a token; ≥ 3 section moods |
| Asymmetry | everything centred | 2–3 hanging lines, headline and body on different lines |
| Section variety | heights within ±20 % | tallest ÷ shortest ≥ 4; no family twice in a row |
| Page length | < 9 or > 18 screens | 10–16 screens at 1440 |
| Hero | reflex eyebrow + headline with an italic word + subline + 2 buttons over a photo | scene ≥ L1, one line in one voice (≥ 96 / 42 px), one sentence, one action |
| Collage | equal cards in rows | scale ≥ 3:1, corner overlaps, shared edge |
| Hand-overs | white gaps between boxes | one designed hand-over per boundary, no type used 3× in a row |
| Pinned scenes | > 300 vh each or pinned + horizontal > 35 % | ≤ 300 vh (≤ 180 vh phone), visible variable, progress shown |
| Action | hidden or duplicated everywhere | header pill or dock + ending, hides at the ending |
| Footer | 200 px link farm | ≈ 1 screen, real data, name as monument |
| Mobile | squeezed desktop | re-cropped, re-ordered, strips, dock, shorter scenes |
| Subpages and consent | default legal text pages, 404 from the host, consent with a grey "reject" | Impressum/Datenschutz/404 in the world, consent with equal choices and no pre-ticked boxes |

---

## 9. Designed subpages and consent

Every German one-pager has at least two more pages — Impressum and Datenschutzerklärung — and every site has a 404.
Most visitors see them rarely, but the ones who do are deciding something: a new customer checking who is behind
the business, a journalist, a competitor's lawyer looking for a reason to send a warning letter. Default text pages
in a system font tell all of them that the world on the homepage was a costume. This section covers the **design**;
the legal content (§ 5 DDG for the Impressum, Art. 13 GDPR for the privacy notice, § 25 TDDDG for consent) is the writer's
and is checked in `LEGAL-DE.md`, never improvised from this chapter.

### 9.1 Subpages are part of the world

**What it is.** Each subpage uses the same paper, ink, type, nav, dock and footer as the homepage, plus a quiet echo
of the signature (the thread lying still, the oven light dimmed, the poster frame of the hero scene at low contrast).
The echo is a still or a very slow L0 layer: the reading pages need calm, not a second hero.

**When it fits.** Always: Impressum, Datenschutz, a thank-you page after a form, a menu or price page, room or
treatment detail pages, a job ad. When a one-pager needs more than 5 anchors (§5.1), split it into real pages that
share this skeleton and use the page transitions of 06.

**How to build it.**
- **Opening:** 40–55 vh, not 100 svh. The page title in section display (≥ 72 px at 1440, ≥ 36 px at 390), one
  face, one weight, one style. Below it one line of orientation: "Stand: 03.12.2026" for legal
  pages, the next step for a thank-you page.
- **Reading column:** body 17–18 px, line length 30–42 em on a hanging line (§2.2), h2 in the text face at
  24–32 px, numbered paragraphs where the law text is numbered. Long privacy notices get a table of contents:
  sticky in the left columns on desktop, a collapsible list at the top on phones.
- **Tables** for data (processors, storage periods, cookie list) on hairlines, not boxed cards.
- **Contact data as links:** `tel:`, `mailto:`, address with a route link — the Impressum is also the most
  reliable contact page of the site.
- **Print:** a print stylesheet that drops the nav, dock and echo; some visitors print legal pages.
- **No trackers, no embeds, no consent banner trigger on legal pages** (studio rule): they must load fast and must
  be readable without accepting anything.
- **Thank-you page:** says what happens next and when ("Wir melden uns bis morgen 12 Uhr"), repeats what was sent,
  offers the phone number, and returns to the world with one image. It is a real page with its own URL, so a
  reload does not resubmit the form.

```css
.legal{display:grid;grid-template-columns:repeat(12,minmax(0,1fr));column-gap:var(--gap);padding-inline:var(--margin)}
.legal__open{grid-column:1/-1;min-height:45vh;display:grid;align-content:end;padding-block:var(--pad-tight)}
.legal__toc{grid-column:1/4;position:sticky;top:96px;align-self:start;font-size:14px;line-height:1.5}
.legal__text{grid-column:5/12;max-width:40em;font-size:clamp(17px,1.2vw,18px);line-height:1.55}
.legal__text h2{font:600 clamp(22px,2vw,30px)/1.15 var(--f-text);margin:var(--s-8) 0 var(--s-4)}
.legal__echo{position:fixed;inset:auto 0 0 auto;width:38vw;opacity:.18;pointer-events:none;z-index:-1}
@media (max-width:1023px){.legal__toc,.legal__text{grid-column:1/-1}.legal__toc{position:static}}
@media print{.nav,.dock,.legal__echo,.consent{display:none}.legal__text{grid-column:1/-1;font-size:11pt}}
```

**Slop vs. crafted.** Slop: a generator's legal text pasted into a white page with the theme's default H1, no nav
back, the cookie banner covering half of it. Crafted: the Impressum looks like a page from the same printed menu,
loads instantly, and the phone number is one tap.

### 9.2 The 404 page

**What it is.** The page for a wrong or old link, designed as a small scene of the world with a way back.

**How to build it.**
- The server answers with a real **404 status** (not a 200 page that says "not found"; check with
  `curl -I https://domain/xyz`).
- One line in the brand's voice that admits the miss plainly (no jokes at the visitor's expense), one sentence, and
  three ways back: home, the main action (book, order, call), contact.
- The signature object in a "lost" state: the thread hanging loose, an empty bucket, a single crumb on the board, the
  pencil line ending short. A still image or a slow L0 loop is enough.
- Same nav and footer; no search box unless the site has more than ~30 pages.
- Old URLs from a previous site (menu PDF, old service pages) get 301 redirects to their new place before launch;
  the 404 is for the rest.

**Slop vs. crafted.** Slop: the host's default 404 or a cartoon astronaut. Crafted: a page you would screenshot,
which still gets you to the booking in one tap.

### 9.3 Error, maintenance and empty states

Form errors, a sold-out day, a closed holiday week and a maintenance window are moments of the same world: paper,
ink and type stay; the message says what happened, what to do, and by when it will be fixed. Errors sit next to
the field, in words, with an icon and ink-coloured text — never red alone (02 §0.6).

### 9.4 Cookie consent without dark patterns

**First choice: no banner.** A banner is only needed when the site stores or reads non-essential information on
the device or loads third parties that do (§ 25 TDDDG, to be confirmed per site in `LEGAL-DE.md`). Self-hosted
fonts, no third-party trackers, cookieless server-side statistics, and maps or videos as click-to-load posters
make most small-business sites banner-free. That is the best consent design there is, and it protects the poster
hero.

**When a banner is needed, design it as part of the world, with equal choices.**

| Rule | Numbers / build |
|---|---|
| Reject is as easy as accept | "Alle ablehnen" and "Alle akzeptieren" on the **first** layer, same size, same weight, same style (both outlined or both filled in ink); "Auswahl" as a third, equal-weight choice. German data-protection guidance expects reject on the first layer (verify the current version in `LEGAL-DE.md`) |
| No colour nudge | the accent is on neither button, or on both; never a grey, low-contrast "reject" (≥ 4.5 : 1 for both labels) |
| Nothing pre-ticked | categories off by default; "necessary" shown as fixed with a one-line explanation |
| Plain words | ≤ 60 words on the first layer: what, which providers, how to change it later; no "best experience" phrasing |
| No wall, no cover | non-modal card bottom-left, ≤ 420 px wide on desktop; bottom sheet ≤ 40 % of the height on phones; never over the hero line or the action; the dock moves up while it is open |
| Withdrawal | "Cookie-Einstellungen" in the footer reopens the same panel; withdrawing is one click |
| Memory | store the choice (necessary storage); do not ask again on every page; ask again only when purposes change or after a stated period (6–12 months, studio rule) |
| Accessible | keyboard reachable, visible focus, `role="region"` with a label (not a focus trap), Escape closes without consenting, readable at 200 % zoom |
| Embeds | map and video as click-to-load posters drawn in the world (a line map, a graded poster frame) with one sentence on which provider loads |

**Never** (the dark patterns named in the EDPB guidelines on deceptive design patterns, 2022/2023, and in consumer
protection practice): reject hidden in a second layer, confirm-shaming copy, pre-ticked "legitimate interest"
toggles, scrolling or closing counted as consent, a cross that means accept, a countdown, the site blurred until
the visitor accepts, a cookie emoji.

```html
<aside class="consent" role="region" aria-label="Cookie-Einstellungen" hidden>
  <p>Wir laden eine Karte und Statistik nur, wenn Sie zustimmen. Sie können das jederzeit im Fußbereich ändern.
     <a href="/datenschutz#cookies">Details</a></p>
  <div class="consent__choices">
    <button type="button" data-consent="none">Alle ablehnen</button>
    <button type="button" data-consent="choose">Auswahl</button>
    <button type="button" data-consent="all">Alle akzeptieren</button>
  </div>
</aside>
```
```css
.consent{position:fixed;left:var(--margin);bottom:var(--s-5);max-width:420px;z-index:60;padding:var(--s-5);
  background:var(--paper);color:var(--ink);border:1px solid var(--line);font-size:15px;line-height:1.45}
.consent__choices{display:grid;grid-template-columns:repeat(3,1fr);gap:var(--s-2);margin-top:var(--s-4)}
.consent button{min-height:44px;font:600 14px/1 var(--f-text);background:transparent;color:var(--ink);
  border:1.5px solid var(--ink);border-radius:999px}          /* identical for all three choices */
@media (max-width:599px){.consent{inset:auto 0 0 0;max-width:none;max-height:40svh;overflow:auto}
  .consent__choices{grid-template-columns:1fr}}
```
```js
// Third-party scripts wait as type="text/plain" data-needs="stats" and run only after consent.
const KEY='consent-v1', box=document.querySelector('.consent');
const run=cats=>document.querySelectorAll('script[type="text/plain"][data-needs]').forEach(s=>{
  if(!cats.includes(s.dataset.needs))return; const n=document.createElement('script');
  [...s.attributes].forEach(a=>a.name!=='type'&&n.setAttribute(a.name,a.value)); n.text=s.text; s.replaceWith(n)});
const save=cats=>{try{localStorage.setItem(KEY,JSON.stringify({cats,at:Date.now()}))}catch{} box.hidden=true; run(cats)};
let saved=null; try{saved=JSON.parse(localStorage.getItem(KEY))}catch{}
if(saved) run(saved.cats); else box.hidden=false;
box.addEventListener('click',e=>{const c=e.target.dataset.consent; if(!c)return;
  if(c==='none')save([]); else if(c==='all')save(['stats','maps']); else openChooser(save);}); // openChooser: same panel, unticked boxes
document.querySelector('[href="#cookie-einstellungen"]')?.addEventListener('click',e=>{e.preventDefault();box.hidden=false});
```

**Measured references.** Gini Vini (03.12.2026): a consent banner stayed open over the homepage for the whole
measuring run; Escape Coffee and Richard George: a discount or newsletter pop-up covered most screenshots after the
hero. Each of them hid the poster the designers built — the measured case for "no cover".

**Slop vs. crafted.** Slop: a full-width black bar with a bright "Accept all" and a grey text link "settings", over
the hero, on every page load. Crafted: no banner at all because nothing needs consent — or a small paper card in
the house type, two equal answers and a third for choices, that never covers the line or the action.

### 9.5 Subpage checks the art director runs

- Impressum and Datenschutz reachable from every page's footer in one click, designed in the world, readable
  without consent, with a "Stand" date.
- 404 returns status 404, shows the signature object, and links to home, the main action and contact.
- Thank-you page has its own URL, says what happens next and by when.
- Consent: none needed, or equal first-layer choices, nothing pre-ticked, no colour nudge, never over the hero line
  or the action, withdrawable from the footer.
- Forms and states: errors in words beside the field, not by red alone.

---

## Sites measured for this chapter (all 03.12.2026, headless Chrome)

| Site | Viewport | Page height | Notes |
|---|---|---|---|
| Bernice Bakery (bernicebakery.com) | 1440 · 390 | 7,806 · 10,101 px | complete |
| Casa Momo (casamomo.at) | 1440 · 390 | 19,327 · 15,158 px | complete |
| Restaurant Zimmerl (restaurantzimmerl.at) | 1440 · 390 | 6,468 · 5,193 px | one wrapper div, block heights read from screenshots; mobile captured only the top |
| Rendezvous Barbers (myrendezvous.ca) | 1440 | 11,001 px | complete |
| Richard George Tailoring (richardgeorge.uk) | 1440 | 7,473 px | newsletter pop-up covered lower half of shots |
| Escape Coffee (escape.cafe) | 1440 · 390 | 7,703 · 5,011 px | discount pop-up covered shots after the hero |
| Mùn Rooftop (munrooftoprome.com) | 1440 | 9,532 px | one wrapper div; sequence from screenshots |
| Gini Vini (ginivini.com) | 1440 | 905 px | homepage is one screen; cookie banner not dismissed |
| Daylight (daylightcomputer.com) | 1440 | 18,884 px | pinned sections overlap in the probe; heights approximate |
| Praxel (praxel-deutschland.de) | 1440 | 19,811 px | house reference |
| Lusion (lusion.co) | 1440 | 900 px (canvas scroller) | grid only: 12 c / 28.8 px, insets 64 / 70 px |
| Oura (ouraring.com) | 1440 | 7,090 px | commerce grid: 28 tracks |

Measured 03.12.2026; raw data and screens archived internally (not part of the handbook).
