# 08 · Anti-AI-slop: how AI-made sites give themselves away, and the crafted alternative

This chapter is the art director's field guide. It assumes `anti-slop/SLOP.md` (33 tells) and `seo-conversion/VOICE.md`
(copy tics) are known and **does not repeat them**. What it adds:

1. **The second wave.** In 2026 the builders no longer default to purple. Three of the six AI-generated sites measured for
   this chapter sit on a warm cream ground with an "editorial" serif. Purple was easy to ban. The new defaults look tasteful
   at first glance, so they are harder to catch.
2. **Measurable fingerprints.** Several tells can be counted in the browser (one easing curve on every element, every
   font size a framework step, sections of almost equal height). Section 2 gives a console script that counts them.
3. **The owner's blocker tell and the eyebrow reflex** (section 0) and **64 further tells** (S34–S97) plus the copy tables, each with
   the reason it reads as machine-made, when it is still acceptable, and the crafted alternative.
4. **A 25-question self-test** for the art director to run before any site is shown.

Measured on 03.12.2026 with headless Chrome at 1440 × 900 (and 390 × 844 where noted). Numbers are what the browser
computed. Anything not measured is marked *(editorial experience, not measured)*.

---

## 0 · The owner's rule: one tell that blocks on sight, one that is a tool

**Owner's rule (03.12.2026, CRAFT-FLOOR §2, BLOCKER):** no headline that switches to another family, an italic or a
different weight for one word or phrase ("Mischschrift"). It has become the template move of every generated
landing page. Emphasis comes from size, line breaks, scale against the image and from the words themselves.

