# 12 · Toolkit: what each library is for, and tested recipes

> For the builder (pick the tool in pass 3 and when choosing a scene) and the art director (at concept: what is buildable, what it costs).
> Every library here reaches a site the same way: `creative-development/scripts/fetch.sh` copies a pinned version
> into `site/assets/vendor/` once; the finished site loads **nothing** from a CDN at runtime. three.js and everything
> that imports `'three'` is wired through one import map. This chapter says what each tool is for in our work, when
> not to use it, what it weighs, the licence line for `CONTENT-SOURCES.md`, and gives original recipes sized for a
> bakery, a workshop, a practice or a small shop.
>
> **How the recipes were tested (03.12.2026).** Each browser recipe ran as a page on a scratch site with all
> libraries fetched by `fetch.sh` (GSAP 3.15.1, Lenis 1.3.30, three.js 0.187.0, postprocessing 6.39.6, troika 0.54.0,
> OGL 1.0.11, @theatre/core 0.7.2, culori 4.0.2), served locally and driven by headless Chrome over CDP at 1440 × 900
> (SwiftShader WebGL), with scroll steps, a pointer path, `prefers-reduced-motion: reduce` emulated and WebGL
> switched off. Pass = no console error or exception, and the screenshots show the intended frame in all three modes.
> The palette recipe ran in Node 22.23. Results per recipe are in §10. Code below is the tested code minus test hooks.
> Where this chapter and the house constants of `09 §0.1` disagree, the house constants win.

---

## Quick reference

| Tool | Our job for it | Never for | Size (gzip) | Recipes |
|---|---|---|---|---|
| **GSAP core + ScrollTrigger** | every time-based and scrubbed motion; pins | animating layout properties (`top`, `width`) on scroll | 27 + 17 kB | §1 |
| CustomEase | the five tokens of 05 §0 as GSAP eases | inventing a sixth curve | 3 kB | R1 |
| DrawSVG + MotionPath | a line that draws with the story; an object riding it | decorative squiggles with no meaning | 2 + 9 kB | R2 |
| MorphSVG | one shape becoming the next between sections | logo "liquid" morphs on hover | 9 kB | R3 |
| Flip | layout changes that should glide (filter, focus, expand) | anything CSS `view-transition` already does on one page | 9 kB | R4 |
| SplitText, Observer, ScrollTo | line/char reveals (05 §1); swipe/wheel gestures; anchor jumps | splitting body copy; hijacking scroll | 3 + 4 + 1 kB | §1.6 |
| **Lenis** | smooth wheel scroll synced to ScrollTrigger | touch devices (native), reduced motion | 6 kB | R1 |
| **three.js** (+ addons) | L2–L4 scenes (07 §1): light, material, object | text, UI, anything HTML does | 189 kB (core + module) | R5, R6 |
| **Poly Haven** (CC0) | HDRIs for real light, PBR textures, glTF models | visible HDRI backgrounds; models that are not the business's thing | 1k HDRI 1.5 MB, model 0.5–1 MB | §3 |
| **postprocessing** | the lens: DOF, highlight bloom, static grain in 1–2 passes | "making it look premium"; phones beyond grain | 153 kB | R7 |
| **troika-three-text** | a headline living *in* a 3D scene | the real heading (stays HTML); body copy | 53 kB | R8 |
| **OGL** | image effects on DOM pictures without three.js | full scenes with models and lights | 38 kB | R9 |
| **Theatre.js core** | a choreographed camera/object path authored as data | one-axis moves GSAP does in two lines | 34 kB | R10 |
| **culori** | palette maths and contrast checks at build time (Node) | runtime colour blending (CSS `color-mix` does it) | 22 kB | R11 |

**Payload (07 §1):** L2 ≤ 250 kB, L3 ≤ 1.2 MB, L4 ≤ 3 MB (phones ≤ 2 MB) incl. three.js. three + GLTFLoader with
its utils + postprocessing is already 378 kB of code before the first texture.

---

## 0. Ground rules every recipe follows

### 0.1 Getting the files in

```bash
F=<web-studio>/skills/creative-development/scripts/fetch.sh
bash $F libs site                                  # GSAP + 9 plugins + Lenis → site/assets/vendor
bash $F three site                                 # three.module.min.js + three.core.min.js
bash $F three-addon loaders/HDRLoader.js site      # add-ons land in assets/vendor/three/addons/…
for a in loaders/GLTFLoader.js utils/BufferGeometryUtils.js utils/SkeletonUtils.js; do bash $F three-addon $a site; done
#   ↑ GLTFLoader imports both utils; tested: without SkeletonUtils the module import fails with a 404
bash $F three-addon environments/RoomEnvironment.js site
bash $F lib postprocessing site                    # also: troika-text | ogl | theatre | culori
bash $F polyhaven search hdris studio              # then: polyhaven hdri studio_small_08 site 1k
```

GSAP and Lenis are classic scripts (`<script src>`, globals `gsap`, `ScrollTrigger` …). three.js, postprocessing,
troika, OGL, Theatre and culori are ES modules. One import map serves them all; put it before the first module:

```html
<script type="importmap">{"imports":{"three":"./assets/vendor/three/three.module.min.js","three/addons/":"./assets/vendor/three/addons/",
  "postprocessing":"./assets/vendor/postprocessing.js","troika-three-text":"./assets/vendor/troika-text.js"}}</script>
```

OGL, Theatre and culori import nothing; load them by relative path. **Theatre's API is on the default export**
(`import theatre from './assets/vendor/theatre.js'; theatre.getProject(…)`), named imports fail.

### 0.2 The two exits (every scene, no exception)

1. **No WebGL, Save-Data, or failed load:** the poster image and the HTML text are the complete section. Test with
   `canvas.getContext('webgl2')` (three) or `'webgl'` (OGL) *before* importing anything heavy.
2. **`prefers-reduced-motion: reduce`:** one still frame at a meaningful moment (the ¾ angle, the "close" camera
   stop), no loop, no scrub, no Lenis. Opacity crossfades (`--ease-soft`) stay allowed.

Plus 07 §2: DPR ≤ 1.5 (phones 1.25), pause off screen, damping `a + (b − a)(1 − e^(−k·dt))`, words in HTML.

### 0.3 Licence lines for CONTENT-SOURCES.md

Copy the lines for what the site ships. `fetch.sh` also writes them to `assets/vendor/VERSIONS.txt` and
`assets/CREDITS.txt`.

```text
Code
- GSAP 3.15.1 + plugins used (ScrollTrigger, CustomEase, DrawSVG, …) — GreenSock Standard "No Charge" licence,
  https://gsap.com/standard-license
- Lenis 1.3.30 — MIT, darkroom.engineering
- three.js 0.187.0 (+ add-ons HDRLoader, GLTFLoader, BufferGeometryUtils, SkeletonUtils, RoomEnvironment) — MIT
- postprocessing 6.39.6 (pmndrs) — Zlib
- troika-three-text 0.54.0 with bidi-js, webgl-sdf-generator, troika-worker-utils — MIT
- OGL 1.0.11 — Unlicense
- @theatre/core 0.7.2 — Apache-2.0 (licence text shipped as assets/vendor/LICENSE-theatre-core.txt;
  @theatre/studio is NOT shipped: AGPL)
- culori 4.0.2 — MIT (build-time only, not shipped)
Assets
- HDRI studio_small_08, https://polyhaven.com/a/studio_small_08 — CC0 (Poly Haven)   ← one line per asset
- Font "Zodiak" Bold — Fontshare Free Font Licence (file assets/fonts/zodiak-LICENSE.txt)
```

Apache-2.0 wants the licence text beside redistributed copies: fetch it once from
`https://cdn.jsdelivr.net/npm/@theatre/core@0.7.2/LICENSE` (exists, checked 03.12.2026). CC0 needs no credit; we list
it anyway. The GSAP licence is free for client sites; its one restriction concerns tools competing with Webflow.

---

## 1. GSAP, its plugins, and Lenis

