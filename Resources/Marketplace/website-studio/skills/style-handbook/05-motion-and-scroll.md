# 05 · Motion, scroll choreography and interaction

A working catalogue for the builder and the art director (critique). `creative-development/MOTION.md` sets the principles and the
starter setup, so this chapter does not repeat them. It goes one level deeper: 37 techniques, each with the numbers,
an original recipe, measured references and the line between slop and craft. All recipes were written for this
handbook. None is copied from a measured site.

**How it was measured (03.12.2026).** Headless Chrome at 1440 × 900 (three sites also at 390 × 844) with
a measuring script for computed transitions, libraries, canvases, section heights and screenshots while scrolling. A second
pass downloaded each homepage's own CSS/JS bundles and counted motion tokens: `cubic-bezier()` values, GSAP eases,
durations, staggers, `scrub`, Lenis options, `animation-timeline`, `prefers-reduced-motion` and others. A count of 1
for an ease usually means a library's easing table, not a design choice, so only repeated values count as evidence.
Lusion, Unseen and Exoape use virtual scroll (document height = 900 px), so the screenshot pass only shows their first
screens. Their bundle numbers are still valid. Screens archived internally; references to "screens" below name the
moment, not a file.

**Easing in this chapter.** Every recipe uses the motion tokens of §0 (`--ease-out`, `--ease-curtain`,
`--ease-quint`, `--ease-snap`, `--ease-soft`; GSAP names `'out'`, `'curtain'`, `'quint'`, `'snap'`, `'soft'`). Raw
curves appear only in the measured tables, as documentation of what other sites do, not as a recipe.

---

## Quick reference

| Need | Use | Numbers |
|---|---|---|
| Headline reveal | masked line rise (§1) | 0.9–1.2 s `--ease-out`, 60–90 ms per line; one face, weight and colour in the line |
| Image reveal | clip wipe + inner scale ≤ 1.2 → 1 (§2, §4) | wipe 1.0–1.2 s `--ease-curtain`, settle 1.4–1.6 s `--ease-out` |
| Hover / press | quint micro (§24–25) | 150–220 ms `--ease-quint`, press `scale .97` 80 ms |
| Fade + move | split them (§0) | transform 1.2 s `--ease-out`, opacity 0.4 s `--ease-soft` |
| Signature scene | one pinned, scrubbed driver `--p` 0→1 (§12) | 200–300 vh (phones ≤ 180 vh); all pins + horizontal ≤ 35 % of a 10–16-screen page |
| Ground change | scrubbed OKLCH blend (§18 → 06 §3.1) | 40–60 vh of scroll, text flips once at ground L 0.60 |
| Depth | parallax layers (§17) | 0.8 / 0.9 / 1.0 / 1.15, overscale ≤ 1.2, never on text |
| Smooth scroll | Lenis (§33) | `lerp: 0.1`, `wheelMultiplier: 1`, native touch |
| Big-type ribbon | marquee + velocity (§23) | 60–90 px/s base, + velocity × 0.2, flips with direction |
| Light scroll effects | CSS `animation-timeline: view()` + JS fallback (§34) | Chrome 115+, Safari 26.0+, Firefox 159+ (caniuse, checked 03.12.2026) |
| Preloader | default none (§31, 06 §2) | if earned: ≤ 2.5 s, once per session, no numeric counter |
| SVG filter effect | displacement or gooey (§38) | one element at a time, ≤ 1 viewport, filter off at rest |
| Sound | default none (§39) | opt-in only, ≤ 150 KB, never autoplay |
| Everything | reduced-motion path + transform/opacity only (§35–36) | ≤ 12 animating elements at once on phones |

---

## Measured references (03.12.2026)

