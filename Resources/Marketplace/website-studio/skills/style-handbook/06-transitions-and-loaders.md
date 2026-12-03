# 06 · Transitions, preloaders and the first seconds

> How a site **arrives**, how one section **hands over** to the next, how one page **becomes** another, and how
> the visit **ends**. These are the moments where a template reveals itself and where a crafted site feels made
> by a person. The chapter builds on `creative-development/MOTION.md` (timing table, Lenis/GSAP setup, split reveal,
> image clip reveal) and `IMMERSION.md` §2 ("no hard white gap"). It does not repeat them; it goes one level down.

Measured 03.12.2026 in headless Chrome (cold cache, no throttling, GPU via ANGLE/Metal) at 1440 × 900 and
390 × 844, with frames captured at 0.3 / 0.7 / 1.2 / 1.8 / 2.5 / 3.3 / 4.3 / 5.5 / 7 / 9 / 11.5 s after
navigation, every half screen while scrolling, and at 60–2600 ms after a menu or link click. Headless timings are
**slower than a warm real browser** for WebGL-heavy pages (GPU and video decoding differ); treat them as
"cold first visit on a decent machine", not as lab numbers. Running animations were read with
`document.getAnimations()`; JS-driven tweens (rAF) do not show up there and are described from the frames only.
Frames archived internally; "frame" below names a moment of the capture, not a file.

**Easing.** All recipes use the motion tokens of **05 §0** (`--ease-out`, `--ease-curtain`, `--ease-quint`,
`--ease-snap`, `--ease-soft`; GSAP `'out'`, `'curtain'`, `'quint'`, `'snap'`, `'soft'`). Curves quoted from measured
sites are documentation, not a recipe.

---

## Quick reference

| Moment | Default move | Duration | Ease (05 §0 tokens) | Never |
|---|---|---|---|---|
| First paint | ground colour + one mark/word, no white flash | FCP ≤ 0.8 s | – | blank white or black > 1 s |
| Intro (no loader) | hero scene (≥ L1) wakes, the one headline line rises, then the one-sentence lead and the one action, nav last | 1.2–1.8 s total | `--ease-out` lines, `--ease-curtain` frame | everything fading up at once |
| Preloader (default: none) | only with a written reason: a word/mark builds, then **becomes** the hero frame | ≤ 2.5 s cold (min 0.9 s), once per session | `--ease-snap` for the handover | any numeric counter (000→100, %) |
| Section handover | ground scrubbed in OKLCH over 40–60 vh (§3.1), or a sheet that slides over (§3.2) | bound to scroll | `none` inside the scrub | hard cut from cream to black; hex `background-color` transitions |
| Image grows into next section | strip/card → full bleed, pinned | 100–150 vh of scroll | `none` / `'curtain'` inside the scrub | inner image scale > 1.2 |
| Page transition | curtain or shared element, then new title rises | 600–900 ms | `--ease-snap` cover, `--ease-out` reveal | the UA default 250 ms crossfade alone |
| Menu open | page lifts/darkens, panel in, links stagger 40–60 ms | 700–1000 ms | `--ease-curtain` panel, `--ease-out` links | a dropdown that just appears |
| Menu close | reverse at ~70 % of open time | 450–650 ms | same tokens, reversed at `timeScale(1.5)` | close slower than open |
| Modal/drawer | 24–48 px travel + fade, backdrop 0→0.5 | 350–500 ms in / 250–350 out | `--ease-quint` | scale from 0, bounce |
| Footer/ending | bookend the opening motif (wordmark, colour, scene) | – | – | 30 links in grey on grey |

---

## 0 · The measured sites

| Site (measured 03.12.2026) | Why it is here | FCP / LCP desktop | Transfer at 10 s | Hero fully composed |
|---|---|---|---|---|
| **Exo Ape** (exoape.com, Nuxt) | tilted-panel page transition and menu, logo hold | 288 ms / 3240 ms | 471 KB | 4.3 s |
| **Exo Ape @ 390 × 844** | same, phone | 4244 ms / 4612 ms | 353 KB | 9 s |
| **Lusion** (lusion.co, WebGL) | counter loader, card menu, dark finale scene | 1636 ms / 1804 ms | 501 KB (loader still at "000" at 9 s, "100" at 11.5 s headless) | > 11.5 s |
| **Locomotive** (locomotive.ca) | logo loader → text scramble, scramble page transition, rebus footer | 1368 ms / 1896 ms | 2457 KB | 5.5 s |
| **Cuberto** (cuberto.com, Astro) | sheets with rounded tops, stacked service cards, Astro view transitions | 828 ms / 828 ms (but screen white until ~5 s) | 4351 KB | 5.5 s |
| **Rejouice** (rejouice.com, Nuxt) | word-by-word intro line, wordmark drop, video strip that grows, bookend footer | 2080 ms / 2776 ms | 5011 KB | 5.5 s |
| **Bernice Bakery** (bernicebakery.com, Shopify) | bakery reference: marquee behind products, arches, colour blocks, wordmark footer | 5044 ms / 11268 ms | 1771 KB, 115 requests | > 11.5 s (blank) |
| **Igloo Inc** (igloo.inc, Awwwards SOTY 2024) | ASCII progress, wireframe → lit scene, zoom-through scroll | 3704 ms / 4980 ms | 15041 KB | 11.5 s |
| **Casa Momo** (casamomo.at, Framer, SOTD 02.12.2026) | wordmark that splits and becomes the hero frame; dark → cream ground | 284 ms / 284 ms | 3058 KB | 5.5 s |
| **Casa Momo @ 390 × 844** | same, phone | 3216 ms / 3216 ms | 1493 KB | 9 s |
| **Obys** (obys.agency) | loader shape that becomes the persistent viewfinder UI | 710 ms / 737 ms | 75 KB | 9–11.5 s |

Easings found in the stylesheets (count of occurrences): Lusion `cubic-bezier(0.35,0,0,1)` ×38 and
`(0.4,0,0.1,1)` ×28; Exo Ape `(1,0,0,1)` ×7; Locomotive `(0.215,0.61,0.355,1)` ×50; Cuberto
`(0.16,1,0.3,1)` ×17 plus an overshoot `(0.34,4.56,0.64,1)` ×6 for small icons; Obys `(0.16,1,0.3,1)` at 1600 ms
on images and `(0.76,0,0.2,1)` at 1000 ms for the loader handover; Casa Momo `(0.12,0.23,0.5,1)` at 1000 ms and
`(0.52,0,0,1)`; Bernice `(.28,.71,0,.98)` at 800 ms. **Not one of them uses `ease` or `ease-in-out` for a
reveal.** The only default easing seen was the browser's own 250 ms `linear` root crossfade during Cuberto's view
transition, hidden under their own curtain (see §4). These curves are measurements, documented, not a recipe; the
house builds with the five tokens of 05 §0 (`.76,0,.24,1`-type covers map to `--ease-snap`).

**What the numbers say before any craft talk:** in our headless cold-cache capture, six of nine award sites showed
nothing useful for 4–11 s. That is a finding about structure (content held back until heavy assets arrive), not a
measured user experience. Juries forgive that; a bakery's customer on 4G does not. Our bar is stricter than the
references: **the business name, the headline and the main action are readable by 1.5 s on a phone**, and every
second after that must be a gift, not a wait.