**For:** every reveal, every scrubbed scene, pins, the page's motion score. GSAP is the house engine (MOTION.md);
the plugins are the reason we do not hand-write SVG path maths or FLIP bookkeeping.
**Not for:** what CSS does alone (a hover colour, a `:focus` ring, a one-page view transition), and nothing on the
reduced-motion path except setting end states.
**Size:** core 27 kB + ScrollTrigger 17 kB gzip; each plugin 1–9 kB. Load only the plugins a page uses.

### R1 · The tokens as GSAP eases, Lenis wired once (`assets/js/motion.js`)

The 05 §0 curves live in CSS (`--ease-out` …). This module reads them from CSS, so CSS and GSAP can never drift
apart, registers them under their GSAP token names, and wires Lenis to ScrollTrigger.

```html
<script src="assets/vendor/gsap.min.js"></script><script src="assets/vendor/ScrollTrigger.min.js"></script>
<script src="assets/vendor/CustomEase.min.js"></script><script src="assets/vendor/lenis.min.js"></script>
<!-- plus only the plugins this page uses: DrawSVGPlugin, MorphSVGPlugin, MotionPathPlugin, Flip … -->
<script type="module" src="assets/js/main.js"></script>
```
```js
// assets/js/motion.js — the 05 §0 tokens as GSAP eases, Lenis wired to ScrollTrigger, one reduce flag.
const g = window.gsap;
export const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const css = getComputedStyle(document.documentElement);
const curve = (name, fallback) => (css.getPropertyValue(name).match(/cubic-bezier\(([^)]+)\)/)?.[1] ?? fallback).replace(/\s/g, '');
g.registerPlugin(...['ScrollTrigger', 'CustomEase', 'SplitText', 'Flip', 'DrawSVGPlugin', 'MorphSVGPlugin',
  'MotionPathPlugin', 'Observer', 'ScrollToPlugin'].map((n) => window[n]).filter(Boolean));
for (const [token, fb] of [['out', '.16,1,.3,1'], ['curtain', '.65,.05,0,1'], ['quint', '.23,1,.32,1'],
  ['snap', '.87,0,.13,1'], ['soft', '.25,.46,.45,.94']]) window.CustomEase.create(token, curve(`--ease-${token}`, fb));
export const T = { micro: 0.18, ui: 0.45, reveal: 1.0, scene: 1.4 };   // --t-micro … --t-scene in seconds
export let lenis = null;
if (!reduce && window.Lenis) {                    // reduced motion: native scroll, no smoothing
  lenis = new window.Lenis({ lerp: 0.1, wheelMultiplier: 1 });   // 05 §33 values; touch stays native
  lenis.on('scroll', window.ScrollTrigger.update);
  g.ticker.add((t) => lenis.raf(t * 1000)); g.ticker.lagSmoothing(0);
}
export { g as gsap };
```

Tested: `gsap.parseEase(name)(0.5)` gave out 0.972, curtain 0.837, quint 0.966, snap 0.500, soft 0.771, the values
of the five cubic-béziers at x = 0.5. Use `ease: 'curtain'` etc. everywhere; `'none'` only inside scrubs.

### R2 · A route that draws with the scroll (DrawSVG + MotionPath)

**Fits:** the delivery round of a bakery, a hiking route for a guesthouse, the grain's way from field to mill,
a timeline of a family business. The line *is* the journey's one variable (00 §2), not ornament.

```html
<section class="route" id="route"><div class="stick">
  <svg viewBox="0 0 900 400" aria-hidden="true">
    <path class="base" d="M40 340 C 180 330 200 120 340 140 S 520 330 640 250 S 780 60 860 70"/>
    <path class="line" d="M40 340 C 180 330 200 120 340 140 S 520 330 640 250 S 780 60 860 70"/>
    <circle class="dot" r="9" cx="40" cy="340"/>
  </svg></div></section>
```
```css
.route{height:260vh}  .route .stick{position:sticky;top:0;height:100vh;display:grid;place-items:center}
.route path{fill:none;stroke:var(--accent);stroke-width:3;stroke-linecap:round}  .route circle{fill:var(--accent)}
.route .base{stroke:color-mix(in oklch,var(--ink) 12%,transparent);stroke-width:1.5}   /* the road not yet taken */
```
```js
import { gsap, reduce } from './motion.js';
const line = '#route .line', dot = '#route .dot';
if (reduce) {                                                     // the finished route, dot at the end
  gsap.set(line, { drawSVG: '100%' });
  gsap.set(dot, { motionPath: { path: line, align: line, alignOrigin: [0.5, 0.5], start: 1, end: 1 } });
} else {
  gsap.timeline({ defaults: { ease: 'none' },
    scrollTrigger: { trigger: '#route', start: 'top top', end: 'bottom bottom', scrub: 0.6 } })
    .fromTo(line, { drawSVG: '0%' }, { drawSVG: '100%' }, 0)
    .to(dot, { motionPath: { path: line, align: line, alignOrigin: [0.5, 0.5] } }, 0);
}
```

Numbers: `scrub: 0.6` (the line lags the wheel by 0.6 s, which reads as ink, not as a progress bar); stroke 2–3 px
at 1440, the base line ≤ 12 % ink. Add stops as HTML labels that fade in on `--ease-soft` when progress passes their
fraction. **Slop:** a line drawing itself on page load with no scroll link, or three lines at once.

### R3 · One shape becomes the next between sections (MorphSVG)

**Fits:** a bakery's loaf → cup → drop of honey as the page moves from bread to café to shop; a joiner's plank →
chair → room. One silhouette, one colour, changed by the story.

```html
<section class="morph" id="morph"><div class="stick"><svg viewBox="0 0 200 200" aria-hidden="true">
  <path id="m-a" d="M30 120 C30 70 70 50 100 50 C130 50 170 70 170 120 C170 150 140 160 100 160 C60 160 30 150 30 120Z"/>
  <path id="m-b" d="M60 40 L140 40 L130 160 C128 170 72 170 70 160 Z" style="visibility:hidden"/>
  <path id="m-c" d="M100 30 C130 70 160 100 160 130 C160 165 130 180 100 180 C70 180 40 165 40 130 C40 100 70 70 100 30Z" style="visibility:hidden"/>
</svg></div></section>
```
```js
// .morph is a 300 vh pin with a sticky 100 vh frame, as in R2; the path is filled with --ink
if (!reduce) {                                                    // reduced motion: the first shape stays
  const tl = gsap.timeline({ scrollTrigger: { trigger: '#morph', start: 'top top', end: 'bottom bottom', scrub: 0.8 } });
  ['#m-b', '#m-c'].forEach((to) => tl
    .to('#m-a', { morphSVG: { shape: to, type: 'rotational' }, ease: 'curtain', duration: 1 })
    .to({}, { duration: 0.35 }));                                   // a hold, so each shape can be read
}
```

Why `ease: 'curtain'` inside a scrub: the token table allows shaped steps inside scrubbed timelines; each morph
starts slowly and lands decisively. `type: 'rotational'` keeps the shape from collapsing through itself. Draw the
target shapes with similar point counts and the same start point (top centre) or the morph twists. Tested: loaf,
cup and drop each fully readable at the hold frames.

### R4 · A gallery that re-lays itself out (Flip)

**Fits:** a florist's or joiner's work grid where clicking a piece brings it forward; filtering a menu or price
list. Not for a one-page site's page transitions (06 covers view transitions).

```css
/* <div class="grid" id="grid"> with three <img> children */
.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:16px}
.grid img{width:100%;aspect-ratio:4/5;object-fit:cover;cursor:pointer}
.grid.focus{grid-template-columns:2fr 1fr}
.grid.focus img.is-on{grid-row:span 2;aspect-ratio:auto;height:100%}
```
```js
const grid = document.getElementById('grid');
grid.addEventListener('click', (e) => {
  const img = e.target.closest('img'); if (!img) return;
  const state = window.Flip.getState(grid.children);             // 1. record where everything is
  const on = !img.classList.contains('is-on');
  [...grid.children].forEach((el) => el.classList.toggle('is-on', on && el === img));
  grid.classList.toggle('focus', on); if (on) grid.prepend(img);  // 2. change the layout in plain CSS
  if (reduce) return;                                              //    reduced motion: the new layout, at once
  window.Flip.from(state, { duration: 0.9, ease: 'curtain', absolute: true, scale: false, nested: true });   // 3. glide
});
```