This rule overrides every other chapter and every measured site. Award sites that mix families or italics in a
headline (Lando Norris, Daylight) are **documented, not a recipe**. Allowed (owner's decision 03.12.2026): a label
above a headline, the hero included, and a word or second line in another colour (mochi-squad.com's grey second
line, Praxel's red payoff) when they are deliberate; the art director judges in critique.

**T1 · Eyebrow above the headline by reflex.** A 11–14 px line of tracked caps, a mono label, a "● status" pill or a
"N° 01" marker directly above a heading because the template had one.
- Why it can read as AI: every builder puts one there to make the hero look "editorial"; measured on Velogusto (a
  pink status pill), the Bolt template and Terranoir, where it says nothing the headline does not.
- When it is fine: when it carries real information (a place, a time, a number, a chapter) and the concept wants
  it, in the hero too (mochi-squad.com puts a small label above its headings). Not as a stamp on every section.
- Crafted alternative for a reflexive one: delete it, or replace its words with the fact (hours, place, the step
  number) so it earns its place.
- Seen by: the fingerprint script's `eyebrows` count (section 2) and the critic's eye; not a blocker.

**T2 · One word in italic, serif or another weight inside a headline.** "Brot, das wartet" with the last word in italic (the owner's own example); a grotesk H1 with one
serif-italic word; a 900 headline with one 300 word.
- Why it reads as AI: it is the "designed" headline of 2025–2026 templates; generators apply it to whatever word is
  last or most adjectival, so it emphasises nothing.
- When it is fine: **not in a recipe, an example or a checklist of this handbook.** A colour difference (a grey
  second line, one word in the accent) is not Mischschrift and is allowed when it carries a second thought
  (CRAFT-FLOOR §2).
- Crafted alternative: one face, one weight, one style per headline. Make the meaning carry by
  **line breaks** (the key word starts or ends a line: "Roggen aus der Uckermark, / gebacken um vier."), **size** (the headline set
  so large that two or three words fill the line), **scale against the image** (the line crosses the photo's edge or
  sits in the calm area of the scene), and **the words themselves** (a concrete fact instead of an adjective that
  needs typographic help).
- Detected by: the fingerprint script's `mixedHeads` / `heroMixed` flags (section 2) and `slop_check.py` [mixed-headline].

---

## Quick reference

| # | If you see… | It reads as AI because… | Do this instead |
|---|---|---|---|
| T1 | **An eyebrow, label or status pill above a headline that says nothing** | A template reflex (section 0; labels themselves are allowed) | Give it a real fact (place, time, number, chapter) or delete it |
| T2 | **One word in italic, a serif or another weight inside a headline** | The template move the owner banned (section 0) | One face, one weight, one style; emphasis by line break, size and wording; a colour difference is allowed |
| 1 | Every transition at 150 ms `cubic-bezier(.4,0,.2,1)` | It is the framework's default curve and nobody picked it | The house tokens of 05 §0 (`--ease-out`, `--ease-curtain`, `--ease-quint`, `--ease-snap`, `--ease-soft`), reveals 0.6–1.2 s |
| 2 | Cream ground + Fraunces/Cormorant/Playfair + DM Sans/Karla | It is the 2026 "artisan default" of the builders | Take the ground colour from a photographed material; pick a face that is not on the top 30 Google list |
| 3 | A tracked-caps eyebrow above every heading | The generator's way of making a section look "designed" | Keep only the labels that carry information (a number, a time, a place, a chapter), the hero included; delete the rest |
| 4 | Pill with a dot above the hero ("● open daily • …") | Status theatre copied from SaaS launch pages | Put the real fact where it is used: hours in the header, "open now" next to the call button |
| 5 | Stat row "12+ · 100% · ∞" under the hero | Numbers that measure nothing | One sourced number, set large, with what it counts |
| 6 | Last words of the headline in the accent colour | The reflex accent of every builder | Colour a word or line only where it carries a second thought (a grey second line, one payoff); otherwise break the line so the meaningful word starts or ends a line, and let size and wording carry it |
| 7 | Testimonials signed with a first name and an initial, a set built to look diverse | Invented names | Real press quotes, Google reviews with link and date, or no section |
| 8 | Grey wordmarks of invented companies in a marquee | Fake social proof dressed as a logo wall | Real suppliers, partners or press, with permission, or nothing |
| 9 | Section heights all within 650–1 100 px | No rhythm; every block is one "card" of content | Planned spread: at least one block < 400 px and one pinned scene of 200–300 vh (≤ 180 vh on phones) |
| 10 | Builder badge, chat bubble, "Ask me" widget | Leftovers from the tool, not decisions | Remove; contact is designed into the page |

---

## 1 · What was measured

### AI-generated (builder templates and sites made with builders)

| Site (measured 03.12.2026) | Builder | Display type | Fonts | Ground | Transitions on the builder default curve | Media |
|---|---|---|---|---|---|---|
| Velogusto café, Gliwice | Lovable | h1 72 px / lh 0.95 / −1.44 px; h2 48/48; h3 24/32; body 16/24 | Fraunces 900 + DM Sans | cream lab(97.8 0 7.7) + mint + pink | 24 of 28 (86 %) | 0 `<img>`, 0 video, 0 canvas |
| Velogusto at 390 × 844 | Lovable | h1 48 px, h2 36 px | same | same | same | two 50/50 buttons; the stat row wraps onto two lines |
| Terranoir pâtisserie | Lovable | h1 136 px Cormorant 300 caps, lh 0.82; h2 72–86 px | Cormorant Garamond + Karla | oklch(0.967 0.012 78) cream | 39 of 101; 14 more on a 0.8 s curve | 46 images, the hero image itself AI-generated |
| Lovable "bakery order page" template | Lovable | h1 83.2 px Fredoka 600, lh 0.95 | Fredoka + Inter | oklch(0.96 0.018 95) cream + forest green | 23 of 27 (85 %) | 6 stock-style photos |
| Lovable "Bellanova" gallery template | Lovable | h1 96 px Playfair 400 | Playfair Display + system UI | full-bleed photo under 55 % black | 1 of 5 | 1 AI-generated interior |
| Bolt "premium SaaS" template | Bolt | h1 104 px Inter 600, lh 0.98, −4.68 px (−4.5 %) | Inter only | rgb(10 10 13) + blue rgb(59 91 255) | 70 of 70 (100 %) | 0 images; the dashboard is built from divs |
| Prachya Accounting (customer site) | Durable | h1 48 px Koulen | Koulen + Nunito Sans + Inter | rgb(240 245 249) + forest green bands | 50 of 53 (94 %) | blurred stock photo under a green overlay |

No GSAP, no Lenis, no WebGL canvas on any of the six. Body text: 16 px / 24 px on all six.

### Handcrafted award sites (for contrast)

| Site (measured 03.12.2026) | Display type | Fonts | Motion stack | Default-curve transitions | Section height spread | Media |
|---|---|---|---|---|---|---|
| Bernice Bakery, Montréal | h1 172.8 px caps, **lh 0.60**; 66.3 px / lh 0.60 at 390 | Apfel Grotezk + Balto (foundry) | GSAP + ScrollTrigger + Lenis, 2 canvases | 0 of 304; 205 on one custom curve at 0.4–0.8 s, 80 at 3 s ease-out | 350–1 538 px | 105 images, real staff, drawn doodles, arch masks |
| Bucks Sauce | h1 100 px custom condensed caps, lh 0.88, −2 % | Peperoncino Sans (custom) + Inter Tight | Lenis, 6 small canvases, 26 videos | 37 of 40 (it uses the default for UI states) | 256–3 150 px | product cut-outs, animated mascots, real ingredients |
| Casa Momo, Graz | 180 px display wordmark; h2 72 px, −0.9 px | EL PACRE + Lay Grotesk (foundry) | Lenis + Framer | n/a (Framer animates in JS) | 133–4 500 px (pinned) | 29 photos from one shoot, the owner on camera, 1 film |

**What the contrast shows.** No single number gives an AI site away. Bucks uses the default curve too, and on Bucks it
is fine, because the page also has custom type, 26 films and a mascot. The tell is **co-occurrence**: default curve
**and** framework type steps **and** Google pairing **and** equal sections **and** zero media of the client's own. The art director
scores the cluster.

---

## 2 · The fingerprint script (run it before you look)

Paste into the console of any built page. It counts the measurable tells of this chapter, prints a score from 0 to 12
and, separately, the owner's-rule blocker (section 0). **Reading:** any blocker → fix before anything else;
score 0–3 pass, 4–5 look again, ≥ 6 generated look. Fix the causes, not the score.

**Status: sketch.** The logic was checked on two small test pages (one built to trip every flag, one clean); the
thresholds are uncalibrated. Calibrate them on the first three studio sites and write the date here.

```js
// slop-fingerprint.js · paste into DevTools; prints the measurable tells of chapter 08 (sketch, thresholds uncalibrated)
(() => {
  const els = [...document.querySelectorAll('body *')].slice(0, 4000);
  const cs = (n) => getComputedStyle(n);
  const vis = (n) => { const r = n.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const first = (v) => v.split(/,(?![^(]*\))/)[0].trim();        // first item of a CSS list, commas inside () kept
  // 1 · one easing for everything: share of animated elements on the framework default curve
  const curves = {};
  els.forEach((n) => { const s = cs(n); if (parseFloat(first(s.transitionDuration)) > 0) {
    const k = first(s.transitionTimingFunction); curves[k] = (curves[k] || 0) + 1; } });
  const animated = Object.values(curves).reduce((a, b) => a + b, 0);
  const defaultShare = animated ? (curves['cubic-bezier(0.4, 0, 0.2, 1)'] || 0) / animated : 0;
  // 2 · every heading size a framework step (Tailwind text-* in px)
  const steps = new Set([12, 14, 16, 18, 20, 24, 30, 36, 48, 60, 72, 96, 128]);
  const heads = [...document.querySelectorAll('h1,h2,h3')].filter(vis);
  const stepShare = heads.length ? heads.filter((h) => steps.has(Math.round(parseFloat(cs(h).fontSize)))).length / heads.length : 0;
  // 3 · eyebrows: small tracked caps directly before a heading (allowed; many by reflex add points)
  const isLabel = (n) => { if (!n || !vis(n)) return false; const s = cs(n), fs = parseFloat(s.fontSize);
    const ls = parseFloat(s.letterSpacing) || 0;                     // 'normal' → 0
    return fs <= 14 && s.textTransform === 'uppercase' && ls / fs >= 0.08 && n.textContent.trim().length <= 60; };
  const eyebrows = heads.filter((h) => isLabel(h.previousElementSibling)).length;
  const heroEyebrow = heads.some((h) => h.tagName === 'H1' && isLabel(h.previousElementSibling));
  // 4 · mixed voice inside a heading: a run in another family, style or weight (owner's rule; colour may differ)
  const mixed = (h) => { const s = cs(h); return [...h.querySelectorAll('*')].some((c) => { const t = cs(c);
    return vis(c) && c.textContent.trim() && (t.fontFamily !== s.fontFamily || t.fontStyle !== s.fontStyle ||
      t.fontWeight !== s.fontWeight); }); };
  const mixedHeads = heads.filter(mixed).length;
  const heroMixed = heads.some((h) => h.tagName === 'H1' && mixed(h));
  // 5 · section rhythm: largest / smallest block over 120 px
  const secs = [...new Set(document.querySelectorAll('main > *, section'))]
    .map((n) => n.getBoundingClientRect().height).filter((h) => h > 120);
  const spread = secs.length ? Math.max(...secs) / Math.min(...secs) : 0;
  // 6 · only the usual Google faces
  const fams = [...new Set([...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family.replace(/"/g, '')))];
  const usual = /^(Inter|DM Sans|Fraunces|Playfair Display|Cormorant Garamond|Karla|Poppins|Montserrat|Manrope|Outfit|Plus Jakarta Sans|Space Grotesk|Lora|Fredoka|Nunito( Sans)?|Lato|Open Sans|Roboto)$/;
  const usualOnly = fams.length > 0 && fams.every((f) => usual.test(f));
  // 7 · media of its own
  const media = document.querySelectorAll('img, video, canvas, svg image').length;
  // score 0–12; the owner's-rule flag is reported as a blocker, not points
  const score = (defaultShare > 0.8) * 2 + (stepShare > 0.8) * 2 + (eyebrows > 2) + (eyebrows > 5) +
    (spread > 0 && spread < 2.5) * 2 + usualOnly * 2 + (media < 4) * 2;
  const blockers = [heroMixed && 'mixed voice in H1'].filter(Boolean);
  const verdict = blockers.length ? 'BLOCKER (owner\'s rule)' : score >= 6 ? 'generated look' : score >= 4 ? 'look again' : 'pass';
  console.table({ defaultShare: defaultShare.toFixed(2), stepShare: stepShare.toFixed(2), eyebrows, heroEyebrow,
    mixedHeads, heroMixed, sectionSpread: spread.toFixed(1), fonts: fams.join(' + ') || '(none loaded)', media, score,
    blockers: blockers.join(', ') || '–', verdict });
  return { score, blockers, verdict };
})();
```

The finished script was not run on the reference sites; its inputs were. From the measured data (03.12.2026): the
default-curve share, the framework-step type and the section spread all land on the "slop" side for Velogusto, the
Bolt template and the Lovable bakery template, and on the "crafted" side for Bernice and Casa Momo. Known limits: an
eyebrow wrapped in its own `<div>` next to a heading wrapper is missed (look by eye); a link inside a heading in another
weight counts as mixed voice (check it); Framer sites load Inter as a fallback face, so read the font list by eye.

---

## 3 · The catalogue

Each entry: **Why it reads as AI · When it is fine · Crafted alternative (concrete) · Measured**.
Numbers in brackets continue SLOP.md's list so the two files can be cited together (S34–S97).

### A · Layout and page architecture

**S34 · The eyebrow above every heading.** 11–14 px, caps, tracking 0.12–0.3 em, accent colour, then the H2.
- Why AI: it is the cheapest way to make a block look "designed", so generators put it on every section.
  Bolt template: 5 eyebrows in 6 sections. Velogusto: one above every H2.
- Fine when: it carries data the reader uses: "N° 3 — Seit 1987", "Mo–Fr 7–18 Uhr", a chapter number in a story.
- Crafted: a running head in the margin (rotated 90°, 12 px, fixed to the left edge), or no label at all. Let the
  heading's size and position say what the section is. Keep the ones that carry information, in the hero too
  (T1); delete the ones that only decorate. Labels for data that do not sit above a heading (hours, weights, dates) are not counted.
- Measured: Bolt 5, Velogusto 4, Terranoir 6+; Bernice 0, Casa Momo 1 (a count chip with the real number of apartments).

**S35 · Status pill with a dot above the headline.** A dot, then an opening claim and a season or booking year.
- Why AI: it imitates the "new release" pill of SaaS launches. In the Velogusto hero it is pink, tracked caps, 12 px.
  Above the H1 it is also a T1 blocker.
- Fine when: it changes in real time (a live "open now / closes at 18:00" computed from the hours).
- Crafted: wire it to the data. `const open = isOpen(hours, new Date())` → "Jetzt offen · bis 18 Uhr", placed beside
  the phone action, in the header or as a label above the hero line. If you cannot compute it, delete it.

**S36 · Hero stat row.** Two or three counts and a percentage in a row under the hero (a flavour count with a plus,
"100 %" of a quality, an icon item).
- Why AI: numbers make a hero look substantial, so generators invent things to count. A percentage with nothing
  measured ("100 % craft") gives it away.
- Fine when: the number is sourced and surprising (a bakery that has used the same starter for 41 years).
- Crafted: one number, set as an image (120–200 px), with its unit in words beside it, placed where the story needs it,
  usually not in the hero.
- Measured: Velogusto (two stats + icon item; wraps to 2 lines at 390 px). Bolt: a micro-trust row of three short
  claims (no card needed, a compliance badge, a setup time).

**S37 · The safe 50/50 split hero.** Text block left (≈ 560 px), rounded photo right (radius 16–24 px), both vertically
centred, 120–160 px top padding.
- Why AI: it is the median of every hero in the training data. It is not wrong, just undecided.
- Fine when: the photo is so strong it earns half the screen, and it bleeds to the edge without a radius.
- Crafted: decide the weight. Either the image takes the full first screen and the type sits *in* it (Bernice:
  172.8 px caps over a top-down shot of cake slices), or the type is the image (Casa Momo's 180 px wordmark) and the
  photo comes second.
- Measured: Lovable bakery template (text 32–700 px, image 752–1408 px, radius ≈ 16 px).

**S38 · Section header with a hairline running to the right edge.** A generic two-word heading, then a rule to the edge.
- Why AI: a builder pattern to "anchor" headings. Lovable bakery template: every H2 has it.
- Crafted: use the grid. Let the heading hang into the margin column, or start the content on the same baseline as
  the heading. A rule is fine when it is the page's single structural device (a menu like a printed card).

**S39 · Centred section intro trio** (eyebrow + H2 + grey subline, max-width 640 px, centred) on every section.
- Why AI: one component reused N times, so the page has one rhythm.
- Crafted: decide alignment per scene: a left-aligned statement, a right-aligned heading (Casa Momo sets its one-word
  apartments heading at 72 px flush right over a full-width gallery), a heading that sits inside the image.

**S40 · Numbered card grid "01–06" with an ↗ in each corner.**
- Why AI: it reads as "editorial", so generators reach for it. The numbers order nothing.
- Fine when: the order is real (steps of a booking, days of a course).
- Crafted: if there is no order, there is no number. Six equal cells → one big item + a list of five.
- Measured: Bolt template "reasons" grid, 3 × 2 cells, each with a number and arrow.

**S41 · Zig-zag rows** (image left/text right, then swapped, × 3–4).
- Why AI: it is the default "about/features" structure. It produces equal-height blocks.
- Crafted: one long collage where images overlap at different scales and the text wraps through them; or a pinned
  scene where one image transforms while 3 short texts pass.

**S42 · Bento grid by default.** 6–9 rounded tiles of mixed size, each a "feature".
- Why AI: it was the 2024 Apple keynote look and is now every builder's "modern" section.
- Fine when: the content *is* a set of differently sized things (a menu with one signature item and many small ones),
  and the sizes mean something.
- Crafted: a printed-menu layout, a table, a shelf. The form follows what is being sold.

**S43 · Everything inside one 1 152–1 280 px container.**
- Why AI: Tailwind `max-w-6xl/7xl` with `px-8`. Measured: Bolt template content 139–1291 px (1 152 px); Velogusto
  112–1328 px (1 216 px). Nothing touches the edge.
- Crafted: 3 widths minimum: full-bleed (images, films, marquee type), wide (1 360–1 400 px), text (60–72 ch). At least one
  element per page crosses the container on purpose.

**S44 · Sections of almost equal height.** (Complements SLOP #9 with a number.)
- Measured spread (largest / smallest section over 120 px): Velogusto 1.9, Bolt 1.6, Durable 2.8; Bernice 4.4, Bucks
  12.3, Casa Momo 34.
- Crafted: plan heights on the storyboard: one breath (< 400 px, one sentence), one long scene (≥ 2 × viewport, pinned),
  one dense list. Target spread ≥ 4 *(studio rule)*.

**S45 · Sticky header with blur and a hairline border.** `backdrop-blur-md bg-white/70 border-b`.
- Why AI: the default nav of every template (measured on all three Lovable sites and Bolt).
- Crafted: a nav that belongs to the concept: hidden on scroll down, back on scroll up, 11–14 px links; or no bar at
  all, just the wordmark and one action pill (Casa Momo: three quiet links + a cream booking block with an arrow).

**S46 · The closing CTA band.** A full-width coloured band "Ready to …?" + button, just before the footer.
- Crafted: end the story where it ends. The last scene *is* the action ("Samstag, 7 Uhr: das erste Blech kommt aus dem
  Ofen. Brot vorbestellen →"). A closing band is fine when it carries the address and hours in big type.

**S47 · Four-column footer with a newsletter box** (a "stay updated" invitation) for a business that sends no newsletter.
- Crafted: footer = address, hours, phone, map link, Impressum, Datenschutz. Newsletter only if it exists.

**S48 · Builder chrome left in.** The builder's "edit with" badge (all four Lovable pages), a chat bubble inviting
questions in Indonesian (Terranoir).
- Crafted: remove every element the client did not ask for. A chatbot on a bakery page is a decision; make it, or
  don't ship it.

**S49 · Dark-mode toggle on a small-business site.** *(editorial experience, not measured)*
- Why AI: the code template ships with it. A bakery's brand does not have two moods.
- Crafted: one designed theme; respect `prefers-color-scheme` only if both themes are art-directed.

### B · Colour

**S50 · The 2026 "artisan default": cream + forest green + terracotta.**
- Why AI: it replaced purple as the builders' "tasteful" palette. Measured: Lovable bakery template
  oklch(0.96 0.018 95) + oklch(0.30 0.045 152); Terranoir oklch(0.967 0.012 78) + oklch(0.59 0.09 50) terracotta + olive;
  Velogusto lab(97.8 0 7.7) cream + teal-green.
- Fine when: the cream and green are *sampled* from the client's world (the shop's painted tiles, its paper bags).
- Crafted: photograph three materials of the business (crust, apron, counter, wall paint), sample the ground, the ink
  and one accent from those photos, then shift lightness to hit contrast. Write the source next to each token:

```css
:root {
  /* sampled 12.11. from the shop: limewashed wall, rye crust, enamel sign */
  --ground: oklch(0.93 0.022 82);   /* wall, darkened 2 % to hold white type */
  --ink:    oklch(0.24 0.035 45);   /* crust shadow, 13.1:1 on ground */
  --signal: oklch(0.62 0.17 32);    /* sign red; ≤ 4 % of the page outside its one flood */
}
```

**S51 · Opacity tints for every soft surface.** Badges and chips at `bg-primary/10`, overlays at `/5`, `/20`.
- Why AI: shadcn/Tailwind idiom; measured on Terranoir (oklab … / 0.1 and / 0.05 as top-8 colours) and Velogusto.
- Crafted: mix real colours (`color-mix(in oklch, var(--ground) 88%, var(--signal))`) so tints keep their hue on
  photos, and keep the count of surface colours ≤ 5.

**S52 · Pastel duo without a reason.** Pink + mint cards alternating (Velogusto: 4 menu cards, pink/mint/pink/mint).
- Crafted: colour carries meaning (one colour per product family, per day, per room), or the cards share one colour.

**S53 · Zinc on zinc.** Text rgb(161 161 170) on rgb(10 10 11): 7.5:1 passes, but every paragraph is the same grey and
nothing is white. Measured: Bolt template body in grey, headings off-white, one blue.
- Crafted: on dark grounds use three text levels on purpose (100 %, 72 %, 48 %) and a ground with hue
  (ink blue, bitter-chocolate brown, bottle green), never neutral 10/10/11.

**S54 · Accent glow.** `shadow-[0_0_40px_rgba(accent,0.5)]` on buttons, a blurred radial blob behind the hero.
- Crafted: light comes from the scene (a sun stripe across the page, the glow of an oven mouth in the photo), not
  from UI elements.

**S55 · Up/down ticker colours** (green "+12.4 %", red "−0.4 %") on pages that show no data.
- Measured: Bolt template's fake dashboard. On a small-business site this appears as fake "growth" numbers.
- Crafted: show no numbers you cannot source (SLOP D22 applies).

**S56 · Grain overlay and mesh gradient as "texture".** *(editorial experience, not measured)* Fixed SVG noise at 4–8 %
over everything plus a 3-stop mesh.
- Fine when: the concept is film or print (the reason is written in CONCEPT.md) and the grain matches the
  photography's grain. House limit: static, ≤ 7 %; animated only when the concept *is* film (07 §3.24).
- Crafted: texture from the subject: scanned flour on black paper, a macro of the linen, a real paper texture under
  the menu.

### C · Typography

**S57 · The builders' "taste" pairings.** Fraunces + DM Sans, Cormorant Garamond + Karla/Inter, Playfair Display +
Inter/system, Fredoka + Inter for "playful", Space Grotesk/Outfit/Manrope/Plus Jakarta for "modern".
- Why AI: these are the first answers to "pick a characterful Google Font", so every generator pick lands on them.
  Measured: one pairing per Lovable site, all from this list.
- Fine when: used against type (Fraunces at its "soft, wonky" axes, set at 220 px with optical size 144) and paired
  with a face nobody expects.
- Crafted: start from the business. A tile shop → a grotesk with squared counters; a 1960s barber → a period
  condensed; a Konditorei → a high-contrast didone. Sources beyond the top 30: Fontshare, Velvetyne, Collletttivo,
  Production Type, Pangram Pangram (check licences). Self-host (SLOP #29).

**S58 · Every size is a framework step.** 72/48/24/16 px with leading 0.95/1.0/1.33/1.5 = `text-7xl/5xl/2xl/base` +
`leading-none/tight`.
- Measured: Velogusto exactly (72/68.4, 48/48, 24/32, 16/24); Durable 48/24/18. Crafted sites: Bernice 172.8 / 26.4,
  Bucks 99.99 / 40.0 (fluid `calc`), Casa Momo 180 / 72 / 28.8 / 21.6.
- Crafted: a fluid scale computed from the concept, with one jump that is far bigger than the rest. House floors
  (09 §0.1): hero ≥ 96 px at 1440 and ≥ 42 px at 390, section display ≥ 72 px, body 17–18 px, a separate spoken role
  24–42 px for story paragraphs, display line height ≥ 0.80.

```css
:root {
  --step-0:  clamp(1.0625rem, 1rem + 0.15vw, 1.125rem);  /* body 17 → 18 px */
  --t-say:   clamp(1.5rem, 1rem + 1.8vw, 2.625rem);      /* spoken role 24 → 42 px (01 --t-say) */
  --display: clamp(2.6rem, 1rem + 5.2vw, 5.5rem);        /* section display 42 → 88 px; ≥ 72 px from ≈ 1080 px wide */
  --poster:  clamp(4.2rem, 1rem + 12vw, 11.5rem);        /* hero 67 → 184 px: the one jump */
}
.poster { font-size: var(--poster); line-height: .86; letter-spacing: -.035em; text-wrap: balance; }
```

**S59 · Leading 1.0–1.1 on display.** Velogusto h2 48/48 (1.0), Bolt h2 48/48 (1.0).
- Crafted: display 0.80–0.95 (Bucks 0.88). Below 0.80 only for caps that were tested with Ä Ö Ü (03 §4.2).
  Bernice's 0.60 caps at 1440 and 390 are documented, not a recipe: German capitals with umlauts collide at that
  leading.

**S60 · Inter cosplaying a display face.** Inter 600 at 104 px with −4.5 % tracking (Bolt).
- Why AI: tighten the UI font and call it display.
- Crafted: a real display cut (Inter Display at least, better a face drawn for size). UI font stays at ≤ 20 px.

**S61 · 900-weight serif on everything.** Velogusto: Fraunces 900 on h1, h2 *and* every card title (24 px).
- Crafted: weight contrast works *between roles*, never inside one headline: 900 on the one poster line, 400 for
  the spoken paragraphs, 500 for labels and UI. Never the same weight at 72 px and 24 px, and never a second weight
  or an italic for one word of a heading (T2).

**S62 · Accent colour on the last words of the headline.** Bolt: last three words in blue; Velogusto: the brand name
in pink italic plus an exclamation mark.
- Why AI: the most frequent "two-tone headline" in the training data, applied to whatever words come last. Its
  "upgrade", one word switched to a serif italic, is banned by the owner (T2). The family/italic mixes measured on
  Lando Norris and Daylight (CRAFT-FLOOR §2) are documented, not a recipe.
- When it is fine: a colour difference is a tool (owner's decision 03.12.2026), the hero included, when it carries a
  real second thought: mochi-squad.com's grey second line, a colour that *is* the subject (the one red of a
  sign-maker). Not as the reflex accent on every headline.
- Crafted: one face, one weight, one style, and make the meaning carry by layout and words:
  1. **Break the line** so the key word starts or ends a line (`<br>` placed by hand, `text-wrap: balance` off for
     that line).
  2. **Scale** the line until two or three words fill the measure; the important word gets the line to itself.
  3. **Place** the line against the image: it crosses the photo's edge, or sits in the calm area of the scene.
  4. **Rewrite**: a concrete fact needs no typographic help ("gebacken um vier" beats any italic "frisch").

```css
/* one voice: the meaning is carried by the break and the scale, not by a second face */
.poster { font: 800 var(--poster)/.86 "Grotesk X", sans-serif; letter-spacing: -.04em;
          color: var(--ink); max-width: 11ch; }
.poster .line { display: block; }        /* lines are set by hand in the HTML, one span per line */
```

```html
<h1 class="poster"><span class="line">Roggen aus</span><span class="line">der Uckermark,</span>
  <span class="line">gebacken um vier.</span></h1>
```

**S63 · Gradient text** (`bg-clip-text text-transparent bg-gradient-to-r`). *(Known; counted here because builders
still emit it on "premium" prompts.)* Crafted: solid ink. Use an image or a film inside letterforms only as the one
signature moment (`background-clip: text` with a real video frame, once).

**S64 · Script "handwriting" as personality.** Terranoir's hero image carries several baked-in script lines (a
feel-good wish with a heart), next to a separate 136 px wordmark.
- Crafted: handwriting only if it is the owner's (scanned, vectorised) or a lettering artist's, used once.

**S65 · Straight quotes and wrong German quotes.** `"…"` in testimonials (Bolt); `„…"` mixed low-9 + straight
(Velogusto tagline).
- Crafted: „deutsche Anführungszeichen“, ‚halbe‘, « » for French menus; `hanging-punctuation: first` on pull quotes;
  `font-variant-numeric: tabular-nums` in price lists; narrow no-break space in "7–18 Uhr".

**S66 · Tracked caps buttons in 11–12 px** (Terranoir: an Indonesian "order now" with an arrow) next to 16 px body.
- Crafted: buttons are typography of the page: same family as the voice, 15–18 px, sentence case in German, the
  arrow drawn to the cap height.

**S67 · Body 16/24 everywhere.** All six AI sites. Crafted references: Bernice 17.6 px, Casa Momo's story text ≈ 28 px
(estimated from the screenshot) in a 600 px column.
- Crafted: body stays 17–18 px / 1.5–1.6; story paragraphs move to the separate **spoken role** (`--t-say` from 01, 24–42 px,
  1.25–1.4 leading, 24–36 ch columns); UI text 14–16 px. The tell is not the body size, it is that
  there is only one text size for everything.

### D · Imagery

**S68 · AI-generated hero image with baked-in fake typography.** Terranoir: the hero photo contains a second logo,
taglines and product labels rendered *into the image*, under a live-text logo. Two wordmarks, half-legible script.
- Why AI: diffusion models invent signage; the builder accepts the first image.
- Crafted: never a generated image of the client's own product, shop or people (it misrepresents what they sell).
  Generated imagery only for abstract material (a texture, a sky) and declared in CONTENT-SOURCES.md.

**S69 · The symmetric one-point AI interior.** Bellanova: a gallery with perfect central perspective, identical spot
lights, mirror floor, abstract "expressionist" canvases with no artist.
- Tells to look for: symmetry, glossy floor reflections, paintings that resemble no one's work, light from nowhere.
- Crafted: the real room, photographed at the hour it looks best; if there is no room yet, show the plan, the
  materials, or the street.

**S70 · Darkened stock photo behind centred text.** Durable: laptop-and-hands stock under a green overlay at
≈ 60–80 %, with a 48 px headline centred on it.
- Crafted: if the photo must be darkened by more than 40 % to hold text *(studio rule)*, it is the wrong photo or the wrong place for
  text. Choose an image with a calm area, or put the type beside it.

**S71 · The same 20 "moody sourdough" photos.** Dark background, scored boule, side light, shallow depth.
  Measured: Lovable bakery template hero and card images are this genre.
- Crafted: shoot the client's own loaf (a phone in window light, then graded with `grade.py`); show what is particular:
  the crooked shelf, the starter jar with its name on tape.

**S72 · Gradients and blank shapes standing in for photos.** Terranoir's gift-card preview: a brown gradient
"envelope". (CRAFT-FLOOR §1 already makes this a blocker; listed for the scan.)

**S73 · Icon in a tinted rounded square** (Lucide, 24 px, stroke 2, inside a 48 px `bg-primary/10` square), above every
card title. *(seen on the Lovable bakery template for location and cart; widespread)*
- Crafted: icons only where they speed scanning (allergen marks on a menu). Drawn for the brand, or a set with a point
  of view (one weight, one corner style), used ≤ 8 times.

**S74 · Coloured-dot avatars.** Bolt: three testimonials with a blue, a grey and a blue circle instead of faces.
- Crafted: a real face with permission, or a quote that stands alone with name, place and date.

**S75 · Isometric 3D illustrations / clay characters bought for "fun".** *(editorial experience, not measured)*
- Crafted: 3D only when it is the product or the place (THREE.md); illustration from one hand.

**S76 · No media at all.** Velogusto and the Bolt template: 0 `<img>`, 0 video. The page is type and boxes.
- Crafted references: Bernice 105 images, Bucks 72 images + 26 videos, Casa Momo 29 images + 1 film.
  Floor: one real image or film per scene.

### E · Motion

**S77 · One easing for every element.** 150 ms `cubic-bezier(.4,0,.2,1)`: measured as 86 % (Velogusto), 85 % (Lovable
bakery), 94 % (Durable) and 100 % (Bolt) of all transitions.
- Fine for: hover colour on small UI (Bucks uses it for 37 of 40 transitions, next to custom motion elsewhere).
- Crafted: the house token set of 05 §0, assigned per role. The concept names the *verbs* (the dough rises, the
  slip slides), not new curves; there is one token file for the whole handbook.

```css
/* tokens are defined once in 05 §0: --ease-out, --ease-curtain, --ease-quint, --ease-snap, --ease-soft */
.line > span { transition: translate 1s var(--ease-out); }           /* reveals ("rise"), 0.9–1.2 s */
.wipe        { transition: clip-path 1.1s var(--ease-curtain); }      /* masks and wipes */
.btn         { transition: scale .16s var(--ease-quint); }            /* press in 160 ms, out 280 ms */
.panel       { transition: translate .7s var(--ease-snap); }          /* menu panels, page cuts 0.6–0.8 s */
.fade        { transition: opacity .4s var(--ease-soft); }            /* opacity only */
/* linear only inside scrubbed timelines and time-like loops (steam, marquee) */
```

  Measured reference: Bernice runs 205 transitions on one custom curve at 0.4/0.5/0.6/0.8 s and 80 at 3 s ease-out
  (slow drifts). None on the default.

**S78 · `opacity 0 → 1, y 20 → 0` on every block, 0.5 s, stagger 0.1.** (SLOP #25 names "fade-up on everything";
this is its exact parameter set, the Framer Motion `whileInView` default.)
- Crafted: verbs per role. Headline: lines rise from a mask (`clip-path: inset(0 0 100% 0)` → `inset(0)`, 1.0 s
  `--ease-out`, 80 ms per line). Images: scale 1.12 → 1 (never above 1.2) inside a fixed frame while the frame wipes in. Lists: no
  animation, they are read. Use scroll-driven CSS where it suffices:

```css
@media (prefers-reduced-motion: no-preference) {
  .frame img { animation: settle linear both; animation-timeline: view(); animation-range: entry 0% cover 45%; }
  @keyframes settle { from { scale: 1.14; filter: saturate(.6) brightness(.85); } to { scale: 1; filter: none; } }
}
```

**S79 · Hover lift on every card.** `hover:-translate-y-1 hover:shadow-xl` (4 px up, bigger shadow).
- Crafted: hover reveals something: the cross-section of the loaf, the price, a second photo; or the cursor becomes a
  label (only per 05 §26: it must mean something in the concept, never on text or form fields). Movement ≤ 6 px,
  shadows unchanged.

**S80 · Count-up numbers.** Stats that roll from 0 on view. *(editorial experience, not measured)*
- Crafted: numbers that matter are set still and large; if they move, they move with meaning (a clock that runs to 48 h
  as the dough section scrolls).

**S81 · Typewriter or rotating word in the headline** ("We make [bread|cakes|coffee]"). *(editorial experience)*
- Crafted: one fixed sentence. Motion belongs to the scene, not the grammar.

**S82 · Infinite logo/word marquee at 20–40 s per loop**, as the second section.
- Measured: Bolt template (invented wordmarks), Bucks (a real offer strip in the top bar: that is fine, it is
  information).
- Crafted: a marquee only for real, changing content (today's bakes), at a reading speed (≤ 60 px/s, *studio rule*), paused on hover
  and for reduced motion.

**S83 · Spinning conic-gradient border on the "featured" card.** *(editorial experience)* Crafted: emphasis by size and
position, not by animated outlines.

**S84 · Scroll-down chevron bouncing at the bottom of the hero.** *(editorial experience)* Crafted: let the next
scene peek 8–15 % into the first screen so scrolling is obvious.

### F · Components and content blocks

**S85 · The diverse invented-name set.** Lovable bakery: three reviewers as first name + initial; Bolt: three full
names, one per apparent background. The same South Asian first name appears in templates from two different builders.
- Why AI: models pick one name per "group" so the set looks inclusive. Initials after the first name try to make the
  reviews look real.
- Crafted: Bernice shows **press** quotes with the outlet's real wordmark (Eater, Time Out, a local blog), each linked.
  For a small business: 2–3 Google reviews quoted with name as shown, date, star count and a link to the source.

**S86 · Invented client wordmarks.** Bolt: eight one-word "company names" in grey Inter, looping in a marquee: Latin and
sci-fi nouns about space, geometry, weather and electricity, the model-default vocabulary for startup names. None of them
is a real customer.
- Crafted: suppliers and partners the business really has ("Mehl: Mühle X, Brandenburg"), shown as named facts in text,
  or as logos with permission.

**S87 · The AI menu.** A lavender-and-honey coffee, a cardamom bun, a "country" sourdough, salted caramel on
something: the same small set of items in every bakery template (Lovable bakery: three of these in the first row).
- Crafted: the client's actual menu, with their names, prices and days ("Roggenkruste, nur Fr + Sa"). No list, no
  section.

**S88 · 555 numbers and placeholder addresses that look real.** Lovable bakery: a "(510) 555-…" phone and an Oakland
street address in the footer; "© 2025" a year out of date.
- Crafted: CONTENT-SOURCES or `[PLACEHOLDER: Telefon]`, highlighted in a colour nobody would ship. Year via
  `new Date().getFullYear()`.

**S89 · Three pricing tiers with "Most popular" for a business that has a price list.** (Bolt has a pricing section; on
small-business prompts builders produce "Basic / Standard / Premium" bread boxes.) *(the bread-box case is editorial
experience)*
- Crafted: a price list typeset like a menu (tabular numerals, leaders, 2 columns), or a single offer.

**S90 · "How it works" in three steps** (1 Order · 2 We bake · 3 You enjoy).
- Crafted: only if the process is not obvious. Then show it as a scene with time ("bis 14 Uhr bestellt → ab 7 Uhr
  am nächsten Morgen abholbereit").

**S91 · Placeholder voice in form fields.** Terranoir: greeting-card phrases (a dedication, a warm sign-off) as field
placeholders.
- Crafted: placeholders show format ("z. B. 0171 …"), labels sit above, errors say what to fix.

### G · Copy (only what VOICE.md and SLOP.md do not list)

German, from editorial experience with generated small-business copy *(not measured on German AI sites in this round)*:

| Tic | Why it reads as AI | Crafted alternative (example built for a fictional client) |
|---|---|---|
| „Herzlich willkommen bei Bäckerei X!“ as H1 | Greets instead of telling; brand + exclamation | „Bäckerei X backt seit 1987 an der Ecke Lindenstraße, ab 6 Uhr.“ |
| „Ihr Partner für Brot und Gebäck in Y“ | Service-industry boilerplate; nobody calls a baker a partner | „Brot aus Y, für Y, zu Fuß von der S-Bahn in vier Minuten.“ |
| „Qualität, die man schmeckt“ | A claim in the form of a slogan, used by thousands | Name the cause of the taste: „Der Roggen kommt aus der Uckermark, gemahlen eine Woche vor dem Backen.“ |
| „mit viel Liebe zum Detail“, „mit Herz und Hand“ | Unprovable warmth | One detail as proof: „Jedes Etikett schreibt Frau K. mit der Hand.“ |
| „Erleben Sie den Unterschied“ | Asks the reader to supply the difference | Say the difference. |
| „Ihre Zufriedenheit ist unser Anspruch“, „bei uns in besten Händen“ | Insurance-brochure German | Promise something checkable: „Ist ein Brot nicht gut, bringen Sie es zurück.“ |
| „kompetent, zuverlässig und freundlich“ | Triad of virtues (VOICE covers the triad; these three are the German default) | Show one with a fact: „Rückruf am selben Tag, auch samstags.“ |
| „Lassen Sie sich verwöhnen“, „Gönnen Sie sich …“ | Wellness-ad imperative | Describe what happens: „Der Kaffee kommt in der Tasse, die Brötchen im Korb.“ |
| „Wir freuen uns auf Ihren Besuch!“ as last line | Closing formula, adds nothing | End on the useful fact: address, hours, the way in. |
| „rundum“, „ganzheitlich“, „individuell“, „professionell“ | Adjectives every competitor also claims | Delete; if the sentence collapses, it had no content. |
| Section names „Unsere Leistungen“, „Über uns“, „Warum wir?“ | Navigation words used as headings | Headings that say something: „Was es samstags gibt“, „Wer hier backt“. |
| Du/Sie switching inside the page | Two prompts stitched together | Decide once, in the concept. |

English, measured and from experience. The patterns are described, not quoted: no copy from the measured sites is
reproduced here.

| Pattern | Where | Crafted alternative |
|---|---|---|
| An invitation to "discover" the brand's taste, with an exclamation mark, as H1 | Velogusto (Polish original, same structure) | A plain fact about where and when |
| A promise to know something before everyone else | Bolt hero | A sentence a customer would say |
| Two parallel participle phrases (built for one thing, designed for another) | Bolt section intro | One concrete benefit |
| A price compared to something it is "not" (a "not X but Y" construction) | Bolt pricing | State the price |
| "One platform replaces N tools" without naming them | Bolt | Name the tools if it is true |
| A two-part staccato tagline: two short noun phrases, each with a full stop | Terranoir | VOICE.md rule 3 |
| Navigation-style headings (what customers say, featured items, find us) | Lovable bakery headings | Headings with content |
| Generic warmth and journey phrases (made with care or love, the journey starting here, "whether you're X or Y", saying goodbye to a problem) | Widespread *(not measured here)* | Delete |

**Grammar fingerprints** (both languages): every heading ends with a full stop (Bolt: all H2s); colon titles
(„Brot: ehrlich gebacken“); every paragraph is exactly 2 sentences; every card text 12–18 words long. Crafted: vary.

### H · SEO slop

**S92 · FAQ written for the crawler.** 6–10 questions nobody asks ("What makes X the best bakery in Y?"), each answer
repeating the city name. SLOP #16 bans the unasked FAQ; this is the keyword version.
- Crafted: 3–5 questions the business really gets (allergens, pre-order deadline, parking), answered in 1–2 sentences,
  marked up as `FAQPage` only if the answers are visible.

**S93 · City-name stuffing** ("…your bakery in Berlin-Mitte… the best bread in Berlin…") 5+ times in body text.
- Crafted: the city in `<title>`, H1 or intro, address, `LocalBusiness` schema. That is enough.

**S94 · Auto-blog.** Durable customer site: a recent-posts block with three cards whose H3s each restate the full
company name ("X Co., Ltd. has been …").
- Crafted: no blog unless the owner will write. Fresh content = the weekly bake list.

**S95 · Schema with invented ratings.** `aggregateRating` with numbers the user did not supply. *(not measured; a
Google guideline violation)* SLOP D22 covers numbers in text; the schema is the hidden version. Check the JSON-LD too.

**S96 · Alt text as keywords** ("bakery Berlin bread fresh bakery") or as nothing ("image").
- Crafted: describe what is in the image for someone who cannot see it: "Roggenlaib, aufgeschnitten, auf Leinentuch".

**S97 · Brand as the only H1.** Terranoir: H1 = brand wordmark at 136 px; the hero sentence is a `<p>`.
- Crafted: the poster line may be the H1 visually; make sure the H1 says what and where (or add a visually-hidden
  completion: "Pâtisserie in Surabaya").

---

## 4 · The crafted alternatives, as recipes

These are the five moves that most often turn a "generated" page into a designed one. Each follows the handbook format.

### R1 · Proof from the source (replaces S7/S14 testimonials, S85, S86)
- **What it is:** a section that shows only proof the client can point to: press, real reviews, numbers from their
  books, certificates.
- **When it fits:** whenever there is at least one real item. When not: no proof → no section. Let the craft scenes be
  the proof.
- **How to build:** 1–3 items, each with source wordmark or name, date, link (`rel="noopener"`), quote ≤ 25 words,
  set at 28–40 px as a statement, not in cards. Cards are allowed if they are big (≥ 520 px wide) and coloured from the
  palette (Bernice, estimated from the screenshot: ≈ 520 px cards, large radius at the top corners only, teal/ink alternation, press logo set large at the foot).
- **Measured:** Bernice (press quotes + outlet logos, horizontal slider). Lovable bakery and Bolt: invented names.
- **Slop vs crafted:** three equal 440 px grey cards signed with a first name and an initial / one press quote from a
  real city guide at 36 px, linked, with date.

### R2 · Colour from material (replaces S50–S56)
- **What it is:** a palette sampled from photographs of the business, with every token noted with its source.
- **How to build:** photograph 3 surfaces in daylight → sample in the photo editor at 5 × 5 px average → convert to
  OKLCH → adjust only L for contrast (AA 4.5:1 body, 3:1 display) → one signal colour on ≤ 4 % of the page area outside
  its one flood moment (floods are counted separately, 09 §0.1). Check
  the area: the measure tool's colour list should show ground ≫ ink > secondary ≫ signal.
- **Measured:** Bucks: near-black rgb(16 11 6) ground (warm, not neutral), cream rgb(245 228 199), then 4 sauce colours,
  one per product. Each colour is a flavour.
- **Slop vs crafted:** cream + forest + terracotta "because bakery" / limewash + rye crust + the enamel sign's red.

### R3 · A type scale with one jump (replaces S57–S62, S67)
- **What it is:** a fluid scale in which the poster size is 6–10 × the body, with display leading 0.80–0.95, set in
  one face, one weight, one style per headline (T2).
- **How to build:** see the `--poster` recipe in S58. Floors: hero ≥ 96 px at 1440 and ≥ 42 px at 390, section display
  ≥ 72 px, body 17–18 px, spoken role 24–42 px. Test at 390 px: no word
  longer than the viewport (German compounds: set `hyphens: manual` and place `&shy;` by hand in long words such as
  „Sauerteig&shy;brot“).
- **Measured (documented, not a recipe for the leading):** Bernice 172.8/0.60 → 66.3/0.60 at 390; Casa Momo 180 px;
  Bolt (AI) 104 px but in Inter.
- **Slop vs crafted:** 72/48/24/16 Tailwind steps / 184 · 88 · 42 (spoken) · 18 fluid with a face chosen from the business.

### R4 · Motion verbs per role (replaces S77–S84)
- **What it is:** a short motion script: which role moves, with which verb, curve and duration. Curves are always
  the 05 §0 token names, never raw `cubic-bezier()` values in component code.
- **How to build:** write the table before coding:

| Role | Verb | Curve | Duration | Reduced motion |
|---|---|---|---|---|
| Poster line | rise from mask, per line | `--ease-out` | 1.0 s, +80 ms per line | instant |
| Image | settle (scale 1.14 → 1 on view timeline) | linear on scroll | scroll-linked | static |
| Signature (steam, flour) | drift | linear loop | 6–12 s | removed |
| Buttons | press 0.97, fill from pointer | `--ease-quint` | 160 ms in / 280 ms out | colour only |
| Panels, menu, page cut | slide | `--ease-snap` | 0.6–0.8 s | instant |
| Masks and wipes | wipe in the subject's shape | `--ease-curtain` | 1.0–1.2 s | instant |
| Lists, prices, hours | none | — | — | — |

- **Measured:** Bernice (one custom curve at 4 durations + slow 3 s drifts); AI sites: one default curve.

### R5 · Page rhythm plan (replaces S39–S44)
- **What it is:** a storyboard line with height, density and alignment per scene before any code.
- **How to build:** write `scene · height · alignment · media · motion verb` for each section, e.g.
  `Ankunft · 100vh · type in image, bottom-left · film 6 s loop · rise` /
  `Teig · 300vh pinned (180vh phone) · left text, right image transforms · 3 photos · settle` /
  `Sorten · auto, dense · menu grid · stills · none` /
  `Wer backt · 70vh · right-aligned portrait bleeding · 1 photo · settle` /
  `Abholen · 50vh · centred address at 64 px · map link · none`.
  Target: spread ≥ 4, at least 3 alignments, at least one bleed; 10–16 desktop screens in total; each pin ≤ 300 vh
  (≤ 180 vh on phones); pinned and horizontal scenes together ≤ 35 % of the page. Ground changes between scenes follow
  06 §3.1 (scrubbed, `color-mix(in oklch)`, text flips at ground L 0.60).
- **Measured:** Casa Momo heights from 133 to 4 500 px; Velogusto 657–1 220 px.

---

## 5 · Second-wave watchlist (what the builders do in late 2026)

Purple bans have worked; the generators moved on. Things that now read as "made by a builder" even though they look
tasteful:

1. Warm cream ground oklch(0.95–0.97, 0.01–0.02, 75–95) (3 of 6 AI sites).
2. Editorial serif from Google at weight 300 (Cormorant) or 900 (Fraunces) as display.
3. A rotated sticker/card at −3° to −6° in the hero (Velogusto's logo card), sometimes with a rotating circular text
   badge. Bernice has a sticker too, a pink disc with a single word: on Bernice it is the one playful accent of a page
   with 105 real photos; on a page with nothing else it is decoration.
4. Fake app/product UI built from divs (Bolt), now in dark mode with a "⌘K" search field.
5. "Editorial" numbering (01–06) and ↗ arrows.
6. Builder-chosen photo genres: dark moody food, symmetric AI interiors.
7. A chatbot pill bottom-right.
8. The "designed" headline: a tracked-caps eyebrow above it that says nothing and one word switched to a serif italic
   inside it. This is the second wave's signature move; the owner banned the italic switch (section 0), and the
   eyebrow only stays when it carries information.

When a client brief says "warm, artisanal, premium", the generator answers with exactly this set. The studio's answer
has to come from the client's material, not from the adjective.

---

## 6 · The art director's self-test (25 questions, before anything is shown)

Answer each with yes/no. Any "no" in **bold** blocks the hand-off; three or more other "no" answers send it back to the builder and
the writer with the question numbers.

**Proof and honesty**
1. **Is every name, quote, number, price, address, phone number and year traceable to CONTENT-SOURCES.md?**
2. **Is there no invented testimonial, logo, client name, rating (also in JSON-LD) or "as seen in"?**
3. Is every image of the client's product, place or people real, and is any generated image declared and abstract?
4. Is the builder chrome gone (badges, chat widgets, template names in `<title>`, demo menu items)?

**Look**
5. Would the page still be recognisably *this* business with the logo removed?
6. Does the palette name its sources (material photos), and is the signal colour ≤ 4 % of the area outside its one flood?
7. Is the display face outside the builders' default list (S57), or used against type with a reason written in the concept?
8. Is the hero line ≥ 96 px at 1440 and ≥ 42 px at 390, section display ≥ 72 px, body 17–18 px, display leading 0.80–0.95?
9. **Does every label above a headline (the hero included) carry real information, with none stamped on every section by reflex?**
10. **Is every headline one face, one weight, one style (fingerprint `heroMixed` false), and does any grey or coloured word or line carry a real second thought?**
11. Are German quotes, dashes, numbers and hyphenation correct (S65)?

**Structure**
12. Does the section-height spread reach ≥ 4, with at least one bleed and three alignments?
13. Is there no 50/50 split hero, zig-zag or bento grid without a reason specific to this client?
14. Is every number on the page sourced, and is there no stat row?
15. Does the page end on the action and the address, not on a generic CTA band or newsletter box?

**Motion**
16. Does the fingerprint script show `defaultShare` under 0.50, and do reveals use the 05 §0 tokens?
17. Do headline, image and list move differently, and do lists not move at all?
18. Does every effect have a `prefers-reduced-motion` path and work at 390 px?
19. Is there no count-up, typewriter, bouncing chevron, spinning border or hover-lift on every card?

**Words**
20. Read aloud: does any sentence match the German or English tic tables (S-G, VOICE.md)?
21. Does every heading say something (no „Über uns“, „Unsere Leistungen“, no English navigation-style headings)?
22. Is du/Sie consistent, and are placeholders formats, not greeting-card text?

**Search**
23. Are FAQ questions real ones, at most 5, visible on the page?
24. Does the city appear in title, intro, address and schema, and no more than twice in body text?
25. Does the fingerprint script report no blocker and a score ≤ 3, and have you looked at the 390 px screenshots yourself?

---

## Sources and method

- Articles cross-checked for the tell list (opinion pieces, not measurement): prg.sh "Why your AI keeps building the same
  purple gradient website" (Tailwind `indigo-500` as the origin of the purple default); 925studios "AI slop design tells".
  Neither was copied; both mostly confirm SLOP.md A1–A6.
- Builder sites found via the builders' own template galleries (Lovable template pages link to `*.lovable.app` demos; the
  Bolt template page links to a `*.bolt.host` demo) and creator portfolios on Contra; the Durable example via a public
  builder-detection index.
- One AI site could not be measured: a Blink-built bakery app (preview returned "Project not found"). One handcrafted
  reference (Oh les Fleurs) loaded without its styles headless and was dropped. v0 templates expose no public demo URL
  without signing in and were not measured.
- Every site was measured 03.12.2026; screens and measurement data are archived internally.
