# Chapter 2 — Colour, light and imagery

> A practitioner's manual for the art director, the builder and the writer (words that sit on colour).
> It goes deeper than CRAFT-FLOOR §1, PRINCIPLES P16–P19 and SLOP A1/A8 and does not repeat them. House constants
> (09 §0.1) win where this chapter once said otherwise: accent ≤ 4 % outside one flood,
> ground hand-overs per 06 §3.1, motion tokens from 05 §0.
> Every number marked "measured" comes from a headless-Chrome run on 03.12.2026 (1440 × 900, some at
> 390 × 844): DOM colours by painted area, plus a pixel palette (median-cut, 8 colours) of all scroll
> screenshots, converted to OKLCH. Contrast values were computed by us (WCAG 2.x ratio; APCA-W3 0.0.98G
> formula, own implementation, printed in §5 — treat Lc as ±2). Nothing here is copied from the sites; the techniques are
> described in our own words and the code is ours.
> For the evidence behind colour meaning (cited studies, conventions) and 15 palettes from small-business sites, see [13-colour-psychology.md](13-colour-psychology.md).

---

## Quick reference

| Decision | Default that is almost always right | Measured anchor |
|---|---|---|
| Ground ("paper") | OKLCH L 0.94–0.975, C 0.006–0.025, hue of the business's main material — never `#fff` | 9 of 10 measured light grounds have C 0.002–0.023, hue 50–110 |
| Text ("ink") | L 0.18–0.27, C 0.01–0.04, hue of the darkest material — never `#000` | Daylight `#18190F`, Lando `#282C20`, Oryzo `#201916`, Praxel `#0C0B0A` |
| Brand frame | 1 paper + 1 ink + 1 deep ground + 1 accent; content supplies all other hues | Richard George, Lando, Daylight, Praxel all fit this |
| Accent budget | ≤ 4 % of seen pixels outside exactly one flood (a full-colour section or the footer); the flood is counted separately. Never a word of the hero headline | Lando 3.7 %, Richard George 0.2 %, Daylight 9.9 % incl. one amber flood section |
| Contrast floor | body WCAG ≥ 7 : 1 and APCA Lc ≥ 75; secondary ≥ 4.5 : 1 / Lc ≥ 60; large display ≥ 3 : 1 / Lc ≥ 45 | all measured ink/paper pairs: 12.9–17.1 : 1 |
| Scroll pacing | 3–5 ground changes per page, darkest point at 70–90 % of the scroll ("evening"), footer = night | Daylight: L 0.95 → 0.23 at 65 %; Oryzo: one light "window" at 65 % |
| Ground transitions | scrubbed over 40–60 vh with `color-mix(in oklch)` (canonical recipe: 06 §3.1); text flips colour once, when ground L crosses 0.60 | — |
| Grain | only with a concept reason (paper, film, plaster); static (animated only for a film concept); SVG turbulence tile 200–256 px, ≤ 7 % opacity, `multiply` on light / `screen` on dark | not measured (eye only) |
| Photo grade | one look for all: blacks lifted to the ink (L ≈ 0.10–0.16), whites capped at the paper, saturation −10 to −20 %, shadows split toward ink hue | Lando mixes B/W portraits with one saturated object (the lime helmet) |
| Imagery choice | real photo > real-time 3D with real light > illustration; never a gradient standing in for an object; free stock only for materials and places (09 §0.2) | — |
| Colour theory | name the scheme and the leading Itten contrast; check German associations and colour-blind safety (§0) | — |

---

## 0 · Colour theory for art directors

The rest of this chapter is numbers. This section is the vocabulary behind them: the classical theory (Johannes
Itten, *Kunst der Farbe*, 1961, building on Goethe, Chevreul and Hölzel) translated into decisions a web art
director makes. Treat every scheme here as a **decision tool** — a way to say why a palette works or which colour
to cut — never as a generator. The palette still comes from the business's materials (§1); theory tells you what
you found and how to dose it.

Hex values in this section are computed from the OKLCH values given (own script, §5). Where a statement is studio
judgement rather than physics or measurement, it says "(studio rule)".

### 0.1 Why an art director still needs Itten