`--ease-curtain` at 0.9 s is the shared-element value of 05 §0. `scale: false` animates width/height instead of
scaling, so photos never squash. Make the images `<button>`s (or give them `tabindex="0"` and a key handler) on a
real site. Tested: mid-frame shows the images gliding, end frame shows the 2fr/1fr layout.

### 1.6 SplitText, Observer, ScrollTo (recipes in 05; only registration tested here)

SplitText: masked line rises (05 §1), `SplitText.create(el, { type: 'lines', mask: 'lines', autoSplit: true })`,
stagger 70 ms, `'out'`; never on body copy. Observer: one listener for swipe/wheel gestures (a stepped carousel),
never to hijack page scroll. ScrollTo: anchor jumps on `'curtain'` 0.9–1.2 s; with Lenis on, use `lenis.scrollTo`.

---

## 2. three.js and its add-ons

**For:** L2–L4 scenes (07 §1): a lit object, a material, a small place. All of chapter 07 builds on it.
**Not for:** text, UI, a page that would be just as good with a photo (07 §1 ladder: lowest level that carries the
idea).
**Size:** `three.module.min.js` 87 kB + `three.core.min.js` 102 kB gzip; GLTFLoader 25 kB + BufferGeometryUtils 8 kB
+ SkeletonUtils 3 kB; HDRLoader 3 kB; RoomEnvironment 1 kB.

### R5 · Studio light from a Poly Haven HDRI (`assets/js/studio.js`)

Real image-based lighting: the HDRI fills `scene.environment` (diffuse + reflections) through PMREM, never the
background. AgX tone mapping for wood, fabric, food; Neutral for brand colours that must stay true; ACES only for
night drama (07 §2.2). Colour maps get `SRGBColorSpace`, data maps stay linear.

```js
// assets/js/studio.js
import * as THREE from 'three';
import { HDRLoader } from 'three/addons/loaders/HDRLoader.js';

export function renderer(canvas, { tone = THREE.AgXToneMapping, exposure = 1, maxDpr = 1.5 } = {}) {
  const r = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: false, powerPreference: 'high-performance' });
  r.outputColorSpace = THREE.SRGBColorSpace;             // display output is sRGB
  r.toneMapping = tone; r.toneMappingExposure = exposure; // AgX: food, wood, fabric; Neutral: brand colours; ACES: night
  const phone = matchMedia('(max-width: 700px)').matches;
  r.setPixelRatio(Math.min(devicePixelRatio, phone ? 1.25 : maxDpr));
  return r;
}

// Light only: the HDRI fills scene.environment (reflections + diffuse), never scene.background.
export async function studioLight(r, scene, url, { intensity = 1, turn = 0 } = {}) {
  const hdr = await new HDRLoader().setDataType(THREE.HalfFloatType).loadAsync(url);
  hdr.mapping = THREE.EquirectangularReflectionMapping;
  const pmrem = new THREE.PMREMGenerator(r);
  const env = pmrem.fromEquirectangular(hdr).texture;   // prefiltered mips: rough surfaces get soft light
  hdr.dispose(); pmrem.dispose();
  scene.environment = env;
  scene.environmentIntensity = intensity;               // 0.6–1.2; the key light does the shaping
  scene.environmentRotation.y = turn;                   // turn the studio, not the object, to move highlights
  return env;
}

// A soft dark ellipse under the object: radial gradient on a plane, drawn on the ground.
export function contactShadow(width, depth, strength = 0.65) {
  const c = document.createElement('canvas'); c.width = c.height = 256;
  const g = c.getContext('2d'), grd = g.createRadialGradient(128, 128, 0, 128, 128, 128);
  grd.addColorStop(0, `rgba(0,0,0,${strength})`); grd.addColorStop(0.45, `rgba(0,0,0,${strength * 0.45})`); grd.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = grd; g.fillRect(0, 0, 256, 256);
  const m = new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c), transparent: true, depthWrite: false, toneMapped: false });
  const p = new THREE.Mesh(new THREE.PlaneGeometry(width, depth), m); p.rotation.x = -Math.PI / 2; p.position.y = 0.002;
  return p;
}

// Centre a loaded model on the floor (y = 0) and scale it to a target height in metres.
export function seat(obj, height = 1) {
  const box = new THREE.Box3().setFromObject(obj), size = box.getSize(new THREE.Vector3());
  obj.scale.setScalar(height / size.y);
  box.setFromObject(obj); const c = box.getCenter(new THREE.Vector3());
  obj.position.x -= c.x; obj.position.z -= c.z; obj.position.y -= box.min.y;
  return new THREE.Box3().setFromObject(obj).getSize(new THREE.Vector3());
}

// Any CSS colour (also oklch()) → THREE.Color, so fog or a ground equals the page ground exactly.
export function cssColor(css) {
  const g = document.createElement('canvas').getContext('2d', { willReadFrequently: true });
  g.fillStyle = css; g.fillRect(0, 0, 1, 1); const [r, gr, b] = g.getImageData(0, 0, 1, 1).data;
  return new THREE.Color().setRGB(r / 255, gr / 255, b / 255, THREE.SRGBColorSpace);
}
```

`cssColor` exists because `getComputedStyle` returns `oklch(…)` for our tokens and `THREE.Color` cannot parse it;
the 1 × 1 canvas lets the browser do the conversion. Dosage that looked right on the test model: environment 0.9,
one warm key `DirectionalLight(0xfff1e0, 1.6)` high left, exposure 1.0–1.05. **When not:** a flat, toon or
matcap look (07 §2.3 point 5) needs no HDRI; `RoomEnvironment` (0 kB download) is enough for "some reflections".

### R6 · Product turntable lit by the studio HDRI, scrubbed by scroll

**Fits:** a shop with one hero object (07 §3.10): a chair from a workshop, a bottle, a bag of coffee, a pair of
glasses. The headline sits left in HTML, the object right, the scroll turns it ¾ round during a pin.

Markup: `section#chair.stage` (280 vh) › `.frame` (sticky, 100 vh) holding `img#poster` (a render of this scene,
`fetchpriority="high"`), the `canvas` (`aria-hidden`, `opacity 0 → 1` in 700 ms `--ease-soft` via `.on`) and the `h1`.