---

## 1 · The first three seconds

### 1.1 What it is
The choreography from navigation to "the page is mine": what paints first, what moves in which order, when the
visitor may scroll. It is the trailer of the whole site: it states the motion verb (MOTION.md §1), the palette and
the type voice before a word is read.

### 1.2 The order that works (measured on every good intro)
1. **Ground** (0 ms): the body background is the brand ground, set in inline CSS in `<head>`, so the first paint is
   already a colour of the concept: Casa Momo paints olive-black `rgb(14,18,1)` at 284 ms, Exo Ape ink
   `rgb(13,14,19)` at 288 ms, Igloo cool grey `rgb(160,165,177)`. White flashes are the default; avoid them unless
   the ground *is* white.
2. **One mark** (0–600 ms): the wordmark, a symbol or one word; small, centred or on the grid line where it will
   live later. Exo Ape: a 40 px ape mark at 30 % opacity brightening to 100 % over ~1.5 s.
3. **The handover** (600–1400 ms): the mark moves, splits, scales or opens and **becomes part of the hero**. This is
   the moment that makes an intro feel designed (Casa Momo, Obys, §2.4).
4. **The image/scene** (900–1600 ms): unmasks (clip-path inset, rounded rect growing to full bleed) with the image
   inside scaling 1.12 → 1.0 over 1.4–1.8 s, so it keeps moving after the mask has stopped.
5. **The headline** (1000–1700 ms): lines rise in masks, 0.9–1.1 s each, stagger 70–110 ms between lines (not
   letters: letters at this size take too long).
6. **Chrome last** (1400–1900 ms): nav, action pill, small labels fade/slide 8–12 px. Exo Ape's nav arrives
   ~1 s after the hero image. A nav that is already there while the hero animates steals attention.
7. **Scroll hint** (after 2.5 s): only if the fold hides the story; a 1 px line or a word, looping slowly.

**What the hero holds** (CRAFT-FLOOR §4–§5, house rule): a **scene of level ≥ L1** that passes IMMERSION §1 (a photo
with parallax or pointer light does not count); **one headline** in one face, one weight, one style, with no
word switched to italic, another family or another weight (owner's rule, 03.12.2026); a label above it or a grey or
coloured second line only when deliberate (CRAFT-FLOOR §2); **one sentence** of lead;
**one action** (an inline capsule counts). No guarantees row, no second button. Display ≥ 96 px at 1440, ≥ 42 px at
390, line height ≥ 0.80.

**Budget:** 1.8 s from first paint to settled on desktop, 1.4 s on phones (shorter travel, fewer elements). Total
choreography including an earned preloader: ≤ 2.5 s, a hard cap. Input is never blocked: if the visitor scrolls
during the intro, jump the timeline to its end (`tl.progress(1)`), don't fight them.

### 1.3 Recipe: intro timeline that respects real loading
```js
// intro.js — runs once; the hero image is <img fetchpriority="high"> already in the HTML
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const heroImg = document.querySelector('.hero img');
const ready = Promise.all([
  document.fonts.ready,
  heroImg.decode().catch(() => {}),                 // decoded, not only downloaded
]);
const timeout = new Promise(r => setTimeout(r, 1200)); // never wait longer than this

Promise.race([ready, timeout]).then(() => {
  document.documentElement.classList.add('is-ready');
  if (reduce) return;                                // CSS shows the final state
  const tl = gsap.timeline({ defaults: { ease: 'out' } });          // 05 §0 tokens, registered via CustomEase
  tl.from('.hero__frame', { clipPath: 'inset(18% 30% 18% 30% round 28px)', duration: 1.3, ease: 'curtain' })
    .from(heroImg, { scale: 1.14, duration: 1.8 }, '<')
    .from('.hero__line > span', { yPercent: 105, duration: 1.0, stagger: 0.09 }, '-=1.0')
    .from('.nav > *', { y: -10, autoAlpha: 0, duration: 0.6, stagger: 0.05 }, '-=0.5');
  const skip = () => tl.progress(1);
  addEventListener('wheel', skip, { once: true, passive: true });
  addEventListener('touchstart', skip, { once: true, passive: true });
});
```
```css
/* in <head>, inline — first paint is already on-brand and never shows the un-animated jump */
html { background: #1b120c; }                         /* the concept's ground */
.hero__line { overflow: clip; display: block; }
html:not(.is-ready) .hero__line > span { transform: translateY(105%); }
@media (prefers-reduced-motion: reduce) { html:not(.is-ready) .hero__line > span { transform: none; } }
```

### 1.4 Measured references
- **Casa Momo (measured 03.12.2026)**, desktop: 0.3–0.7 s ground only; 1.2 s "CASA" sharp, "MOMO" still blurred and
  dim (letters resolve left to right with blur → sharp); 1.8 s wordmark complete, centred, ~70 px serif caps;
  2.5–3.3 s the two words drift apart horizontally; 4.3 s a rounded video frame opens between them while CASA
  slides to top-left and MOMO to bottom-right; 5.5 s video full bleed, wordmark has become the hero type, nav and
  the booking button in. Phone: same sequence, but the wordmark only appears at 5.5 s and the video at 9 s.
- **Exo Ape (measured 03.12.2026)**, desktop: mark alone 0.3–2.5 s; at 2.5 s an ink panel with a **tilted top edge**
  (≈ 3–4°) lifts off; 3.3 s photo visible, headline lines still rising and blurred by motion; 4.3 s nav in, settled.
- **Rejouice (measured 03.12.2026)**: white 0–1.8 s; 2.5 s a small tagline writes itself word by word (each word
  goes from 20 % grey to black); 3.3 s complete; 4.3 s hard cut to black with the giant wordmark sliding down from
  above the top edge (cropped), 5.5 s settled with a video strip peeking from the bottom.
- **Cuberto (measured 03.12.2026)**: FCP reported at 828 ms, but the frames stay white until ~5 s: content is
  hidden until the hero video is ready. A measured LCP can look perfect while the visitor sees nothing.

### 1.5 Slop vs. crafted
| Slop | Crafted |
|---|---|
| White flash, then everything fades up 20 px at 0.5 s `ease` | brand ground at first paint, one mark, a handover, then a choreography by role |
| Nav, headline, buttons, image all animating simultaneously | strict order: ground → mark → image → headline → chrome |
| Intro replays on every page and every visit | full intro once per session (`sessionStorage`), a 400 ms short version after |
| `body { opacity: 0 }` until `load` | a 1.2 s timeout; content is never held hostage by a 3 MB video |

---

## 2 · Preloaders that earn their seconds

### 2.1 What it is
A screen shown before the main content because something heavy (WebGL, video, a large image sequence) must be
ready for the first frame to be right. A preloader is a **debt**: every second must be repaid with an opening that
could not exist without it.

### 2.2 When it fits — and when not
| Fits | Skip it |
|---|---|
| A WebGL scene or a scroll-scrubbed image sequence (≥ 60 frames) needs its assets before the first frame | the hero is one photo or one video: show the poster frame and stream |
| The loader is the opening shot of the concept (dough proving, an oven warming, a shutter opening) | the loader is a generic spinner or a percentage with no idea |
| Repeat visits are rare (event, launch, campaign) | local business with returning customers (opening hours, menu, booking) — the 3rd visit must be instant |
| Desktop-first audience | most traffic is phone on mobile data (bakery, practice, craftsman) |

**Rule for our clients (house policy, same as 05 §31):** default is **no preloader**; use the intro of §1. A
preloader needs a reason written in CONCEPT.md, a min duration of 0.9 s (so it doesn't flash) and a **hard maximum of
2.5 s** (so it never traps), is skipped on repeat visits within the session and under reduced motion, and shows **no
numeric counter**: no 000 → 100, no percentage.

### 2.3 The families (with numbers)

**a) Counter (000 → 100): documented, not a recipe.** Lusion (measured 03.12.2026): black ground, a 3-digit counter
~60 px bottom-left, a short grey bar in the centre; still at zero at 9 s headless, at 100 at 11.5 s, after which the
bar turns white and tilts into the scene. **Not for our clients:** no numeric counter on a small-business site. If an
earned loader must show progress, the concept's own object fills (dough rising, a glow warming), driven by real
asset readiness and raced against the 2.5 s cap. The slop version: a counter that runs 0 → 100 in exactly 3 s
whatever the network does, then the page still pops in.

**b) Logo build.** Locomotive (measured 03.12.2026): a small wordmark ~22 px in the centre of black 0.7–3.3 s with a
900 ms `preloaderAppear` keyframe, then a **text scramble** (random glyphs resolve into the claim and the city)
3.3–4.3 s, then the hero video at 5.5 s. Exo Ape: the mark brightens from ~30 % to 100 % over 2.5 s, which reads as
"warming up" rather than "waiting".