Generated sites fail colour in predictable ways: every hue at the same loudness, no light-dark structure, an accent
spread over everything, red and green carrying meaning side by side. Each failure is one of Itten's contrasts used
badly or not at all. Naming the contrast turns "it feels flat" into a fix ("there is no light-dark contrast on this
screen; drop the cards to the deep ground").

Rule of use: **every page is built on one or two leading contrasts**, and the others are kept quiet. A page that
uses all seven at full strength is a fairground.

### 0.2 Itten's seven contrasts, with web examples

**1 · Contrast of hue (Farbe-an-sich-Kontrast).** Pure hues side by side, at full chroma: yellow, red, blue. The
loudest and most naive contrast; it is the language of children's books, festivals and flags.
*Web:* a kids' event, an ice-cream parlour, a summer festival, where three accent-strength colours each own a
category (`oklch(0.85 0.15 95)` `#EDCC48`, `oklch(0.58 0.21 28)` `#DB2D27`, `oklch(0.45 0.16 275)` `#3F46AC`).
*Trap:* for every other small business it reads as "no decision made". Weaken it by separating the hues with
large areas of paper or ink (black or white outlines were Itten's own remedy).

**2 · Light-dark contrast (Hell-Dunkel-Kontrast).** Value alone. The strongest structural contrast and the one the
eye reads first (§4). *Web:* ink on paper; a deep section after three light ones; a photo whose darkest 10 % meet
the ink. Every page needs it; most crafted pages *lead* with it and let hue do little. *Trap:* mid-grey text on a
mid-dark ground, the generated dark mode (L 0.5 on L 0.3).

**3 · Cold-warm contrast (Kalt-Warm-Kontrast).** Warm hues (yellow-orange-red, OKLCH h ≈ 30–100) against cool ones
(blue-green-blue-violet, h ≈ 180–280), ideally at similar lightness so only temperature differs. Warm reads as
near, cool as far (atmospheric perspective). *Web:* the hotel palette in §17.5 (cool paper h 230, warm on-deep and
brass accent: cold lake, warm room); a bakery whose night section is blue-black so the oven glow reads hotter.
*Trap:* equal areas of warm and cool, which split the page into two brands. One temperature leads; the other is
≤ 10–15 % of the area (studio rule).

**4 · Complementary contrast (Komplementärkontrast).** Two hues that mix to neutral and make each other look more
intense when adjacent. *Web:* a cobalt accent on blush plaster (§17.6, h 265 vs h 40); a rust accent on a teal-grey
ground. The most efficient way to make a 2–4 % accent findable. *Trap:* complementary pairs at equal lightness and
high chroma vibrate along their shared edge (red text on green is the classic). Separate them in L by ≥ 0.25 or
keep one of the two at low chroma (studio rule).

**5 · Simultaneous contrast (Simultankontrast).** The eye produces the complement of a colour by itself and paints
it onto neighbouring areas, mostly onto neutrals. See §0.3 — it is the contrast that breaks token systems.

**6 · Contrast of saturation (Qualitätskontrast).** A saturated colour against dull versions of itself or of its
neighbours. *Web:* the core of graded imagery — photos desaturated −10 to −20 % so the one product or the accent
keeps its full chroma (§12; Lando's B/W archive photos and the single lime helmet, documented in §11). Also the
safest way to get emphasis in a calm trade: an entire palette at C ≤ 0.04 with one element at C 0.15.
*Trap:* desaturating the product itself (food in particular must keep its colour).

**7 · Contrast of extension (Quantitätskontrast).** Colours have different visual weight, so harmony needs different
areas. Itten took Goethe's light values (yellow 9, orange 8, red 6, green 6, blue 4, violet 3) and inverted them into
balanced areas: yellow : violet = 1 : 3, orange : blue = 1 : 2, red : green = 1 : 1. *Web:* this is the theory behind
the accent budget. A balanced page would give the accent its "harmonious" share; a crafted page deliberately
**breaks** the balance (accent ≤ 4 %, §3), which Itten describes as the expressive use of extension: the small
area becomes the focus. Consequence: a light, heavy accent (yellow, lime, amber) needs even less area than a dark one
(cobalt, wine) to hold the same attention (studio rule built on Itten's ratios).

| Contrast | Leads well for | Keep quiet for | Check |
|---|---|---|---|
| Hue | festival, kids, ice cream | everyone else | ≤ 3 hues, separated by paper/ink |
| Light-dark | every page (structure) | — | squint test (§4), 2–3 value masses |
| Cold-warm | hotel, restaurant, bakery night | practice, law | one temperature ≥ 85 % of area |
| Complementary | salon, florist, any small accent | — | ΔL ≥ 0.25 between the pair |
| Simultaneous | (never a goal) | all | tokens tested on their real ground |
| Saturation | practice, law, tax, carpenter | kids | one element at C ≥ 0.12, rest ≤ 0.05 |
| Extension | accent budget everywhere | — | saturated pixels ≤ 4 % (§3 script) |

### 0.3 Simultaneous and successive contrast in practice

**Simultaneous contrast.** The same grey `oklch(0.60 0 0)` `#808080` looks bluish and darker on warm ochre
`#EDCC48`, warmer and lighter on navy `#0F3778`. Consequences for a token system:
- A neutral **mid** text colour on a warm paper drifts cool to the eye; on a deep green it drifts pink. Give mid a
  trace of the ground's own hue (C 0.02–0.07, §2 step 3), and the drift disappears.
- Grey UI on a coloured ground (form borders, disabled states) never looks grey. Derive it from the ground with
  `color-mix(in oklch, var(--ink) 18%, var(--ground))` instead of picking a neutral.
- A product photo on a saturated flood section takes on the complement of the flood (bread on cobalt looks
  orange-greener). Check product shots on the actual section ground, not in the image editor.
- Judge every swatch **in place**. A palette approved on a white Figma canvas is not approved.

**Successive contrast (afterimage).** After a full-screen flood the eye briefly sees its complement: after an amber
section, the next paper looks bluish for a moment; after a red contact flood, a white footer looks green. Two fixes
(studio rule): put a deep ground between the flood and the paper, or let the first 40–60 vh after the flood scrub
through a paper tinted toward the flood's hue (C +0.01–0.02) before settling (scrub per 06 §3.1).

**Assimilation (Bezold effect).** Thin lines do the opposite of large areas: fine accent hairlines, small dots or
text in a colour pull the ground *toward* that colour. A paper hatched with 1 px red lines looks pink. This is why
the accent hairline under links (§8) is enough to tint a page's personality, and why a dense pattern of accent dots
spends far more of the accent budget than its pixel count suggests (studio rule).

**Helmholtz-Kohlrausch effect.** At equal OKLCH L, saturated colours look brighter than neutrals. A cobalt or red
accent at L 0.55 reads lighter than a grey at L 0.55; WCAG and APCA do not model this, so a saturated accent can
pass a contrast check yet look heavier than the text around it. Lower its weight one step, or its size, rather than
its contrast.

Quick in-place test page (paste into DevTools on the live build):

```js
// Puts every token as a swatch on every ground the page uses. Judge by eye, then by numbers (§5).
const t=['--paper','--ink','--mid','--deep','--on-deep','--accent'], cs=getComputedStyle(document.documentElement);
const box=Object.assign(document.createElement('div'),{style:'position:fixed;inset:auto 0 0 0;z-index:99999;display:grid;grid-template-columns:repeat(6,1fr)'});
for(const g of t)for(const f of t){const d=document.createElement('div');
  d.style.cssText=`background:${cs.getPropertyValue(g)};color:${cs.getPropertyValue(f)};font:600 13px/1 system-ui;padding:10px`;
  d.textContent=`${f} on ${g}`;box.append(d)}
document.body.append(box);  // remove with box.remove()
```

### 0.4 Harmony schemes as decision tools

A scheme describes the hue relationships in a palette. Use it after the material inventory (§1): classify what you
found, then use the scheme to decide what to cut, what to darken and where the accent may sit. All offsets are
OKLCH hue angles. OKLCH's wheel is perceptual, not the painter's RYB wheel: the optical complement of a red at h 28
is a cyan-teal near h 208, not the grass green of the painter's wheel. Use OKLCH +180° when you want the pair to
neutralise and glow; use the painter's pair (red–green, yellow–violet, orange–blue) when you want the familiar,
"traditional" feel (studio rule).

| Scheme | Hues (OKLCH) | What it says | Small-business fit | Typical failure |
|---|---|---|---|---|
| Monochromatic | one hue, L steps, C varied | calm, material, expensive | law, tax, architecture, tailor; Igloo-style ice | no focal point: add a light-dark peak |
| Analogous | 2–3 hues within 30–60° | warm and coherent, "one room" | bakery (h 48–85), café, winery, florist greens | mush: needs one value extreme |
| Complementary | h and h + 180 ± 20 | tension, the accent is findable | salon, shop, any page with one action | 50/50 areas; equal L vibrates |
| Split-complementary | h, h + 150, h + 210 | contrast with less clash | restaurant (wine + two greens), hotel | three equal saturations |
| Triadic | h, h + 120, h + 240 | playful, energetic | kids, festival, ice cream | corporate "Google" look |
| Tetradic / square | four hues 90° apart | rich, hard to control | almost never; a category system on a menu | wallpaper: no leading hue |

**How to use a scheme to decide.**
1. Plot the inventory hues on the wheel (a sketch on paper is enough).
2. Name the scheme they form. If it is "random", one or two samples do not belong to the story: drop or neutralise
   them (lower C to ≤ 0.03 and they become a tinted neutral).
3. Let the scheme set the **leading contrast**: monochromatic and analogous lead with light-dark and saturation;
   complementary and split-complementary lead with the accent.
4. Assign roles: paper and ink take the dominant hue (or its neighbours); the accent takes the complement or one of
   the split points; deep may take the second analogous hue.
5. Check extension (§0.2 no. 7) and budget (§3).

```js
// scheme.mjs — node scheme.mjs 28  → candidate hues for a base hue (OKLCH degrees)
const h = +process.argv[2], w = d => ((h + d) % 360 + 360) % 360;
console.log({ analogous: [w(-30), h, w(30)], complement: w(180),
  split: [w(150), w(210)], triad: [w(120), w(240)], square: [w(90), w(180), w(270)] });
```

### 0.5 Colour associations in Germany

Visitors read colour through what they already know from the street. These are studio observations of the German
market, not survey data; use them to avoid accidental meaning and to decide when to break a code on purpose.

| Colour | What it already means here | Use | Avoid |
|---|---|---|---|
| **Pharmacy green** (green cross) | health, pharmacy, "safe": the European green cross; ISO 7010 green for first aid and escape routes | naturopathy, organic, garden, physio (in a muted green-teal) | a pure green cross or green-white signage look on anything not a pharmacy or first aid. Note: a German *Apotheke* itself is identified by the red Gothic "A" sign, a protected mark of the pharmacists' association |
| **Sale red** (red + yellow, red price tags) | discount, offer, urgency, the discounter flyer | the one "now open" signal, a wax seal, a carpenter's pencil — in small areas and at L ≤ 0.58 | red + yellow together on a premium brand; red price badges; red for errors *and* for the brand |
| **Insurance blue** (mid to navy blue) | banks, insurers, health insurers, public authorities: safe, impersonal | law and tax as navy-black ink (h 255–265, L ≤ 0.25) rather than a blue surface | "trustworthy blue" as the whole brand for a practice or a craftsman: it reads as a call centre |
| **Post / automobile-club yellow** | logistics, roadside help, warning signs | a warm amber accent on dark grounds | yellow + black stripes (construction warning) unless the concept is building |
| **Organic green + kraft** | Bio, farm shop, refill store | when the business really is organic (claims are regulated; writer checks) | for any shop that is not organic: it makes a claim |
| **White + light blue/teal** | clinic, hospital, dental chain | a practice that wants to feel *less* clinical breaks this with linen paper and a warm accent (§17.2) | pure `#fff` with medical blue |
| **Black + gold** | premium, jeweller, also the national flag when red joins | tailor, bar, hotel in small doses | black + red + gold as a palette: it reads as the flag |
| **Brown** | material, bread, wood, leather | as a *material* (crust, oak) with a hue and a story | brown with uniform-like styling or blackletter type: in Germany "braun" also names the far right |
| **Party colours** | black, red, green, yellow, blue, purple/magenta are read politically in combinations | single colours are fine | two-colour combinations that read as a coalition or a party (red-green, black-yellow, "traffic light") for local businesses that must stay neutral |
| **Violet / purple** | church seasons (Advent, Lent), funerals, esoterica | a florist's seasonal accent, a wine bar | as a wellness default (it reads as spa template) |
| **Colour marks** | some single colours are registered trade marks in Germany (a savings-bank red, a telecom magenta, a logistics yellow) | — | building a brand on one pure, famous hue in a related trade; writer checks the DPMA register when a client insists |

### 0.6 Colour-blind-safe accents

Roughly 8 % of men and 0.5 % of women of Northern European descent have a red-green colour vision deficiency
(widely cited figure; protan and deutan types). For a local business that means several customers a day.

Rules for the art director and the builder:
1. **Value before hue.** The accent must differ from its neighbours by lightness, not only by hue: ΔL ≥ 0.25 to the
   ground it sits on (studio rule). A red `oklch(0.55 0.19 28)` `#C93029` next to a green `oklch(0.55 0.14 145)`
   `#308639` has a WCAG ratio of **1.17**: to a deuteranope the two are nearly the same colour.
2. **Never red vs green for meaning.** Open/closed, available/booked, in stock/sold out: add a word, an icon or a
   shape. "Jetzt geöffnet" beside the dot, not the dot alone.
3. **Safe axis: blue ↔ orange/amber.** Hues near h 250–270 against h 50–80 survive protan and deutan vision. If a
   page needs two signal colours (a timetable, a map, a chart), take them from this axis. For charts with more
   categories use the Okabe–Ito palette (Masataka Okabe and Kei Ito, *Color Universal Design*, 2002), re-tuned in
   OKLCH to the brand's lightness.
4. **Links and states without colour alone:** underline links in running text (§8), give focus rings 2 px and an
   offset, mark the current nav item with a weight or a line, not only with the accent.
5. **Test** in Chrome DevTools → Rendering → Emulate vision deficiencies (protanopia, deuteranopia, tritanopia,
   achromatopsia) on every section; the main action must stay the most visible thing in all four. Tritanopia
   (rare) collapses blue-yellow: a yellow accent on a light blue paper fails there.

### 0.7 From theory to tokens, in order

1. Material inventory (§1) → hues on the wheel → name the scheme (§0.4).
2. Pick the **leading contrast** (light-dark is always present; add one: cold-warm, complementary or saturation).
3. Check the German associations (§0.5) for accidental meaning.
4. Build tokens in OKLCH (§2), test them in place (§0.3 snippet) and by numbers (§5).
5. Dose by extension: accent ≤ 4 % outside one flood (§3, §8).
6. Run the colour-vision emulation (§0.6) and the squint test (§4).

Quick tests for each step (same swatch on two grounds, an object-anchored base colour, spacing instead of rules) with their studies: 19 §3; sources in 16 (CF01–CF09).

**Slop vs crafted.** Slop: a "harmonious" five-swatch palette from a generator, all at the same chroma, with red
and green status dots. Crafted: a palette whose scheme you can name in one word, whose leading contrast you can
point to on every screen, and whose accent is still the first thing a colour-blind visitor finds.

---

## R · What we measured (the reference palettes)

Area shares are pixel shares across all scroll screenshots (they include photos and canvases, so they show
what a visitor really sees). L/C/h = OKLCH. "Pacing" = mean OKLab L of each screen, top to bottom.

| Site (measured 03.12.2026) | Main colours with area share | Accent & share of saturated pixels (C > 0.12) | Pacing (mean L per screen) |
|---|---|---|---|
| **Daylight Computer** (Awwwards SOTD) | `#1B1A0E` 21 % · `#FBFAF9` 16 % · `#E8C8AE` 13 % · `#342B1A` 12 % · `#F5F2F0` 12 % · `#755C43` 10 % · `#070704` 7 % | amber `#FCA800`, 9.9 % (incl. one full amber section) | .47 .95 .92 .62 .86 .87 .63 .82 .75 **.23 .26 .28 .28 .33** |
| Daylight, 390 × 844 | `#1B1C0F` 21 % · `#FBF9F8` 17 % · `#523F2A` 15 % · `#686E66` 12 % · `#CC9B52` 10 % | same amber | .43 .96 .53 .72 .82 .82 .76 .42 **.31 .25 .36 .28 .32 .33** |
| **Lando Norris** (Awwwards SOTY 2025) | `#F8F6F0` 24 % · `#262C1E` 20 % · `#131513` 20 % · `#BEC09A` 15 % · `#544D3B` 10 % · `#F2ECE3` 8 % | lime `#CCFC00`, 3.7 % | .86 .39 .38 .68 .76 .84 .53 .23 .28 .52 .91 .81 .57 .47 |
| Lando Norris, 390 × 844 | `#F8F6EF` 20 % · `#141514` 19 % · `#282A1E` 18 % · `#534C3B` 14 % · `#ADAC90` 10 % · lime 4 % | lime | .70 .36 .56 .83 .81 .36 .23 .24 .75 .80 .59 .57 |
| **Oryzo** (Lusion, Awwwards) | `#201916` 20 % · `#1A1714` 15 % · `#683A2F` 14 % · `#857157` 12 % · `#CBC4AD` 12 % · `#3C1C21` 10 % · `#37302A` 10 % | rust `#781800`–`#902400`, 7.2 % | .52 .25 .32 .33 .35 .36 .24 .60 .33 **.82** .27 .43 .28 .16 |
| **Richard George** (tailor, local) | `#F7F3F0` 47 % · `#171B16` 33 % · `#F4F3EF` 9 % · `#847F76` 7 % | tan/copper, 0.2 % | .50 .77 .76 .72 .63 .88 .88 .56 .56 |
| **Praxel** (praxel-deutschland.de) | `#0E0A07` 41 % · `#EEE5DA` 32 % · `#150D0B` 10 % · `#935446` 10 % (red thread blended) | `#FF3D1F`; DOM area ink 59 % / paper 33 % / red 6 % | .22 .17 .17 .17 .17 .18 **.87 .91 .90** .54 .60 .61 .58 .22 |
| **Agrumea Farm** (hero only, scroll is hijacked) | `#FDF3EA` 50 % · `#70242E` 30 % · `#AD8574` 11 % | orange `#E94E1B` (DOM) | .76 .75 .77 |
| **Escape Coffee** (DOM; 8 of 9 shots covered by a newsletter popup) | DOM: `#F5F4F2` ≈ 85 % · `#1E1E1E` 4 % · `#EBE9E6` 1 % | yellow `#F1C903` 0.1 % DOM area | .62 .82 .46 … (popup) |
| **MUN Rooftop** (DOM only; consent layer blocked screenshots) | DOM: sage `#92ABA0` 51 % · navy `#222944` 39 % · cream `#F2F0DD` 10 % | none (two-colour + cream) | — |
| **Lusion** (hero) | `#EFF1FD` 32 % · `#050835` 31 % · `#191E3D` 22 % · `#8E8F98` 7 % | electric blue `#0016EC` (DOM) | .49 .51 .63 |
| **Igloo Inc** (canvas only) | 8 blue-greys, hue 259–268, all C ≤ 0.028, L 0.43–0.85 | none — monochrome ice | .64 .65 .64 |
| **Ponpon Mania** (loader) | `#7F7CFD` 95 % | the whole loader is the flood | .65 |

Not verifiable headless for colour on 03.12.2026: Bernice Bakery (the colour run timed out twice; chapter 04's
later layout run did load it, so its palette needs one re-run before it is quoted), Immersive Garden beyond the hero
(neutral `#E8E8E8` ground, `#030303` ink — and the default link blue `#0000EE` used on purpose).

**What the numbers say, in one paragraph.** No measured site uses pure white or pure black as its main ground.
Light grounds sit at L 0.95–0.99 with a slight warm cast (hue 50–110); dark grounds sit at L 0.13–0.29 and are
coloured (olive, brown, green, navy). The accent is tiny (0.2–3.7 % of what you see) except where one section is
deliberately flooded with it. Imagery is graded into the frame: Lando's photos run olive-grey and B/W so the lime
helmet is the only saturated object; Oryzo keeps every photo in brown/rust; Daylight's photos are all late,
low, warm sun. The page's lightness tells a story (Daylight literally goes from day to night).

---

## 1 · The palette comes from the business, not from a palette site

**What it is.** A "material inventory": the 5–8 physical things a customer sees, touches or smells at this
business, sampled for colour, plus the place and the time of day the business is at its best.

**When it fits.** Always. The only exception is a brand that already has a mandated colour system — then this
method chooses the paper, ink and grade around it.

**How to build it.**
1. Write the inventory in CONCEPT.md, three columns: *material* (crust, flour, oven brick, linen, enamel tray),
   *place* (street stone, window frame, neighbourhood light), *time* (5 a.m. oven light, Saturday noon, 7 p.m.).
2. Sample each from the client's own photos (or honest reference photos): average a 9 × 9 px patch in a
   well-exposed mid-tone, not a highlight. Write the OKLCH value next to it (see §2 for the conversion).
3. Sort the samples by L. The lightest believable surface becomes **paper**, the darkest becomes **ink** and
   **deep**, the one vivid thing becomes the **accent** (ember, safety orange, a flower, a wax seal). Everything in
   between becomes **mid** tones for secondary text, lines and image backgrounds.
4. Choose the **time of day** that is the business's best hour; it sets temperature (§4) and the pacing (§7).
5. Write one sentence per token that says where it came from ("paper = stone-ground spelt flour, hue 85").
   If you cannot write the sentence, the colour is arbitrary — change it.

**Measured references.** Lando Norris (measured 03.12.2026): the accent lime `#CCFC00` is the helmet's own
colour, and the dark olive `#262C1E` / `#282C20` sits in the same hue family (h ≈ 115–127). MUN Rooftop
(measured 03.12.2026, DOM): sage `#92ABA0` and navy `#222944` read as evening sky over Roman stone. Agrumea
(measured 03.12.2026): oxblood `#70242E` and blood-orange `#E94E1B` are the produce itself.

**Slop vs crafted.** Slop: "trustworthy blue + friendly orange" for a doctor, "warm brown" for every bakery,
a palette from a generator with five equally loud swatches. Crafted: a dentist whose ground is the warm grey of
the practice's terrazzo floor and whose accent is the one coral chair in the waiting room — and the copy can say so.

---

## 2 · Building the palette in OKLCH (exact steps)

**What it is.** OKLCH = Lightness (0–1, perceptual), Chroma (0–~0.37, colourfulness), hue (0–360°). Equal steps
in L look equal to the eye, which HSL never did. All modern browsers parse `oklch()` (Chrome 111+, Safari 15.4+,
Firefox 113+).

**When it fits.** Every palette, every ramp, every hover state. Use hex only as the fallback line in CSS.

**How to build it.**

1. **Paper.** L 0.94–0.975 · C 0.006–0.025 · hue = main material. Above C 0.03 the paper reads as "coloured
   page", which is a concept, not a default.
2. **Ink.** L 0.18–0.27 · C 0.01–0.04 · hue = darkest material (or the paper hue rotated ±10–30° toward
   cooler for depth). Check ink/paper ≥ 12 : 1.
3. **Mid (secondary text, captions, rules).** L 0.45–0.56 at C ≤ 0.07. The ceiling L ≈ 0.56 keeps WCAG ≥ 4.5 on
   a paper of L 0.96. Lines and hairlines: `color-mix(in oklch, var(--ink) 12–18%, var(--paper))`.
4. **Deep ground (dark sections).** L 0.20–0.30 · C 0.02–0.05 · hue from the ink or a "night" hue. Text on it
   ("on-deep") is the paper pulled to L 0.92–0.95 — never full paper at 0.97+, it glares on dark.
5. **Accent.** L 0.55–0.80 · C 0.14–0.21. Decide which ground it lives on by contrast (table in §5): a light,
   yellowish accent (L > 0.75) lives on deep grounds and as a fill with ink text; a dark, saturated accent
   (L < 0.60) can carry text on paper.
6. **Ramps.** For each brand hue generate 10 steps at fixed L: 0.97 · 0.93 · 0.86 · 0.76 · 0.66 · 0.56 · 0.46 ·
   0.37 · 0.29 · 0.22. Chroma follows a hump: `C(L) = Cmax · sin(π · L)^0.8`, so very light and very dark steps
   are calmer. Apply **hue drift** like real light: warm palettes +6° toward yellow in the lightest three steps,
   −6° toward red in the darkest three; cool palettes the reverse.
7. **Gamut check.** High-C values at extreme L fall outside sRGB. Clip by lowering C, never by changing L or h.
   The generator below flags it.
8. **Validate** (in this order): contrast matrix (§5) → greyscale/squint test (§4) → deuteranopia simulation in
   DevTools (Rendering → Emulate vision deficiencies): accent must still be findable by value alone (§0.6).

```css
/* Tokens: hex fallback first, OKLCH wins where supported */
:root {
  --paper: #F7F2E8;  --paper: oklch(0.962 0.014 85);
  --ink:   #2A1A11;  --ink:   oklch(0.235 0.030 50);
  --mid:   #835836;  --mid:   oklch(0.50 0.075 58);
  --deep:  #352117;  --deep:  oklch(0.27 0.035 48);
  --on-deep: oklch(0.93 0.03 80);
  --accent:  oklch(0.70 0.16 55);
  --line:  color-mix(in oklch, var(--ink) 14%, var(--paper));
  --wash:  color-mix(in oklch, var(--accent) 8%, var(--paper));     /* a whisper of accent for one panel */
}
/* Hover/press states derived, not hand-picked (relative colour syntax: Chrome 119+, Safari 18+) */
.btn       { background: var(--accent); }
.btn:hover { background: oklch(from var(--accent) calc(l - 0.06) calc(c + 0.01) h); }
.btn:active{ background: oklch(from var(--accent) calc(l - 0.10) c h); transform: scale(.97); }
```

```js
// ramp.mjs — node ramp.mjs 85 0.16  → 10 steps for hue 85, peak chroma 0.16
const [h0, cmax] = process.argv.slice(2).map(Number);
const Ls = [.97,.93,.86,.76,.66,.56,.46,.37,.29,.22];
for (const [i, L] of Ls.entries()) {
  const c = +(cmax * Math.sin(Math.PI * L) ** 0.8).toFixed(3);
  const h = h0 + (i < 3 ? 6 : i > 6 ? -6 : 0);          // warm drift; flip signs for cool hues
  console.log(`--h${i}: oklch(${L} ${c} ${h});`);
}
```

**Measured references.** Measured dark grounds: Daylight `#18190F` (L 0.21, C 0.022, h 104 — olive-black),
Lando `#111112` + `#282C20`, Richard George `#1B271F` (deep tailor green), Oryzo `#201916` (L 0.22, h 44,
espresso), MUN `#222944` (navy, h 272) — every one has hue, none is neutral. Lusion (measured 03.12.2026):
the rendered ground is `#EFF1FD` (L 0.96, h 279) — the paper is tinted toward the electric-blue accent's hue
(DOM reports white; which layer adds the tint was not verified).

**Slop vs crafted.** Slop: `#FFFFFF` / `#000000` / `#3B82F6`, hover = `opacity: .8`, greys picked from a
Tailwind default scale. Crafted: one hue family per brand colour, a ramp with chroma that breathes, hover states
computed from the token so they stay in tune when the accent moves.

---

## 3 · Proportion: 60-30-10 and what award sites actually do

**What it is.** The classic split — 60 % dominant, 30 % secondary, 10 % accent. Measured sites are stricter:
the accent is closer to 1–4 %, and the "30" is often a **deep** ground used in whole sections, not sprinkled.

**When it fits.** As a budget at the start. Then spend it by role, not by element.

**How to build it.**
- Budget per page (pixel share of what is seen): paper 45–65 % · deep/ink 25–45 % · image content (any hue,
  graded) whatever remains · accent ≤ 4 %.
- **One flood moment** is allowed: a single section or the footer entirely in the accent (or the accent's
  darkest/lightest ramp step). Loaders are off by default (06), so the flood is not a loader on a small-business
  site. It is the punctuation mark of the page; two floods cancel each other (studio rule).
- **Accent jobs, in order of priority**: (1) the main action (book, order, call), (2) one signature moment
  in the scene (a drawn line, a counter, the glowing object, or a deliberately coloured word or line of a
  headline, CRAFT-FLOOR §2), (3) state (current menu item, open now). Nothing else.
- Measure your own build: screenshot every viewport at 1440 and 390 and count pixels with C > 0.12 in OKLCH.
  Budget: **≤ 4 % outside the one flood**; count the flood section's screens separately and leave them out of the
  4 %. The script below is ours (OKLab conversion after Björn Ottosson's published definition, 2020):

```python
# accent_share.py  screens/*.png  [--flood 7,8]  — % of pixels with OKLCH C > 0.12, flood screens excluded
import sys, numpy as np; from PIL import Image
M1=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])
M2=np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])
args=sys.argv[1:]; fl=set()                      # --flood takes 0-based indices of the sorted screenshots
if '--flood' in args: k=args.index('--flood'); fl={int(x) for x in args[k+1].split(',')}; del args[k:k+2]
sat=tot=0
for i,f in enumerate(sorted(args)):
    if i in fl: continue
    c=np.asarray(Image.open(f).convert('RGB').resize((360,225)),float).reshape(-1,3).T/255
    lin=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); lab=M2@np.cbrt(M1@lin)
    C=np.hypot(lab[1],lab[2]); sat+=(C>.12).sum(); tot+=C.size
print(f'accent share outside flood: {100*sat/tot:.1f} %  (budget ≤ 4 %)')
```
  Run on the measured screens on 03.12.2026 it reproduces the values below within 0.1 point (Lando desktop 3.7–3.8 %,
  Daylight desktop 10.0 % including its amber flood).

**Measured references.** Lando Norris (measured 03.12.2026): 3.7 % saturated pixels, all lime: the shop
button, a few highlighted words in a statement (documented, not a recipe), the helmet; the lime floods only the
footer gradient. Daylight
(measured 03.12.2026): 9.9 % — most of it one full-screen amber section that says the device glows amber at
night; outside it the amber is the order button only. Richard George (measured 03.12.2026): 0.2 % — the accent
is a copper hairline under links; the dark green ground does the brand work. Praxel (measured 03.12.2026): red
6 % of DOM area, mostly one flooded contact section plus the red thread line.

**Slop vs crafted.** Slop: accent on every heading, every icon, every card border and a gradient button — the
accent becomes the wallpaper and the action disappears. Crafted: you can find the "book" button with the
page blurred to 10 px, because it is the only saturated thing on screen.

---

## 4 · Temperature and value structure (the squint test)

**What it is.** *Temperature*: warm (hue 30–100) advances and feels near, human, edible; cool (hue 180–280)
recedes and feels clean, distant, precise. *Value structure*: the arrangement of lights and darks, which is what
the eye reads first — before hue, before type.

**When it fits.** Temperature: decide one dominant temperature and use the opposite only as a small counter
(a cool shadow in a warm page, one warm lamp in a cool page). Value: check every screen, every time.

**How to build it.**
- **Warm/cool counterpoint.** Warm palettes: shadows and deep grounds 10–40° cooler than the paper hue
  (paper h 85 → deep h 50–60 reads as "crust"; deep h 250 reads as "night outside the bakery window").
  Cool palettes: put one warm thing in (brass, wood, a lamp) at ≤ 3 % area.
- **Three-value rule per screen.** Each viewport should resolve into three value masses when squinted:
  light (L > 0.85), mid (0.40–0.70), dark (< 0.30). The focal point sits where the lightest light meets the
  darkest dark. If a screen squints to one even grey, it has no focal point.
- **Squint test, in the browser** (paste in DevTools console, toggle off with the same line):

```js
document.documentElement.style.filter =
  document.documentElement.style.filter ? '' : 'grayscale(1) blur(6px)';
```

  Pass criteria: the headline and the main action are still locatable; the image does not merge with the type;
  you can count the value masses (2–3, not 1, not 7).
- **Value of images.** Before placing a photo, check its mean L. Photo under light type: mean L ≤ 0.45 in the
  text zone (or scrim, §11). Photo on paper: its darkest 10 % should reach the ink's L, or it looks washed out
  next to the type.

**Measured references.** Daylight (measured 03.12.2026): its warm images (low sun, skin, wood) sit on a near
neutral paper (C 0.002) so the warmth comes from the photos; night sections are olive-black (h 104), still warm.
Igloo Inc (measured 03.12.2026): the inverse — eight blue-greys between L 0.43 and 0.85, C ≤ 0.028: a page
made entirely of value with no hue at all, which is what "ice" is.

**Slop vs crafted.** Slop: everything mid-grey on mid-grey (L 0.5 text on L 0.3 card on L 0.2 page) — dark
mode that squints to fog. Crafted: you can see the composition in the blurred greyscale and it already looks
like a poster.

---

## 5 · Contrast: WCAG and APCA numbers we build to

**What it is.** WCAG 2.x contrast ratio (the reference standard behind EN 301 549; the German BFSG applies it from 28.06.2025 to
certain services such as online shops and booking — not to every small-business site, but build to it anyway) and APCA Lc (perceptual, polarity-aware; better for dark mode and thin display type).

**When it fits.** Always both: WCAG for the legal floor, APCA to catch what WCAG misses (light text on dark,
thin weights, large display).

**How to build it.**

| Text role | WCAG ratio | APCA Lc (absolute) | Notes |
|---|---|---|---|
| Body text 17–18 px, weight 400 | ≥ 7 : 1 (AA min 4.5) | ≥ 75 (90 preferred) | ink on paper should land at 12–17 : 1 |
| "Spoken" story paragraphs 24–42 px (03, `--t-say`) | ≥ 4.5 : 1 | ≥ 60 | may use mid on paper only at ≥ 30 px |
| Secondary text, captions 13–15 px | ≥ 4.5 : 1 | ≥ 60 | never below 12 px (P15) |
| Display ≥ 48 px, weight ≥ 500 | ≥ 3 : 1 | ≥ 45 | thin (≤ 300) display needs Lc ≥ 60 |
| Button label on accent fill | ≥ 4.5 : 1 | ≥ 60 | choose ink *or* paper label by which wins; always name the label colour in the contrast claim |
| Non-text: focus rings, input borders, icons | ≥ 3 : 1 | ≥ 30 | focus ring in accent or ink, 2 px, offset 3 px |
| Decorative rules, grain, watermarks | none | < 15 | must never carry meaning |

Dark grounds: APCA shows that light text on dark loses more than WCAG admits. Use on-deep L 0.92–0.95 with
weight ≥ 400 for body; avoid weight 300 below 24 px on dark.

**Our contrast script** (WCAG 2.x ratio and APCA-W3 0.0.98G, written for this handbook; OKLab → sRGB after Björn
Ottosson's published matrices; APCA constants from the public APCA-W3 description, our implementation, treat Lc as
±2). All contrast numbers in this chapter come from it:

```python
# contrast.py — python3 contrast.py "0.235 0.030 50" "0.962 0.014 85"   (fg then bg, OKLCH)
import sys, math
def srgb(L,C,h):
    a,b=C*math.cos(math.radians(h)),C*math.sin(math.radians(h))
    l,m,s=[(L+x*a+y*b)**3 for x,y in((.3963377774,.2158037573),(-.1055613458,-.0638541728),(-.0894841775,-1.2914855480))]
    lin=[min(1,max(0,v)) for v in(4.0767416621*l-3.3077115913*m+.2309699292*s,-1.2684380046*l+2.6097574011*m-.3413193965*s,-.0041960863*l-.7034186147*m+1.7076147010*s)]
    return lin,[12.92*v if v<=.0031308 else 1.055*v**(1/2.4)-.055 for v in lin]
def wcag(f,b):
    y=lambda c:.2126*c[0]+.7152*c[1]+.0722*c[2]; A,B=y(f),y(b); return (max(A,B)+.05)/(min(A,B)+.05)
def apca(f,b):
    Y=lambda c:.2126729*c[0]**2.4+.7151522*c[1]**2.4+.0721750*c[2]**2.4; c=lambda y:y if y>.022 else y+(.022-y)**1.414
    t,g=c(Y(f)),c(Y(b))
    if g>t: S=(g**.56-t**.57)*1.14; return 0 if S<.1 else (S-.027)*100
    S=(g**.65-t**.62)*1.14; return 0 if S>-.1 else (S+.027)*100
(fl,fe),(bl,be)=[srgb(*map(float,a.split())) for a in sys.argv[1:3]]
print(f'WCAG {wcag(fl,bl):.2f} : 1   APCA Lc {apca(fe,be):.1f}   fg #{"".join(f"{round(v*255):02X}" for v in fe)}')
```

**Measured references (computed 03.12.2026 from measured colours).**

| Pair | WCAG | APCA Lc | Verdict |
|---|---|---|---|
| Daylight ink `#18190F` on paper `#FBFAF9` | 17.0 | 101.6 | body ideal |
| Daylight amber `#FCA800` on night `#18190F` | 9.07 | −64.1 | accent made for the dark ground |
| Daylight amber on paper | 1.88 | 34.3 | used only as a fill with dark label — correct |
| Lando lime `#CCFC00` on `#111112` | 15.7 | −94.1 | lime text only on black/olive |
| Lando lime on paper `#F4F4ED` | **1.09** | 0 | never used as text on paper — only as a button fill with ink label |
| Praxel paper `#ECE5D8` on ink `#0C0B0A` | 15.7 | −91.2 | |
| Praxel red `#FF3D1F` on ink | 5.56 | −40.3 | fine for display, too weak for small text by APCA |
| Agrumea cream `#FDF3EB` on oxblood `#762530` | 9.24 | −90.0 | a coloured dark ground can carry body text |
| Richard George paper on green `#1B271F` | 13.98 | −97.3 | |

**Slop vs crafted.** Slop: grey `#999` captions on `#111` (6.6 : 1 by WCAG but only Lc −47 — reads as
fading), yellow text on cream, white text on an unscrimmed video. Crafted: a written contrast matrix in
DESIGN.md for every fg/bg pair the page actually uses, and the accent assigned to the ground where it passes.

---

## 6 · Paper and ink instead of `#fff` and `#000`

**What it is.** Grounds and text that carry a trace of the business's hue, the way paper and printing ink do.

**When it fits.** Every site. Pure `#fff` is acceptable only as a deliberate gallery-white concept
(Immersive Garden's `#E8E8E8`-and-`#030303` is the counter-example: still not pure, and the default link blue
is a conscious quotation).

**How to build it.**
- Paper C 0.006–0.025. Below 0.006 it is white with extra steps; above 0.03 it is a tinted page (fine only if
  the concept says "kraft paper", "linen", "plaster").
- Ink C 0.01–0.04. Pure black text on tinted paper looks pasted on; tinted ink looks printed.
- **Surface levels without shadows**: instead of grey cards with soft shadows, use paper steps:
  `--paper-2: oklch(from var(--paper) calc(l - .025) calc(c + .006) h)` for a raised or recessed panel, and
  `--line` for a 1 px rule. Two levels are enough.
- Images on paper: give photos a 1 px inner edge of `--line` only if they are light-edged (flour on a white
  board would otherwise bleed into the paper).
- `::selection { background: var(--accent); color: var(--ink); }` — a tiny place where the brand shows.

**Measured references.** Lando paper `#F4F4ED` / `#F8F6F0` (h 91–94, faint olive — matching the olive dark),
Richard George `#F5F3F0` / `#F7F3F0` (warm grey, h 60), Agrumea `#FDF3EB` (peach, h 65), Oryzo `#FFEDD7`
(cream, h 75), Praxel `#ECE5D8` (warm linen, h 73) — all measured 03.12.2026.

**Slop vs crafted.** Slop: white page, black text, grey `#F3F4F6` cards with `box-shadow: 0 10px 30px
rgba(0,0,0,.1)`. Crafted: a page that looks like it was printed on the business's own stock.

---

## 7 · The page is a day: light/dark pacing across the scroll

**What it is.** The sequence of ground lightness from top to bottom, planned as a narrative arc. The most useful
arc for small businesses is the day: **dawn → noon → golden hour → evening → night**, because almost every
business has a daily rhythm (the oven at 4 a.m., the lunch service, the last appointment, the bar at night).

**When it fits.** Bakery, café, restaurant, hotel, salon, practice (morning surgery → afternoon), shop.
Variants: *a season* (florist, winery), *a journey* (craftsman: raw wood → finished piece → evening light on
it), *a descent* (one long move from light to dark for drama, Oryzo-style: night with one window).

**How to build it.**
1. Write the pacing line before any layout, as L values per section, e.g. bakery:
   `night .20 (oven, hero) → dawn .88 → noon .96 → afternoon .93 → golden .82 → evening .30 → night .18 (footer)`.
   Hero can open in the dark when the business's best hour is before sunrise.
2. **3–5 major ground changes** per page. Measured: Daylight 2 (day → night at ~65 %), Oryzo 1 light
   window, Praxel 3, Lando ~6 (fast alternation suits a sportsman, too restless for a practice).
3. Place the **darkest moment at 70–90 %** of the scroll if the page closes on an invitation (dinner,
   evening appointment, "see you tomorrow at 7"); the footer is night and the address glows in on-deep.
4. Each change is a **transition**, not a cut: the ground is **scrubbed** by scroll over 40–60 vh with
   `color-mix(in oklch, …)` — the canonical recipe is 06 §3.1; do not write a second one. Interpolating in sRGB
   (hex `background-color` transitions, JS mixing of RGB channels) goes through muddy grey. Text colour must not
   interpolate — it flips once, when the ground's L crosses 0.60, with a 200–250 ms fade
   (`var(--ease-soft)`, 05 §0), so text never sits at mid-grey on mid-grey.
5. Temperature follows the clock: dawn h 60–75 at C 0.03, noon h 90 at C 0.01, golden h 55–65 at C 0.06–0.08,
   evening h 30–40 (warm) or 250–270 (blue hour), night L 0.18–0.22.

```css
/* Whole-page variant of 06 §3.1: native scroll-driven "day" (Chrome 115+; Safari support is recent — not verified
   here, so always wrap in @supports; static fallback is paper). Per-boundary hand-overs use 06 §3.1 directly. */
@property --ground { syntax: '<color>'; inherits: true; initial-value: oklch(0.962 0.014 85); }
@supports (animation-timeline: scroll()) {
  :root { animation: day linear both; animation-timeline: scroll(root block); }
  body  { background: var(--ground); }
  @keyframes day {
    0%   { --ground: oklch(0.21 0.030 50); }   /* 4 a.m., the oven */
    14%  { --ground: oklch(0.88 0.035 70); }   /* dawn */
    35%  { --ground: oklch(0.965 0.012 88); }  /* noon */
    60%  { --ground: oklch(0.93 0.018 80); }
    74%  { --ground: oklch(0.82 0.07 62); }    /* golden hour */
    86%  { --ground: oklch(0.30 0.045 40); }   /* evening */
    100% { --ground: oklch(0.18 0.025 45); }   /* night, footer */
  }
}
@media (prefers-reduced-motion: reduce) { :root { animation: none; } }
```

```js
// Text flips once per threshold, never interpolates. Each section declares its ground lightness.
const io = new IntersectionObserver((es) => es.forEach((e) => {
  if (e.isIntersecting) document.documentElement.dataset.tone =
    parseFloat(e.target.dataset.l) < 0.6 ? 'dark' : 'light';
}), { rootMargin: '-45% 0px -45% 0px' });              // fires when the section crosses mid-screen
document.querySelectorAll('[data-l]').forEach((s) => io.observe(s));
```

```css
:root            { --fg: var(--ink);     transition: --fg .22s var(--ease-soft); }   /* token from 05 §0 */
[data-tone=dark] { --fg: var(--on-deep); }
body { color: var(--fg); }   /* register --fg with @property <color> so it can fade */
```

With GSAP instead: use the 06 §3.1 recipe (one `ScrollTrigger` per boundary, scrubbed, `color-mix(in oklch)`),
but flip the text by the ground's L crossing 0.60, not by scroll progress 0.5 (the two coincide only when the two
grounds sit symmetrically around L 0.60).

**Measured references.** Daylight (measured 03.12.2026, desktop and 390 px): L .95/.92 through the
day-use story (reading outside, note-taking in sun) → an amber flood about using the screen after dark → .23–.33 night
for the last 35 % of the page, footer in amber-lit night. The arc survives on mobile unchanged. Oryzo
(measured 03.12.2026): dark espresso throughout (.24–.36) with one bright cream "sustainability" screen at
L .82 at ~65 %, then back to night — one window is enough to make the dark feel intentional. Praxel
(measured 03.12.2026): six dark screens (.17–.22), a hard switch to three light screens (.87–.91), mid
screens (.54–.61), back to night (.22) — the arc is right, but the switch is a hard edge, not a crossfade.

**Slop vs crafted.** Slop: every section white, or white/grey/white/grey zebra striping with 120 px
padding each; or a dark mode toggle as the only colour idea. Crafted: a visitor who scrolls fast still feels
the day passing, and the reservation form sits in the evening light where dinner happens.

---

## 8 · Accent discipline

**What it is.** The accent is a scarce resource that tells the eye where to act.

**When it fits.** Always. A second accent is permitted only as a *content* colour (a category system on a
menu, seasonal flowers) — never as a second brand colour.

**How to build it.**
- **One accent, one job per screen.** If a viewport contains two accent elements, one of them must be the
  main action.
- **Accent as fill, ink as label** when the accent is light (L > 0.70): Lando-style lime button with dark
  text. **Accent as text** only when L ≤ 0.60 and WCAG ≥ 4.5 on its ground.
- **Accent words in headlines are a tool, not a default** (owner's decision 03.12.2026, CRAFT-FLOOR §2). Colour a
  word or line (or set a second line in grey) only when it carries a real second thought; never the reflex accent on
  every headline. Otherwise emphasis comes from size, line breaks, scale against the image and the words. Outside
  headlines, colour may lift a
  single figure or fact only when the concept needs it (a price in the evening section, the one open-now time),
  at most once per page.
- Hover on the accent: −0.06 L, +0.01 C (derived, §2). On dark grounds, raise L by +0.04 instead so it glows.
- **Seasonal accent** (florist, café, shop): keep paper/ink/deep fixed and swap the accent token per season
  at the same L and C — the brand stays recognisable, the site feels alive (P39).
- Links in running text: ink with an accent underline (`text-decoration-color: var(--accent);
  text-underline-offset: .22em; text-decoration-thickness: 1.5px`), not accent-coloured text.

**Measured references.** Lando Norris (measured 03.12.2026): lime appears on the shop pill, two highlighted words
in a statement (documented, not a recipe — see the rule above), chapter buttons, the helmet — and the footer
gradient; nowhere else. Richard George
(measured 03.12.2026): copper underlines below small caps links, 0.2 % area — a tailor's quiet. Escape Coffee
(measured 03.12.2026): the yellow `#F1C903` is 0.1 % of the DOM — but a 20 %-off newsletter popup in yellow
covered 8 of 9 screenshots: an accent used for an interruption destroys the palette and the mood at once.

**Slop vs crafted.** Slop: accent icons, accent card borders, accent section titles, accent gradient blobs, an
accent badge "NEU" on everything. Crafted: blur the page — the eye lands on "Tisch reservieren" and nowhere else.

---

## 9 · Colour in motion

**What it is.** Colour that changes with scroll, pointer or time: ground crossfades (§7), a light that follows
the pointer, a slowly drifting gradient field, images that gain colour as they arrive.

**When it fits.** When the change *means* something (time passing, heat rising, light entering). Not as a
decorative background on every section (TRENDS anti-pattern).

**How to build it.**

*a) Pointer light on a dark section* — a warm pool of light that follows the cursor, 0.6 s lag:

```css
.lit { --x: 50%; --y: 40%;
  background:
    radial-gradient(38rem 28rem at var(--x) var(--y),
      color-mix(in oklch, var(--accent) 14%, transparent), transparent 70%),
    var(--deep); }
```
```js
const el = document.querySelector('.lit'); let tx = .5, ty = .4, x = .5, y = .4;
el.addEventListener('pointermove', (e) => { const r = el.getBoundingClientRect();
  tx = (e.clientX - r.left) / r.width; ty = (e.clientY - r.top) / r.height; });
(function tick() { x += (tx - x) * .08; y += (ty - y) * .08;           // ≈ 0.6 s settle at 60 fps
  el.style.setProperty('--x', x * 100 + '%'); el.style.setProperty('--y', y * 100 + '%');
  requestAnimationFrame(tick); })();
```
On touch: drive `--x/--y` from scroll progress instead (P26), so the light walks across as you scroll.

*b) Drifting gradient field in WebGL* (hero ground for a hotel lake, a florist greenhouse): 3–4 palette
colours, speed 0.02–0.05 units/s, always dithered:

```glsl
// fragment: uv in 0..1, uTime in seconds, uA..uC palette colours in linear RGB
float n(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }  // the common folklore hash
void main(){
  vec2 p = uv + 0.08 * vec2(sin(uTime*.03 + uv.y*3.1), cos(uTime*.025 + uv.x*2.7));
  vec3 col = mix(uA, uB, smoothstep(.15, .85, p.x));
  col = mix(col, uC, smoothstep(.35, 1.0, p.y) * .6);
  col += (n(gl_FragCoord.xy + uTime) - .5) / 255.0 * 1.5;   // dither: kills 8-bit banding
  gl_FragColor = vec4(col, 1.);
}
```

*c) Colour arrives with the image*: a photo enters in a B/W-duotone and gains colour as it reaches the
centre. Do not animate `filter: saturate()` on large images (repaints every frame); stack the graded colour
version over a duotone version and scrub the top layer's `opacity` 0 → 1 over 30–50 vh.

*d) Easing and timing for colour*: colour changes feel slower than motion (studio rule). UI colour 200–300 ms
`var(--ease-soft)`; section grounds are always scrubbed by scroll (06 §3.1), never time-triggered with an
IntersectionObserver and a `background-color` transition (that interpolates in sRGB). A colour change that must be
triggered (a menu panel, a modal) uses `var(--ease-curtain)` at 900–1200 ms. Never `linear` for a triggered colour
change; `linear` is right only when scrubbed by scroll.

**Measured references.** Daylight (measured 03.12.2026): sunlight shadows of leaves drift across the
paper sections; the amber section reads as the screen's own light. Lando Norris (measured 03.12.2026): the
footer fades from paper into a lime haze (`#E6F987` band in the mobile palette) — colour in motion used once,
at the end. Transitions on Lando: 101 elements with `0.75s cubic-bezier(0.65, …)`.

**Slop vs crafted.** Slop: purple-pink animated mesh gradient behind everything, rainbow hover glows,
`background-position` animations on gradient text. Crafted: the ground turns from bread-crust brown to
the blue of 5 a.m. outside the bakery window while the copy talks about the first bake.

---

## 10 · Grain, noise and material

**What it is.** A fine noise layer that turns flat digital colour into a surface (paper, film, plaster) and
hides gradient banding.

**When it fits.** Only with a reason the concept can name: paper or print (a bakery's flour sack, a law firm's laid
paper), film (a cinema, a photographer), plaster or stone; also to hide banding in a dark WebGL gradient. Write the
reason in CONCEPT.md. Not when it lowers text contrast, not on a clinical brand that sells precision, never as a
default (TRENDS; an overlay grain without a concept reason is a slop tell, 08 S56).

**How to build it.**

```html
<svg width="0" height="0" style="position:absolute">
  <filter id="grain"><feTurbulence type="fractalNoise" baseFrequency=".85" numOctaves="3" stitchTiles="stitch"/>
    <feColorMatrix type="saturate" values="0"/></filter>
</svg>
```
```css
.grain::after { content: ""; position: fixed; inset: -10%; pointer-events: none; z-index: 50;
  background: url("data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='220' height='220'><filter id='g'><feTurbulence type='fractalNoise' baseFrequency='.85' numOctaves='3' stitchTiles='stitch'/><feColorMatrix type='saturate' values='0'/></filter><rect width='100%' height='100%' filter='url(%23g)'/></svg>");
  opacity: .07; mix-blend-mode: multiply; }
[data-tone=dark] .grain::after { opacity: .06; mix-blend-mode: screen; }
/* Grain is static. The one exception: a "film" concept may flicker at 10 fps, never on reduced motion */
@media (prefers-reduced-motion: no-preference) {
  .grain.film::after { animation: grain .8s steps(8) infinite; }
  @keyframes grain { 0%{transform:translate(0,0)} 25%{transform:translate(-3%,2%)}
    50%{transform:translate(2%,-3%)} 75%{transform:translate(-2%,-1%)} 100%{transform:translate(0,0)} }
}
```
Numbers: tile 200–256 px; baseFrequency 0.65 (coarse, paper/kraft) – 0.95 (fine, film); opacity **≤ 7 %**
(4–7 % on light, 3–6 % on dark); static unless the concept is film; check that ink/paper contrast drops by < 0.3 ratio points with grain on. In WebGL,
grain belongs in the post pass, weighted toward mid-tones:
`col += (hash(uv*res + t) - .5) * .05 * (1. - abs(luma*2. - 1.));`.

**Measured references.** Grain intensity is not measurable by our tool (it blends into JPEG screenshots);
treat all grain values here as studio defaults, not measurements. Visually confirmed on 03.12.2026: Oryzo uses
photographic texture (cork, cutting mat, dust) rather than an overlay — texture from the subject beats texture
from a filter.

**Slop vs crafted.** Slop: a "noise.png" at 20 % over everything, including the form fields, flickering at
60 fps. Crafted: you only notice the grain when it is switched off — then the page suddenly looks like a screen.

---

## 11 · Duotone, tritone and the scrim

**What it is.** Mapping an image's luminance onto two (or three) palette colours, so any photo — even a weak
or mismatched one — becomes part of the brand. The scrim is its cousin: a palette-coloured gradient under text
on images and video.

**When it fits.** Mixed or low-quality photo sets, archive pictures, team portraits shot in different rooms,
backgrounds behind text. Not for food close-ups (food must keep its real colour to look edible), not for the
one hero photo that is already beautiful.

**How to build it.**

```html
<!-- Duotone in palette colours: shadow = ink #2A1A11, highlight = paper #F7F2E8 -->
<svg width="0" height="0" style="position:absolute"><filter id="duo" color-interpolation-filters="sRGB">
  <feColorMatrix type="matrix" values=".2126 .7152 .0722 0 0  .2126 .7152 .0722 0 0  .2126 .7152 .0722 0 0  0 0 0 1 0"/>
  <feComponentTransfer>
    <feFuncR type="table" tableValues=".165 .969"/>
    <feFuncG type="table" tableValues=".102 .949"/>
    <feFuncB type="table" tableValues=".067 .910"/>
  </feComponentTransfer></filter></svg>
<img src="team.webp" style="filter:url(#duo)" alt="…">
```
- Tritone: three table values per channel (ink · accent at 50 % · paper), e.g. R `.165 .91 .969`. Keep the
  middle colour's L near 0.55–0.65 or the image solarises.
- Bake it into the file for production (a filter on a big image costs a repaint on scroll); keep the CSS filter
  for prototyping and for small images.
- **Scrim recipe** for text on photo/video: `linear-gradient(to top, color-mix(in oklch, var(--deep) 72%,
  transparent) 0%, color-mix(in oklch, var(--deep) 35%, transparent) 38%, transparent 62%)`. Then measure the
  contrast of the text against the **brightest frame** in the text zone, not the average. Target Lc ≥ 75.

**Measured references.** Lando Norris (measured 03.12.2026, desktop and mobile): many archive photos are set in
B/W or olive-washed tones, which makes them sit on the paper and leaves the lime helmet as the only saturated
object — duotone used as a hierarchy tool. Richard George (measured 03.12.2026): portraits and fabric details
are graded dark-warm and set on deep green sections, so different shoots read as one.

**Slop vs crafted.** Slop: hot-pink/cyan Spotify-duotone on a bakery; white text straight on a busy photo
with `text-shadow`. Crafted: the team photos from three different phones become one series in crust and flour.

---

## 12 · Grading every image to one look

**What it is.** Making all photos and video look like one shoot: same black point, white point, white balance,
saturation and split-tone.

**When it fits.** Always, as soon as more than one image appears. CRAFT-FLOOR §1 requires it; this is the how.

**How to build it.**
1. **Pick the hero frame** as the reference. Write its "look" in five numbers: black point L (e.g. 0.10),
   white point L (0.95), mean saturation change (−15 %), shadow hue (ink hue), highlight hue (paper hue).
2. **Black point = the ink, white point = the paper.** Lift crushed blacks so the darkest pixels sit at
   L 0.08–0.16 (near your ink), and roll highlights off below L 0.97 so no photo is whiter than the page.
3. **One white balance.** Choose the light of the concept's hour: dawn and golden hour 3000–4000 K (warm),
   noon 5000–5500 K, blue hour 7000 K+. Images that disagree by > 800 K get corrected or replaced.
4. **Split tone**: shadows +2–4 % toward ink hue, highlights +2–3 % toward paper hue.
5. **Saturation −10 to −20 %** except the product/food itself; food keeps its saturation and gets +3–5 %
   warmth in the mids (studio rule, not measured).
6. Run `../creative-development/scripts/grade.py` (matches to the hero) and open its contact sheet. A
   quick check without tools: a 3 × 3 grid of all images at 200 px, blurred to 8 px — the odd one out is
   obvious.

A transfer of the reference's colour statistics in OKLab, our own 20 lines. Credits: the statistics transfer
follows Reinhard et al., "Color Transfer between Images" (2001); the OKLab matrices are Björn Ottosson's published
definition (2020).

```python
# grade_like.py  ref.jpg in.jpg out.jpg  — matches mean/std of L, a, b in OKLab to the reference
import sys, numpy as np; from PIL import Image
M1=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])
M2=np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])
lin=lambda c: np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); enc=lambda c: np.where(c<=.0031308,12.92*c,1.055*np.power(c,1/2.4)-.055)
def to_lab(im): return (M2 @ np.cbrt(M1 @ lin(np.asarray(im,float).reshape(-1,3).T/255)))
def to_rgb(lab,shape):
    lms=np.linalg.inv(M2)@lab; rgb=np.linalg.inv(M1)@(lms**3); return Image.fromarray((np.clip(enc(np.clip(rgb,0,1)),0,1).T.reshape(shape)*255).astype('uint8'))
ref, src = Image.open(sys.argv[1]).convert('RGB'), Image.open(sys.argv[2]).convert('RGB')
r, s = to_lab(ref), to_lab(src); k = .75                      # strength: 0.6–0.85, never 1.0
out = s + k*(((s - s.mean(1,keepdims=1)) / (s.std(1,keepdims=1)+1e-6)) * r.std(1,keepdims=1) + r.mean(1,keepdims=1) - s)
to_rgb(out, np.asarray(src).shape).save(sys.argv[3], quality=88)
```

For video (ffmpeg, our own chain): lift blacks to 6 %, cap whites at 96 %, −15 % saturation, warm split:

```
ffmpeg -i in.mp4 -vf "curves=all='0/0.06 1/0.96',eq=saturation=0.85,colorbalance=rs=.03:bs=-.03:rh=.02:bh=-.02" -an -c:v libx264 -crf 24 -preset slow -pix_fmt yuv420p out.mp4
```

**Measured references.** Oryzo (measured 03.12.2026): every scene — product shots, a dancer, a mug on a graphics
card, sustainability — lands in brown/rust/cream (pixel palette: hue 11–93 only, no cool colour above 10 %
area except one deliberate thermal-camera purple scene). Daylight (measured 03.12.2026): all photos are low,
warm sun (grass, hands, skin) — 13 % of all pixels are the peach `#E8C8AE` of sunlit surfaces.

**Slop vs crafted.** Slop: one cold blue stock office photo next to a golden-hour food shot next to a
flash-lit team photo. Crafted: the site looks like one photographer spent one morning there.

---

## 13 · Choosing stock photos that agree

**What it is.** Selecting free-licence photos (Unsplash/Pexels, CONTENT-SOURCES.md) as if they were one
commissioned shoot.

**When it fits.** Only on rung 3 of the imagery ladder (09 §0.2): the client has no usable photos yet, and a world
that needs no photos (rung 2) does not carry the concept alone. Free stock shows **materials and places only**
(flour, oak, a lake at dawn, a street at night) — never people, never a product or a room passed off as the
client's ("the owner", "our team", "our bread", "our salon"). Credit each picture in CONTENT-SOURCES.md and reserve
the slot for the owner's own photo in DONE.md.

**How to build it — the agreement checklist (all must pass for the set):**
- **Light direction**: ≥ 70 % of the set lit from the same side (window left, for example).
- **Time of day / temperature**: all within one band (warm interior 3000–4000 K, or daylight 5000–6500 K).
- **Value band**: mean L of every image within ±0.15 of the hero's mean L.
- **Hue fit**: each image's dominant hue within ±40° of the palette's hue family; one exception allowed if it is
  the accent object.
- **Lens feel**: all shallow (f/1.4–2.8 look, background melted) *or* all deep; do not mix.
- **Subject distance**: plan a set of wide (place, landscape, street) · medium (a surface, a tool on a bench) ·
  close (material, crumb, grain) at roughly 1 : 2 : 2.
- **No people at all** in stock (no faces, no hands that pretend to be the client's, no backs), no visible brand
  logos, no watermarked "editorial" pictures. People appear only in the client's own photos, with consent.
- **Search with material words** ("rye crust macro window light", "flour dust backlit", "oak shavings
  workbench") and the hour, not with business words ("bakery", "happy baker").
- Then grade (§12). If an image still sticks out on the 3 × 3 contact sheet, replace it — grading cannot fix
  wrong light direction.

**Measured references.** Not directly measurable; inferred from the measured sites' imagery: Daylight's photos
share low sun from the side; Lando's archive photos share one grade even though they come from years of
events (both observed in screenshots, 03.12.2026).

**Slop vs crafted.** Slop: the first five results for "bakery" — three countries, two seasons, one croissant
that the bakery does not sell. Crafted: nine pictures you could believe came from one Saturday morning.

---

## 14 · Video loops

**What it is.** Short, silent, looping footage as a layer of the hero scene, a section ground or an image
replacement. A video loop alone is level L0 and does not satisfy the hero (the hero is a scene ≥ L1 and passes
IMMERSION §1); combine it with a real-time layer (a pointer light, particles in the beam, a scrubbed mask) or keep
it for sections.

**When it fits.** Anything with a process or atmosphere: steam, dough folded, a chisel, candle light, a lake.
Not when the footage is weak or generic (TRENDS T9), not on pages read mainly on mobile data without a poster.

**How to build it.**
- **Length 6–12 s**, one action per loop, camera locked or a single slow move. Seamless join: crossfade the last
  0.5 s into the first (`xfade=transition=fade:duration=0.5`), or choose a cyclical action.
- **Encoding**: 1920 × 1080 (hero) or 1280 × 720 (section), 24/25 fps, H.264 CRF 23–26 + an AV1/WebM
  alternative; target ≤ 3 MB for 10 s hero, ≤ 1.5 MB per section loop; no audio track.
- **Grade it like the photos** (§12) and export the **poster** from the graded first frame (`-frames:v 1`), so
  the swap from poster to video is invisible.
- `<video muted playsinline loop autoplay preload="metadata" poster="…">`; play/pause by
  IntersectionObserver (threshold 0.25) so off-screen loops cost nothing.
- Reduced motion or `navigator.connection?.saveData`: show the poster only.
- Text on video: scrim (§11), measured on the brightest frame.
- Speed: play at 0.8–1.0×; atmospheric loops shot at 50 fps and conformed to 25 fps look like "slow time",
  which matches the calm of most small businesses.

Inner movement of a video or image inside its frame (zoom-in on reveal, Ken Burns) stays at scale ≤ 1.2.

**Measured references.** Video counts (measured 03.12.2026): Daylight 1 video, Oryzo 2, Richard George 3,
MUN 1, Lando 0 (all motion is WebGL and images), Escape 0, Praxel 0. Award sites use video sparingly and with
purpose; a page of nine autoplaying tiles is a TRENDS anti-pattern.

**Slop vs crafted.** Slop: a 40 MB drone flyover stock clip with a white headline on it and no poster.
Crafted: eight seconds of flour falling through a window beam, graded to the paper, starting without a flash.

---

## 15 · Illustration vs photo vs 3D — choosing the image language

**What it is.** The one image language that carries the page. Mixing two is possible if one clearly leads.

**When it fits / how to choose:**

| Situation | Lead with | Why | Watch out |
|---|---|---|---|
| Client has good photos/video of place, product, people | **Photo / video** | strongest trust for local business (P18, P40) | grade to one look |
| No photos, product is physical and shapely (bread, jar, chair, ring) | **Real-time 3D** with real light, or a scanned/photogrammetry model | a believable object you can turn; "the product as hero" | needs HDRI light, realistic materials; never floating blobs |
| No photos, service is abstract (law, tax, consulting, software) | **Typography + one material texture** (paper, stone), or editorial illustration | honest — there is nothing to photograph | illustration needs one hand/style, not a mixed icon pack |
| Craft with process (carpenter, tailor, potter) | **Photo close-ups of hands and material**, 3D only for the finished piece | the process is the proof | no stock hands |
| Food (bakery, restaurant) | **Photo** | appetite needs real texture and real colour; 3D food looks like plastic unless film-grade | never duotone food |
| Medical / therapy | **Photo of rooms and light** + typography; people only if real staff | calm and real; avoid stock doctors | no "smiling doctor with tablet" |
| Event / culture / kids | **Illustration or 3D characters** | playfulness, a world to explore (P4) | one character style |

Whatever leads, the **hero is a scene ≥ L1** that passes IMMERSION §1 (CRAFT-FLOOR §5): a graded photo with
parallax and a pointer light does not count. The image language decides what the scene is made of (a photo plate
with real-time light and particles, a 3D object, a typographic or drawn scene).

The colour rules hold for all three: 3D is lit and graded in the palette (THREE.md: tone mapping on, palette
colours, background transparent so CSS owns the ground); illustration uses the palette's tokens only; photos
are graded.

**Measured references.** Lando Norris: photo-led, 3D helmet as the signature object (198 images, WebGL
canvases). Oryzo: photography of a fictional product made in 3D, indistinguishable from photo, all in one grade.
Lusion: pure 3D (glossy cross-shaped forms in the brand's blue/black/white). Igloo Inc: pure 3D ice, no hue.
Agrumea: photographic jars with a flat illustrated oxblood shape behind them — photo leads, illustration frames.
(All measured 03.12.2026.)

**Slop vs crafted.** Slop: stock photo hero + flat corporate illustrations in the middle + emoji icons + a
floating 3D blob at the end. Crafted: one image language from the first frame to the footer.

---

## 16 · Dark sections done right

**What it is.** Specific rules for the deep ground, because most AI dark modes fail here.

**How to build it.**
- Ground L 0.18–0.30 with hue (never `#000`, never `#121212` neutral grey).
- Text L 0.92–0.95, weight ≥ 400 for body (thin type blooms on dark), line height +0.05 vs light sections.
- Accent on dark: lighter and slightly less chroma than on light (L +0.05, C −0.02) so it glows without
  vibrating.
- Surfaces on dark get *lighter* to come forward: `oklch(from var(--deep) calc(l + .04) c h)`, no shadows.
- Images on dark: lift their black point to the ground's L so they do not punch holes into the page.
- Measured: Daylight's night is olive-black `#18190F` with amber; Oryzo's is espresso `#201916`; Richard
  George's is tailor-green `#1B271F`; MUN's is navy `#222944` (all measured 03.12.2026).

**Slop vs crafted.** Slop: `#0a0a0a` with `#a1a1aa` text and a purple glow. Crafted: the dark has a temperature,
and you can tell which business it belongs to with all text removed.

---

## 17 · Eight ready palettes for small businesses

All contrast values **recomputed on 03.12.2026 with the §5 script from the OKLCH values in each table** (the OKLCH
value wins in CSS; hex is its rounded sRGB). Every pair names both colours, and every button claim names its
**label colour** (ink, paper or on-deep). Button labels must reach WCAG 4.5 : 1; where APCA stays below Lc 60 for
a dark label on a mid-tone fill, the label is ≥ 16 px at weight ≥ 600 (studio rule — APCA and WCAG disagree most on
mid-tone fills). Each palette includes where the accent lives, the photo grade, and a pacing line (§7). Use them as
starting points; re-derive from the real client's materials (§1) before shipping.

### 17.1 Bakery — "the oven before sunrise"
Materials: stone-ground flour, rye crust, oven brick, the glow at the oven mouth. Best hour 4–7 a.m.

| Token | OKLCH | Hex | Source |
|---|---|---|---|
| paper | 0.962 0.014 85 | `#F7F2E8` | spelt flour |
| ink | 0.235 0.030 50 | `#2A1A11` | dark rye crust |
| mid | 0.50 0.075 58 | `#835836` | crust edge |
| deep | 0.27 0.035 48 | `#352117` | oven interior |
| on-deep | 0.93 0.03 80 | `#F3E6D2` | flour in lamplight |
| accent | 0.70 0.16 55 | `#E87F25` | ember at the oven mouth |

Contrast: ink on paper 15.0 (Lc 96) · mid on paper 5.5 (Lc 73) · on-deep on deep 12.4 (Lc −90) · accent on deep
5.4 (Lc −45: display and large labels only) · **ink label on accent fill 6.0** (Lc 48) · paper label on accent
2.5 (fails). Accent on paper only 2.5 → **accent is a fill with an ink label (order button) and glows on deep;
never text on paper.** Grade: warm 3200–3800 K, blacks to the ink, crumb and crust keep saturation.
Pacing: night .27 (hero: oven, flour in the beam) → dawn .88 → day .96 (breads, pre-order) → golden .82 →
evening .30 (story of the baker) → night .20 (footer: address, opening 6:00).
*Why not generic brown*: the ember accent says "fire, early", the hue stays orange-brown (48–58) instead of
coffee-shop beige, and the night opening gives the bakery its true hour.

### 17.2 Medical practice (GP, dentist, physio) — "a calm morning room"
Materials: linen, eucalyptus/sage, terrazzo, morning window light; one warm object (a chair, a door).

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.972 0.008 140 | `#F3F7F2` |
| ink | 0.27 0.035 200 | `#0E2C2D` |
| mid | 0.48 0.04 190 | `#436563` |
| deep | 0.33 0.045 195 | `#143D3C` |
| on-deep | 0.95 0.015 150 | `#E8F1E9` |
| accent | 0.66 0.14 40 | `#D8714C` |

Contrast: ink on paper 13.8 (Lc 96) · mid on paper 5.9 (Lc 76) · on-deep on deep 10.4 (Lc −90) · accent on paper
3.0 (display only) · accent on deep 3.6 · **ink label on accent fill 4.5** (Lc 40 — passes AA by a hair; label
≥ 16 px / 600, or lift the fill to `oklch(0.72 0.14 40)` `#ED835E` for ink label 5.7) · paper label on accent 3.0
(fails). **Accent = the booking button fill (ink label) and the "open now" dot, always with the word beside it
(§0.6).** Grade: neutral
5000–5500 K, soft, low contrast, no crushed blacks. Pacing: light all the way (.97/.93) with one deep teal
section for the team and the footer — no night: a practice must not feel dramatic.
*Why not clinical blue*: blue-white reads as hospital and insurance; a green-teal ink and a warm coral say
"care" and stay distinct from every competitor nearby.

### 17.3 Carpenter / joiner — "graphite on oak"
Materials: oiled oak, sawdust, carpenter's pencil (red), graphite, steel square.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.945 0.022 80 | `#F5ECDD` |
| ink | 0.25 0.008 260 | `#1F2226` |
| mid | 0.55 0.07 65 | `#8E6945` |
| deep | 0.23 0.01 255 | `#1A1D22` |
| on-deep | 0.92 0.025 80 | `#EDE3D2` |
| accent | 0.58 0.19 28 | `#D33C33` |

Contrast: ink on paper 13.6 (Lc 92) · mid on paper 4.2 (Lc 63; use mid ≥ 18 px or darken to L 0.50) · on-deep on
deep 13.3 · accent on paper 4.0 (Lc 60: display, large labels and drawn lines) · **paper label on accent 4.0 —
fails AA for button text** (ink label 3.4 fails too). Fix: two accent tokens from the same pencil —
`--accent: oklch(0.58 0.19 28)` `#D33C33` for lines and drawn marks (non-text, ≥ 3 : 1 passes), and
`--accent-fill: oklch(0.53 0.18 28)` `#BE3029` for the call button with a **paper label: 4.9** (Lc −71), as in
09 §9.6. **Accent = pencil marks: measurement lines, hand-drawn dimension annotations; the call button in the
pressed-harder fill.** Grade: daylight 5000 K workshop, high micro-
contrast for wood grain, desaturate −10 %. Pacing: sawdust paper → deep graphite for the finished piece in
evening light (3D or photo) → paper for the process → graphite footer.
*Why*: cool graphite ink against warm sawdust is the workshop's own contrast; red pencil is the one vivid
thing in every carpentry shop.

### 17.4 Trattoria / wine bar — "candles at 9 p.m."
Materials: tablecloth, red wine, oxblood tiles, candle flame.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.95 0.02 75 | `#F7EDE0` |
| ink | 0.22 0.04 20 | `#2B1213` |
| mid | 0.45 0.09 25 | `#803F3B` |
| deep | 0.24 0.05 15 | `#331417` |
| on-deep | 0.92 0.04 75 | `#F5E1C8` |
| accent | 0.80 0.14 75 | `#F2AF48` |

Contrast: ink on paper 15.1 (Lc 94) · mid on paper 6.7 (Lc 77; mid can be body text) · on-deep on deep 13.2 ·
accent on deep 8.8 (Lc −64) · **ink label on accent fill 9.2** (Lc 66) · accent on paper 1.6 → **accent lives
only in the dark: candlelight on the reservation button (ink label), the hover glow, the opening hours.** Grade: 2700–3200 K, deep shadows lifted to the oxblood (not black), skin
warm. Pacing: the page is mostly evening — hero deep .24, menu on paper .95 (lunch), then deep again for
the evening with the reservation, footer night .20.
*Why*: wine-red ground with a flame accent is the room itself after sunset, and the light paper is reserved
for the moment you read the menu.

### 17.5 Lake / alpine hotel — "stone, pine and brass"
Materials: granite, lake at blue hour, pine forest, brass key tags.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.955 0.006 230 | `#ECF1F3` |
| ink | 0.24 0.025 165 | `#14231C` |
| mid | 0.52 0.03 220 | `#566D75` |
| deep | 0.28 0.035 170 | `#162F26` |
| on-deep | 0.95 0.012 90 | `#F1EEE6` |
| accent | 0.72 0.11 80 | `#C99D4E` |

Contrast: ink on paper 14.3 (Lc 94) · mid on paper 4.8 (Lc 68) · on-deep on deep 12.4 · accent on deep 5.7
(Lc −49) · **ink label on accent fill 6.5** (Lc 52) · accent on paper 2.2 (never text on paper).
**Accent = brass: the booking pill, room numbers, a thin rule under the logo.** Note the deliberate
temperature split: cool paper (h 230) and warm on-deep (h 90) — the cool outside, the warm inside.
Grade: cool landscapes 6500 K, warm interiors 3200 K — the only palette where *two* temperatures are allowed,
because they are the story (cold lake, warm room). Pacing: dawn mist .93 → noon lake .96 → pine deep .28 for
rooms and spa → blue hour (h 255, L .35) → night .20 with the booking.

### 17.6 Hair salon / beauty studio — "plaster and one cobalt chair"
Materials: blush plaster walls, espresso, chrome, one bold design object.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.93 0.03 40 | `#FBE2D9` |
| ink | 0.22 0.02 30 | `#231715` |
| mid | 0.52 0.05 35 | `#835F55` |
| deep | 0.20 0.018 30 | `#1E1311` |
| on-deep | 0.93 0.03 40 | `#FBE2D9` |
| accent | 0.50 0.21 265 | `#2653D8` |

Contrast: ink on paper 14.0 (Lc 90) · mid on paper 4.5 (Lc 64) · on-deep on deep 14.7 · accent on paper 5.1
(Lc 67 — accent may be text here, outside headlines) · **paper label on accent fill 5.1** (Lc −70; the earlier
5.8 was a miscalculation) · ink label on accent 2.7 (fails) · accent on deep 2.9 → **cobalt lives on the plaster,
not on the dark.**
Paper is a deliberately tinted page (C 0.03): plaster is the concept. Grade: soft daylight, skin true, no
orange cast (would fight the cobalt). Pacing: plaster throughout, two espresso sections (team, booking), the
cobalt flood once (price list or the booking moment).
*Why*: a complementary pair (h 40 vs 265) with a big lightness gap — fashion-editorial, not "pink salon".

### 17.7 Law firm / tax adviser — "ivory, ink and a wax seal"
Materials: laid paper, fountain-pen ink, leather-bound green, a red seal.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.958 0.012 90 | `#F4F1E8` |
| ink | 0.21 0.03 260 | `#101826` |
| mid | 0.50 0.02 255 | `#5C646F` |
| deep | 0.28 0.04 155 | `#182F20` |
| on-deep | 0.94 0.015 90 | `#EFEBE0` |
| accent | 0.46 0.14 25 | `#972E2D` |

Contrast: ink on paper 15.7 (Lc 96) · mid on paper 5.3 (Lc 72) · on-deep on deep 12.1 · accent on paper 6.8
(Lc 77 — accent text allowed outside headlines) · **paper label on accent fill 6.8** (Lc −81) · accent on deep 1.9
→ **seal red only on paper: the consultation button (paper label), section numbers, a footnote marker.** Grade: neutral, slightly cool, high resolution of materials (paper fibres,
stone). Pacing: mostly paper (reading), one deep green chapter (the partners), footer deep. No grain or a very
fine one (≤ 5 %).
*Why*: navy-black ink and leather green signal tradition without "law-firm blue"; the seal red is used like a
real seal — rarely, and where something is confirmed.

### 17.8 Florist / plant shop — "greenhouse with a seasonal flower"
Materials: greenhouse glass, leaves, wet soil, the flower of the season.

| Token | OKLCH | Hex |
|---|---|---|
| paper | 0.965 0.012 110 | `#F4F4EB` |
| ink | 0.23 0.04 150 | `#0E2213` |
| mid | 0.50 0.06 145 | `#4D6D4E` |
| deep | 0.27 0.05 152 | `#112D1A` |
| on-deep | 0.95 0.02 110 | `#EFF0E1` |
| accent (spring/peony) | 0.65 0.20 0 | `#E94B8A` |

Contrast: ink on paper 15.1 (Lc 97) · mid on paper 5.3 (Lc 72) · on-deep on deep 12.8 · accent on paper 3.3
(display only) · **ink label on accent fill 4.7** (Lc 39 — label ≥ 16 px / 600) · paper label on accent 3.3
(fails). **Seasonal accent swap** at constant L 0.65 / C 0.18–0.20: spring peony h 0 · summer poppy h 35 ·
autumn dahlia h 15 at L 0.55 · winter amaryllis h 25 at L 0.50. The label flips with L: spring and summer
(L 0.65) take an ink label (4.7–4.8), autumn and winter take a **paper label** (dahlia 4.9, amaryllis 6.0; ink
would fail at 3.1 and 2.5). Grade: diffuse
greenhouse light 5500 K, leaves slightly desaturated (−15 %) so the flowers stay the only saturated thing.
Pacing: morning greenhouse paper → deep leaf section (bouquets on dark) → paper (order and delivery) → deep footer.
*Why*: the green is the shop's constant; the flower is the news, so the accent changes like the window display.

---

## 18 · The art director's colour review — 13 checks in order

1. Can each token be traced to a material, place or hour in CONCEPT.md? (§1)
2. Paper C 0.006–0.025 and ink L 0.18–0.27 with hue — no `#fff`, no `#000` as main colours? (§6)
3. Contrast matrix written; body ≥ 7 : 1 / Lc ≥ 75; secondary ≥ 4.5 / Lc ≥ 60? (§5)
4. Squint test: 2–3 value masses per screen, action locatable when blurred? (§4)
5. Saturated pixels ≤ 4 % outside exactly one flood (flood counted separately, §3 script); any coloured headline word
   deliberate, not a reflex? (§3, §8)
6. Pacing line written; 3–5 ground changes; darkest point placed by the story? (§7)
7. Ground transitions scrubbed in OKLCH per 06 §3.1; text flips once at ground L 0.60, never sits on mid-grey? (§7)
8. All images in one grade; 3 × 3 contact sheet shows no outlier? (§12, §13)
9. Text on images/video measured against the brightest frame, scrim present? (§11, §14)
10. Grain only with a written concept reason, ≤ 7 %, static (film concepts excepted), off on form fields? (§10)
11. One image language leads (photo, 3D or illustration); the hero is a scene ≥ L1 (IMMERSION §1), not a graded
    photo or a video loop alone? (§14, §15)
12. Dark sections have a hue, lifted image blacks and weight ≥ 400 text? (§16)
13. Scheme named, leading contrast visible, no accidental German code (sale red + yellow, party pairs), main action
    still first under deuteranopia emulation? (§0)

Fails on 2, 3 or 8 are blockers. Fails on 5–7 cap Design at 6.