```js
// main.js — decide, then load the scene after the poster has painted
import { gsap, reduce } from './motion.js';
const canvas = document.querySelector('#chair canvas');
const gl = !!canvas.getContext('webgl2') && !navigator.connection?.saveData;
if (gl) {
  const run = () => import('./chair.js').then((m) => m.start(canvas, { gsap, reduce, post: false }));
  'requestIdleCallback' in window ? requestIdleCallback(run, { timeout: 800 }) : setTimeout(run, 200);
}   // no WebGL / Save-Data: poster + HTML headline are the whole hero
```
```js
// assets/js/chair.js
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { renderer, studioLight, contactShadow, seat } from './studio.js';

export async function start(canvas, { gsap, reduce, post = false }) {
  const r = renderer(canvas, { tone: post ? THREE.NoToneMapping : THREE.AgXToneMapping, exposure: 1.05 });
  const scene = new THREE.Scene();
  const cam = new THREE.PerspectiveCamera(24, 1, 0.1, 50);           // telephoto: products are shot long
  await studioLight(r, scene, 'assets/hdri/studio_small_08_1k.hdr', { intensity: 0.9, turn: 0.6 });
  const key = new THREE.DirectionalLight(0xfff1e0, 1.6);              // one shaped key, high and to the left
  key.position.set(-3, 4, 2); scene.add(key);

  const gltf = await new GLTFLoader().loadAsync('assets/models/ArmChair_01/ArmChair_01_1k.gltf');
  const chair = gltf.scene, pivot = new THREE.Group(); pivot.add(chair); scene.add(pivot);
  const size = seat(chair, 1.0);
  pivot.add(contactShadow(size.x * 1.6, size.z * 1.6, 0.7));
  pivot.position.x = 0.55;                                            // object right, headline left

  cam.position.set(0, 0.9, 4.6); cam.lookAt(0, 0.62, 0);
  let composer = null;
  if (post) composer = (await import('./post.js')).lens(r, scene, cam, { focus: 4.6 });   // R7
  const fit = () => { const w = canvas.clientWidth, h = canvas.clientHeight; r.setSize(w, h, false);
    cam.aspect = w / h; cam.updateProjectionMatrix(); composer?.setSize(w, h); };
  new ResizeObserver(fit).observe(canvas); fit();

  const draw = () => (composer ? composer.render() : r.render(scene, cam));
  const rest = -0.55;                                                  // the ¾ angle the reduced-motion still shows
  pivot.rotation.y = rest; draw();
  canvas.addEventListener('transitionend', () => { document.getElementById('poster').hidden = true; }, { once: true });
  canvas.classList.add('on');                                         // 700 ms opacity crossfade over the poster
  if (reduce) return;                                                  // one still frame, no loop

  const st = { p: 0, target: 0, mx: 0, tmx: 0 };
  gsap.timeline({ scrollTrigger: { trigger: '#chair', start: 'top top', end: 'bottom bottom', scrub: true,
    onUpdate: (s) => { st.target = s.progress; } } });
  addEventListener('pointermove', (e) => { st.tmx = e.clientX / innerWidth - 0.5; });
  let visible = true, last = performance.now();
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; }).observe(canvas);
  const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt));
  gsap.ticker.add(() => {
    const now = performance.now(), dt = Math.min((now - last) / 1000, 0.05); last = now;
    if (!visible || document.hidden) return;
    st.p = damp(st.p, st.target, 5, dt); st.mx = damp(st.mx, st.tmx, 3.5, dt);
    pivot.rotation.y = rest + st.p * Math.PI * 0.75 + st.mx * 0.12;  // ¾ turn over the pin, pointer ≤ 10 %
    draw();
  });
}
```

Numbers: fov 24° (07 §3.10), scroll k = 5, pointer k = 3.5, ¾ turn per 280 vh pin; add stops where copy speaks.
Tested payload ≈ 2.5 MB (three 189 kB, loaders 39 kB, HDRI 1.5 MB, model 0.75 MB): over the 2 MB phone cap until
the textures are WebP and the HDRI is replaced or shrunk (§3).
**Slop:** the object spinning at constant speed in a void, no shadow, grey default material.

---

## 3. Poly Haven: CC0 light, materials and models

**What it is:** a public library of CC0 HDRIs, PBR texture sets and glTF models; `fetch.sh polyhaven` asks its API
and downloads the files into `assets/hdri`, `assets/tex/<id>`, `assets/models/<id>` and logs `CREDITS.txt`.
**For:** the HDRI under every lit object (studio sets for products, interiors for rooms, outdoor for terrain), a
floor or wall material, a neutral prop (chair, pot, crate) when the business's own object is not available yet.
**Not for:** the hero object itself when the business has a real one (photograph or scan theirs, 09 §0.2); a
visible HDRI background (07 §2.3: never); 4k anything on a business site.
**Sizes measured on the test set:** HDRI `studio_small_08` 1k = 1.5 MB (.hdr); model `ArmChair_01` 1k = 154 kB mesh +
612 kB in three JPGs; texture `rock_wall_08` 1k = 5 maps, 3.6 MB together (normal map alone 1.2 MB).

How to use it well:
- `fetch.sh polyhaven search hdris studio` lists matches by downloads; preview at `https://polyhaven.com/a/<id>`.
  Studio HDRIs for products, a north-window interior for a practice, golden-hour outdoor for a winery.
- Take **1k** and only the maps the material needs: R10's floor uses `diff`, `nor_gl`, `arm`, not all five.
- Before shipping, shrink: textures to WebP; models via `npx @gltf-transform/cli optimize in.gltf out.glb --compress
  meshopt --texture-compress webp` (07 §2.5). If the 1.5 MB `.hdr` breaks the budget, use `RoomEnvironment`.
- PBR maps: `diff` → `map` with `SRGBColorSpace`; `nor_gl` → `normalMap` (GL convention, three.js wants it);
  `arm` → `aoMap` + `roughnessMap` + `metalnessMap` at once (R=AO, G=rough, B=metal); all data maps linear.
- Licence line per asset is in §0.3; credit is optional under CC0, we list it anyway.

---

## 4. postprocessing (pmndrs)

**For:** the lens between scene and eye on L4 scenes: shallow depth of field on a product, bloom only on real
highlights, static grain when the concept has a reason (07 §3.24). It merges several effects into one pass, which
three's own `EffectComposer` cannot.
**Not for:** phones beyond grain; L2 shader planes (put grain in the shader); "making it look premium".
**Size:** 153 kB gzip (619 kB raw, the build is unminified). That is most of an L3 budget: use it on L4 only.

### R7 · The lens: DOF + highlight bloom + static grain (`assets/js/post.js`)

```js
// assets/js/post.js — the lens on the object: depth of field, bloom on highlights only, static grain.
// The vignette lives in CSS (see below).
import * as THREE from 'three';
import { EffectComposer, RenderPass, EffectPass, BloomEffect, DepthOfFieldEffect,
  ToneMappingEffect, ToneMappingMode, Effect, BlendFunction } from 'postprocessing';

// Static grain: hashed from the pixel position only, no time uniform, so it never "boils".
class Grain extends Effect {
  constructor(amount = 0.04) {
    super('Grain', `
      uniform float amount;
      float h(vec2 p){ p = fract(p * vec2(443.897, 441.423)); p += dot(p, p.yx + 19.19); return fract((p.x + p.y) * p.x); }
      void mainImage(const in vec4 c, const in vec2 uv, out vec4 o){
        float n = h(floor(uv * resolution)) - 0.5;
        o = vec4(c.rgb + n * amount * c.a, c.a);          // premultiplied: no grain on the transparent ground
      }`, { uniforms: new Map([['amount', new THREE.Uniform(amount)]]), blendFunction: BlendFunction.NORMAL });
  }
}

export function lens(r, scene, cam, { focus = 4, range = 1.2, bloom = 0.35, grain = 0.04,
  phone = matchMedia('(max-width: 700px)').matches } = {}) {
  r.toneMapping = THREE.NoToneMapping;                                  // tone mapping moves into the chain
  const c = new EffectComposer(r, { frameBufferType: THREE.HalfFloatType });   // half float: no banding
  c.addPass(new RenderPass(scene, cam));
  const fx = [];
  if (!phone) {
    fx.push(new DepthOfFieldEffect(cam, { worldFocusDistance: focus, worldFocusRange: range, bokehScale: 2.0 }));
    fx.push(new BloomEffect({ luminanceThreshold: 0.9, intensity: bloom, radius: 0.55, mipmapBlur: true }));
  }
  fx.push(new ToneMappingEffect({ mode: ToneMappingMode.AGX }));
  if (grain) fx.push(new Grain(grain));
  // DOF needs its own pass (a convolution); everything else merges into one.
  if (!phone) { c.addPass(new EffectPass(cam, fx[0])); c.addPass(new EffectPass(cam, ...fx.slice(1))); }
  else c.addPass(new EffectPass(cam, ...fx));
  return c;
}
```
```css
/* the vignette costs nothing in CSS and does not touch the canvas ground */
.frame::after{content:"";position:absolute;inset:0;pointer-events:none;
  background:radial-gradient(ellipse at 50% 45%,transparent 55%,color-mix(in oklch,var(--ink) 18%,transparent))}
```

Dosage (inside 07 §3.24): focus = camera distance to the object (4.6 m in R6), range 1.0–1.5 m, `bokehScale` 1.5–2.5;
bloom threshold 0.85–1.0, intensity 0.2–0.6, radius 0.4–0.7; grain 0.03–0.05, never above 0.07; vignette 15–25 %
ink. Phones: tone mapping + grain only. Use it via R6 with `post: true`.