**c) Word or line build.** Rejouice: a 14 px line writes itself in grey → black per word, ~150 ms per word. Cheap,
calm, and it delivers the positioning while loading. Works well for a practice or law firm (keep it ≤ 1.5 s).

**d) Image stack.** Several images flash in the same frame, 80–140 ms each, then the last one grows to the hero.
Obys (measured 03.12.2026) uses a variant: a small wireframe globe (1.8 s), then a lens/viewfinder shape (3.3 s),
images appear inside it (4.3–5.5 s), a vertical strip of thumbnails streams through it (7 s), and at 9 s the black
inverts to white and the viewfinder stays as the **permanent navigation element** of the homepage. The loader shape
*is* the interface.

**e) Scene assembling.** Igloo (measured 03.12.2026): cool grey ground with a tiny row of ASCII characters as
progress (0.3–4.3 s), a soft rounded glow (7 s), a wireframe igloo with a white core (9 s), the full lit scene
(11.5 s). 15 MB transferred. Award-worthy, unusable for a bakery on a phone.

### 2.4 The move that makes a loader feel designed: it becomes the hero
The best loaders don't disappear, they **transform into the first composition**: Casa Momo's wordmark splits and
becomes the frame; Obys's viewfinder becomes the nav; Exo Ape's ink ground becomes the tilted panel that reveals
the photo; Lusion's progress bar becomes a 3D object. Design the loader's last frame and the hero's first frame as
**one image**.

### 2.5 Recipe: a small, honest loader that becomes the hero (≤ 2.5 s, skippable, no counter)
```html
<div class="loader" aria-hidden="true">
  <span class="loader__word loader__word--a">Brot</span>
  <span class="loader__frame"><img src="hero-640.avif" alt=""></span>
  <span class="loader__word loader__word--b">haus</span>
</div>
```
```js
const MIN = 900, MAX = 2500, t0 = performance.now();
const seen = (() => { try { return sessionStorage.getItem('intro') } catch { return 1 } })();
const assets = [document.fonts.ready, ...[...document.querySelectorAll('[data-preload]')].map(i => i.decode().catch(() => {}))];
const done = Promise.race([Promise.all(assets), new Promise(r => setTimeout(r, MAX))])
  .then(() => new Promise(r => setTimeout(r, Math.max(0, MIN - (performance.now() - t0)))));

done.then(() => {
  try { sessionStorage.setItem('intro', 1) } catch {}
  if (seen || reduce) { document.querySelector('.loader').remove(); return startHero(true); }
  const r = document.querySelector('.hero__frame').getBoundingClientRect();  // target = real hero frame
  const f = document.querySelector('.loader__frame').getBoundingClientRect();
  gsap.timeline({ onComplete: () => { document.querySelector('.loader').remove(); startHero(false); } })
    .to('.loader__word--a', { xPercent: -40, duration: 0.7, ease: 'curtain' })
    .to('.loader__word--b', { xPercent: 40, duration: 0.7, ease: 'curtain' }, '<')
    .to('.loader__frame', {                    // frame grows exactly onto the hero frame
      x: r.left - f.left, y: r.top - f.top, width: r.width, height: r.height,  // one-off, acceptable here
      borderRadius: 0, duration: 1.0, ease: 'snap' }, '-=0.2');
});
```
(Width/height animate once on a single element during the handover; for repeated use, FLIP with transforms.)

### 2.6 Slop vs. crafted
| Slop | Crafted |
|---|---|
| Spinner or "Loading…" in the system font | the loader speaks the concept (warming oven glow, a word of the brand) |
| Fake 0–100 % in 3 s, then the page pops in | no number at all; at most the concept's object filling with real readiness |
| Loader fades out, hero fades in (two separate things) | the loader's last frame is the hero's first frame |
| Same 4 s on every visit | ≤ 2.5 s, once per session, 400 ms short version afterwards |

---

## 3 · Section-to-section handovers

General rule from all measured sites: **no section simply stops and the next simply starts.** At every border
something carries over: a colour, an image, a word, a sheet, an object. Plan the handovers in the scroll script
(IMMERSION.md §2) as a list: "hero → craft: the crust colour floods the ground; craft → products: the last loaf
becomes the first card".

### 3.1 Ground colour hand-over on scroll (the handbook's canonical recipe)
This is the **one** recipe for ground-colour hand-overs; 02 §7, 04 §4.2 and 05 §18 point here. Three properties are
not negotiable: it is **scrubbed** (bound to the scroll position, reversible, never a timed transition), it blends in
**OKLCH** (`color-mix(in oklch, …)`, never hex `background-color` transitions, which interpolate in sRGB and go
muddy halfway), and the text flips **once**, when the mixed ground's lightness crosses **L 0.60** (02).