| Site | What the numbers say | Art-direction note from the screenshots |
|---|---|---|
| **Lando Norris** (Awwwards SOTY 2025) | 101 elements share **0.75 s `cubic-bezier(.65,.05,0,1)`**, 4 on 0.6 s `(.19,1,.22,1)`. GSAP eases in bundle: `power2.out` ×144, `none` ×72, `power2.inOut` ×62, `expo.inOut` ×48. Durations 0.5 (×87), 2 (×75), 0.6 (×56). Staggers **0.02 / 0.015 / 0.03**. `scrub: true` ×105. Lenis `lerp 0.1`, `wheelMultiplier 1`. 21 canvases. Only **1** `prefers-reduced-motion` hit. Page 13 579 px (10 079 px at 390). | Lime full-screen loader, then a logo mark, then a dark hero. Photos float at different depths over topographic lines. Helmet and face cross the edges of an "on/off track" split. Ground colour changes every chapter: lime, olive-black, grey, off-white, black. |
| **Cuberto** | 30 elements **1.2 s `(.16,1,.3,1)`**, 22 at 0.8 s with the same curve, 29 at 0.4 s `ease`. Overshoot curves `(.34,4.56,.64,1)` for tiny pops. Cursor-follower config: `speed .55`, `ease expo.out`, skew delta max `.15`. View-transition tokens ×11. H1 81 px / 1.0 / −0.81 px (46.8 px at 390). | The homepage is more templated than its reputation: centred H1, stacked service cards, logo row, FAQ. The motion is excellent, the composition is generic. Testimonial notes are scattered at angles. Dark slabs with 40 px rounded tops slide over white. |
| **darkroom.engineering** (the team behind Lenis) | **CSS scroll-driven animations** behind `@supports (animation-timeline: view())`: `@property` numbers, `view-timeline-name`, `animation-range: contain … / cover …`, a per-project wipe `clip-path: inset(100% 0 0) → inset(0% 0 0)`. JS checks `CSS.supports('animation-timeline: view()')` for the fallback. 72 elements at **0.15 s `(.23,1,.32,1)`**. `prefers-reduced-motion` ×15. Pinned project section 2 700 px (3 screens). H1 200 px / 0.8 / −10 px (104 px / −5.2 px at 390). | Brutal red-on-black mono system. Video projects wipe in under huge condensed type. A real activity log. The footer wordmark has a scanline glitch. Its changelog shows a switch to native scrolling on touch devices. |
| **Unseen Studio** | 18 elements 1 s `(.16,1,.3,1)`. GSAP `expo.out` ×45, `power2.out` ×29, `expo.inOut` ×24, `none` ×22. Durations 1 (×59), 0.5 (×35), 0.8 (×21). Stagger **0.03** ×7. `scrub .5` ×3. "velocity" ×199. Full-screen WebGL, virtual scroll. | Not visible headless beyond the first screen. Bundle shows velocity-driven WebGL. |
| **Locomotive** | CSS `(.215,.61,.355,1)` ×46 (cubic out), hovers 0.2 s `(.23,1,.32,1)`. Durations 0.3 s ×28, 0.15 s ×16. GSAP `power1.inOut`. Staggers 0.04 / 0.02. Marquee offset = base delta + **scroll velocity × 0.2**, reversed by direction. Lenis, Barba page transitions (×15). | Huge serif project names between hairlines, used as a hover list. A red WebGL hero. A footer where the address is set in type mixed with pictograms. |
| **Dogstudio** | Transform **1.2 s `(.19,1,.22,1)`** with **opacity 0.4 s `(.25,.46,.45,.94)`**, delays 0.2/0.24 s, so the fade ends early and the movement keeps travelling. 0.6 s `(.165,.84,.44,1)` ×36. The cookie banner offers "Deny" (the tool's decline matcher missed it, nothing was accepted). | A 3D wolf (WebGL) behind a 4-line serif headline. Project names large and dimmed with a hover highlight. |
| **Exoape** | CSS `cubic-bezier(1,0,0,1)` ×9 at 0.5 s, a hard in-out for wipes. `will-change` ×49. H1 **250 px / 0.9 / −11.5 px**. Virtual scroll. | Venice photo, giant three-line headline that scrolls over the image, then a hard cut to white "Work". |
| **14islands** | 101 elements on **1.2 s `ease`** (the default keyword), 77 at 0.3 s `(.25,.46,.45,.94)`. Lenis, Next.js. | A calm, well-photographed grid. Proof that award teams slip into defaults too. We do not copy that part. |
| **Lusion** | CSS `(.4,0,.1,1)` ×32 and `(.35,0,0,1)` ×32 at 0.3–0.5 s. Three.js. One scroll track 39 855 px tall (a virtual-scroll driver). | A rounded hero canvas full of physical 3D objects, then a 144 px statement. |

**The pattern across all nine:** every serious site has **one house curve** for reveals and one for UI. The house
curve is an aggressive ease-out (`.16,1,.3,1` / `.19,1,.22,1` / `.23,1,.32,1`) or a long-tailed in-out
(`.65,.05,0,1` / `1,0,0,1`). Text staggers sit at **15–30 ms**, never 100 ms. Hovers run 150–300 ms. Long reveals run
0.75–1.2 s. Those curves are measurements; the house collapses them into the five tokens of §0.

---

## §0 · The motion system: the handbook's single token table (set this up before any effect)

**What it is.** Curves and durations defined once and used everywhere, the way type sizes are. **This table is the
only place in the handbook where easing curves are defined.** Chapters 01, 03, 06, 08 and 09 name these tokens;
any raw curve elsewhere is a measurement of another site, documented, not a recipe.

| Token (CSS) | Curve | GSAP name | Durations | Use for | Replaces (older chapter values and measured curves) |
|---|---|---|---|---|---|
| `--ease-out` | `cubic-bezier(.16,1,.3,1)` | `'out'` | `--t-reveal` 1000 ms (0.9–1.2 s); `--t-scene` 1400 ms (image settle 1.4–1.6 s) | reveals: line rises, image settle, cards, a new page's title, menu links, release of a magnetic button | `.19,1,.22,1` (08 "rise", Dogstudio), `.2,.8,.2,1` (01), `expo.out`, `power3.out`/`power4.out` |
| `--ease-curtain` | `cubic-bezier(.65,.05,0,1)` | `'curtain'` | 750–1100 ms; shaped masks 1400 ms | masks, wipes, curtains, the menu panel, shared-element morphs, shaped steps inside a scrubbed timeline | `.65,0,.35,1` (06, 08), `power2/3/4.inOut` |
| `--ease-quint` | `cubic-bezier(.23,1,.32,1)` | `'quint'` | `--t-micro` 180 ms (150–220); `--t-ui` 450 ms for drawers, sheets, modals | hover, focus, small UI, drawers and bottom sheets | `.32,.72,0,1` (06 drawer), `.35,0,0,1` / `.4,0,.1,1` (Lusion) |
| `--ease-snap` | `cubic-bezier(.87,0,.13,1)` | `'snap'` | 450–700 ms | page cuts: the covering half of a page transition, a router's curtain-in, a click-triggered circle open, the loader → hero handover | `.76,0,.24,1` (06), `.76,0,.2,1` (Obys), `1,0,0,1` (Exo Ape), `power3.in` on closes |
| `--ease-soft` | `cubic-bezier(.25,.46,.45,.94)` | `'soft'` | 200–400 ms | opacity only, colour and text flips, fading exits | `ease` on colour (01 §7.6 → `var(--t-ui) var(--ease-soft)`), `.2,.7,.2,1` (02 text flip) |
| `linear` | — | `'none'` | bound to scroll | only inside scrubbed timelines, marquees and progress; never on a time-based reveal | — |

One documented exception: `power2.in` inside a scrubbed fly-through (06 §3.8), because flying *into* something
accelerates. No other ease-in is used.

```css
:root{
  --ease-out:     cubic-bezier(.16,1,.3,1);      /* reveals: fast start, very long settle */
  --ease-curtain: cubic-bezier(.65,.05,0,1);     /* masks, wipes, curtains: slow start, decisive end */
  --ease-quint:   cubic-bezier(.23,1,.32,1);     /* hovers, micro, drawers */
  --ease-snap:    cubic-bezier(.87,0,.13,1);     /* page cuts, covers, loader handover */
  --ease-soft:    cubic-bezier(.25,.46,.45,.94); /* opacity and colour only */
  --t-micro: 180ms; --t-ui: 450ms; --t-reveal: 1000ms; --t-scene: 1400ms;
  --stagger-char: 18ms; --stagger-line: 70ms; --stagger-item: 90ms;
}
```
```js
gsap.registerPlugin(CustomEase);                       // the same five curves under their token names
CustomEase.create('out', '.16,1,.3,1');    CustomEase.create('curtain', '.65,.05,0,1');
CustomEase.create('quint', '.23,1,.32,1'); CustomEase.create('snap', '.87,0,.13,1');
CustomEase.create('soft', '.25,.46,.45,.94');
```

**Rule 0.1, split fade and travel.** Opacity reaches 1 within 30–40 % of the movement time. Example: transform 1.2 s
`--ease-out`, opacity 0.4 s `--ease-soft`. (Studio rule: we read this split as the reason Dogstudio's entries feel
expensive and generic fade-ups feel cheap; it is a judgement, not a viewer test.)
**Rule 0.2, one verb.** All reveals on one screen use either `--ease-out` or `--ease-curtain`, not both.
**Rule 0.3, entry slower than exit.** Exits run 60–70 % of the entry time, on the same token or `--ease-soft`.

### Easing table (measured: documented, not a recipe)

What the measured sites use and which house token covers the same job. Build only with the tokens above.

| Curve | Character | Measured on | Duration there | Our token for that job |
|---|---|---|---|---|
| `.16,1,.3,1` | expo-like out, long glide | Cuberto (52 el.), Unseen (18), Lusion | 0.8–1.2 s | `--ease-out` (identical) |
| `.19,1,.22,1` | expo out | Dogstudio transforms, Lando (4) | 0.6–1.2 s | `--ease-out` |
| `.23,1,.32,1` | quint out | darkroom (72 el.), Locomotive hovers | 0.15–0.2 s | `--ease-quint` (identical) |
| `.65,.05,0,1` | slow-in, hard-out curtain | **Lando (101 el.)** | 0.75 s | `--ease-curtain` (identical) |
| `1,0,0,1` | brutal in-out | Exoape (×9) | 0.5 s | `--ease-snap` |
| `.35,0,0,1` / `.4,0,.1,1` | sharp UI out | Lusion (×32 each) | 0.3–0.5 s | `--ease-quint` |
| `.215,.61,.355,1` | cubic out | Locomotive (×46), Dogstudio | 0.3–0.8 s | `--ease-out` |
| `.165,.84,.44,1` | quart out | Dogstudio (36 el.) | 0.6 s | `--ease-out` |
| `.25,.46,.45,.94` | quad out | Dogstudio opacity, 14islands | 0.3–0.4 s | `--ease-soft` (identical) |
| `.34,1.56,.64,1` | back out (overshoot 10 %) | Unseen, Cuberto (stronger variants) | 0.3–0.5 s | none: we do not overshoot; at most a badge pop, never text |
| `linear` / `none` | none | Lando GSAP ×72 | — | `'none'` inside scrubbed timelines and marquees only |

---

# A · Reveals

## §1 · Masked line rise
**What it is.** Each line of a headline sits in a clipped box and rises from 100 % below, line by line.
**When it fits.** Display type of 2–5 lines, on every concept. The line stays one face, one weight and one style;
the rise is the emphasis, not a switched word (owner's rule, CRAFT-FLOOR §2). **When not:** body copy, or more than one headline per
screen at a time.
**How to build it.** Distance 100–110 % of the line height. 0.9–1.2 s `--ease-out`, 60–90 ms per line. Pad the mask
by 0.1 em so descenders (g, y, p) are not cut. Split after `document.fonts.ready`.
```css
.line{display:block;overflow:clip;padding-block:.1em;margin-block:-.1em}
.line>span{display:block;translate:0 110%;transition:translate var(--t-reveal) var(--ease-out);
  transition-delay:calc(var(--i) * var(--stagger-line))}
.is-in .line>span{translate:0 0}
```
```js
const io = new IntersectionObserver(es => es.forEach(e => { if (!e.isIntersecting) return;
  e.target.classList.add('is-in'); io.unobserve(e.target); }), { rootMargin: '0px 0px -12% 0px' });
document.fonts.ready.then(() => document.querySelectorAll('[data-lines]').forEach(el => io.observe(el)));
```
(Line splitting itself: SplitText `mask:'lines'`, `autoSplit:true`, see MOTION.md. All GSAP plugins have been free
since 2025.)
**Measured.** Lando line/char staggers 0.015–0.03. Unseen stagger 0.03 with `expo.out`, 1 s.
**Slop → crafted.** Slop: the whole H1 fades up 30 px in 0.6 s `ease`. Crafted: the lines rise out of their own
baseline, the last line lands 200 ms after the first, and the next element (subline) starts as the last line is 70 %
done.

## §2 · Clip-path wipe
**What it is.** The image is revealed by a moving edge: `inset()` from bottom, side or centre.
**When it fits.** Photos that open a chapter, video tiles, project frames. **When not:** small thumbnails in a grid
(eight wipes at once read as noise; use §4 alone there).
**How to build it.** 1.0–1.2 s `--ease-curtain`. The direction follows the reading or scroll direction (from bottom
on scroll, from left in a horizontal track).
```css
.wipe{clip-path:inset(100% 0 0 0);transition:clip-path 1.1s var(--ease-curtain)}
.wipe.is-in{clip-path:inset(0 0 0 0)}
```
Variants: centre-out `inset(0 50% 0 50%)`, iris `circle(0% at 50% 60%) → circle(75% at 50% 60%)`, rounded frame
`inset(12% 18% round 24px) → inset(0 round 0)`.
**Measured.** darkroom: `inset(100% 0 0) → inset(0% 0 0)` driven by a view-timeline per project. Exoape: wipes on
`(1,0,0,1)` 0.5 s.
**Slop → crafted.** Slop: an opacity fade on a photo. Crafted: an edge travels across the image while the image
inside settles (§4), so the frame and the content move at different speeds.

## §3 · Shaped mask (the subject's silhouette)
**What it is.** The reveal shape comes from the concept: a loaf, a tooth, a key bit, a wine-glass bowl, a house roof.
**When it fits.** Once per site, as an artistic moment. **When not:** repeated on every image, where it turns into a
gimmick.
**How to build it.** SVG silhouette as `mask-image`. Animate `mask-size` from 0 % to 350–450 %, 1.4 s
`--ease-curtain`, centred on the subject's visual weight.
```css
.shape{mask-image:url(assets/img/loaf-mask.svg);mask-position:center;mask-repeat:no-repeat;mask-size:0%;
  transition:mask-size 1.4s var(--ease-curtain)}
.shape.is-in{mask-size:420%}
```
`mask-size` repaints on every frame. Keep the element ≤ 1 viewport and run only one at a time.
**Slop → crafted.** Slop: a blob mask with no link to the business. Crafted: the first photo of the bakery opens
through the outline of the house loaf, and that outline returns later as the favicon and a section divider.

## §4 · Inner scale-settle
**What it is.** The image inside a mask starts at 1.12–1.2 scale and settles to 1 more slowly than the mask opens.
**How to build it.** Mask 1.1 s, image 1.5–1.6 s `--ease-out`, both starting together. `overflow:clip` on the frame.
```css
.frame{overflow:clip} .frame img{scale:1.18;transition:scale 1.6s var(--ease-out)}
.frame.is-in img{scale:1}
```
**When not.** Images under 200 px: the scale change is invisible and only costs paint.
**Slop → crafted.** Slop: `transform: scale(1.05)` on hover only. Crafted: a slow settle on entry, then no hover zoom
at all, or a tiny 1.03 at 600 ms.

## §5 · Blur-in
**What it is.** Text or an image goes from `blur(10–16px)` + `opacity 0` to sharp.
**When it fits.** Dreamy or nocturnal concepts (spa, wine bar, night bakery), short lines of 1–3. **When not:** body
copy, large images on phones (filter on a 1440 × 900 layer costs a lot of GPU), or alongside §1 on the same screen.
**How to build it.** 0.8 s `--ease-out` for blur, 0.4 s for opacity. Drop to `blur(6px)` under 700 px width.
```css
.blur-in{filter:blur(14px);opacity:0;transition:filter .8s var(--ease-out),opacity .4s var(--ease-soft)}
.blur-in.is-in{filter:blur(0);opacity:1}
@media (max-width:700px){.blur-in{filter:blur(6px)}}
```
**Slop → crafted.** Slop: everything blurs in. Crafted: only the one sentence that is meant to feel like waking up.

## §6 · Character stagger
**What it is.** Each letter enters separately (rise, rotate 6–10° on X, or opacity).
**When it fits.** Short words of ≤ 14 characters in display size: a name, a one-word title. **When not:** sentences.
A 40-character line at 30 ms per letter takes 1.2 s before the last letter arrives, and the reader waits.
**How to build it.** Cap the total spread at 400–600 ms: `stagger = Math.min(0.03, 0.5 / chars.length)`. Measured
real values: 0.015 and 0.02 (Lando), 0.03 (Unseen).
```js
gsap.from(split.chars, { yPercent: 120, rotateX: -40, transformOrigin: '50% 100%', duration: 0.9,
  ease: 'out', stagger: Math.min(0.03, 0.5 / split.chars.length) });
```
**Slop → crafted.** Slop: 80 ms per letter, letters fly in from random positions. Crafted: an 18 ms ripple you
barely notice as a ripple, only as liveliness.

## §7 · Counter roll (odometer)
**What it is.** Digits roll in columns like a mechanical counter.
**When it fits.** One or two real numbers that carry the story (founded 1923, 48 h of dough rest). **When not:** stat
rows of four numbers with "+" signs, the classic slop block (SLOP #14, #22).
```js
function odometer(el, value){
  el.setAttribute('aria-label', value); el.textContent = '';
  [...String(value)].forEach((ch, i) => {
    if (!/\d/.test(ch)) { el.append(Object.assign(document.createElement('span'), { textContent: ch })); return; }
    const col = document.createElement('span'); col.className = 'odo-col'; col.setAttribute('aria-hidden', 'true');
    col.innerHTML = '0123456789'.split('').map(d => `<span>${d}</span>`).join('');
    col.style.setProperty('--d', ch); col.style.transitionDelay = `${i * 70}ms`; el.append(col);
  });
  requestAnimationFrame(() => requestAnimationFrame(() => el.classList.add('run')));
}
```
```css
.odo{display:inline-flex;height:1em;line-height:1;overflow:clip;font-variant-numeric:tabular-nums}
.odo-col{display:flex;flex-direction:column;transition:translate 1.6s var(--ease-out)}
.odo.run .odo-col{translate:0 calc(var(--d) * -1em)}
```
**Slop → crafted.** Slop: "500+ happy customers" ticking up. Crafted: the year the oven was built rolls into place
next to the photo of the oven.

## §8 · Number ticker (tween)
**What it is.** A value counts from a start to the real figure.
**How to build it.** 1.2–2 s `'out'` (the last digits slow down and the number "lands"), `snap: 1`, formatted with
`Intl.NumberFormat('de-DE')`. Start from a meaningful value (yesterday's figure, not 0) when the story allows.
```js
const fmt = new Intl.NumberFormat('de-DE'); const o = { v: 0 };
gsap.to(o, { v: 1840, duration: 1.6, ease: 'out', snap: { v: 1 },
  onUpdate: () => (el.textContent = fmt.format(o.v)), scrollTrigger: { trigger: el, start: 'top 85%', once: true } });
```
Fix the width with `font-variant-numeric: tabular-nums` and `min-width: <n>ch` so the layout does not wobble.
**Slop → crafted.** Same as §7: only sourced numbers, and at most two per page.

## §9 · Text scramble / decode
**What it is.** Random glyphs resolve into the real word from left to right.
**When it fits.** Tech, security, archive, engineering concepts. Labels ≤ 24 characters, mono or tabular faces
(darkroom's mono system is the native habitat). **When not:** a bakery, a medical practice, a law firm. It reads as
"hacker" there.
```js
function scramble(el, { duration = 650, glyphs = '#%&*+=/<>01' } = {}){
  const final = el.dataset.text ?? el.textContent; el.dataset.text = final; el.setAttribute('aria-label', final);
  const t0 = performance.now();
  (function frame(now){
    const p = Math.min(1, (now - t0) / duration), solved = Math.floor(p * final.length);
    el.textContent = [...final].map((c, i) => i < solved || c === ' ' ? c
      : glyphs[(Math.random() * glyphs.length) | 0]).join('');
    if (p < 1) setTimeout(() => requestAnimationFrame(frame), 33); // ~30 fps looks mechanical, on purpose
  })(t0);
}
```
**Slop → crafted.** Slop: every heading scrambles on load. Crafted: one nav label decodes on hover in 400 ms, and the
glyph set comes from the brand (only digits for an archive, only `· – |` for a carpenter's ruler).

## §10 · SVG path drawing
**What it is.** A stroke draws itself: a signature, a route, a rising-dough curve, a floor plan.
**How to build it.** `pathLength="1"` normalises any path. Scrub it with scroll (CSS) or play it once on entry.
```html
<svg viewBox="0 0 600 120"><path pathLength="1" d="M10 90 C120 10, 220 110, 330 40 S520 20, 590 70"/></svg>
```
```css
.draw path{fill:none;stroke:currentColor;stroke-width:2;stroke-dasharray:1;stroke-dashoffset:1}
@supports (animation-timeline: view()){
  .draw path{animation:draw linear both;animation-timeline:view();animation-range:entry 20% cover 55%}
}
@keyframes draw{to{stroke-dashoffset:0}}
```
Fallback without support: add `.is-in` via IntersectionObserver and transition `stroke-dashoffset` 1.4 s
`--ease-curtain`. Keep `vector-effect: non-scaling-stroke` if the SVG scales.
**Measured.** Lando: handwritten signatures sit under the quotes. CRAFT-FLOOR (02.12.) recorded the signature drawing
itself across the page.
**Slop → crafted.** Slop: decorative squiggles that draw themselves. Crafted: the line *is* information, for example
the route from the mill to the bakery or the craftsman's cut line.

## §11 · Link underline that draws (and leaves the other way)
```css
a.u{background:linear-gradient(currentColor 0 0) 100% 100% / 0 1px no-repeat;
  transition:background-size .45s var(--ease-curtain)}
a.u:hover,a.u:focus-visible{background-position:0 100%;background-size:100% 1px}
```
The line enters from the left and leaves to the right, because the position flips with the state. Thickness 1 px
(text ≤ 20 px) up to 0.06 em for display links. **Slop:** `text-decoration` toggling on and off.

---

# B · Scroll scenes

## §12 · Pinned, scrubbed scene (one driver)
**What it is.** A section sticks for 2–3 screens while one progress value `p = 0 → 1` transforms the scene.
**When it fits.** The signature moment: dough rises, a tooth is restored, a room is built, a dish is plated. One or
two per page. **When not:** pinning a block of text or a contact form.
**How to build it.** One driver, many consumers, so everything stays in sync. Pure CSS version (the darkroom
approach, written for us):
```css
@property --p{syntax:'<number>';inherits:true;initial-value:0}
.scene{height:300vh;view-timeline:--scene block}
.scene>.stage{position:sticky;top:0;height:100svh;overflow:clip}
@supports (animation-timeline: view()){
  .scene>.stage{animation:drive linear both;animation-timeline:--scene;animation-range:contain 0% contain 100%}
}
@keyframes drive{to{--p:1}}
.loaf{scale:calc(1 + var(--p) * .3)}
.crust{opacity:clamp(0, (var(--p) - .35) * 3, 1)}
.steam{translate:0 calc((1 - var(--p)) * 40px);opacity:calc(var(--p) * .8)}
```
GSAP version with the same idea:
```js
const p = { v: 0 }, set = gsap.quickSetter(stage, '--p');
ScrollTrigger.create({ trigger: '.scene', start: 'top top', end: 'bottom bottom', scrub: true,
  onUpdate: s => set(s.progress) });
```
Lengths: 200 vh for one change, 300 vh for three beats, **never more than 300 vh** per pin; phones ≤ 180 vh
(usually 120–180 vh). All pinned and horizontal scenes together stay **≤ 35 % of the page**, and the page itself is
10–16 desktop screens (09 §0.1). `scrub: true` with Lenis (Lando ×105), `scrub: 0.5–1` without Lenis (Unseen .5).
Keep the beat layout readable at every `p` (pause test).
**Measured.** darkroom pinned project section 2 700 px ≈ 3 screens at 1440 × 900. Lando `scrub: true` ×105.
**Slop → crafted.** Slop: a pin where text fades in and out on an empty background. Crafted: the visitor's thumb
*causes* a physical change in an object they care about, and the section releases the moment the change is complete.

## §13 · Sticky storytelling (scrolling text, sticky media)
**What it is.** Text steps scroll normally in one column. The media column stays sticky and changes per step.
**When it fits.** A process in 3–5 steps (from grain to loaf, from consultation to implant). **When not:** more than
6 steps, where it gets tedious.
```css
.story{display:grid;grid-template-columns:5fr 7fr;gap:var(--gutter)}
.story .media{position:sticky;top:8svh;height:84svh}
.story .step{min-height:90svh;display:grid;align-content:center}
.story .media img{position:absolute;inset:0;opacity:0;transition:opacity .6s var(--ease-soft),scale 1.2s var(--ease-out);scale:1.06}
.story .media img.on{opacity:1;scale:1}
@media (max-width:800px){.story{grid-template-columns:1fr}.story .media{top:0;height:46svh;z-index:1}
  .story .step{min-height:70svh;background:var(--ground)}}
```
```js
const obs = new IntersectionObserver(es => es.forEach(e => { if (!e.isIntersecting) return;
  imgs.forEach((im, i) => im.classList.toggle('on', i === +e.target.dataset.step)); }),
  { rootMargin: '-50% 0px -50% 0px' }); // fires when a step crosses the viewport centre
steps.forEach(s => obs.observe(s));
```
**Slop → crafted.** Slop: a cross-fade between four stock photos. Crafted: the media is one continuous object seen
from four distances (wide → hands → detail → result), so the swap feels like a camera move.

## §14 · Image sequence (and video) scrub
**What it is.** 60–150 frames drawn into a canvas according to scroll progress, a film the thumb controls.
**When it fits.** A real process you can film or render: a crust cracking, a door opening, a product turning. **When
not:** when you have no footage. A sequence of AI stills that do not match is worse than a photo.
**How to build it.** Export frames: `ffmpeg -i take.mov -vf "fps=24,scale=1280:-2" -c:v libwebp -quality 72
f_%03d.webp` gives 40–90 KB per frame, so 120 frames are about 5–10 MB. Load frames 1–10 first, the rest in
`requestIdleCallback`. Draw the nearest loaded frame so the canvas never goes blank.
```js
const c = canvas, ctx = c.getContext('2d'), N = 120, frames = [];
const load = i => { const im = new Image(); im.src = `assets/seq/f_${String(i + 1).padStart(3, '0')}.webp`; frames[i] = im; };
for (let i = 0; i < 10; i++) load(i);
requestIdleCallback?.(() => { for (let i = 10; i < N; i++) load(i); });
function draw(p){ let i = Math.round(p * (N - 1));
  while (i > 0 && !(frames[i]?.complete && frames[i].naturalWidth)) i--;   // nearest ready frame
  const im = frames[i]; if (!im?.naturalWidth) return;
  const s = Math.max(c.width / im.naturalWidth, c.height / im.naturalHeight);   // cover
  const w = im.naturalWidth * s, h = im.naturalHeight * s;
  ctx.drawImage(im, (c.width - w) / 2, (c.height - h) / 2, w, h); }
```
Size the canvas at `min(devicePixelRatio, 2)`. Drive `draw(p)` from the §12 driver. Phones: 60 frames at 720 px.
**Video alternative.** Scrubbing `video.currentTime` needs every frame to be a keyframe (`-g 1`) and still stutters
in Safari. Prefer image sequences for scrubbing, and plain looping video (muted, `playsinline`) for ambience.
**Slop → crafted.** Slop: a 30-frame sequence that jumps. Crafted: ≥ 24 frames per 100 vh of scroll, so motion stays
continuous even on slow scrolling.

## §15 · Horizontal scroll section
**What it is.** Vertical scroll is translated into horizontal travel through a pinned track.
**When it fits.** A gallery of 3–6 items with a sequence (the day's breads from 4 am to noon, rooms of a hotel).
**When not:** phones (pinning plus sideways movement feels trapped). Use native swipe there.
**How to build it.** The rule is **1:1 speed**: vertical distance = horizontal distance, so section height = track
width − viewport width + viewport height. Set that in JS, animate in CSS:
```js
const track = document.querySelector('.hs-track');
const size = () => { const d = track.scrollWidth - innerWidth;
  track.closest('.hs').style.setProperty('--dist', d + 'px'); };
size(); addEventListener('resize', size);
```
```css
.hs{height:calc(100svh + var(--dist));view-timeline:--hs block}
.hs-stage{position:sticky;top:0;height:100svh;overflow:clip;display:flex;align-items:center}
.hs-track{display:flex;gap:4vw;padding-inline:var(--gutter)}   /* --gutter: clamp(16px,5vw,80px) */
@supports (animation-timeline: view()){
  .hs-track{animation:hs linear both;animation-timeline:--hs;animation-range:contain}
}
@keyframes hs{to{translate:calc(var(--dist) * -1) 0}}
@media (max-width:800px){.hs{height:auto}.hs-stage{position:static;height:auto;overflow:auto;
  scroll-snap-type:x mandatory}.hs-track{animation:none}.hs-track>*{scroll-snap-align:start}}
```
Inside the track, give items their own counter-parallax (image `translate` −5 % → 5 % across the range) so the strip
has depth. Show progress (01/06) small.
**Length budget.** The section counts toward the 35 % pin share and stays ≤ 300 vh, so the extra scroll (track width
− viewport width) is at most 2 × viewport height: about 1 800 px at 1440 × 900. That fits 3 large items at 60–70 vw
or 5–6 at 30–35 vw. A longer track means cutting items, not speeding up the 1:1 travel.
**Slop → crafted.** Slop: equal cards sliding sideways. Crafted: items of different sizes and heights, a big type
line that travels at 0.6× behind them, and a final item that hands over to the next section.

## §16 · Stacking cards
**What it is.** Cards stick one below the other. Each earlier card scales down and darkens as the next covers it.
**When it fits.** 3–6 offers or services with real content per card. **When not:** as a disguise for three-card
slop (SLOP #4). It has to be the content's natural order.
```css
.stack>.card{position:sticky;top:calc(10svh + var(--i) * 1.25rem);transform-origin:50% 0;--shade:0}
.stack>.card::after{content:"";position:absolute;inset:0;border-radius:inherit;background:#000;
  opacity:var(--shade);pointer-events:none}          /* overlay darkening, composited */
```
```js
cards.forEach((card, i) => { const next = cards[i + 1]; if (!next) return;
  gsap.to(card, { scale: 0.92, '--shade': 0.55, ease: 'none',
    scrollTrigger: { trigger: next, start: 'top bottom', end: 'top 10%', scrub: true } }); });
```
Darken with the overlay pseudo-element above, never with `filter: brightness()`: a filter repaints the whole card on
every scroll frame, the overlay's opacity does not. (06 §3.7 uses the same overlay.)
**Measured.** Cuberto: numbered service cards (01–05) stacked over a dark slab with large rounded corners.
**Slop → crafted.** Slop: identical cards with icons. Crafted: each card is a full-bleed photo composition with one
line, and the stack ends on the card the visitor acts on.

## §17 · Parallax depth layers (exact factors)
**What it is.** Layers move at different speeds relative to scroll. Speed factor `f`: 1 = normal.
| Layer | f | Shift over one viewport | Overscale needed |
|---|---|---|---|
| far background (sky, wall texture) | 0.8–0.85 | 15–20 % slower | 1.2 (cap) |
| background image in a frame | 0.85–0.9 | 10–15 % | 1.15–1.2 |
| content (text, buttons) | **1.0, always** | — | — |
| foreground object (cut-out, steam, leaf) | 1.1–1.25 | 10–25 % faster | — |
CRAFT-FLOOR range 0.85–1.2 confirmed. Overscale = 1 + 2 × max shift ÷ frame height, so the edges never show.
**House cap: inner image scale ≤ 1.2** (parallax overscale, entry settles, image-grow counter-scales alike). If a
factor would need more, shorten the scroll range the layer moves over or raise the factor towards 0.9.
```css
.px{overflow:clip}
.px img{scale:var(--over,1.2)}
@supports (animation-timeline: view()){
  .px img{animation:px linear both;animation-timeline:view();animation-range:cover}
}
@keyframes px{from{translate:0 calc(var(--shift,8) * -1%)}to{translate:0 calc(var(--shift,8) * 1%)}}
```
`--shift: 8` ≈ f 0.88 for a frame as tall as the viewport. Foreground: animate the opposite direction.
**Measured.** Lando: portrait photos float at 4–5 distinct depths over the topographic background (screens archived internally).
**Slop → crafted.** Slop: parallax on headings (they wobble against the grid) and the same factor on every image.
Crafted: at most three depths per screen, and the fastest layer is an object that belongs to the subject.

## §18 · Ground handover (scrubbed background colour)
**What it is.** The page ground changes colour between chapters as one continuous blend tied to the scroll position.
**How to build it.** Use the canonical recipe in **06 §3.1**, and do not build a second one here: one fixed ground
layer; grounds declared as `oklch()` values; the blend written as `color-mix(in oklch, …)` and **scrubbed** over
40–60 vh of scroll; text (`--ink`) flips **once**, when the mixed ground's lightness crosses **L 0.60**, with a
200–250 ms `--ease-soft` colour transition. Both end pairs and the mid-blend at the flip point must pass AA.
**Why the older version of this section is gone.** An IntersectionObserver that sets `--ground` plus
`transition: background-color .9s` between hex values (a) runs on its own clock, so the colour keeps changing after
the visitor has stopped or reversed, and (b) interpolates legacy hex colours in sRGB, which turns muddy halfway
between, say, crust brown and dawn blue (02 §7).
**Measured.** Lando: lime → olive-black → grey → off-white → black across the homepage. Cuberto: black slabs with a
40 px top radius slide over white (the sheet, 06 §3.2).
**Slop → crafted.** Slop: hard white gaps between sections. Crafted: the colour change is the story variable (night
→ morning in a bakery, cold → warm in a sauna).

## §19 · Scroll progress and persistent elements
```css
.progress{position:fixed;inset:0 0 auto;height:2px;background:var(--accent);transform-origin:0 50%;scale:0 1}
@supports (animation-timeline: scroll()){
  .progress{animation:grow linear both;animation-timeline:scroll(root)}
}
@keyframes grow{to{scale:1 1}}
```
Better than a bar: a **meaningful** persistent element. A clock that runs from 03:30 to 07:00 as the bakery page
scrolls, or a thermometer that rises over the oven section. Update text at most every 100 ms, tabular numbers, 11–13
px, in a fixed corner.
**Slop → crafted.** Slop: a generic progress bar. Crafted: the progress *is* the concept variable.

## §20 · Expand to full bleed
**What it is.** A framed image grows into a full-screen image while the section pins (inset to zero, radius to zero).
```js
gsap.fromTo('.grow img', { clipPath: 'inset(18% 28% round 24px)' }, { clipPath: 'inset(0% 0% round 0px)', ease: 'none',
  scrollTrigger: { trigger: '.grow', start: 'top top', end: '+=120%', pin: true, scrub: true } });
```
Add an inner scale of 1.2 → 1 (house cap) so the image does not just get bigger but closer. Once per page, usually the
transition from hero to chapter one.
**Slop → crafted.** Slop: a `scale()` on the whole box (blurry text, stretched corners). Crafted: `clip-path`, so the
radius stays crisp and the image does not resample.

---

# C · Scroll velocity

## §21 · Velocity skew
**What it is.** Image grids lean slightly in the direction of fast scrolling and straighten when the scroll stops.
**When it fits.** Image-heavy, energetic concepts (sport, fashion, a lively café). **When not:** medical, legal, any
reading page. Never on paragraphs.
```js
const clamp = (v, m) => Math.max(-m, Math.min(m, v)); let target = 0, cur = 0;
lenis.on('scroll', ({ velocity }) => { target = clamp(velocity * 0.12, 4); });   // velocity in px/frame
gsap.ticker.add(() => { cur += (target - cur) * 0.12; target *= 0.9;
  if (Math.abs(cur) > 0.01) grid.style.transform = `skewY(${cur.toFixed(2)}deg)`; });
```
Max 3–5°. Settles back in about 400 ms.
**Measured.** Velocity tokens: Lando 417, Unseen 199, 14islands 92, Locomotive 55. Cuberto cursor skew capped at
`.15` (a relative value).
**Slop → crafted.** Slop: 10° jelly on the whole page. Crafted: 2–3° on images only, felt rather than seen.

## §22 · Velocity stretch and WebGL bend
**What it is.** Images stretch (`scaleY` up to 1.06) or bend in WebGL with speed.
DOM version: `scaleY = 1 + min(|v| × 0.0015, 0.06)`, `transform-origin` at the trailing edge (top when scrolling down).
WebGL version for image planes (three.js `ShaderMaterial`):
```glsl
// vertex shader
uniform float uVel;            // smoothed scroll velocity, clamp to ±1
varying vec2 vUv;
void main(){
  vUv = uv; vec3 p = position;
  p.y += sin(uv.x * 3.14159265) * uVel * 0.12;   // centre bows, edges stay
  gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
}
// fragment shader: tiny chromatic split with speed
uniform sampler2D uTex; uniform float uVel; varying vec2 vUv;
void main(){
  float s = uVel * 0.004;
  gl_FragColor = vec4(texture2D(uTex, vUv + vec2(0., s)).r, texture2D(uTex, vUv).g, texture2D(uTex, vUv - vec2(0., s)).b, 1.);
}
```
Plane geometry needs 32 × 32 segments or more for a smooth bend. Smoothing as in §21.
**Slop → crafted.** Slop: RGB split on everything. Crafted: a split smaller than 3 px at top speed, invisible at rest.

## §23 · Marquee coupled to scroll
**What it is.** A row of huge type (or images) drifts endlessly, speeds up with the scroll and reverses with the
scroll direction.
**How to build it.** Duplicate the content once. Base speed 60–90 px/s for display type (readable). Add velocity.
```js
let x = 0, dir = 1, extra = 0; const half = () => row.scrollWidth / 2, BASE = 70;      // px per second
lenis.on('scroll', ({ velocity, direction }) => { dir = direction || dir; extra = Math.abs(velocity) * 0.2 * 60; });
gsap.ticker.add((t, dt) => { x -= dir * (BASE + extra) * dt / 1000; extra *= 0.92;
  const h = half(); if (x <= -h) x += h; if (x > 0) x -= h; row.style.translate = `${x}px 0`; });
```
Pause when off screen (IntersectionObserver) and on hover if it contains links. Static row under reduced motion.
**Measured.** Locomotive: offset = base delta + scroll velocity × 0.2, reversed with direction. Lando: marquee tokens
×318.
**Slop → crafted.** Slop: a "We are a creative agency ✦" ribbon. Crafted: the marquee carries real content (today's
bread names, the hotel's place names) behind a cut-out photo, at 15–25 vw type size.

---

# D · Pointer and hover

## §24 · Magnetic button (deeper than MOTION.md)
- **Activation zone:** the pointer starts pulling at 1.5× the button size (wrap it in a larger invisible hit area),
  not only on contact.
- **Strengths:** button 0.25–0.35, label inside 0.15 extra (the label floats inside the pill, which is the expensive
  part).
- **Follow** 0.4 s `'out'`. **Release** 0.7–0.9 s `'out'`. No elastic or overshoot release: the label settles, it
  does not wobble.
- Only `(hover:hover) and (pointer:fine)`, never under reduced motion. One or two magnetic elements per screen.
**Slop → crafted.** Slop: every link is magnetic. Crafted: only the primary action, with a label that lags behind
the pill.

## §25 · Button fill from the pointer side + label roll
```css
@property --r{syntax:'<length-percentage>';inherits:false;initial-value:0%}
.btn{--x:50%;--y:50%;background:radial-gradient(circle at var(--x) var(--y),var(--accent) var(--r),var(--ink) calc(var(--r) + 1px));
  transition:--r .5s var(--ease-quint)}
.btn:hover{--r:150%}
.btn .roll{display:block;overflow:clip;height:1.2em}
.btn .roll span{display:block;transition:translate .45s var(--ease-curtain)}
.btn:hover .roll span{translate:0 -100%}       /* two stacked copies of the label */
.btn:active{scale:.97;transition:scale 80ms var(--ease-quint)}
```
```js
btn.addEventListener('pointerenter', e => { const r = btn.getBoundingClientRect();
  btn.style.setProperty('--x', `${e.clientX - r.left}px`); btn.style.setProperty('--y', `${e.clientY - r.top}px`); });
```
Measured hover ranges: 0.15–0.2 s quint-out (darkroom, Locomotive), 0.3–0.5 s sharp out (Lusion). Label colour must
stay AA on both fills.

## §26 · Custom cursor: when it helps, when it is slop (canonical for the handbook)
**Helps when it tells you something the system cursor cannot:** "Drag" over a carousel, "Play" over a video, a lens
over a photographer's work, a magnifier over a menu card, the price over a product image.
**Slop when:** a dot plus a ring that follows everything on a law firm or practice site, `cursor:none` on forms,
`mix-blend-mode: difference` that turns the cursor invisible over mid-grey photos. Praxel's red dot with
`difference` on everything (01 §7.2) is measured house history, not a recommendation; new sites follow this section.
**How to build it.**
```js
if (matchMedia('(hover:hover) and (pointer:fine) and (prefers-reduced-motion:no-preference)').matches){
  const c = document.querySelector('.cursor'); const xTo = gsap.quickTo(c, 'x', { duration: .5, ease: 'out' }),
        yTo = gsap.quickTo(c, 'y', { duration: .5, ease: 'out' });
  addEventListener('pointermove', e => { xTo(e.clientX); yTo(e.clientY); });
  document.querySelectorAll('[data-cursor]').forEach(el => {
    el.addEventListener('pointerenter', () => { c.dataset.state = el.dataset.cursor; c.textContent = el.dataset.cursorLabel || ''; });
    el.addEventListener('pointerleave', () => { c.dataset.state = ''; c.textContent = ''; }); });
}
```
```css
.cursor{position:fixed;left:0;top:0;width:10px;height:10px;margin:-5px 0 0 -5px;border-radius:50%;pointer-events:none;
  background:var(--ink);transition:width .35s var(--ease-quint),height .35s var(--ease-quint),margin .35s var(--ease-quint)}
.cursor[data-state="drag"]{width:84px;height:84px;margin:-42px 0 0 -42px;font:500 12px/84px var(--font-ui);text-align:center;color:var(--ground)}
```
Keep the system cursor (no `cursor:none`) unless the concept demands it. Hide over `input, textarea, select`.
**Measured.** Cuberto's follower: `speed .55`, `expo.out`, states detected on `a, button`, skew on media.

## §27 · Hover image trail
**What it is.** Moving the pointer across a hero leaves a trail of images that appear and fade.
**When it fits.** A place or product with many good photos (a bakery's 12 breads, a florist). **When not:** without
at least 8 strong photos with matching light, or on touch.
```js
const pool = [...document.querySelectorAll('.trail img')]; let i = 0, last = { x: 0, y: 0 };
hero.addEventListener('pointermove', e => {
  if (Math.hypot(e.clientX - last.x, e.clientY - last.y) < 100) return;   // spawn every ~100 px
  last = { x: e.clientX, y: e.clientY }; const im = pool[i++ % pool.length];
  gsap.killTweensOf(im);
  gsap.set(im, { x: e.clientX, y: e.clientY, xPercent: -50, yPercent: -50, scale: .6, opacity: 1, zIndex: i });
  gsap.to(im, { scale: 1, duration: .45, ease: 'out' });
  gsap.to(im, { opacity: 0, scale: .9, duration: .5, delay: .65, ease: 'soft' });
});
```
Pool of 6–10 elements (reuse DOM, never create per move), each 18–24 vw, `pointer-events:none`.
**Slop → crafted.** Slop: random stock in random sizes. Crafted: one consistent grade, all products shot on the same
surface, so the trail reads as a single still life.

## §28 · List hover with a following image
**What it is.** A list of names (menu items, projects, rooms). Hovering a row shows its image floating near the
pointer, lagging slightly and tilting with horizontal speed.
**How to build it.** One floating figure, lerp 0.12 toward the pointer, rotation = clamp(dx × 0.3, ±8°). On row
change, swap the image with a 350 ms vertical clip wipe (§2). Rows 6–15 vw type, hairlines between them, the
non-hovered rows dim to 35 % opacity in 250 ms.
**Measured.** Locomotive: very large serif project names between hairlines as the featured-work list. Dogstudio:
dimmed large project names.
**Slop → crafted.** Slop: a table of links. Crafted: the menu of a restaurant as a typographic list, where each dish
appears under the pointer like a plate being set down.

## §29 · 3D tilt
```js
card.addEventListener('pointermove', e => { const r = card.getBoundingClientRect();
  const px = (e.clientX - r.left) / r.width - .5, py = (e.clientY - r.top) / r.height - .5;
  card.style.transform = `perspective(1000px) rotateX(${(-py * 8).toFixed(2)}deg) rotateY(${(px * 10).toFixed(2)}deg)`;
  card.style.setProperty('--gx', `${(px + .5) * 100}%`); card.style.setProperty('--gy', `${(py + .5) * 100}%`); });
card.addEventListener('pointerleave', () => { card.style.transform = ''; });
```
```css
.tilt{transition:transform .6s var(--ease-out)} .tilt:hover{transition:transform .12s linear}
.tilt::after{content:"";position:absolute;inset:0;background:radial-gradient(circle at var(--gx) var(--gy),#fff3,transparent 45%);
  mix-blend-mode:soft-light;pointer-events:none}
```
Max 6–10°, perspective 900–1200 px, glare ≤ 20 % white. Objects (a gift card, a bottle label, a book) only, not text
cards. No tilt on touch.
**Slop → crafted.** Slop: every card tilts 20°. Crafted: one physical object that you want to pick up.

## §30 · Pointer spotlight / second-image reveal
**What it is.** A soft circle around the pointer reveals a second layer: raw dough under the baked loaf, the X-ray
under the smile, the sketch under the finished kitchen.
```css
.reveal{position:relative}.reveal .under{position:absolute;inset:0;
  mask:radial-gradient(circle 180px at var(--mx,-999px) var(--my,-999px),#000 40%,transparent 100%)}
```
```js
reveal.addEventListener('pointermove', e => { const r = reveal.getBoundingClientRect();
  reveal.style.setProperty('--mx', `${e.clientX - r.left}px`); reveal.style.setProperty('--my', `${e.clientY - r.top}px`); });
```
Touch: replace with a scrubbed wipe on scroll. One per site. It counts as an "artistic moment" (IMMERSION §3).

---

# E · Page level

## §31 · Preloader → hero handoff
**Policy (house rule, identical to 06 §2).** Default: **no preloader**; the intro of 06 §1 does the job. A preloader
needs a reason written in CONCEPT.md (a WebGL scene or a scrubbed sequence that must be ready for the first frame),
runs **≤ 2.5 s** cold (min 0.9 s so it does not flash), once per session, is skipped under reduced motion, and shows
**no numeric counter** (no "000 → 100", no percentage) on small-business sites.
**What it is.** When it is earned: a short intro whose last frame becomes the first frame of the hero.
**How to build it.**
- Real readiness only: fonts (`document.fonts.ready`), hero image `decode()`, first WebGL frame, raced against the
  2.5 s cap. Progress, if shown at all, is the concept's object filling (dough rising, a glow warming), never digits.
- Show once per session (`sessionStorage`, wrapped in try/catch); a returning visitor in the same session gets the
  hero directly.
- **Handoff:** the loader's colour block *is* the hero ground (it shrinks into the hero frame, §20 in reverse), or
  the loader's mark flies into the logo position (FLIP: measure both rects, animate `translate` + `scale` 0.9 s
  `--ease-snap`).
- Headline lines (§1) start 150 ms before the loader finishes, so there is never a still, empty frame.
**Measured.** Lando: a lime full screen, then the brand mark centred on lime, then the dark hero (screens archived
internally).
**Slop → crafted.** Slop: a spinner, or a "0 % → 100 %" counter that blocks for 4 s. Crafted: ≤ 1.5 s that already
tells you where you are, and whose last frame is the hero's first.

## §32 · Page transitions
**One-page sites:** use in-page transitions for menu and overlays: the curtain menu slides in from the top 0.75 s
`--ease-curtain` with items staggered 40 ms, then out at 0.5 s.
**Multi-page sites with the View Transitions API (no framework):**
```css
@view-transition{navigation:auto}
::view-transition-old(root){animation:.45s var(--ease-snap) both vt-out}
::view-transition-new(root){animation:.8s var(--ease-curtain) both vt-in}
@keyframes vt-out{to{opacity:.4;translate:0 -6vh}}
@keyframes vt-in{from{clip-path:inset(100% 0 0 0)}}
.project-thumb[data-id="ofen"], .project-hero[data-id="ofen"]{view-transition-name:ofen}   /* shared element morph */
@media (prefers-reduced-motion:reduce){::view-transition-group(*),::view-transition-old(*),::view-transition-new(*){animation:none!important}}
```
Support (caniuse, checked 03.12.2026): same-document `startViewTransition` Chrome 111+, Safari 18.0+, Firefox
144+. Cross-document `@view-transition` Chrome 126+, Safari 18.2+, Firefox 144+ listed as **partial**. Browsers
without support simply navigate, which is an acceptable fallback.
**Measured.** Locomotive: Barba transitions (×15 tokens). Cuberto and 14islands: view-transition tokens ×11 each.

## §33 · Smooth scroll with Lenis
| Option | Value | Why |
|---|---|---|
| `lerp` | **0.1** (0.08–0.12) | Lando measured 0.1. Below 0.07 it feels like ice, above 0.14 like native (studio rule) |
| `wheelMultiplier` | **1** | Lando and Cuberto measured 1. Never > 1.2 |
| `syncTouch` | **false** (native touch) | iOS momentum is better than any emulation. darkroom's own changelog lists the move to native scrolling on touch |
| `anchors` | `{ offset: -headerHeight }` | in-page links glide |
| `autoRaf` | false, drive from `gsap.ticker` | one loop for everything |
Nested scroll areas (maps, modals, menus): `data-lenis-prevent`. `lenis.stop()` while a modal is open,
`lenis.start()` after. Do not combine with `scroll-snap-type: y mandatory`. Under reduced motion: do not instantiate.
Verify that keyboard (Space, PgDn, arrows) and find-in-page (⌘F) still land correctly.

---

# F · Engineering

## §34 · GSAP ScrollTrigger vs CSS scroll-driven animations
| | CSS `animation-timeline: scroll()/view()` | GSAP ScrollTrigger |
|---|---|---|
| Runs on | compositor for transform/opacity (off the main thread) | main thread, rAF |
| Best for | parallax, progress, wipes, draws, simple pinned drivers with `@property` | complex timelines, pin spacing, callbacks, velocity, sequencing with labels, image sequences |
| Smoothness with Lenis | follows the real scroll position (Lenis moves real scroll, so it works) | `lenis.on('scroll', ScrollTrigger.update)` |
| Support (caniuse, checked 03.12.2026) | Chrome/Edge 115+, Safari 26.0+, Firefox 159+ (`animation-timeline` incl. `view()`); `@property` Chrome 85+, Safari 16.4+, Firefox 128+ | all browsers |
| Fallback | needed: `@supports` + an IntersectionObserver class toggle | none needed |
**House rule:** use CSS for ≤ 2-property effects tied to position (§10, §17, §19, §2 on scroll), and GSAP for
anything with more than one beat or a callback. Ship the darkroom pattern: CSS inside `@supports (animation-timeline:
view())`, and `if (!CSS.supports('animation-timeline: view()'))` loads the JS fallback.
Key vocabulary: `animation-range: entry 0% cover 50%` (starts as the element enters, ends when it covers half the
viewport), `contain` (while fully inside), `exit`. `view-timeline-name` on a parent lets children animate on the
parent's progress. `timeline-scope` lifts a name for siblings.

## §35 · prefers-reduced-motion (the reduced path for every effect)
Write motion as an **opt-in**: `@media (prefers-reduced-motion: no-preference) { …motion… }`, so the default is still.
| Effect | Reduced version |
|---|---|
| Line rise, wipes, blur, chars (§1–6) | final state immediately, or opacity 0 → 1 in ≤ 200 ms |
| Counter / ticker (§7–8) | final number, no roll |
| Pinned scene (§12) | no pin. Show 2–3 key states as stacked stills with captions |
| Image sequence (§14) | 3 key frames as images |
| Horizontal (§15) | native horizontal scroll-snap row |
| Parallax, velocity, marquee (§17, §21–23) | off. Marquee becomes a static line |
| Cursor, trail, tilt, magnetic (§24–29) | off. Normal hover colour + underline stays |
| Lenis (§33) | not created |
| Loader (§31) | skipped |
| WebGL hero | first frame as a still, or a very slow (≥ 20 s) drift without camera movement |
Measured: darkroom ×15 `prefers-reduced-motion` and also gates pointer effects on `(hover:hover) and (pointer:fine)
and (prefers-reduced-motion:no-preference)`. Lando: one hit for a 13 579 px motion-heavy page. We follow darkroom.
Test: Chrome DevTools → Rendering → Emulate CSS `prefers-reduced-motion: reduce`, then scroll the whole page. Nothing
may be invisible, cut or stuck.

## §36 · Performance (60 fps on a mid-range phone)
- **Animate only:** `transform` (and the individual `translate`, `scale`, `rotate` properties), `opacity`. Treat
  `filter`, `clip-path`, `mask` and `background-position` as **paint**: allowed on one element at a time, below one
  viewport in size. Never `top/left/width/height/margin` (SLOP #27).
- **`will-change`:** only on elements that are animating right now. Add it on enter, remove it on complete. Exoape's
  49 `will-change` declarations are not the standard to copy: every one costs a layer and memory.
- **One loop:** Lenis, ScrollTrigger, WebGL and custom rAF all run on `gsap.ticker`. Never read layout
  (`getBoundingClientRect`) inside a scroll handler. Measure on resize, cache, then only write.
- **Start/stop with IntersectionObserver:** marquees, canvases, videos and WebGL render loops pause off screen
  (`renderer.setAnimationLoop(null)`). `video.pause()` off screen.
- **Budgets:** ≤ 12 elements animating at once on phones, ≤ 30 on desktop. WebGL DPR ≤ 2 (≤ 1.5 on phones).
  Long tasks < 50 ms, INP < 200 ms, CLS 0 (split text only after fonts, reserve image ratios).
- **Refresh order:** `document.fonts.ready` → split text → `ScrollTrigger.refresh()`. Recompute on `resize` with a
  150 ms debounce.
- **`content-visibility: auto`** on long lower sections speeds the first render, but never on or inside sticky or
  pinned scenes, because it breaks their measurement.
- **Verify:** DevTools Performance with CPU 4× slowdown, scroll the full page, no red frames over 3 in a row. Paint
  flashing on: only the animating element may flash.

---

# G · Choreography: turning effects into a film

## §37 · The motion score
Before building, write a one-line score per section in CONCEPT.md: *entry* (how it arrives), *hold* (what moves while
reading, usually nothing), *exit/handover* (what carries into the next). Example for a bakery:

| Section | Entry | Hold | Handover |
|---|---|---|---|
| First seconds → hero | brand ground at first paint, no loader (06 §1); the hero scene (≥ L1) wakes: flour dust in a light beam | the dust drifts (IMMERSION) | hero frame expands (§20) |
| Night shift | lines rise (§1), clock starts 03:30 (§19) | still | ground scrubs from ink to dawn blue (§18 → 06 §3.1) |
| The dough | pinned scene, dough rises with `--p` (§12) | — | the loaf's outline becomes the mask (§3) |
| Breads | list with following image (§28) | marquee of names behind it (§23) | stacking cards for pre-order (§16) |
| Visit | map path draws (§10) | still | footer: the clock reaches 07:00, ground warm |

**Density rules.**
- **One thing moves at a time** in the reader's focus. Parallel motion only at different depths (background drift +
  foreground reveal).
- **Rest after action:** after every signature scene, at least one screen of calm reading (plain text, one image).
- **Variety by family, unity by curve:** ≥ 5 different entry types per page (line rise, wipe, shaped mask, scene,
  list), all on the §0 tokens. 14islands shows the risk: 101 elements on the same default `1.2 s ease`.
- **Pause test:** screenshot every 300 ms of a reveal and every 10 % of a scene. Every frame must be a composed
  image (MOTION §1).
- **Reveal once.** Scroll-in reveals use `once: true`. Re-animating on every scroll up is noise, except scrubbed
  scenes, which are reversible by nature.
- **Phones get their own score:** fewer pins (max 1, ≤ 180 vh), no horizontal pin, no cursor effects, the same tokens.
  Measured: darkroom keeps 104 px display type at 390 with the same wipes. Lando keeps its scenes but drops to 10 079
  px of page.

### The art director's motion checklist (block if any is "no")
1. Only the §0 tokens (`--ease-out/curtain/quint/snap/soft`) in CSS and GSAP, no raw curves, no `ease`/`ease-in-out`/`linear` on reveals?
2. Opacity split from transform on every entry (0.3–0.5 s vs 0.8–1.2 s)?
3. Text staggers ≤ 30 ms per char, ≤ 90 ms per line, total ≤ 600 ms?
4. One signature scene with a single driver, ≤ 300 vh (≤ 180 vh phone), readable at every progress value; pinned +
   horizontal ≤ 35 % of a 10–16-screen page?
5. ≥ 5 entry families, no two neighbouring sections with the same reveal?
6. Every pointer effect gated by `(hover:hover) and (pointer:fine)`, and a press state on touch?
7. Reduced-motion path written and tested for every effect in §35?
8. Only transform/opacity in loops, everything paused off screen, 60 fps at 4× CPU slowdown?
9. Custom cursor, scramble, skew and tilt justified by the concept in one sentence, or removed?
10. Every number that counts or rolls is in `CONTENT-SOURCES.md`?
11. Ground changes scrubbed in OKLCH per 06 §3.1 (text flip at L 0.60); inner image scale ≤ 1.2; no preloader, or one
    with a written reason, ≤ 2.5 s and no numeric counter?
12. Any SVG filter (§38) limited to one element and switched off at rest; no sound, or opt-in sound per §39?

---

# H · Filters and sound

## §38 · SVG filter effects: displacement and gooey
**What it is.** SVG `<filter>` primitives applied to HTML with CSS `filter: url(#id)`. *Displacement*:
`feTurbulence` makes noise, `feDisplacementMap` pushes the pixels of an image or of type by it (heat haze, water,
cloth, paper). *Gooey*: `feGaussianBlur` plus an alpha-contrast `feColorMatrix` makes nearby shapes merge like
liquid.
**When it fits.** Displacement: one moment where the material justifies it: heat haze over the oven photo as the
bakery's night turns to baking, evening air over a vineyard, cloth for a tailor; or a single hover ripple on one
image. Gooey: shapes that must visibly merge or split (drops of dough or ink, an action pill that splits into its
two options). Once per page, as an artistic moment or a hand-over. **When not:** text the visitor must read while it
moves; large areas on phones; anything running continuously; or as decoration with no material behind it (a liquid
hover on every project tile is slop by now).
**Cost.** A filter is paint work on every frame in which its input or a parameter changes, on top of the layer it
breaks out of the compositor. Rules (studio rules, not benchmarked): one filtered element at a time, ≤ 1 viewport
(≤ 50 % of it on phones); animate the displacement `scale` attribute (cheap to change) rather than `baseFrequency`
(regenerates the noise); `numOctaves` ≤ 2; set `filter: none` when the effect is at rest so the element goes back to
plain compositing. If the warp must run continuously or full screen, use a WebGL plane instead (07). Test in Safari
before committing to it: its filter rendering is the most likely to stutter (not measured in this run).
```html
<svg width="0" height="0" aria-hidden="true" style="position:absolute">
  <filter id="heat" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB">
    <feTurbulence type="fractalNoise" baseFrequency=".012 .035" numOctaves="2" seed="4" result="n"/>
    <feDisplacementMap in="SourceGraphic" in2="n" scale="0" xChannelSelector="R" yChannelSelector="G"/>
  </filter>
  <filter id="goo" color-interpolation-filters="sRGB">
    <feGaussianBlur in="SourceGraphic" stdDeviation="10" result="b"/>
    <feColorMatrix in="b" mode="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 20 -9" result="g"/>
    <feComposite in="SourceGraphic" in2="g" operator="atop"/>
  </filter>
</svg>
```
```js
// heat haze that swells and settles across 60 vh of scroll; the filter is removed whenever it is flat
const d = document.querySelector('#heat feDisplacementMap'), img = document.querySelector('.oven img');
ScrollTrigger.create({ trigger: '.oven', start: 'top 80%', end: 'top 20%',
  onUpdate: s => { const k = Math.sin(s.progress * Math.PI) * 24;          // 0 → 24 px → 0
    d.setAttribute('scale', k.toFixed(1)); img.style.filter = k > .5 ? 'url(#heat)' : 'none'; } });
```
Gooey: put `filter: url(#goo)` on a parent that contains only solid shapes on a transparent ground, and move the
shapes with transforms; labels sit in a sibling layer above, because type inside the filter blurs. Alpha row
`20 -9` sets how sharply the merge snaps (higher = harder edge). Reduced motion: no displacement; gooey shows the
final, separated state. Credit: the blur-plus-alpha-contrast "gooey" trick is a long-circulating community
technique, not ours.
**Slop → crafted.** Slop: every image wobbles like water on hover. Crafted: one photo shimmers with heat exactly while
the story says the oven is on, and is perfectly still before and after.

## §39 · Sound policy
**Default: no sound.** Our clients' visitors are on phones, in waiting rooms, at work, on mobile data; a page that
makes noise gets closed. Award sites often ship megabytes of ambient audio behind a sound toggle; that budget and
that habit are not ours. (studio rule)
**If a concept truly needs sound** (a winery's evening, a guesthouse by the sea, a sound-led brand), all of these
hold:
- **Opt-in only, never autoplay.** Silent until the visitor presses a labelled control (a real
  `<button aria-pressed>` with "Ton an" / "Ton aus"); never started by the first scroll or by a click on something
  else. The choice lasts for the session (`sessionStorage`, in try/catch).
- **≤ 150 KB for all audio on the page,** loaded only after the opt-in. One loop, mono: for example 20 s at
  48 kbit/s AAC ≈ 120 KB, or 40 s at 24 kbit/s Opus ≈ 120 KB.
- **No UI sounds** (clicks, hovers, scroll ticks). Fade in over ~600 ms, out over ~300 ms. Pause when the tab is
  hidden.
- **Source:** recorded at the client's place or licensed in writing, listed in `CONTENT-SOURCES.md`.
- **Video:** ambient loops are muted with `playsinline`; sound only through the video's own controls.
```js
const btn = document.querySelector('.sound'); let audio;
btn.addEventListener('click', async () => {
  const on = btn.getAttribute('aria-pressed') !== 'true'; btn.setAttribute('aria-pressed', on);
  if (on && !audio) { audio = new Audio('assets/audio/abend-20s.m4a'); audio.loop = true; audio.volume = 0; }
  if (on) { await audio.play().catch(() => {}); gsap.to(audio, { volume: .4, duration: .6, ease: 'soft' }); }
  else gsap.to(audio, { volume: 0, duration: .3, ease: 'soft', onComplete: () => audio.pause() });
});
document.addEventListener('visibilitychange', () => { if (!audio) return;
  if (document.hidden) audio.pause(); else if (btn.getAttribute('aria-pressed') === 'true') audio.play().catch(() => {}); });
```
iOS Safari ignores `audio.volume` (the fade is skipped and playback starts at full level); if the fade matters there,
route the element through a Web Audio `GainNode`.
**Slop → crafted.** Slop: a "click to enter with sound" gate, or a whoosh on every hover. Crafted: a small "Ton an"
control in the corner of the vineyard scene, 20 s of real evening sound from that slope, and silence for everyone
who never presses it.

---

### Not verified / caveats
- Browser support for scroll-driven animations, `@property` and view transitions was checked on caniuse on
  03.12.2026 (numbers in §32, §34 and the quick reference). Re-check before relying on Firefox's partial
  cross-document view transitions.
- §38's performance limits and the Safari note are studio rules, not benchmarks.
- Lusion, Unseen and Exoape use virtual scroll, so their screenshots show only the first screen. Statements about
  them come from bundle analysis, not from watching the scroll.
- A token count (for example "velocity ×199") shows that a technique exists in the bundle, not how strong it looks.
- Dogstudio's 70 elements on a 1.2 s curve were truncated in the computed style. The full curve `(.19,1,.22,1)` comes
  from its main.css, where it appears together with the 0.4 s opacity split.