**Findings from the test, baked in:** (1) with an *opaque* scene ground the chain tone-maps the ground too: the
paper (oklch 0.93) came out visibly greyer than the page. Keep the canvas transparent and the vignette in CSS.
(2) Grain on transparent pixels turns the ground milky; multiply it by alpha (`* c.a`); page-wide grain is a static
CSS overlay. (3) DOF leaves a faint dark rim on the silhouette at 100 % zoom; `worldFocusRange` ≥ 1 m and
`bokehScale` ≤ 2.5 keep it below notice.

---

## 5. troika-three-text

**What it is:** SDF (signed distance field) text for three.js: real font files are parsed in a worker, each glyph
becomes a distance-field texture, the text is one mesh that stays sharp at any distance and takes any material.
**For:** a headline that lives *inside* a 3D scene (07 §3.15): a ferry's name floating in fog, a chocolatier's
word lying on the counter, a hotel's name on a wall the camera passes.
**Not for:** the page's real heading (it stays HTML, also when visually hidden), body copy, anything that must
be selectable, translated or read by a screen reader.
**Size:** 53 kB gzip + the font file.

**Font rules (found in testing):**
- troika reads **.woff, .ttf, .otf, not .woff2** ("woff2 fonts not supported"). `fetch.sh google` and
  `fetch.sh fontshare` deliver woff2 only: get the .woff once by hand (Fontshare zip: `Fonts/WEB/fonts/*.woff`;
  Google Webfonts Helper: same URL as fetch.sh with `formats=woff`).
- Google Fonts instances of variable families keep **overlapping contours**; troika then draws small square seams
  where strokes overlap (tested with Fraunces 700: seams at the crossbars of t, f, ä). Fontshare's static .woff
  (Zodiak Bold) rendered clean. Pick a static font, or remove overlaps once in a font editor.

### R8 · An SDF headline floating in a scene, with a local font

Markup: `section#hero` with the canvas (crossfade as in R6), `<h1>Nachtfähre<br>nach Sylt</h1>` set in Zodiak
(woff2 via `@font-face`) and a one-sentence lead. Once the 3D line is up, `.hero.gl h1` is visually hidden
(`clip-path: inset(50%)`, 1 px box), so it stays the page's real heading.
```js
const hero = document.getElementById('hero'), canvas = hero.querySelector('canvas');
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
if (canvas.getContext('webgl2')) {                                // else: the HTML h1 stays visible
  const THREE = await import('three');
  const { Text, configureTextBuilder } = await import('troika-three-text');
  const { RoomEnvironment } = await import('three/addons/environments/RoomEnvironment.js');
  const { renderer, cssColor } = await import('./assets/js/studio.js');
  configureTextBuilder({ sdfGlyphSize: 128 });                  // display sizes: a finer distance field
  const r = renderer(canvas), scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(30, 1, 0.1, 100);
  scene.environment = new THREE.PMREMGenerator(r).fromScene(new RoomEnvironment(), 0.04).texture;
  scene.fog = new THREE.Fog(cssColor(getComputedStyle(document.body).backgroundColor), 6, 16);
  const key = new THREE.DirectionalLight(0xffe2c0, 2.2); key.position.set(-2, 3, 4); scene.add(key);

  const title = new Text();
  title.text = hero.querySelector('h1').innerText;              // the HTML heading's words, never different ones
  title.font = 'assets/fonts/Zodiak-Bold.woff';                 // .woff / .ttf / .otf — not woff2
  title.lineHeight = 0.9; title.letterSpacing = -0.02; title.anchorX = 'left'; title.anchorY = 'middle';
  title.material = new THREE.MeshStandardMaterial({ color: 0xf3eadb, roughness: 0.55 });   // lit like the scene
  title.position.y = 0.55; title.rotation.y = 0.18; scene.add(title);

  const n = 900, pos = new Float32Array(n * 3);                 // a slow drift of points behind the type
  for (let i = 0; i < n; i++) pos.set([(Math.random() - 0.5) * 14, (Math.random() - 0.5) * 7, -Math.random() * 10], i * 3);
  const dust = new THREE.Points(new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(pos, 3)),
    new THREE.PointsMaterial({ size: 0.025, color: 0xc9d4e6, transparent: true, opacity: 0.7, depthWrite: false }));
  scene.add(dust);

  cam.position.set(0, 0, 7);
  const fit = () => {
    const w = canvas.clientWidth, h = canvas.clientHeight; r.setSize(w, h, false); cam.aspect = w / h; cam.updateProjectionMatrix();
    const viewW = 2 * Math.tan(THREE.MathUtils.degToRad(cam.fov / 2)) * cam.position.z * cam.aspect;  // world width at z = 0
    title.position.x = -viewW / 2 + viewW * 0.06;               // the same 6vw margin as the HTML
    title.fontSize = Math.min(0.62, viewW * 0.085);             // shrinks on phones like the CSS clamp
  };
  new ResizeObserver(fit).observe(canvas); fit();

  title.sync(() => {                                            // font parsed, glyphs laid out: now show it
    r.render(scene, cam); canvas.classList.add('on'); hero.classList.add('gl');
    if (reduce) return;                                         // one still frame
    const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt));
    let last = performance.now(), mx = 0, tx = 0;
    addEventListener('pointermove', (e) => { tx = e.clientX / innerWidth - 0.5; });
    const loop = (now) => {
      requestAnimationFrame(loop); if (document.hidden) { last = now; return; }
      const dt = Math.min((now - last) / 1000, 0.05), t = now / 1000; last = now;
      mx = damp(mx, tx, 3.5, dt);
      title.position.y = 0.55 + Math.sin(t * 0.6) * 0.05;       // a 5 cm bob on a 10 s breath
      title.rotation.y = 0.18 + mx * 0.12;                       // pointer adds ≤ 10 %
      dust.position.z = (t * 0.15) % 2; r.render(scene, cam);
    };
    requestAnimationFrame(loop);
  });
}
```

The HTML heading is hidden only *after* `sync`, so a slow font never leaves the hero without its line; the house
headline rule applies to the 3D line too. Add R6's IntersectionObserver pause for when the hero scrolls away.

---

## 6. OGL

**What it is:** a minimal WebGL library (renderer, program, mesh, textures, a few geometries) close to raw WebGL.
**For:** effects on DOM images (hover push, scroll bend, transitions between two photos) where three.js would be
five times the weight (07 §3.5–3.7). A gallery of a photographer, a menu with dish photos, a portfolio of a joiner.
**Not for:** models, lights, PBR; then three.js is the right tool. Not both libraries on one page.
**Size:** 38 kB gzip (the whole library; tree-shaking needs a bundler, which we do not use).

### R9 · Gallery: liquid push on hover, bend with scroll speed (`assets/js/gallery-gl.js`)

The `<img>` elements keep layout, `alt` and the fallback; one fixed canvas redraws them at their DOM positions.