**What:** the page background blends from one colour to the next while the visitor scrolls across a border.
**Fits:** stories with a variable (day → night, raw → baked, cool → warm); any page with 3+ grounds. **Not:** two
colours close in lightness but far apart in hue (the mid-blend reads as dirt even in OKLCH; move one of them in L).
**Measured:** Casa Momo switches olive-black `rgb(14,18,1)` → cream `rgb(255,240,202)` at ~15,200 px of 19,327 px
(78 % down the page: the dark part is the stay, the cream part is reviews and locations — daylight after the night).
Bernice moves between ivory `rgb(248,248,242)`, a pink block `rgb(255,167,238)` and a petrol footer
`rgb(20,124,152)`. Cuberto inserts one mint band `rgb(227,245,243)` for testimonials between white and black sheets.
**Build:** each section declares its ground as `oklch()`; one fixed layer is painted from the scroll position; one
scroll listener handles every border, so fast scrolling across several borders can never leave a stale colour.
```html
<div class="ground" aria-hidden="true"></div>          <!-- position:fixed; inset:0; z-index:-1 -->
<section data-ground="oklch(0.21 0.03 50)">…</section>  <!-- night: crust-dark -->
<section data-ground="oklch(0.62 0.08 245)">…</section> <!-- dawn blue -->
<section data-ground="oklch(0.95 0.02 85)">…</section>  <!-- flour white -->
```
```js
const root = document.documentElement, layer = document.querySelector('.ground');
const secs = [...document.querySelectorAll('[data-ground]')];
const L = c => parseFloat(/oklch\(\s*([\d.]+)/.exec(c)[1]);          // lightness 0–1
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
let tops = [];
const measure = () => { tops = secs.map(el => el.getBoundingClientRect().top + scrollY); paint(); };
function paint() {
  const y = scrollY + innerHeight * 0.75, span = innerHeight * 0.5;   // starts at 75 % of the viewport, 50 vh of travel
  let i = 0; while (i + 1 < secs.length && y >= tops[i + 1]) i++;      // the section whose border we are crossing
  const to = secs[i].dataset.ground, from = (secs[i - 1] || secs[i]).dataset.ground;
  let p = i ? Math.min(1, (y - tops[i]) / span) : 1;
  if (reduce) p = p < 0.5 ? 0 : 1;                                     // instant change at the midpoint
  layer.style.background = p >= 1 ? to : `color-mix(in oklch, ${to} ${(p * 100).toFixed(1)}%, ${from})`;
  const ink = L(from) + (L(to) - L(from)) * p >= 0.60 ? 'dark' : 'light'; // OKLCH mixing is linear in L
  if (root.dataset.ink !== ink) root.dataset.ink = ink;
}
ScrollTrigger.addEventListener('refresh', measure);
ScrollTrigger.create({ start: 0, end: 'max', onUpdate: paint });
measure();
```
```css
:root            { --ink: oklch(0.20 0.02 50); }                    /* dark text on light ground */
:root[data-ink="light"] { --ink: oklch(0.97 0.01 85); }             /* light text on dark ground */
body { color: var(--ink); transition: color 220ms var(--ease-soft); }
```
Numbers: travel **40–60 vh** (`span` 0.4–0.6 × `innerHeight`; 50 vh here). Shorter than 30 vh reads as a cut, longer
than 80 vh as a muddy page (studio rule). The flip at L 0.60 with a 200–250 ms `--ease-soft` colour transition means
the text is never grey on grey; check AA for both end pairs and for the mid-blend at the flip point. Without GSAP,
the same `paint()` runs from a passive `scroll` listener (Lenis moves the real scroll position, so it stays in sync).
**Slop:** sections with alternating `#fff` / `#f5f5f5`; a timed `transition: background-color` between hex values.
**Crafted:** 3–5 grounds from the concept's material (crust brown, flour white, rye grey), each a scene of its own,
scrubbed in OKLCH.

### 3.2 The sheet: next section slides over the previous
**What:** the next section has its own ground and rounded top corners and rides up over the pinned or slower
previous one, like a new sheet of paper laid on the stack.
**Measured:** Cuberto (measured 03.12.2026) alternates white and black sheets with a top radius of ~40 px at 1440
(clients → the work section in black, work → the client logos in white, → the articles section in black). Casa Momo's
portrait rises in a pill/arch shape from the bottom edge before it grows to a full-height image.
**Build:**
```css
.sheet { position: relative; z-index: 1; background: var(--ground); border-radius: 40px 40px 0 0;
         margin-top: -40px; box-shadow: 0 -1px 0 rgb(0 0 0 / .06); }
.sheet--stay { position: sticky; top: 0; }            /* previous one waits underneath */
```
```js
gsap.from('.sheet', { scrollTrigger: { trigger: '.sheet', start: 'top bottom', end: 'top top', scrub: true },
  borderRadius: '120px 120px 0 0', ease: 'none' });   // corners flatten as it lands
gsap.to('.sheet--stay > *', { scrollTrigger: { trigger: '.sheet', start: 'top bottom', end: 'top top', scrub: true },
  scale: 0.94, opacity: 0.4, ease: 'none' });          // what is covered recedes
```
Radius 28–48 px desktop, 20–28 px phone; the covered section scales to 0.92–0.95 and dims to 30–50 %.
**Slop:** every card and every section with the same 24 px radius. **Crafted:** the radius exists only on the sheet
edge and flattens as it lands.

### 3.3 Curtain / colour wipe
**What:** a solid panel in a brand colour crosses the screen and the next section is underneath when it leaves.
**Fits:** chapter changes (menu → story, day → evening), page transitions. **Not:** between every section (a wipe
every screen is a slideshow).
**Build:** a full-screen panel `transform: translateY(100%) → 0 → -100%`, or a section revealed with
`clip-path: inset(100% 0 0 0) → inset(0)` scrubbed over 60–80 vh. The edge may be tilted (Exo Ape ≈ 3–4°, see §4.3)
or curved (an SVG path whose control point overshoots and settles):
```js
// curved edge wipe: path morphs from a bulge to flat while the panel rises
const p = document.querySelector('.wipe path'); // viewBox 0 0 100 100, preserveAspectRatio="none"
gsap.timeline({ scrollTrigger: { trigger: '.chapter', start: 'top bottom', end: 'top 20%', scrub: 0.8 } })
  .fromTo(p, { attr: { d: 'M0 100 Q50 100 100 100 L100 100 L0 100Z' } },
             { attr: { d: 'M0 40 Q50 0 100 40 L100 100 L0 100Z' }, ease: 'none' })
  .to(p, { attr: { d: 'M0 0 Q50 0 100 0 L100 100 L0 100Z' }, ease: 'none' });
```
**Slop:** a straight black bar sweeping left to right in 0.5 s `ease`. **Crafted:** the edge has a character from
the concept (a dough-soft bulge, a torn paper line, a knife-straight tilt) and the colour is the next section's ground.

### 3.4 Clip-path circle from a point
**What:** the next section opens as a circle that starts at a meaningful point (the pointer, a button, the oven
door, the dot on the "i").
**Build:** `clip-path: circle(0% at X Y) → circle(150% at X Y)`; 150 % covers the corners from any point. Scrubbed
over 80–100 vh, or as a click transition in 700–900 ms with `--ease-snap`.
```js
function openFrom(el, target) {
  const r = el.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2;
  const R = Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y));
  return gsap.fromTo(target, { clipPath: `circle(0px at ${x}px ${y}px)` },
    { clipPath: `circle(${R}px at ${x}px ${y}px)`, duration: 0.85, ease: 'snap' });
}
```
Use px radius from `Math.hypot` instead of 150 % so speed stays constant. Put the image inside at scale 1.1 → 1.0
during the same time, otherwise it feels like a hole punched in paper. **Slop:** circle from the centre of the
screen for no reason. **Crafted:** from the exact thing the visitor was looking at.