```js
// assets/js/gallery-gl.js
import { Renderer, Camera, Transform, Plane, Program, Mesh, Texture } from '../vendor/ogl.js';

const vertex = /* glsl */ `
  attribute vec3 position; attribute vec2 uv;
  uniform mat4 modelViewMatrix, projectionMatrix; uniform float uVel;
  varying vec2 vUv;
  void main(){
    vUv = uv; vec3 p = position;
    p.y += sin(uv.x * 3.14159) * uVel * 0.12;          // scroll speed bows the picture, edges stay put
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
  }`;
const fragment = /* glsl */ `
  precision highp float;
  uniform sampler2D uTex; uniform vec2 uPlane, uImage, uMouse; uniform float uHover, uTime;
  varying vec2 vUv;
  float n2(vec2 p){ return sin(p.x * 7.0 + uTime * 0.8) * sin(p.y * 9.0 - uTime * 0.6); }
  void main(){
    vec2 s = uPlane / uImage; float k = max(s.x, s.y);                  // object-fit: cover
    vec2 uv = (vUv - 0.5) * s / k + 0.5;
    float d = distance(vUv * uPlane, uMouse * uPlane) / max(uPlane.x, uPlane.y);
    float lens = smoothstep(0.45, 0.0, d) * uHover;                     // only near the pointer
    uv += (uv - uMouse) * -0.08 * lens + vec2(n2(vUv), n2(vUv.yx)) * 0.012 * lens;
    uv = 0.5 + (uv - 0.5) * (1.0 - 0.04 * uHover);                      // a 4 % push-in while hovered
    gl_FragColor = texture2D(uTex, uv);
  }`;

export function galleryGL(images, { lenis } = {}) {
  const renderer = new Renderer({ dpr: Math.min(devicePixelRatio, 1.5), alpha: true, premultipliedAlpha: false });
  const gl = renderer.gl; gl.canvas.className = 'gallery-gl'; gl.canvas.setAttribute('aria-hidden', 'true');
  document.body.appendChild(gl.canvas);
  const camera = new Camera(gl, { left: 0, right: innerWidth, top: 0, bottom: -innerHeight, near: -10, far: 10 });
  const scene = new Transform(), geo = new Plane(gl, { widthSegments: 24, heightSegments: 8 });
  const items = images.map((img) => {
    const texture = new Texture(gl, { generateMipmaps: false });
    const program = new Program(gl, { vertex, fragment, transparent: true, uniforms: {
      uTex: { value: texture }, uPlane: { value: [1, 1] }, uImage: { value: [img.naturalWidth || 1, img.naturalHeight || 1] },
      uMouse: { value: [0.5, 0.5] }, uHover: { value: 0 }, uTime: { value: 0 }, uVel: { value: 0 } } });
    const mesh = new Mesh(gl, { geometry: geo, program }); mesh.setParent(scene);
    const it = { img, mesh, program, hover: 0, target: 0 };
    const load = () => { texture.image = img; program.uniforms.uImage.value = [img.naturalWidth, img.naturalHeight]; };
    img.complete ? load() : img.addEventListener('load', load, { once: true });
    img.addEventListener('pointerenter', () => { it.target = 1; });
    img.addEventListener('pointerleave', () => { it.target = 0; });
    img.addEventListener('pointermove', (e) => { const r = img.getBoundingClientRect();
      program.uniforms.uMouse.value = [(e.clientX - r.left) / r.width, 1 - (e.clientY - r.top) / r.height]; });
    return it;
  });
  const resize = () => { renderer.setSize(innerWidth, innerHeight);
    Object.assign(camera, { left: 0, right: innerWidth, top: 0, bottom: -innerHeight }); camera.orthographic(); };
  addEventListener('resize', resize); resize();
  document.documentElement.classList.add('gallery-gl-on');          // CSS hides the DOM pixels, keeps the boxes

  let vel = 0, lastY = scrollY, last = performance.now();
  const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt));
  function frame(now) {
    requestAnimationFrame(frame); if (document.hidden) return;
    const dt = Math.min((now - last) / 1000, 0.05); last = now;
    const raw = lenis ? lenis.velocity : (scrollY - lastY) / Math.max(dt, 1 / 120) / 60; lastY = scrollY;
    vel = damp(vel, Math.max(-1, Math.min(1, raw / 40)), 6, dt);
    for (const it of items) {
      const r = it.img.getBoundingClientRect();
      it.mesh.visible = r.bottom > -100 && r.top < innerHeight + 100; if (!it.mesh.visible) continue;
      it.mesh.scale.set(r.width, r.height, 1);
      it.mesh.position.set(r.left + r.width / 2, -(r.top + r.height / 2), 0);
      it.hover = damp(it.hover, it.target, 8, dt);                    // hover k = 8: snappy, never a jump
      const u = it.program.uniforms; u.uPlane.value = [r.width, r.height]; u.uHover.value = it.hover;
      u.uTime.value = now / 1000; u.uVel.value = vel * r.height;
    }
    renderer.render({ scene, camera });
  }
  requestAnimationFrame(frame);
}
```
```css
.gallery-gl{position:fixed;inset:0;width:100vw;height:100vh;pointer-events:none;z-index:1}
.gallery-gl-on .gallery img{opacity:0}             /* boxes and alt text stay; the canvas draws the pixels */
@media (hover:hover) and (prefers-reduced-motion:no-preference){
  html:not(.gallery-gl-on) .gallery img:hover{transform:scale(1.02);transition:transform var(--t-micro) var(--ease-quint)} }
```
Start it from `main.js` only when `!reduce && canvas.getContext('webgl')`:
`(await import('./gallery-gl.js')).galleryGL([...document.querySelectorAll('.gallery img')], { lenis })`; otherwise
the plain images keep the 2 % CSS hover.

Dosage: lens push 0.08, wobble 0.012, push-in 4 %, bend 0.12 × velocity; at ~2× it reads as "broken video".
Touch gets only the bend. Tested: the hover frame differs from the rest frame only inside the hovered image.

---

## 7. Theatre.js core (never the studio)