### 3.5 Image that grows to fill the next section
**What:** an image seen small (a card, a strip, a framed photo) grows while scrolling until it is the full-bleed
ground of the next section. The visitor walks *into* the picture.
**Measured:** Rejouice (measured 03.12.2026): the showreel sits as a ~60 px strip under the wordmark; on the first
half-screen of scroll it becomes a full-width video; later a centred image grows to full width at the
highlights section. Casa Momo: the hero video first shrinks into a framed card with margins, the next interior
photo then grows back to full width; the founder's portrait rises as an arch from the bottom and grows to a
full-height column. Lusion ends with the white page giving way to a full black scene with an astronaut.
**Build** (pinned, scrubbed, transforms only):
```js
const fig = document.querySelector('.grow');           // the small image, final layout = full-bleed
const st = { trigger: '.grow-wrap', start: 'top top', end: '+=120%', pin: true, scrub: 0.8 };
gsap.timeline({ scrollTrigger: st })
  .fromTo(fig, { clipPath: 'inset(32% 28% 32% 28% round 24px)' },
               { clipPath: 'inset(0% 0% 0% 0% round 0px)', ease: 'curtain' })
  .fromTo(fig.querySelector('img'), { scale: 1.2 }, { scale: 1, ease: 'curtain' }, 0)   // house cap: ≤ 1.2
  .from('.grow-wrap h2 span', { yPercent: 110, stagger: 0.08, ease: 'out', duration: 0.35 }, 0.65);
```
Pin length 100–150 vh. Clip from ~40 % of the area, not from a stamp: the visitor must recognise the image
before it grows. The image inside counter-scales (1.2 → 1, never more) so it seems to stay still in space while the window
opens (the "window", not the "zoom"). On phones reduce the pin to 70–90 vh.
**Slop:** `transform: scale(3)` on the whole image (pixelated, wrong crop). **Crafted:** a mask that opens,
an image that settles, a headline that arrives as the mask hits the edges.

### 3.6 Type that becomes the next headline
**What:** a word from one section travels, scales or recomposes into the headline of the next. It lands in the
same face, weight and colour as the rest of that headline: the travel is the emphasis, not a style switch (owner's
rule). Locomotive does the reverse on page change: every text block scrambles from random glyphs into the new copy
(measured: at 350 ms the studio name and the section title are still visibly jumbled, settled by 550 ms).
**Build (FLIP, transforms only):**
```js
gsap.registerPlugin(Flip);
const word = document.querySelector('[data-travel]');  // e.g. "Sauerteig" inside a sentence
const slot = document.querySelector('[data-slot]');    // empty slot in the next H2
ScrollTrigger.create({ trigger: slot.closest('section'), start: 'top 70%', end: 'top 30%', scrub: 0.6,
  animation: (() => { const s = Flip.getState(word); slot.appendChild(word);
    return Flip.from(s, { scale: true, ease: 'none', absolute: true }); })() });
```
Fits a strong keyword (the bread's name, the practice's speciality). One travelling word per page; two is a gimmick.
Scramble recipe (for page changes or a small label, never for body copy; the same limits as 05 §9 apply: tech,
archive and engineering concepts only, never a bakery, practice or law firm):
```js
function scramble(el, ms = 450) {
  const target = el.textContent, glyphs = 'abcdefghijklmnopqrstuvwxyz', t0 = performance.now();
  (function tick(now) {
    const p = Math.min(1, (now - t0) / ms), keep = Math.floor(p * target.length);
    el.textContent = target.slice(0, keep) + [...target.slice(keep)].map(c => c === ' ' ? ' ' : glyphs[(Math.random() * 26) | 0]).join('');
    if (p < 1) requestAnimationFrame(tick); else el.textContent = target;
  })(t0);
}
```
Keep `aria-label` = final text on the element so screen readers never hear noise; skip under reduced motion.

### 3.7 Sticky stacking cards
**What:** cards pin one after another at the same top offset; each new card slides over the previous, which scales
down slightly and darkens. **Measured:** Cuberto's services (measured 03.12.2026): five dark cards with a numbered
corner ("01"–"05"); the open card is ~250 px tall, the waiting ones collapse into 50 px grey title bars beneath.
**Fits:** 3–6 steps of a process (dough → proof → bake), services of a practice. **Not:** more than 6, or content
the visitor must compare side by side.
```css
.stack { display: grid; gap: 12vh; }
.stack > .card { position: sticky; top: calc(12vh + var(--i) * 14px); height: 70vh; border-radius: 28px;
  transform-origin: 50% 0; }
```
```css
.stack > .card::after { content: ""; position: absolute; inset: 0; border-radius: inherit; background: #000;
  opacity: var(--shade, 0); pointer-events: none; }      /* darkening overlay, never filter: brightness() */
```
```js
gsap.utils.toArray('.stack > .card').forEach((c, i, all) => {
  if (i === all.length - 1) return;
  gsap.to(c, { scale: 0.92 + i * 0.01, '--shade': 0.4, ease: 'none',
    scrollTrigger: { trigger: all[i + 1], start: 'top bottom', end: `top ${12 + (i + 1) * 1.5}vh`, scrub: true } });
});
```
Offsets 10–16 px per card so the edges show a stack. Darken with the overlay's opacity, never with
`filter: brightness()`, which repaints the whole card on every scroll frame (same rule as 05 §16). **Slop:** five identical white cards with icons stacking. **Crafted:** each card a
different photo/colour of the same material, a big numeral, and the step's verb.