**What it is:** a sequencer: objects with typed props, keyframed tracks with bezier curves, a playhead you can set
from anywhere. We ship **only `@theatre/core`** (Apache-2.0). `@theatre/studio`, the visual editor, is **AGPL** and
never enters a client site or our repo. Without the studio, the core needs its timeline as **saved state JSON**:
`theatre.getProject(name, { state })`.
**For:** multi-property choreography that would be a tangle of GSAP tweens: a camera that moves position, target
and focal length together through 3–5 stops, each leg on its own curve (07 §3.16 "camera path through a miniature
place"). The JSON is data the team can review and diff.
**Not for:** anything a single scrubbed GSAP tween does (one rotation, one fade). Then the extra 34 kB buys nothing.
**Size:** 34 kB gzip.

### R10 · A camera path authored as data, scrubbed by ScrollTrigger

Step 1, author the path as a readable list of stops; a small Node script writes the Theatre state. The curve
between two stops is one of our tokens: Theatre reads the bezier between keyframes A and B as
`(A.handles[2], A.handles[3], B.handles[0], B.handles[1])`, which is exactly a `cubic-bezier(x1, y1, x2, y2)`.

```js
// tools/camera-path.mjs — node tools/camera-path.mjs > site/assets/data/camera.theatre.json
const TOKENS = { out: [0.16, 1, 0.3, 1], curtain: [0.65, 0.05, 0, 1], soft: [0.25, 0.46, 0.45, 0.94], none: [0, 0, 1, 1] };
const LENGTH = 10;                     // sequence seconds; stops: at = scroll fraction, ease = curve into the next stop
const stops = [
  { at: 0.0, pos: [0, 1.6, 7.5], target: [0, 0.5, 0], fov: 22, ease: 'curtain' },   // establishing: the room
  { at: 0.4, pos: [2.2, 0.7, 2.6], target: [0, 0.45, 0], fov: 26, ease: 'curtain' }, // low and close: the carving
  { at: 0.75, pos: [-2.6, 1.1, 1.4], target: [0, 0.55, 0], fov: 24, ease: 'out' },   // round to the other side
  { at: 1.0, pos: [0.2, 4.2, 0.9], target: [0, 0.3, 0], fov: 30, ease: 'none' },     // top-down: the seat as a plan
];
const props = { 'position.x': (s) => s.pos[0], 'position.y': (s) => s.pos[1], 'position.z': (s) => s.pos[2],
  'target.x': (s) => s.target[0], 'target.y': (s) => s.target[1], 'target.z': (s) => s.target[2], fov: (s) => s.fov };
const trackData = {}, trackIdByPropPath = {};
Object.entries(props).forEach(([path, get], i) => {
  const id = `t${i}`;
  trackIdByPropPath[JSON.stringify(path.split('.'))] = id;
  trackData[id] = { type: 'BasicKeyframedTrack', __debugName: `Camera:${path}`, keyframes: stops.map((s, k) => {
    const out = TOKENS[s.ease], into = TOKENS[stops[k - 1]?.ease ?? 'none'];
    return { id: `${id}k${k}`, position: +(s.at * LENGTH).toFixed(3), connectedRight: k < stops.length - 1,
      type: 'bezier', handles: [into[2], into[3], out[0], out[1]], value: get(s) };
  }) };
});
const state = { definitionVersion: '0.4.0', revisionHistory: ['camera-path-v1'], sheetsById: { Scene: {
  staticOverrides: { byObject: {} },
  sequence: { type: 'PositionalSequence', length: LENGTH, subUnitsPerUnit: 30,
    tracksByObject: { Camera: { trackData, trackIdByPropPath } } } } } };
process.stdout.write(JSON.stringify(state, null, 1) + '\n');
```

`definitionVersion` must be `'0.4.0'` for core 0.7.2 (the value the library checks; read from the bundle
03.12.2026). The generated file is 8.7 kB for 7 props × 4 stops.

Step 2, the scene reads the JSON, Theatre computes the eased values, ScrollTrigger moves the playhead. The floor
uses a Poly Haven PBR set (§3).

```js
// assets/js/walk.js
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import theatre from '../vendor/theatre.js';                  // the API sits on the default export
import { renderer, studioLight, contactShadow, seat, cssColor } from './studio.js';

export async function start(canvas, { gsap, reduce }) {
  const state = await (await fetch('assets/data/camera.theatre.json')).json();
  const project = theatre.getProject('Showroom', { state });
  const sheet = project.sheet('Scene'), { types: t } = theatre;
  const camObj = sheet.object('Camera', {                    // same prop names as the JSON tracks
    position: t.compound({ x: 0, y: 1.6, z: 7.5 }), target: t.compound({ x: 0, y: 0.5, z: 0 }),
    fov: t.number(22, { range: [10, 60] }) });

  const r = renderer(canvas, { exposure: 1.0 });
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(22, 1, 0.1, 60);
  await studioLight(r, scene, 'assets/hdri/studio_small_08_1k.hdr', { intensity: 1.0, turn: 1.2 });
  const key = new THREE.DirectionalLight(0xfff0dc, 1.4); key.position.set(-3, 5, 2); scene.add(key);

  const tl = new THREE.TextureLoader(), base = 'assets/tex/rock_wall_08/rock_wall_08_';
  const maps = await Promise.all(['diff', 'nor_gl', 'arm'].map((m) => tl.loadAsync(`${base}${m}_1k.jpg`)));
  maps.forEach((m) => { m.wrapS = m.wrapT = THREE.RepeatWrapping; m.repeat.set(3, 3); m.anisotropy = 4; });
  maps[0].colorSpace = THREE.SRGBColorSpace;                 // colour map sRGB, data maps stay linear
  const floor = new THREE.Mesh(new THREE.CircleGeometry(6, 64), new THREE.MeshStandardMaterial({
    map: maps[0], normalMap: maps[1], aoMap: maps[2], roughnessMap: maps[2], metalnessMap: maps[2], color: 0xd9d2c8 }));
  floor.rotation.x = -Math.PI / 2; scene.add(floor);
  scene.fog = new THREE.Fog(cssColor(getComputedStyle(document.body).backgroundColor), 5, 10);  // rim melts into the page

  const chair = (await new GLTFLoader().loadAsync('assets/models/ArmChair_01/ArmChair_01_1k.gltf')).scene;
  const size = seat(chair, 1.0); scene.add(chair, contactShadow(size.x * 1.7, size.z * 1.7, 0.75));

  const look = new THREE.Vector3();
  camObj.onValuesChange((v) => {
    cam.position.set(v.position.x, v.position.y, v.position.z);
    look.set(v.target.x, v.target.y, v.target.z); cam.lookAt(look);
    if (cam.fov !== v.fov) { cam.fov = v.fov; cam.updateProjectionMatrix(); }
    r.render(scene, cam);                                    // render on change only: no idle loop
  });
  const fit = () => { r.setSize(canvas.clientWidth, canvas.clientHeight, false);
    cam.aspect = canvas.clientWidth / canvas.clientHeight; cam.updateProjectionMatrix(); r.render(scene, cam); };
  new ResizeObserver(fit).observe(canvas);
  await project.ready;
  const len = theatre.val(sheet.sequence.pointer.length);
  sheet.sequence.position = reduce ? len * 0.4 : 0;           // reduced motion: one still at the "close" stop
  fit(); canvas.classList.add('on');
  canvas.addEventListener('transitionend', () => { document.getElementById('walk-poster').hidden = true; }, { once: true });
  if (reduce) return;
  const drive = { p: 0 };
  gsap.to(drive, { p: 1, ease: 'none', scrollTrigger: { trigger: '#walk', start: 'top top', end: 'bottom bottom', scrub: 0.8 },
    onUpdate: () => { sheet.sequence.position = drive.p * len; } });
}
```

The section is a 300 vh pin (house maximum; 180 vh on phones, the path is mapped to progress so it still fits).
Tested: wide, close, other side, top-down along the scroll; playhead 10.0 at the end; reduced motion = "close" still.
**Slop:** a camera that orbits without stops; a path with a cut-in through the object; more than five stops.

---

## 8. culori (build time)

**What it is:** colour conversion and maths in OKLCH, OKLab, sRGB, P3, with gamut mapping and WCAG contrast.
**For:** building the palette of 02 from one sampled material colour, checking every text/ground pair, printing
`:root` tokens. Runs in Node (≥ 22.12 loads the `.js` ES module directly) or in a dev page.
**Not for:** the live site. Ground hand-overs and tints are CSS `color-mix(in oklch, …)` (06 §3.1); shipping 22 kB
for that is waste. Do not list it as shipped code.

### R11 · OKLCH palette from one material colour, with contrast checks

```js
// tools/palette.mjs — node tools/palette.mjs '#b0703c'   (an eyedropper sample of crust, wood, brick …)
import { converter, formatHex, formatCss, wcagContrast, clampChroma, displayable } from '../assets/vendor/culori.js';
const oklch = converter('oklch');
const seed = oklch(process.argv[2] ?? '#b0703c');
const h = seed.h ?? 60;
const roles = {                                           // ground and ink keep a whisper of the seed hue
  paper:   { l: 0.95, c: 0.015, h },
  surface: { l: 0.90, c: 0.02,  h },
  line:    { l: 0.80, c: 0.02,  h },
  muted:   { l: 0.50, c: 0.02,  h },
  ink:     { l: 0.22, c: 0.02,  h },
  accent:  { l: Math.min(0.62, seed.l), c: Math.max(seed.c, 0.12), h },
  night:   { l: 0.18, c: 0.025, h: (h + 180) % 360 },       // the complementary dark for one deliberate flood
};
const pal = {};
for (const [k, v] of Object.entries(roles)) {
  const col = clampChroma({ mode: 'oklch', ...v }, 'oklch');   // pull chroma back into sRGB if needed
  pal[k] = { css: formatCss(col).replace(/(\d\.\d{3})\d+/g, '$1'), hex: formatHex(col), ok: displayable(col) };
}
const pairs = [['ink', 'paper', 4.5], ['ink', 'surface', 4.5], ['muted', 'paper', 4.5], ['accent', 'paper', 3],
  ['paper', 'night', 4.5], ['accent', 'night', 3]];
let fail = 0;
console.log(':root{'); for (const [k, v] of Object.entries(pal)) console.log(`  --${k}: ${v.css}; /* ${v.hex} */`); console.log('}');
for (const [fg, bg, min] of pairs) {
  const r = wcagContrast(pal[fg].hex, pal[bg].hex), ok = r >= min; fail += !ok;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${fg} on ${bg}: ${r.toFixed(2)} : 1 (needs ${min})`);
}
process.exitCode = fail ? 1 : 0;
```

Tested output for a crust sample `#b0703c`: paper `oklch(0.95 0.015 57.9)`, ink `oklch(0.22 0.02 57.9)` → 14.99 : 1;
muted on paper 5.18 : 1; accent `oklch(0.603 0.12 57.9)` on paper 3.47 : 1 (large text and UI only, ≥ 3 : 1);
paper on night 16.18 : 1. A straw sample `#d9c27a` gives accent on paper 3.15 : 1, just above the bar: the script
exits 1 the moment a pair fails, so it can gate a build. The roles are a starting point; 02 decides the final
values by eye against the photos, and accent stays ≤ 4 % of the area.