### 3.8 Zoom-through
**What:** the camera flies through something (a window, the oven door, a letter's counter, fog) into the next
scene. **Measured:** Igloo (measured 03.12.2026): scrolling from the igloo the camera descends through fog with a
chromatic fringe on the edges (red/blue split) into floating ice chunks that carry project labels,
ending at a ring-shaped logo assembling. WebGL, 15 MB.
**Cheap DOM version:** a big word or a cut-out mask (`mask-image` with an SVG of the oven arch) scales 1 → 25 on
scroll while the next image appears through its counter. Scale the mask, not the text node (text at scale 25 is
rasterised badly); `transform-origin` on the counter you fly through.
```css
.through { -webkit-mask: url(arch.svg) center / 30% no-repeat; mask: url(arch.svg) center / 30% no-repeat; }
```
```js
gsap.to('.through', { maskSize: '2400%', ease: 'power2.in',
  scrollTrigger: { trigger: '.through-wrap', start: 'top top', end: '+=140%', pin: true, scrub: 0.7 } });
```
`ease: 'power2.in'` because flying *into* something accelerates: the one documented ease-in exception to the 05 §0
tokens, allowed only inside a scrub. Add a 2–4 % blur on the outer layer in the last
20 % if the subject allows; never colour fringing as a default (TRENDS.md lists heavy post effects as fatigue).

### 3.9 Shared-element morph on scroll (objects that assemble)
**What:** scattered elements of one section re-arrange into the composition of the next. **Measured:** Casa Momo
(measured 03.12.2026): an armchair, a lamp and small objects float apart on the dark ground and drift together
around a short line about feeling at home. Bernice: a rotated bestseller label runs as a marquee *behind* the
product arches, and a short circular slogan rotates around a cake-slice photo.
**Build:** absolute-positioned cut-outs (PNG/WebP with alpha, ≤ 300 KB each) with `data-from="x,y,rot"`; one
scrubbed timeline brings them from scattered to composed (`x, y, rotation → 0`, `ease: 'none'`, stagger 0.05),
depth by different speeds (0.8–1.2). Max 5–7 objects.

### 3.10 Handover slop vs. crafted (summary)
| Slop | Crafted |
|---|---|
| Every section: fade-up 30 px | each border has one named handover in the scroll script |
| White/grey alternating stripes | 3–5 grounds from the material, blended in OKLCH |
| Parallax on everything | depth reserved for 1–2 scenes, rest static and exact |
| Three different wipes on one page | one handover family (the motion verb), varied in direction and speed |

---

## 4 · Page transitions

One-page sites still have transitions: to the booking page, the legal pages, a product detail, a project. The
house rule: **no page change may flash white**, and the new page must show its title within 900 ms.

### 4.1 Measured references
- **Exo Ape → /work (measured 03.12.2026), ~850 ms:** 60 ms the old page starts moving up; 150 ms an ink panel with a
  tilted top edge (≈ 4°) rises from the bottom; 250 ms the next project image is already visible *inside* the
  panel as a narrow window; 400 ms the panel covers the screen, the old page underneath dimmed to ~40 %; 600 ms the
  project title rises in a mask; 850 ms settled. No WAAPI animations reported: JS tweens.
- **Cuberto → /projects (measured 03.12.2026), ~1.8 s:** 0–250 ms the page dims (grey overlay to ~30 %); 250–400 ms a
  white panel slides up and covers; 600–850 ms white hold with a tiny spinner (fetch); 850 ms the browser's view
  transition runs: `::view-transition-old/new(root)` 250 ms `linear` crossfade (UA default); 1200 ms title in,
  1800 ms cards in. Astro's router with `data-astro-transition-persist` on two elements, and a reduced-motion rule
  that sets `animation: none` on all view-transition pseudo-elements.
- **Locomotive → /work (measured 03.12.2026), ~550 ms:** old hero stays for 200 ms, new page renders with all text
  scrambled (350 ms frame), resolved by 550 ms. The motion is in the letters, not in panels: very fast, very branded.

### 4.2 View Transitions API — same-document (SPA, or a filter/tab switch on one page)
Supported in Chrome 111+, Safari 18.0+ and Firefox 144+ (caniuse, checked 03.12.2026). Always feature-detect.
```js
function go(update) {                                    // update() changes the DOM synchronously or returns a promise
  if (!document.startViewTransition || reduce) return update();
  const vt = document.startViewTransition(update);
  return vt.finished;
}
// e.g. switching the menu from "Brot" to "Kuchen"
tabs.addEventListener('click', e => go(() => renderCategory(e.target.dataset.cat)));
```
```css
/* the default 250 ms crossfade is the slop version — give it a curve and a direction */
::view-transition-old(root) { animation: 420ms var(--ease-snap) both vt-out; }
::view-transition-new(root) { animation: 620ms var(--ease-out) 120ms both vt-in; }
@keyframes vt-out { to { opacity: 0; transform: translateY(-3%) scale(.98); } }
@keyframes vt-in  { from { opacity: 0; transform: translateY(4%); } }

/* shared element: same name on both states → the browser morphs position and size */
.product.is-active img { view-transition-name: hero-product; }
::view-transition-group(hero-product) { animation-duration: 700ms; animation-timing-function: var(--ease-curtain); }
@media (prefers-reduced-motion: reduce) { ::view-transition-group(*), ::view-transition-old(*), ::view-transition-new(*) { animation: none !important; } }
```
Rules: each `view-transition-name` must be unique in the document at capture time; set it only on the one clicked
item (via a class or inline style right before `startViewTransition`), not on every card.

### 4.3 View Transitions API — cross-document (multi-page static site, no JS framework)
Supported in Chrome 126+ and Safari 18.2+; Firefox 144+ is listed as partial (caniuse, checked 03.12.2026).
Same-origin only; other browsers simply navigate (progressive enhancement, nothing breaks).
```css
/* in BOTH pages */
@view-transition { navigation: auto; }
::view-transition-old(root) { animation: 500ms var(--ease-snap) both page-out; }
::view-transition-new(root) { animation: 700ms var(--ease-out) both page-in; }
@keyframes page-out { to { clip-path: inset(0 0 100% 0); opacity: .6; } }   /* opacity, not a filter */
@keyframes page-in  { from { clip-path: inset(100% 0 0 0); } }
/* the header persists instead of fading */
.site-header { view-transition-name: header; }
::view-transition-group(header) { animation: none; }
```
Shared element across pages (list → detail), set the name on the clicked card only:
```js
// list page
addEventListener('pageswap', e => {
  const to = e.activation?.entry?.url; if (!e.viewTransition || !to) return;
  const card = document.querySelector(`a[href="${new URL(to).pathname}"] img`);
  if (card) { card.style.viewTransitionName = 'pic';
    e.viewTransition.finished.then(() => card.style.viewTransitionName = ''); }
});
// detail page
addEventListener('pagereveal', e => {
  if (!e.viewTransition) return;
  document.querySelector('.detail__img').style.viewTransitionName = 'pic';
  e.viewTransition.ready.then(() => gsap.from('.detail h1 span', { yPercent: 110, duration: .9, ease: 'out', stagger: .06, delay: .25 }));
});
```
```html
<!-- detail page head: don't render until the hero element exists, so the morph has a target -->
<link rel="expect" href="#detail-hero" blocking="render">
```
Keep the new page's hero image small enough (≤ 200 KB AVIF) that it is ready within the transition; a morph to an
empty box is worse than a plain cut. Typed transitions (`@view-transition { types: forward }` and
`:active-view-transition-type(forward)`) let the "back" direction play mirrored: Chrome 125+, Safari 18.2+,
Firefox 147+ (caniuse, checked 03.12.2026).

### 4.4 Barba/Swup/Taxi-style (JS router) — when you need full choreography
Use when the leave and enter animations need real timelines (panel, image window, title), or for browsers without
cross-document VT. Pattern (library-agnostic):
```js
async function navigate(url) {
  const res = fetch(url).then(r => r.text());                    // start the fetch immediately
  await gsap.timeline()
    .to('.curtain', { yPercent: 0, duration: 0.55, ease: 'snap' })   // from yPercent:100
    .to('main', { y: -60, opacity: .4, duration: 0.55, ease: 'snap' }, 0);
  const doc = new DOMParser().parseFromString(await res, 'text/html');
  document.querySelector('main').replaceWith(doc.querySelector('main'));
  document.title = doc.title; history.pushState({}, '', url); scrollTo(0, 0);
  await gsap.to('.curtain', { yPercent: -100, duration: 0.7, ease: 'out' });
  gsap.set('.curtain', { yPercent: 100 }); initPage();             // re-bind ScrollTriggers, focus the new <h1>
}
```
Musts: move focus to the new `h1` (`tabindex="-1"`), update title and meta, kill old ScrollTriggers
(`ScrollTrigger.getAll().forEach(t => t.kill())`) and the Lenis instance's cached limits, handle `popstate`, and let
modifier-clicks (`ctrl`, `cmd`, middle) and external links pass through untouched. Total leave + enter: 800–1100 ms.

### 4.5 Slop vs. crafted
| Slop | Crafted |
|---|---|
| UA default crossfade 250 ms linear | curve + direction, header persists, title rises after the cover |
| Black screen with spinner while the next page loads | fetch starts on hover/click and runs during the leave animation |
| Panel enters, page pops in, panel leaves: three unrelated moves | the panel already contains the next page's image (Exo Ape) |
| Router that breaks back button, focus and cmd-click | history, focus, title, meta and modifier-clicks all correct |

---

## 5 · Menu open and close

### 5.1 Measured references
- **Exo Ape (measured 03.12.2026), desktop and phone, ~1000 ms:** 80 ms the whole page starts to lift and **tilt**
  (≈ 5–8° on the phone, the page becomes a plane falling away upward); 200–350 ms the ink ground shows below, a
  portrait image rotates in from a skewed angle and straightens; 550 ms page gone, link list begins; 900 ms the four
  links rising in line masks, the fourth still clipped; 1500 ms settled. The menu label turns into a close label with
  a 500 ms colour transition. Phone and desktop share the motion; only the image is dropped
  on the phone.
- **Lusion (measured 03.12.2026), ~350 ms:** small menu button top-right; two stacked cards (nav list, newsletter)
  plus a small third pill drop from the button with a slight 3D tilt at 80 ms (rotated back on X, ~60 % opacity), flat
  and opaque by 350 ms. Quick, because it's a dropdown, not a takeover.
- **Cuberto (measured 03.12.2026):** dropdown `opacity` + `transform` 300 ms `ease-out`, arrow icon rotation 300 ms:
  competent, but the plainest menu in the set.

### 5.2 Recipe: full-screen menu that lifts the page
```js
const menu = gsap.timeline({ paused: true, defaults: { ease: 'out' } })
  .to('.page', { yPercent: -18, rotation: -4, transformOrigin: '100% 100%', duration: 0.9, ease: 'curtain' })
  .to('.page', { opacity: 0.25, duration: 0.5 }, 0.2)
  .fromTo('.menu', { clipPath: 'inset(100% 0 0 0)' }, { clipPath: 'inset(0% 0 0 0)', duration: 0.8, ease: 'curtain' }, 0)
  .from('.menu__img', { rotation: 8, scale: 1.2, yPercent: 20, duration: 1.1 }, 0.15)   // 1.2 = house cap
  .from('.menu__link > span', { yPercent: 110, duration: 0.8, stagger: 0.05 }, 0.45)
  .from('.menu__meta', { opacity: 0, y: 10, duration: 0.5 }, 0.7);
btn.addEventListener('click', () => {
  const open = btn.getAttribute('aria-expanded') !== 'true';
  btn.setAttribute('aria-expanded', open); document.body.classList.toggle('menu-open', open);
  open ? (lenis?.stop(), menu.timeScale(1).play()) : (menu.timeScale(1.5).reverse(), lenis?.start());
  if (open) document.querySelector('.menu__link a').focus({ preventScroll: true });
});
addEventListener('keydown', e => { if (e.key === 'Escape' && document.body.classList.contains('menu-open')) btn.click(); });
```
Numbers: open 0.9–1.1 s, close at `timeScale(1.4–1.6)` (≈ 650 ms). Link stagger 40–60 ms; 4–6 links max; link
size 48–96 px desktop, 36–48 px phone. Trap focus inside while open; `inert` on the page.
**Slop:** hamburger → full-screen white overlay with centred 24 px links, all fading in together. **Crafted:** the
page physically moves aside, the menu has one image or one fact (today's bread, opening hours right now), links
rise in masks, the close is faster than the open.

---

## 6 · Modal and drawer motion

**What:** booking forms, a cart drawer, an image lightbox, a "today's opening hours" sheet.
**Numbers:** drawer from the side: `x: 100% → 0`, 450–500 ms `--ease-quint`; content inside
staggers 30 ms per row with 16 px travel, starting 120 ms after the panel. Modal: 24–48 px `y` travel + opacity,
380 ms in / 260 ms out, scale 0.98 → 1 at most. Backdrop: `opacity 0 → .5` (or a blur ≤ 8 px over moving content
only), 300 ms. Phone bottom sheet: `y: 100% → 0`, 420 ms, drag-to-close with velocity > 0.5 px/ms closing it.
**Lightbox (shared element):** the clicked thumbnail morphs into the large image (FLIP or a same-document view
transition with `view-transition-name` on the clicked image only); 500–650 ms `--ease-curtain`; the caption arrives
150 ms after the image lands.
```html
<dialog class="drawer" id="cart"> … </dialog>
```
```css
.drawer { margin: 0 0 0 auto; height: 100dvh; max-height: none; width: min(440px, 100vw); border: 0; padding: 0;
  transform: translateX(100%); transition: transform .48s var(--ease-quint), overlay .48s allow-discrete, display .48s allow-discrete; }
.drawer[open] { transform: none; }
@starting-style { .drawer[open] { transform: translateX(100%); } }
.drawer::backdrop { background: rgb(20 12 6 / 0); transition: background .3s var(--ease-soft), overlay .48s allow-discrete, display .48s allow-discrete; }
.drawer[open]::backdrop { background: rgb(20 12 6 / .5); }
@starting-style { .drawer[open]::backdrop { background: rgb(20 12 6 / 0); } }
```
Native `<dialog>` + `showModal()` gives focus trapping and Escape for free; `@starting-style` and
`transition-behavior: allow-discrete` animate entry and exit without JS (`@starting-style` Chrome 117+, Safari 17.5+,
Firefox 129+; `transition-behavior` Chrome 117+, Safari 17.4+, Firefox 129+ partial; caniuse, checked 03.12.2026;
where unsupported it just appears, which is acceptable). **Slop:** `scale(0) → scale(1)` bounce, or a modal that drops from the top over 1 s.
**Crafted:** short travel, fast exit, the backdrop tinted with the ground colour instead of pure black.

---

## 7 · Endings and footers

### 7.1 What it is
The last screen is the second most remembered after the first (peak-end). An ending closes the story's variable
(PRINCIPLES P43: designed ending + practical data).

### 7.2 Measured references
- **Rejouice (measured 03.12.2026):** bookend: the opening's giant wordmark returns, cropped by the bottom edge of
  the viewport, under a black footer with a short claim, newsletter, two columns of links and offices.
- **Bernice (measured 03.12.2026):** petrol ground `rgb(20,124,152)`, address, phone, delivery logos and newsletter
  pill above a full-width "BERNICE" wordmark in the brand's heavy grotesk that fills the width edge to edge.
- **Locomotive (measured 03.12.2026):** the address is set as huge serif type with small pictograms inline between
  the words (a rebus: arrow, pin, coordinates, phone glyph): the most practical information becomes the visual.
- **Cuberto (measured 03.12.2026):** black with a violet radial glow and stacked chevrons; one short question
  inviting a project, centred with one button; data below in pills.
- **Lusion (measured 03.12.2026):** white page gives way to a full black WebGL scene (an astronaut floating) with a
  centred line in caps: the site ends in a different world.

### 7.3 Recipes
**Bookend wordmark that fills the width exactly** (no magic font-size):
```js
function fit(el) { el.style.fontSize = '100px'; const w = el.scrollWidth; el.style.fontSize = (100 * el.parentElement.clientWidth / w) + 'px'; }
const fitAll = () => document.querySelectorAll('[data-fit]').forEach(fit);
document.fonts.ready.then(fitAll); addEventListener('resize', fitAll);
```
Line height 0.80–0.85 (house floor 0.80; test caps with Ä Ö Ü, 03 §4.2), letter spacing −2 % to −4 %, cropped by the viewport by 10–20 % of its height
(`margin-bottom: -0.12em`). Reveal: each letter rises from below as the footer enters (`yPercent: 100 → 0`,
stagger 0.03, scrub over the last 40 vh).
**Curtain footer (the page lifts off the footer):**
```css
main { position: relative; z-index: 1; background: var(--ground); }
footer { position: sticky; bottom: 0; z-index: 0; min-height: 70vh; }  /* revealed as main scrolls away */
```
**Story ending:** the variable reaches its end state (night falls: ground scrubs to the darkest colour of the
palette, the oven glow fades to an ember dot, the last line is the opening hours of tomorrow morning).
**Slop:** grey footer, four columns of 13 px links, "© 2026 All rights reserved", newsletter nobody asked for.
**Crafted:** address, phone, hours and the main action as the largest elements, in the brand type, inside a closing
scene that rhymes with the opening.

---

## 8 · Phones, reduced motion, performance

- **Phone timing is the real test.** Measured: Exo Ape hero at 4.3 s desktop vs 9 s phone; Casa Momo 5.5 s vs 9 s,
  wordmark not visible before 5.5 s on the phone. Our budget: phone FCP ≤ 1.0 s on a cold load, headline readable
  ≤ 1.5 s, intro settled ≤ 2.0 s.
- **What changes at 390 px:** pins shorter (70–90 vh instead of 100–150), horizontal galleries become vertical
  stacks (Casa Momo does exactly that: the desktop side-scroll of apartments is a vertical list of cards on the
  phone), menus drop images but keep the motion (Exo Ape), clip-path reveals keep, WebGL scenes go
  to a poster or a 6–10 s muted loop.
- **Reduced motion:** intro = final state immediately (or a 200 ms opacity); handovers become instant colour
  changes at the midpoint; page transitions become a 150 ms crossfade or none; view-transition pseudo-elements
  `animation: none` (Cuberto ships exactly this rule); marquees stop; scramble off.
- **Only `transform`, `opacity`, `clip-path`, `filter` (sparingly, never for darkening stacked cards), CSS variables
  for colours.** Measure: no long
  task > 50 ms during a transition (Performance panel), no layout shift when the loader is removed (reserve the
  hero box in the HTML).
- **Pause what is off screen:** WebGL `setAnimationLoop(null)` via `IntersectionObserver`, videos `pause()`,
  marquees `animation-play-state: paused`.
- **Prefetch** the next page on `pointerenter` / `touchstart` of a link (or `<script type="speculationrules">`
  with `"eagerness": "moderate"`: Chrome 109+; Safari only in a preview release and Firefox partial per caniuse,
  checked 03.12.2026) so page transitions never wait on the network.

---

## 9 · Applying it to our clients

Every row's hero is a scene of level ≥ L1 (IMMERSION §1) with one headline line, one sentence and one action; no
row uses a loader longer than 2.5 s or a counter.

| Business | First seconds | Signature handover | Page/menu | Ending |
|---|---|---|---|---|
| Bakery | ground = dark crust brown at 0 ms; the word "warm" fades in; oven-glow light rises; no loader | ground scrubs night-blue → crust → flour-white (night baking to morning); a loaf photo grows into the "Sortiment" section | menu shows today's bread with a photo, links rise | dawn: hours of tomorrow morning as the largest type, address, phone, wordmark cropped at the bottom |
| Medical practice | calm 1.2 s intro, no loader, no scramble | sheets in soft clinical colours sliding over each other; process as 4 stacked cards | booking drawer from the right, 480 ms | "Termin buchen" + phone huge; emergency numbers clearly separate |
| Craftsman | ground = steel/wood; one tool mark; panel tilts away like a board being lifted | before → after: image grows from a strip to full bleed; work steps stacked | full-screen menu with one project photo | address as rebus with a map pin and phone glyph, big |
| Restaurant / bar | dark ground, wordmark splits and becomes the frame of a short video loop (≤ 2.5 s) | day → evening colour scrub; menu categories as a same-document view transition | reservation as bottom sheet on phone | night scene, opening hours today, reserve button |
| Hotel / apartments | Casa-Momo-type wordmark → frame, once per session | interior image grows into the room list; host portrait rises in an arch | rooms list → detail with shared-image view transition | the cream "daylight" ending with locations and booking |
| Law firm / studio | word-by-word positioning line, ≤ 1.5 s | type that becomes the next headline; clean sheets | full-screen menu with line-mask links, no scramble | address set large, one contact action |

---

## 10 · Checklist for the art director's critique (transitions)

1. First paint is the brand ground, not white/black default; FCP ≤ 1.0 s on the phone, headline ≤ 1.5 s.
2. Intro order: ground → mark → image → headline → chrome; total ≤ 1.8 s desktop, ≤ 1.4 s phone; skippable by scroll.
3. Default no preloader; if earned: written reason, min 0.9 s / max 2.5 s, once per session, no numeric counter,
   its last frame is the hero's first.
4. Every section border has a named handover; no two neighbouring borders use the same one; no plain fade-up.
5. Grounds scrubbed per §3.1: `color-mix(in oklch)` over 40–60 vh; text flips once at ground L 0.60; AA at both ends
   and at the flip point; no timed hex transitions.
6. Image-grow pins 100–150 vh desktop, 70–90 vh phone; inner image counter-scales ≤ 1.2; transforms/clip only;
   stacked cards darken with an overlay, not a filter.
7. Page transitions: no white flash; title visible ≤ 900 ms; curve + direction, not the UA crossfade; focus, title,
   history and modifier-clicks correct.
8. Menu: opens 0.9–1.1 s, closes ~35 % faster, links stagger 40–60 ms, focus trapped, Escape closes.
9. Modals/drawers: 24–48 px travel, ≤ 500 ms in, ≤ 350 ms out, native `<dialog>`.
10. Ending rhymes with the opening and makes address, phone, hours and the main action the biggest things.
11. Reduced motion path exists for every item above (check with DevTools "Emulate prefers-reduced-motion").
12. Only 05 §0 tokens: no raw curves, no `ease`, `ease-in-out`, `linear` on any reveal, wipe or page transition.
13. Hero: scene ≥ L1, one headline line (no word switched to italic/another family/weight; any label or coloured line deliberate), one-sentence lead, one action.

### Not verified
- Real-world (warm cache, real GPU) loader durations for Lusion, Igloo and Bernice: headless shows 9–11.5 s; a normal
  browser is likely faster. Their *structure* (order of frames) is verified; their exact seconds are not.
- View-transition, `@starting-style`, `transition-behavior` and speculation-rules support was checked on caniuse on
  03.12.2026; Firefox's cross-document support is listed as partial.
- Exo Ape's and Rejouice's exact easing curves for JS-driven tweens (not exposed to `getAnimations()`); the tilt
  angles (3–8°) are estimated from frames.