---

## 9. Codrops as a source of ideas (analysis only)

Codrops (tympanus.net/codrops) has published tutorials and demos of creative front-end effects for many years. We
read them to understand *what* an effect does and *why* it works. **We never copy Codrops code or text**: each demo
repository carries its own licence (often MIT, sometimes not stated, sometimes with conditions), and a recipe on a
client site must be ours anyway, sized to our tokens, budgets and exits. Below: fifteen recurring effect families
described in our own words, with the trades they fit, the tool we build them with, and our own recipe or pointer.

| # | Family | What it does | Fits (09 trades) | Our tool | Our recipe |
|---|---|---|---|---|---|
| 1 | Image distortion hover | a photo ripples, pushes or splits under the pointer | photographer, florist, café menu | OGL | R9 (push + wobble); RGB split only at ≤ 1 px |
| 2 | Clip-path page/section transitions | a shape (circle, slanted band, blind slats) uncovers the next view | any; hotel, practice | CSS `clip-path` + GSAP `'snap'`/`'curtain'` | 06 §3; slats: 5 `inset()` strips, stagger 40 ms, `'curtain'` 0.9 s |
| 3 | Scroll-driven text reveals | lines rise from masks, words brighten as they pass a line, chars scramble | all; spoken-role copy | SplitText + ScrollTrigger | 05 §1; brighten: `opacity .2 → 1` per word, scrub, `'none'` |
| 4 | WebGL slideshow / image-to-image | one photo dissolves into the next through noise or a displacement map | hotel rooms, winery seasons, bakery day | OGL (two textures + noise) | 07 §3.7; R9's plane + `mix(a, b, smoothstep(p - .1, p + .1, noise))` |
| 5 | Particle text / particle image | a word or picture assembles from or bursts into points | roaster (beans), mill (flour), florist (petals) | three.js Points, positions sampled from a 2D canvas | 07 §3.1 + R8's point field; sample text pixels, tween positions with `'out'` |
| 6 | Cloth, flag, liquid surface | a banner or photo hangs and sways like fabric or water | textile shop, tailor, sailing school, pool builder | three.js plane + vertex shader (sines), or OGL | 07 §3.3; R9 vertex bend extended with two sine waves on `uTime` |
| 7 | Grid to fullscreen | a thumbnail expands into a full view, the grid steps aside | portfolio, joiner, architect | Flip | R4 with `absolute: true`, then a `'soft'` caption fade |
| 8 | Infinite / draggable gallery | a wrap-around grid you drag or scroll endlessly | photographer, gallery, tattoo studio | Observer + GSAP `wrap()` | Observer `onChangeY` → `gsap.quickTo` on a wrapped `y`; reduced motion: plain grid |
| 9 | Image trail on pointer | photos spawn and fade along the cursor path | event caterer, florist (short moments only) | plain JS + GSAP `'out'`/`'soft'` | pool of 8 `<img>`, spawn every 80 px moved, scale .9 → 1 `'out'` 0.6 s, fade `'soft'` 0.4 s; touch: off |
| 10 | SVG shape overlays | a blob or wave sweeps across the screen between states | kids' practice, ice cream, bakery | MorphSVG | R3 shapes on a full-screen overlay, `'snap'` 0.6 s cover / `'curtain'` reveal |
| 11 | Kinetic / 3D typography | a word bends on a cylinder, ribbon or tunnel | event, brewery, music venue | troika on a bent mesh, or three.js text geometry | 07 §3.14 (rare); R8 for the readable version |
| 12 | Gooey / metaball UI | menu items or dots merge like liquid | ice cream, cosmetics, kids' brands | SVG filter (`feGaussianBlur` + `feColorMatrix`) | 05 §38; one element at a time, filter off at rest |
| 13 | Glitch / RGB shift | an image tears for a moment | music, tech repair; almost never elsewhere | CSS or the R7 chain with a short offset | ≤ 300 ms, ≤ 3 flashes/s (07 §2.6); never on text |
| 14 | Scroll-velocity skew and stretch | content leans or stretches with scroll speed | portfolios, bold retail | R9 bend (WebGL) or CSS `skewY` from `lenis.velocity` | R9 `uVel`; CSS: `skewY(clamp(-4deg, v * .15deg, 4deg))` damped k = 6 |
| 15 | Rain on glass / water lens | drops refract the scene behind a pane | café on a rainy street, spa, hotel bar | three.js or OGL refraction of a blurred photo | 07 §3.17; R9 shader with a drop normal map instead of the pointer lens |

How to use this table: the art director names the family at concept ("hotel rooms change like a slideshow, family 4") and why it
belongs to *this* business (09 traps still apply); the builder builds it from our recipe, never by opening the demo's
source. If the effect needs a technique none of our recipes covers, write a new recipe here, test it as in §10,
and add a row to chapter 10.

---

## 10. Test record (03.12.2026)

Headless Chrome, 1440 × 900, SwiftShader WebGL, local static server, CDP probe with screenshots; modes: normal
(scroll steps of 450–700 px, pointer path), `prefers-reduced-motion: reduce`, WebGL disabled.

| Recipe | Normal | Reduced motion | No WebGL | Fixes made while testing |
|---|---|---|---|---|
| R1 tokens + Lenis | pass (eases verified numerically) | pass (Lenis off) | n/a | — |
| R2 DrawSVG + MotionPath | pass (line 0 → 100 %, dot on tip) | pass (full route, dot at end) | n/a | — |
| R3 MorphSVG | pass (loaf, cup, drop) | pass (first shape) | n/a | — |
| R4 Flip | pass (glide frame + end layout) | layout change without glide (by code) | n/a | — |
| R5 + R6 HDRI turntable | pass (¾ turn, contact shadow) | pass (¾ still) | pass (poster + h1) | `requestIdleCallback` needs an options object; GLTFLoader needs SkeletonUtils |
| R7 lens (post) | pass | inherits R6 | inherits R6 | uniform must be declared in the effect; transparent ground + CSS vignette (tone-mapped ground turned grey) |
| R8 troika headline | pass | pass (still) | pass (HTML h1) | woff2 unsupported → .woff; Fraunces seams → Zodiak; layout from frustum width |
| R9 OGL gallery | pass (hover diff confined to the image) | pass (plain images) | pass (plain images) | — |
| R10 Theatre camera path | pass (4 stops, playhead 0 → 10) | pass ("close" still) | pass (poster + h2) | `Object.assign` on a light's read-only `position` threw; fog colour from `cssColor` |
| R11 culori palette | pass in Node 22.23 | n/a | n/a | — |

Not tested here: SplitText/Observer/ScrollTo beyond registration; real phones (07 §5A); Safari and Firefox.

---

## 11. Checklist before a toolkit piece ships

- [ ] Every library under `assets/vendor/` at the version pinned in `fetch.sh`; `grep -R "https://" site/assets/js` is empty.
- [ ] Import map lists exactly the modules used; Theatre imported as default export; no `@theatre/studio`, no culori shipped.
- [ ] `CONTENT-SOURCES.md` has a line per shipped library and per Poly Haven asset (§0.3), Theatre licence file present.
- [ ] Payload added up against 07 §1 (three 189 kB, post 153 kB, troika 53 kB, OGL 38 kB, Theatre 34 kB, plus assets).
- [ ] Easing by token names only (`'none'` only in scrubs); reduced motion = one meaningful still, no loop, no Lenis.
- [ ] No WebGL / Save-Data: poster + HTML complete; any 3D text repeats the HTML heading.
- [ ] Post chain: transparent canvas, CSS vignette, static grain ≤ 0.05, phones grain only. troika fonts: .woff/.ttf, no overlaps.
- [ ] Codrops ideas named by family in CONCEPT.md; none of their code or text in the site.
