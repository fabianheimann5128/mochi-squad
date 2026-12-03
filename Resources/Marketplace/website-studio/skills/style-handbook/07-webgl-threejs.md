# 07 · WebGL and three.js scenes for business sites

> For the art director (decides *whether* and *which* scene), the builder (builds it), the writer (writes the words that sit on top of it).
> Read after `creative-development/THREE.md` and `IMMERSION.md`. Those files say *when 3D earns its place* and give the
> skeleton. This chapter is the catalogue: 24 scene types with recipes sized for a bakery, a practice, a workshop or a
> hotel, plus the plumbing that makes them look expensive (colour management, light, post dosage) and the budgets that
> keep them fast. It also covers the *art direction* of award scenes (§4A: camera, composition, colour and light,
> pacing, hand-over to the DOM) and a real-phone test protocol (§5A). All references were measured with headless
> Chrome on 03.12.2026 (numbers in §8). Where this chapter and the house constants disagree, `09 §0.1` wins.

## Quick reference

| Question | Answer |
|---|---|
| Does the hero need a scene? | **Yes, always.** The hero is ≥ L1 and passes `IMMERSION.md §1` (two frames 1 s apart differ at a glance; parallax or a pointer light on a still photo do not count). L0 is allowed for sections, never for the hero. |
| Does the rest of the site need WebGL? | Only where a scene shows the business's own material, light, place or product. Else: photo, video, CSS. |
| Which level? | L1 2D canvas (hero-light.js, made the concept's own) → L2 one shader plane → L3 small three.js scene → L4 model/PBR/splat. Pick the lowest that carries the idea, never below L1 in the hero. |
| Payload | L2 ≤ 250 kB, L3 ≤ 1.2 MB, L4 ≤ 3 MB (phone ≤ 2 MB) incl. three.js. Award sites ran 0.5–15 MB; we are not them. |
| First frame | Poster image in HTML at once; canvas fades in ≤ 1.5 s after LCP. Loader: default none; if one is unavoidable ≤ 2.5 s and never a numeric counter. |
| DPR | Fullscreen canvas: cap 1.5 (Lusion and Oryzo do exactly this). Small canvases: up to 2. Phone fullscreen shader: 1.0–1.25. |
| Colour | `outputColorSpace = SRGB`, textures `.colorSpace = SRGB` (colour maps only), tone mapping AgX or Neutral for products, ACES for drama. Scene ground = CSS ground. |
| Light | HDRI/RoomEnvironment for reflections + one shaped key light + a fake contact shadow. Never "ambient + directional at defaults". |
| Post | At most 3 effects, merged into one pass: grain only with a concept reason, static, ≤ 7 % (3–5 % typical); vignette 15–25 %, bloom only on emissive. CA ≤ 1 px at the edges, never on text. |
| Motion | Damp everything (`1 - exp(-dt * k)`, k 4–8). Scroll drives the story, pointer adds ≤ 10 % parallax. DOM-side curves are the 05 §0 tokens (`--ease-out`, `--ease-curtain`, `--ease-quint`, `--ease-snap`, `--ease-soft`). |
| Pins | Each pinned scene ≤ 300 vh (phone ≤ 180 vh); pinned + horizontal ≤ 35 % of a 10–16-screen page. |
| Hand-over | Scene ground → page ground per 06 §3.1 (scrubbed, `color-mix(in oklch)`, text flips at ground L 0.60). Hero DOM: one line + one-sentence lead + one action, no italic/second-family/second-weight word; a label or coloured line only if deliberate. |
| Exit rules | Pause off screen and in hidden tabs, one still frame for reduced motion, poster for no-WebGL/Save-Data, HTML text above the canvas. |
| Phones | Test on a real iPhone and a mid-range Android before sign-off (§5A); headless numbers are not enough. |

---

## 1. The ladder: choose the lowest level that carries the idea

| Level | What | Payload | Fits | Measured analogue |
|---|---|---|---|---|
| **L0** | CSS/video only (scrubbed video, masks, static grain) | 0 kB JS extra | **Sections only, never the hero.** Quote sections, galleries, hand-overs | The Drake Hotel (SOTD 02.09.2025 per a search result, not re-verified): no canvas at all, Lenis + Swup (measured 03.12.2026) — documented, not our hero bar |
| **L1** | 2D canvas over a photo (`starter/.../hero-light.js`: beams + dust, no library) | 6 kB | Bakery, café, workshop with a strong hero photo; the **minimum for every hero** | – |
| **L2** | One fullscreen plane with a fragment shader (gradient, displacement, contour lines, lens) | three core ≈ 130–180 kB gz, or raw WebGL ≈ 4 kB | Practices, law firms, hotels: atmosphere without objects | Lando Norris uses several small canvases for this kind of accent |
| **L3** | Small three.js scene: points, instanced objects, a few primitives, env light | 0.3–1.2 MB | Florist, roaster, bakery, ice cream, studio | Active Theory: whole site in 772 kB incl. own engine |
| **L4** | Real model (GLB), PBR, HDRI, maybe Gaussian splat, post chain | 1.5–3 MB (cap) | Shop with one hero product, hotel room, winery terrain | Oryzo 15 MB, Igloo 15 MB, Bruno Simon 7.1 MB – showcase budgets, not ours |

Rule of thumb from the measurements: the award sites that pay off for a *business* (Lando Norris, Oryzo) keep the
page HTML and use WebGL in framed, specific places; the ones that are one big canvas (Igloo, Messenger, Bruno Simon)
are studio showcases. A bakery is the first kind.

`hero-light.js` is L1 (Canvas 2D, ~420 sprites). Everything below starts at L2 and is GPU-side: thousands of particles,
real depth, real light.

### 1.1 The hero is always a scene (≥ L1, IMMERSION §1)

CRAFT-FLOOR §5 and `IMMERSION.md §1` are never waived, also not for a "quiet" practice or law firm: the scene gets
quieter, it does not disappear. A hero passes when **all** of these hold:

1. **It is a scene, not a header:** shader over the photo, particles that mean something, a typographic scene, an
   object in 3D, or a scrubbed sequence (IMMERSION §1 table). A photo + type + parallax, or a pointer light on a still
   photo, is **not** a scene on its own.
2. **Two-frame test:** two frames 1 s apart, with no input, differ visibly at a glance (light moved, dust drifted,
   steam rose). Then a third frame after one scroll tick shows the scene answering the scroll.
3. **It belongs to the concept:** the light source, the material and the motion come from the business and from the
   page's one variable (09 recipe). `hero-light.js` as shipped is a *floor*, not a scene: change where the light
   comes from, its colour (palette token), what the particles are and what scrolling does, or it reads as template.
4. **It never hides the headline or the action** and keeps them as HTML above the canvas (§2.6).
5. **First frame < 1.5 s** with the poster in the HTML from the first paint; pauses off screen; one still frame for
   reduced motion.

Minimum per business type, so "the honest default" is never an excuse for a static hero:

| Business mood | Hero minimum | Typical choice |
|---|---|---|
| Calm (practice, law, tax) | L1 light over the real photo, or an L2 field from the concept (3.2 at low contrast, 3.19 contour lines) | 3.3 breathing photo with one moving region |
| Warm craft (bakery, café, joiner) | L1 beam + matter (flour, steam, sawdust) | 3.1 dust in the beam, 3.12 the material |
| Place (hotel, restaurant, winery) | L2 depth or atmosphere on the real photo | 3.4 depth parallax + 3.17 haze, 3.22 splat on demand |
| Product (shop, roaster, optician) | L3 object with real light | 3.10 turntable, 3.11 persistent object |

Imagery under the scene follows the 09 §0.2 ladder: the owner's own photo first; free-licence photos only of
materials and places, never passed off as the client's people, product or room; generated imagery only for abstract
matter, declared.

---

## 2. Foundation every scene shares

### 2.1 Renderer setup that looks expensive

```js
// gl/boot.js — one renderer, colour-managed, DPR-capped, self-pausing
import * as THREE from 'three';
export function boot(canvas, { maxDpr = 1.5, tone = THREE.AgXToneMapping, exposure = 1, alpha = true } = {}) {
  const r = new THREE.WebGLRenderer({ canvas, alpha, antialias: false, powerPreference: 'high-performance' });
  r.outputColorSpace = THREE.SRGBColorSpace;     // display output
  r.toneMapping = tone; r.toneMappingExposure = exposure;
  const phone = matchMedia('(max-width: 700px)').matches;
  let dpr = Math.min(devicePixelRatio, phone ? Math.min(maxDpr, 1.25) : maxDpr);
  const size = () => { r.setPixelRatio(dpr); r.setSize(canvas.clientWidth, canvas.clientHeight, false); };
  new ResizeObserver(size).observe(canvas); size();
  // adaptive resolution: watch 90 frames, step DPR down when slow, up when there is headroom
  let acc = 0, n = 0;
  const adapt = (dt) => { acc += dt; if (++n < 90) return; const ms = acc / n * 1000; acc = n = 0;
    if (ms > 20 && dpr > 0.75) { dpr = Math.max(0.75, dpr - 0.25); size(); }
    else if (ms < 12 && dpr < Math.min(devicePixelRatio, maxDpr)) { dpr += 0.25; size(); } };
  return { renderer: r, adapt };
}
```

Why `antialias: false`: every measured three.js site turned MSAA off (Lusion, Oryzo, Igloo, Messenger, Lando, Unseen,
Active Theory; context attributes recorded 03.12.2026). At DPR ≥ 1.5 aliasing is barely visible; where edges are
hard (thin product rims), add one SMAA/FXAA pass instead of MSAA on a 2160×1350 buffer.

### 2.2 Colour management (the #1 reason AI-built scenes look "washed" or "plastic")

- **Textures:** colour maps (`map`, `emissiveMap`, matcaps, photos on planes) get `tex.colorSpace = THREE.SRGBColorSpace`.
  Data maps (normal, roughness, metalness, AO, displacement, depth) stay `NoColorSpace`. Mixing this up gives grey,
  milky colours or crushed darks.
- **Uniform colours in your own shaders:** `new THREE.Color('#C8642B')` is converted to *linear* when colour management
  is on. Your `ShaderMaterial` must then end with `#include <tonemapping_fragment>` and `#include <colorspace_fragment>`
  so the output is converted back; otherwise brand colours come out too dark. Quick test: a plane filled with the
  brand hex must match a CSS swatch beside it within ΔE 2 (eyedropper both).
- **Tone mapping choice:**
  | Operator | Character | Use for |
  |---|---|---|
  | `NeutralToneMapping` (r162+) | keeps hue and saturation of base colours, gentle highlight roll-off | products and brand colours that must stay true (packaging, a red front door) |
  | `AgXToneMapping` (r160+) | filmic, desaturates very bright light toward white, no hue shift into yellow/pink | food, interiors, warm light, fire: the realistic default |
  | `ACESFilmicToneMapping` | punchy contrast, oversaturates and shifts hot colours | night, neon, drama; avoid for skin tones and pastries |
  | none | linear clip | flat-shaded/toon looks with their own palette (Messenger-style) |
- **Exposure:** set it by eye on the brightest material: highlight on glaze/crust/chrome must be the only thing near
  white. Typical 0.8–1.2.
- **Match CSS and canvas ground:** if the canvas is transparent, the page colour behind it is the scene background;
  for fog scenes set `scene.fog` colour = CSS background, and convert: `fog.color.set(cssHex)` (colour management does
  the sRGB→linear conversion, so the seam disappears).
- **Banding:** dark gradients on 8-bit buffers band. Add ±1/255 blue-noise or hash dither in the last line of every
  gradient shader (see recipe 3.2).

For modelling, glTF channels, optimisation and lighting reflective products (silhouette → clay → material passes, bench tests), see 18 §2–§3.

### 2.3 Lighting that looks real

1. **Environment first.** `PMREMGenerator.fromScene(new RoomEnvironment(), 0.04)` costs no download and gives soft
   studio reflections. For a specific mood, a 1k HDRI (≈ 1–1.5 MB as .hdr, ≈ 300–600 kB as compressed .ktx2/.webp
   equirect): Lando Norris loads a 1k studio HDRI from a public CC0 library, in two grades ("light", "faded")
   (file names seen 03.12.2026). 1k is enough for reflections; never use the HDRI as visible background.
2. **One shaped key light** (SpotLight with `penumbra 0.6–0.9`, angle 25–40°) placed like a window: high, to one side,
   slightly behind (rim). Intensity so the key side is ~2–3 stops above the shadow side.
3. **Contact shadow is non-negotiable.** An object without a dark, soft shadow where it touches the surface floats.
   Cheapest: a plane under the object with a radial-gradient PNG (multiply, opacity 0.5–0.8). Better: render the
   object top-down once into a 512² target, blur 2–3 passes, use as the plane's alpha (bake once, not per frame).
4. **Gobo / window shadow.** The single cheapest realism trick: a large, very soft shadow pattern of a window frame
   or leaves falling across the scene. Oryzo's hero desk has a dappled light pattern across the cutting mat
   (screenshot 03.12.2026); one 1024² grayscale texture multiplied into the floor shader does it.
5. **Matcap** when there is one object and no moving light: Dogstudio's dog is matcap-lit (a 531 kB
   `matcap-combined` image + a normal map, observed 03.12.2026). Cheap, beautiful, but light never changes; fine for
   a mascot or a sculpture.

### 2.4 The shared loop: damping, pause, reduced motion

```js
const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt));   // frame-rate independent
let visible = true, last = performance.now();
new IntersectionObserver(([e]) => { visible = e.isIntersecting; }, { rootMargin: '100px' }).observe(canvas);
document.addEventListener('visibilitychange', () => { if (!document.hidden) last = performance.now(); });
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
function tick(now) {
  requestAnimationFrame(tick);
  if (!visible || document.hidden) return;
  const dt = Math.min((now - last) / 1000, 1 / 20); last = now;       // clamp after tab switch
  state.p = damp(state.p, state.targetP, 6, dt);                       // scroll progress
  state.mx = damp(state.mx, state.pointerX, 4, dt);                   // pointer
  update(state, dt); renderer.render(scene, camera); adapt(dt);
}
if (reduce) { update(state, 0); renderer.render(scene, camera); } else requestAnimationFrame(tick);
```

Damping constants that feel right *(studio rule)*: camera/scroll k = 5–7 (≈ 150–200 ms to 63 %), pointer parallax k = 3–4 (heavier,
calmer), hover intensities k = 8–10 (snappy).

### 2.5 Loading strategy for a business site

1. **HTML first.** Headline, CTA and a poster image (`<img fetchpriority="high">`, AVIF ≤ 120 kB, rendered from the
   real scene) are in the HTML; LCP is the poster, never the canvas.
2. **Import three.js after the poster has painted:** `requestIdleCallback(() => import('./gl/hero.js'))` (fallback
   `setTimeout(…, 200)`); skip entirely when `navigator.connection?.saveData` or `(prefers-reduced-data: reduce)`.
3. **Render one frame hidden, then crossfade** canvas over poster: opacity 0 → 1 in 600–800 ms on `--ease-soft`
   (opacity only, 05 §0). The poster stays underneath as fallback.
4. **Progressive assets:** low-res texture (256 px) first, full texture swapped in when decoded; model as Draco or
   Meshopt GLB, textures KTX2 (Basis). Pipeline: `npx @gltf-transform/cli optimize in.glb out.glb --compress meshopt
   --texture-compress ktx2` (or `webp` when KTX2 tooling is missing). Igloo ships 45 KTX2 files + 20 Draco meshes;
   Active Theory, Bruno Simon and Dogstudio all load the Draco and/or Basis decoders (measured 03.12.2026). That is the
   professional default.
5. **Loaders: default none.** The poster *is* the loading state. If a scene truly cannot start without its assets
   (an L4 model), the cover is ≤ 2.5 s and shows no numeric counter (no "0–100", no percentage); after 2.5 s the
   page shows the poster and HTML and the scene joins when ready. Measured counter-example: Lusion shows a counting
   loader; at 390 px headless it still stood at a low two-digit value after ≈ 13 s, on desktop the first canvas
   appeared after 3.1 s (03.12.2026; headless cold cache, not user experience). Acceptable for a studio whose
   visitors came for the show; fatal for a practice whose visitor wants the phone number.

### 2.6 Accessibility (not optional)

- Decorative canvas: `aria-hidden="true"`, `tabindex="-1"`. Meaningful canvas (a product you can turn): `role="img"`
  + `aria-label` saying what is shown, and the same information as HTML (text, a photo).
- All text is HTML above the canvas. Text *inside* WebGL (MSDF, 3D type) is a duplicate of HTML text that stays in
  the DOM (visually hidden or as the real heading).
- Anything that moves longer than 5 s on its own needs a visible pause (WCAG 2.2.2): a small "Bewegung anhalten" toggle
  that sets the same flag as reduced motion.
- No flashes above 3 per second (WCAG 2.3.1): glitch transitions max 300 ms, low contrast.
- Pointer-only effects carry no information. Touch: no hover states; map pointer effects to scroll or device tilt
  only after an explicit tap (iOS permission).
- Contrast: measure text contrast against the *brightest frame* of the scene behind it; add a 20–35 % scrim or
  move the text.

---

## 3. Catalogue of scene types

Format for each: **What · Fits · Build · Measured · Slop vs. crafted.** Durations are for the default desktop; halve
particle counts and cap DPR at 1–1.25 on phones.

### 3.1 Dust, flour or pollen lit only inside a beam (GPU particles)
- **What:** 4,000–12,000 points drift slowly; they are almost invisible until they cross a light beam, where they
  glow. The beam itself is a soft additive quad. Pointer pushes the air; scroll lifts the dust out of frame.
- **Fits:** bakery (flour), carpenter (sawdust), library/bookshop, old-building architect, florist (pollen), church
  music. **Not** for medicine or law (reads as "dirty").
- **Build:** `THREE.Points` + `ShaderMaterial`, additive blending, `depthWrite: false`. Size 1.5–4 px, 70 % of points
  < 2 px, 5 % large bokeh points (8–14 px, alpha 0.15) close to camera for depth. Drift 2–6 px/s, noise-based.
  ```glsl
  // vertex
  uniform float uTime, uDpr; uniform vec2 uBeamDir; uniform float uBeamWidth;
  attribute float aSeed; varying float vGlow;
  void main(){
    vec3 p = position;
    p.x += sin(uTime*0.11 + aSeed*6.28)*0.35; p.y += fract(aSeed*7.3 + uTime*0.012)*2.0 - 1.0; // slow rise, wraps
    float d = abs(dot(p.xy, vec2(-uBeamDir.y, uBeamDir.x)));          // distance to beam axis
    vGlow = 0.06 + 0.94 * smoothstep(uBeamWidth, 0.0, d);              // 6 % outside, full inside
    vec4 mv = modelViewMatrix * vec4(p, 1.0);
    gl_PointSize = (1.0 + aSeed*3.0) * uDpr * (6.0 / -mv.z);
    gl_Position = projectionMatrix * mv;
  }
  // fragment
  uniform vec3 uTint; varying float vGlow;
  void main(){ float r = length(gl_PointCoord - 0.5); float a = smoothstep(0.5, 0.0, r) * vGlow;
    gl_FragColor = vec4(uTint * a, a); }
  ```
  Beam tint from the photo's light (warm `#FFE2B0` for morning, never pure white). Beam angle −20…−35°.
- **Measured:** Active Theory's hero is a field of soft, multi-coloured bokeh points around a glossy emblem
  (screenshot 03.12.2026): points of very different sizes and focus are what make it read as depth.
- **Slop:** uniform white dots everywhere, all the same size, moving in one direction ("starfield").
  **Crafted:** density follows light, three size classes, tint from the photo, motion slower than you think.

### 3.2 Palette-locked living gradient (domain-warped noise)
- **What:** a fullscreen colour field that moves like slow smoke or weather, made only of 3–4 brand colours.
- **Fits:** hotel/spa (dawn, water), psychotherapy and coaching (calm), wine (must, barrel), law firm on dark ink.
  Backgrounds of quote sections and the footer. **Not** as the hero of a product shop: it shows nothing.
- **Build:** one plane, fragment shader, render at 0.5× resolution and let CSS scale it up (it is blurry by nature;
  saves 75 % of the fill).
  ```glsl
  uniform float uTime, uAspect; uniform vec3 uC0, uC1, uC2; varying vec2 vUv;
  float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
  float noise(vec2 p){ vec2 i = floor(p), f = fract(p), u = f*f*(3.0-2.0*f);
    return mix(mix(hash(i), hash(i+vec2(1,0)), u.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), u.x), u.y); }
  float fbm(vec2 p){ float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++){ s += a*noise(p); p *= 2.03; a *= 0.5; } return s; }
  void main(){
    vec2 uv = vUv * vec2(uAspect, 1.0) * 1.4;
    vec2 q = vec2(fbm(uv + uTime*0.02), fbm(uv + vec2(5.2, 1.3)));
    float f = fbm(uv + 1.8*q + uTime*0.015);
    vec3 col = mix(uC0, uC1, smoothstep(0.25, 0.75, f));
    col = mix(col, uC2, smoothstep(0.6, 0.95, q.x) * 0.55);             // accent only in the peaks
    col += (hash(gl_FragCoord.xy + fract(uTime)) - 0.5) / 255.0;        // dither: no banding
    gl_FragColor = vec4(col, 1.0);
    #include <colorspace_fragment>
  }
  ```
  Speed: one full "breath" of the field ≥ 20 s *(studio rule)*. Accent colour ≤ 15 % of the *field's* pixels, and the
  page as a whole stays within the house budget (accent ≤ 4 % outside the one flood, 09 §0.1).
  **Credits:** the warp `fbm(p + k·fbm(p))` is Inigo Quílez's domain-warping formulation (his article "Domain
  warping" on iquilezles.org); the `fract(sin(dot(…)) * 43758.5453)` hash is shader folklore of unknown origin, fine
  for visuals, not for anything that must be statistically clean.
- **Measured:** none of the measured sites uses a free-floating gradient as hero; Igloo uses the same principle as
  coloured fog (3.17), Chartogne-Taillet as a painterly paper ground (3.12). That absence is the lesson.
- **Slop:** purple-blue-pink mesh gradient, fast, saturated ("AI startup"). **Crafted:** colours sampled from the
  business's material (crust, terracotta, linen), slow, low contrast, under text that reads at AA.

### 3.3 Breathing photo (heat shimmer, water, wind) on the real hero image
- **What:** the client's own photo on a plane, a masked region moves subtly: heat above an oven, steam above a cup,
  a curtain in the wind, light on water.
- **Fits:** bakery, pizzeria, café, sauna, lake hotel, physiotherapy pool. The best effort/effect ratio of the whole
  catalogue, because the image stays real.
- **Build:** plane with cover-fit UVs, a hand-painted grayscale mask (white = moves) as second texture.
  ```glsl
  uniform sampler2D uImg, uMask; uniform float uTime, uAmt; uniform vec2 uScale; // uScale from cover fit
  varying vec2 vUv;  // + hash/noise/fbm from 3.2
  void main(){
    vec2 uv = (vUv - 0.5) * uScale + 0.5;
    float m = texture2D(uMask, uv).r;
    vec2 o = vec2(fbm(uv*vec2(6.0, 3.0) + vec2(0.0, -uTime*0.6)) - 0.5,
                  fbm(uv*vec2(6.0, 3.0) + vec2(3.1, -uTime*0.6)) - 0.5);
    gl_FragColor = texture2D(uImg, uv + o * uAmt * m);
    #include <colorspace_fragment>
  }
  ```
  Cover fit: `uScale = imgAspect > planeAspect ? vec2(planeAspect/imgAspect, 1) : vec2(1, imgAspect/planeAspect)`.
  `uAmt` 0.003–0.008 (0.3–0.8 % of the image), heat rises at 0.4–0.8 UV/s, water moves sideways at 0.05
  *(studio rule, tuned by eye)*. The photo is the owner's own; without a shoot, use rung 3 of the 09 §0.2 ladder
  (a free-licence photo of a material or place, never presented as the client's room or product).
- **Measured:** Lando Norris builds its hero from a photo split into `diffuse`, `depth` and `alpha` KTX2 maps
  (file names, 03.12.2026) — a real photo made alive by its own data maps, not a 3D model of the person.
- **Slop:** the whole photo wobbles like a bad acid trip. **Crafted:** only the region that would move in reality
  moves, by less than 1 %. Visitors should feel it before they see it.

### 3.4 Depth-map parallax (2.5D photo)
- **What:** one photo + a depth map; the pointer or scroll shifts near pixels more than far ones, so the photo gains
  a few millimetres of real depth.
- **Fits:** hotel rooms, restaurant interiors, landscapes, the craftsman in his workshop, portrait of the doctor in
  the practice (public role, own photo). Ideal when there is no 3D budget.
- **Build:** depth from a monocular estimator run offline (e.g. Depth Anything in a local script) or painted. Shader:
  `uv += (depth - 0.5) * uPointer * 0.015;` plus 4-tap edge smear to hide stretching; clamp the offset to ≤ 1.5 % of
  width. Scroll: zoom 1.00 → 1.06 while depth offset rises (dolly-zoom feel). Cut the subject with an alpha mask and
  a separate background layer when the depth edges tear.
- **Measured:** Lando Norris (diffuse + depth + alpha + two shadow maps loaded for the hero, 03.12.2026); the hero
  canvas at 390 px ran at full DPR 3 (1170×2532 backing) — generous, and the one place on that page that is.
- **Slop:** 3–5 % shift that tears the edges and makes faces rubbery. **Crafted:** ≤ 1.5 % *(studio rule)*, damped
  k = 3, edges checked at both extremes. On its own (pointer only, no time-based motion) this is parallax on a photo
  and does **not** pass as a hero scene (§1.1); combine it with a moving region (3.3) or atmosphere (3.17).

### 3.5 Hover distortion on images (ripple, RGB split, liquid push)
- **What:** an image under the pointer bulges, ripples or splits colour slightly.
- **Fits:** gallery of a photographer, tattoo studio, fashion shop, menu of a bar. **Not** on medical, legal, or
  any image that must show the truth (a craftsman's finished kitchen should not wobble).
- **Build:** DOM-synced planes (3.6) or a single plane per card. Ripple:
  `float d = distance(uv*aspect, uMouse*aspect); uv += normalize(uv - uMouse) * sin(d*40.0 - uTime*6.0) * exp(-d*9.0) * 0.012 * uHover;`
  RGB split: sample R at `uv + dir*0.004*uHover`, B at `uv - dir*0.004*uHover`. `uHover` damped in 250 ms, out 400 ms.
- **Measured:** not one of the 13 measured sites uses hover distortion on content images in the screenshots; the
  current award language moves the *scene*, not the thumbnails. Treat it as a spice.
- **Slop:** every card distorts strongly, RGB split at 10 px. **Crafted:** one gallery, ≤ 4 px split, the effect
  says something (a darkroom brand: the image "develops" on hover).

### 3.6 Scroll-velocity bend (DOM-synced WebGL images)
- **What:** HTML images are replaced by WebGL planes at exactly the same position; while scrolling fast they bend
  and stretch slightly, at rest they are perfectly flat.
- **Fits:** portfolio of an architect, a photographer, a bakery's product strip. Only with smooth scroll (Lenis).
- **Build:** camera with 1 world unit = 1 CSS px: `camera.position.z = 800; camera.fov = 2*Math.atan(innerHeight/2/800)*180/Math.PI;`.
  Each frame: plane position from `getBoundingClientRect()` (read rects once per frame for all images, never inside
  a loop with writes). Vertex: `pos.y += sin(uv.x * PI) * uVel * 0.6;` with `uVel = clamp(lenis.velocity, -40, 40)`
  damped k = 6. HTML `<img>` stays in the DOM with `opacity: 0` (alt text, layout, fallback).
- **Slop:** jelly pages where everything bends 50 px. **Crafted:** ≤ 15 px bend at max speed, zero at rest, text
  never bends.

### 3.7 Image-to-image transition (displacement wipe / noise dissolve)
- **What:** one image becomes the next through a displacement map or a noise threshold with a thin glowing edge.
- **Fits:** before/after for craftsmen (old bathroom → new), seasons of a hotel, menu changes, dentist
  (only illustration, never a fake result).
- **Build:**
  ```glsl
  uniform sampler2D uA, uB; uniform float uP; varying vec2 vUv; // + fbm
  void main(){
    float n = fbm(vUv * 3.0);
    float e = smoothstep(uP - 0.06, uP, n) - smoothstep(uP, uP + 0.06, n);   // edge band
    float t = smoothstep(uP - 0.02, uP + 0.02, n);                           // 1 = still A
    vec3 col = mix(texture2D(uB, vUv).rgb, texture2D(uA, vUv).rgb, t);
    col += e * vec3(1.0, 0.75, 0.45) * 0.6;                                   // warm edge, from palette
    gl_FragColor = vec4(col, 1.0);
  }
  ```
  `uP` from −0.1 to 1.1 over 1.0–1.4 s on `--ease-curtain` (05 §0; in GSAP register the same curve with
  `CustomEase.create('curtain', '.65,.05,0,1')` so DOM and canvas share one token), or scrubbed (linear) by scroll
  across 80–120 vh.
- **Measured:** Igloo uses a far stronger version between scenes: block glitch + chromatic fringes + fog
  (screenshot mid-transition, 03.12.2026). Right for crypto, too loud for a bakery: borrow the *structure*, not the
  noise level.
- **Slop:** the default "pixel dissolve" with neon edges. **Crafted:** the noise is shaped by the subject (wood
  grain for a joiner, ink spread for a print shop), edge colour from the palette.

### 3.8 Ink, milk, smoke: a pointer fluid
- **What:** the pointer leaves a trail that swirls and fades like ink in water or milk in coffee, and distorts or
  colours the image beneath.
- **Fits:** coffee roaster, tea house, tattoo studio, paint shop, aquarium shop, cosmetics. One section, not the
  whole page.
- **Build (lite, 1 pass):** two half-res float/half-float render targets ping-pong. Each frame:
  `trail = texture(prev, uv - velocityAt(uv)*dt) * 0.965 + splat(uMouse, radius 0.04, strength = pointer speed)`.
  Use `trail.rg` as displacement (×0.02) and `trail.b` as ink density mixed with the palette's dark tone.
  Full Navier–Stokes (Jos Stam's "Stable Fluids", SIGGRAPH 1999: advect, divergence, 20 pressure iterations, gradient subtract) costs
  6–25 passes per frame; only worth it on desktop for a coffee or cosmetics brand whose material *is* liquid.
  On phones: lite version at 0.25× resolution or off.
- **Slop:** rainbow fluid over everything (the classic demo look). **Crafted:** one colour (milk white in espresso
  brown), dissipation 0.96–0.98 so it lingers ≈ 1–2 s, only in a framed area.

### 3.9 Light shafts / god rays
- **What:** visible beams of light through a window, a door, steam or leaves, moving slightly.
- **Fits:** bakery at 5 a.m., church or concert hall, hotel breakfast room, forest kindergarten, sauna.
- **Build:** render an occlusion pass at 0.5× resolution (light source white, everything else black), then a radial
  blur toward the light's screen position, add to the scene:
  ```glsl
  uniform sampler2D uOcc; uniform vec2 uLight; varying vec2 vUv;
  void main(){
    vec2 st = (vUv - uLight) * (1.0 / 60.0) * 0.92;   // 60 samples, density 0.92
    vec2 uv = vUv; float illum = 1.0, sum = 0.0;
    for (int i = 0; i < 60; i++){ uv -= st; sum += texture2D(uOcc, uv).r * illum * 0.4; illum *= 0.965; }
    gl_FragColor = vec4(vec3(sum * 0.22), 1.0);       // exposure 0.15–0.3, add-blend over scene
  }
  ```
  On a photo hero (no 3D occluders), paint the occlusion mask by hand (window = white) and use the same pass; or go
  down to L1 (`hero-light.js` beams).
  **Credit:** this is the classic volumetric-light-scattering post-process by Kenny Mitchell, "Volumetric Light
  Scattering as a Post-Process", *GPU Gems 3*, ch. 13 (NVIDIA, 2007); the sample count, density, decay, weight and
  exposure parameters above are that technique's usual knobs, not our invention.
- **Slop:** rays from the logo, rays from a sun that is not in the photo. **Crafted:** the source is in the image,
  rays are warm, 15–25 % visible, drift ≤ 2° over 10 s.

### 3.10 Product turntable with depth of field
- **What:** one real product (a loaf, a bottle, a pair of glasses, a ring) in a studio light, turning with scroll,
  sharp in front, background softly out of focus.
- **Fits:** shop with one hero product, optician, jeweller, winery, coffee roaster (bag), bike workshop (a part).
- **Build:** GLB ≤ 1.5 MB (photogrammetry decimated to 30–80 k triangles + 2k baked textures; 1k on phones).
  `MeshPhysicalMaterial` where it matters: `clearcoat 0.3–1` for glaze/lacquer, `transmission 1, thickness 0.5–2,
  ior 1.45–1.5` for glass (transmission renders the scene twice: budget it), `sheen 0.3–0.8` for fabric/crust dust.
  Camera **telephoto**: fov 18–28°, distance accordingly (no wide-angle distortion — products are shot with long
  lenses). Rotation: `rotation.y = p * 0.75π + mx * 0.12`, damped k = 5; a stop at 3 key angles where the copy speaks.
  DOF: real bokeh pass is costly; instead blur the *background plate* (a photo or a pre-blurred render) and keep the
  product sharp — 90 % of the look for 5 % of the cost. Contact shadow per §2.3.
- **Measured:** Oryzo's cork coaster is the reference for "photoreal small object": pores visible at 1440 px, warm
  top light, contact shadow, window gobo (03.12.2026). The scene ships ≈ 15 MB in total — use its craft, not its
  weight. Lando Norris turns helmet GLBs lit by a 1k studio HDRI.
- **Slop:** a free-floating product rotating at constant speed on a black void, default grey `MeshStandardMaterial`,
  no shadow. **Crafted:** a surface it stands on, a light with a direction, rotation that stops where the text talks.

### 3.11 One persistent object, many worlds (the "Oryzo structure")
- **What:** the same object stays pinned in the centre while sections change everything around it: background,
  lighting, scale, a lens (thermal, x-ray, macro), a context (on a desk, in a hand, in a magazine).
- **Fits:** any business with one emblematic thing: the loaf, the key (locksmith), the tooth model (dentist,
  stylised), the chair (upholsterer), the bottle.
- **Build:** one fixed fullscreen canvas behind the HTML (`position: fixed; inset: 0; z-index: 0`), each section
  is a pinned scroll range that sets `targetState` (camera, light colour, env intensity, material uniforms); the
  object never jumps, it is *interpolated* between section states (damped k = 4–6). Each pinned transformation
  ≤ 300 vh (phone ≤ 180 vh), 100 vh where only text changes; all pinned and horizontal stretches together ≤ 35 % of
  a 10–16-screen page (09 §0.1). If the story needs more beats, split it into two pins with a free-scrolling section
  between them rather than one long pin.
- **Measured (documented, not a recipe):** Oryzo (03.12.2026): page 56,691 px tall, pinned stretches of 7,200 /
  11,925 / 9,450 px (8–13 viewport heights) — far over our pin limit, a showcase length — with a fixed main canvas at
  DPR 1.5 plus four smaller framed canvases at DPR 2. Dogstudio: one dog model
  in a fixed canvas, the section changes only the coloured light behind it (blue → violet, 03.12.2026).
- **Slop:** a different random 3D object per section. **Crafted:** one object, the story is told by what happens to
  its world — the strongest scroll structure for a small business with one hero product.

### 3.12 The material itself (procedural dough, wood, stone, linen, paper)
- **What:** a surface generated in the shader that *is* the brand's material: a rising dough surface, joiner's
  oak with growth rings, terrazzo, handmade paper, a vineyard terrain.
- **Fits:** bakery, joinery, stone mason, tile shop, print shop, winery.
- **Build:** a subdivided plane (256×256 desktop, 128×128 phone) displaced in the vertex shader by fbm (dough:
  low-frequency swells + fine pores via normal perturbation in the fragment), lit by the environment. Wood: rings
  from `fract(length(p.xz * vec2(1, 0.15)) * 18.0 + fbm(p.xz*2.0)*0.6)`. Scroll drives one parameter: dough rises
  (displacement × 1.0 → 1.6), wood is planed (roughness 0.9 → 0.4), paper gets printed.
- **Measured:** Chartogne-Taillet (champagne, by Immersive Garden; behind its age gate on 03.12.2026) loads a
  1.3 MB terrain height image and several small GLBs; the visible ground is a cream paper with painterly vineyard
  texture. Three.js Journey lists it among Bruno Simon's projects, made with Immersive Garden (03.12.2026).
- **Slop:** a generic marble or "liquid chrome" blob. **Crafted:** a material a customer could touch in the shop.

### 3.13 Instanced scatter (grains, beans, petals, leaves, pills, screws)
- **What:** hundreds to thousands of small real objects fall, pile, part around the pointer, or form a shape.
- **Fits:** bakery (grain, seeds on a crust), coffee roaster (beans), florist (petals), garden centre (leaves),
  hardware/metal workshop (screws), pharmacy (pills, careful with claims).
- **Build:** one `InstancedMesh`, 1 draw call. Counts: 600–2,500 desktop, 200–800 phone. Low-poly model (≤ 300
  triangles; a bean is 120). Per instance: random scale 0.8–1.2, rotation, colour variation ±6 % lightness via
  `setColorAt`. Motion: simple per-instance physics on CPU for ≤ 1,000 (gravity 9.8 scaled, floor bounce 0.3, sleep
  when |v| < 0.01), or move in the vertex shader with an `aSeed` attribute for more.
  ```js
  const m = new THREE.InstancedMesh(geo, mat, N), o = new THREE.Object3D(), c = new THREE.Color();
  for (let i = 0; i < N; i++) {
    o.position.set((Math.random()-0.5)*6, Math.random()*4 + 2, (Math.random()-0.5)*2);
    o.rotation.set(Math.random()*6.28, Math.random()*6.28, 0); o.scale.setScalar(0.8 + Math.random()*0.4);
    o.updateMatrix(); m.setMatrixAt(i, o.matrix);
    m.setColorAt(i, c.set(base).offsetHSL(0, 0, (Math.random()-0.5)*0.12));
  }
  m.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  ```
- **Measured:** Lusion's hero (03.12.2026): a heap of identical connector parts in three materials (gloss blue,
  matte white, black) tumbling inside a framed rounded "screen"; the material mix (gloss / velvet / matte) is what
  makes repetition look rich. Dogstudio-style leaves flying around the model do the same in 2D sprites.
- **Slop:** one material, one colour, perfect spheres. **Crafted:** 2–3 materials, real shapes, size variety, a
  pile that obeys gravity and a reason to exist (the grain *becomes* the loaf).

### 3.14 Text in 3D (extruded or on curves) — use rarely
- **What:** the brand word as a physical object, or set along a curve around the product.
- **Fits:** a sign maker, a neon/lettering workshop, a bakery whose name is baked into the bread, an event poster.
  Almost never for practices or law firms.
- **Build:** `TextGeometry` from a typeface JSON (convert the *licensed* brand font; check the licence allows
  embedding), `bevelSize 0.01–0.02`, `curveSegments 6–8`; material from the scene (dough, brass, neon tube with
  emissive + bloom). Keep it to one word. The real heading stays in HTML.
- **Slop:** chrome 3D title with rainbow reflections. **Crafted:** the letters are made of the business's material
  and lit by the same light as everything else.

### 3.15 MSDF text inside the scene
- **What:** sharp text rendered by the GPU so it can be distorted, revealed, wrapped around a cylinder, lit, fogged.
- **Fits:** a headline that ripples with the water (spa), a menu that appears on the bakery's chalkboard in the
  scene, labels pinned to points of a product (annotations).
- **Build:** `troika-three-text` (SDF glyphs generated in a worker from a self-hosted woff/ttf): `fontSize`, `maxWidth`,
  `anchorX`, `letterSpacing` like CSS; for custom effects extend its material. Sizes: keep cap-height ≥ 14 CSS px on
  screen or use HTML. Annotations: HTML labels positioned via `vector.project(camera)` are often better (selectable,
  translatable, accessible).
- **Measured:** Igloo shows short mono UI text that first appears as random glyphs then decodes (03.12.2026); on
  inspection the corner text is HTML, while "blurrytext" meshes are loaded as Draco files (file names in network log)
  — text that belongs to the world lives in 3D, readable copy stays HTML.
- **Slop:** paragraphs in WebGL. **Crafted:** 1–5 words in the scene, everything else in the DOM.

### 3.16 Scroll-driven camera path through a miniature place
- **What:** the camera travels through a small model of the place: down the street to the shop, through the door,
  past the counter, out into the garden.
- **Fits:** hotel, restaurant, guesthouse, kindergarten, a workshop with a story, a vineyard.
- **Build:** low-poly or photogrammetry model with **baked lighting** (Blender: bake light into one 2k–4k atlas,
  `MeshBasicMaterial` with the baked map = no lights at runtime, 1–5 draw calls). Camera on a `CatmullRomCurve3`
  with 5–8 points; look-target on a second curve, never `lookAt(origin)`.
  ```js
  const path = new THREE.CatmullRomCurve3(points, false, 'centripetal');
  const aim  = new THREE.CatmullRomCurve3(aimPoints, false, 'centripetal');
  function update(p) { camera.position.copy(path.getPointAt(p)); camera.lookAt(aim.getPointAt(Math.min(p + 0.02, 1))); }
  ```
  Pin length: 70–100 vh per "room", 3 rooms per pin, ≤ 300 vh per pin (phone ≤ 180 vh: 3 rooms × 60 vh, or 2 rooms);
  a longer walk is split into two pins with a normal section between. Stops (plateaus) where text appears: remap `p`
  with a stepped ease so the camera rests ~30 % of each segment *(studio rule)*. Field of view 35–45°.
- **Measured:** Unseen (studio) loads room-sized GLBs (room-1, room-2, chair, pillows, table) and 2.5 MB of KTX2
  textures for its interior world (network log 03.12.2026); Igloo flies through a single valley scene.
- **Slop:** a camera spinning around a generic island. **Crafted:** the route a real guest would walk, ending at the
  booking button.

### 3.17 Atmosphere: fog, haze, snow, rain on glass
- **What:** air with substance: depth fog that swallows the far hills, snow passing the lens, condensation on a window.
- **Fits:** mountain hotel, ski school, sauna, chimney sweep, winter market, brewery (cold glass).
- **Build:** `scene.fog = new THREE.FogExp2(groundColor, 0.03–0.06)` with CSS background = fog colour; height fog via a
  custom fog chunk (density × `exp(-worldY * 0.4)`). Snow = 3.1 recipe with downward drift and 3 depth layers (front
  layer blurred and large). Rain on glass: a normal map of drops sliding (offset by time) refracting the scene behind.
- **Measured:** Igloo (03.12.2026): cold grey palette, fog fades the mountain range in 3 visible layers, glowing seams
  between ice blocks are the only light colour; 45 KTX2 textures = 10.7 MB, plus 2.9 MB of audio — the snow world is
  heavy because it is a showcase. A hotel can get 80 % of the mood with fog + one model + 3.1 snow at < 1.5 MB.
- **Slop:** fog colour different from the page background (visible canvas edge). **Crafted:** fog, CSS ground and
  text colours come from one palette; the air gets denser as the visitor scrolls toward "arrival".

### 3.18 Toon-shaded diorama (illustrated 3D)
- **What:** a little 3D world drawn like an illustration: flat colour steps, ink outlines, painted sky.
- **Fits:** ice-cream parlour, kindergarten, toy shop, board-game café, bike courier, a tourist village. Also great
  when photos are weak.
- **Build:** `MeshToonMaterial` with a 3-step `gradientMap` (DataTexture, `NearestFilter`), outlines by inverted hull
  (duplicate mesh, `side: BackSide`, scaled along normals by 1–2 %, flat ink colour) or a Sobel edge pass on depth +
  normals (better at distance). No tone mapping; palette of 6–8 colours. Wobbly hand-drawn edges: offset the outline
  pass UV by a low-frequency noise (amplitude 0.5–1 px), updated at 8–12 fps ("boiling" line).
- **Measured:** Messenger by Abeto (Developer SOTY 2025): ink-outlined cel-shaded planet town, flat teal sea, three.js
  r180, 15 Draco meshes (planet 329 kB), 10 KTX2 files, total 5.7 MB of which 3.6 MB is audio (03.12.2026). Bruno
  Simon's portfolio runs on **WebGPU** (context type recorded) with three.js r187, Draco + Basis decoders, 7.1 MB.
- **Slop:** default low-poly with flat shading and no outlines. **Crafted:** a colour script and a line quality, like a
  picture book.

### 3.19 Contour lines / topographic field
- **What:** thin isolines of an animated height field, like a map.
- **Fits:** hiking guide, surveyor, architect, landscape gardener, mountain hotel, running club, golf. Background of a
  "where to find us" section.
- **Build:**
  ```glsl
  float h = fbm(vUv * vec2(uAspect, 1.0) * 2.2 + uTime * 0.01);
  float k = h * 14.0;                                  // 14 bands
  float w = abs(fract(k) - 0.5) / fwidth(k);           // distance to line in pixels
  float line = 1.0 - smoothstep(0.0, 1.2, w);          // ~1 px, resolution-independent
  gl_FragColor = vec4(mix(uGround, uInk, line * 0.35), 1.0);
  ```
  Every 5th line stronger (`mod(floor(k), 5.0) == 0.0` → alpha × 2). Pointer raises a hill: `h += 0.15 * exp(-d*d*20.0)`.
- **Measured:** Lando Norris's off-white paper ground carries faint topographic contour lines across sections
  (03.12.2026, screenshot sheet); here they are part of the brand ground, quiet enough to sit behind body text.
- **Slop:** neon lines on black, fast. **Crafted:** 1 px ink lines at 15–35 % opacity, still enough to read text on.

### 3.20 Pointer flashlight / reveal lens
- **What:** a dark or blurred image; the pointer is a soft lamp that reveals the sharp or coloured version, or a lens
  that shows a second layer (sketch under finished work, night under day).
- **Fits:** bar and nightclub, cinema, escape room, architect (sketch → building), restorer (before → after).
- **Build:** `float m = smoothstep(uR, uR * 0.45, distance(uv*aspect, uMouse*aspect));` with `uR` 0.12–0.22, edge
  wobbled by fbm (±0.01), radius grows 1.0 → 1.15 on press. Touch: lens follows scroll position on a fixed path, or the
  image reveals fully on tap.
- **Measured:** Oryzo's "thermal" section switches the scene to thermal-camera colours (03.12.2026) — the same idea as
  a full-section lens; map luminance to a 5-stop ramp (black → violet → red → orange → yellow-white).
- **Slop:** a black screen with a white circle, content hidden until you search. **Crafted:** the page is readable
  without the lens; the lens adds a second truth.

### 3.21 Caustics and water light
- **What:** bright, moving light patterns of water on a floor, wall or skin.
- **Fits:** pool builder, spa, swimming school, fish restaurant, lake hotel, aquarium.
- **Build:** two layers of `pow(1.0 - abs(noise(p) * 2.0 - 1.0), 6.0)` at different scales and directions
  (0.3 and 0.17 UV/s), multiplied together, added (×0.25–0.45) to a photo of the wall or a light-blue ground. Slight
  chromatic offset (R and B 0.002 apart) gives the prismatic edge. Project onto 3D objects in world XZ.
- **Slop:** caustics on everything including text. **Crafted:** only where water light would fall, gently, with a
  ripple when the pointer touches the "surface".

### 3.22 Real place as Gaussian splat
- **What:** a photoreal capture of the real room or terrace, viewable in 3D, made from a phone video.
- **Fits:** hotel rooms, restaurants, event venues, a workshop, a holiday flat. The most honest "3D" a small
  business can have — it is their real place.
- **Build:** capture with a phone (slow orbit, 1–3 min, no people), train a splat (local tools or a capture app),
  crop hard, compress (SOG/SPZ-type formats or `.ksplat`), load with a splat renderer that integrates with three.js
  (library choice: check the current state; several exist). Budget 2–6 MB desktop, offer a still on phones by default
  with a "Raum in 3D ansehen" button. Camera: limited orbit (±25° yaw, ±10° pitch), never free fly.
- **Measured:** Oryzo loads `props.sog` (3.0 MB) and `table_reflection.sog` (475 kB) (network log 03.12.2026). `.sog`
  is a compressed Gaussian splat container — **inferred from the file extension, not verified in code**. If so, the
  photoreal desk props are captured, not modelled: proof that splats now ship in award work.
- **Slop:** a blurry floating splat with torn edges, guests' faces in it. **Crafted:** cleaned, cropped, a fixed
  framing, a poster, people removed (privacy), opened on demand.

### 3.23 Section transitions in WebGL (curtain, melt, glitch)
- **What:** the change between two sections or pages happens in the canvas: a liquid curtain of the next colour, a
  melt, a short glitch.
- **Fits:** dosage-dependent: soft curtains for hotels/wine; glitch only for tech, gaming, music.
- **Build:** a fullscreen quad above everything with `uP` scrubbed from 0 to 1 over 40–60 vh of scroll; edge shape =
  `smoothstep(uP - 0.05, uP, vUv.y + (fbm(vUv * 3.0 + uTime*0.1) - 0.5) * 0.15)`. Colours: from current section ground to
  next section ground, and the CSS ground layer follows the canonical hand-over of 06 §3.1 (scrubbed, blended with
  `color-mix(in oklch, …)`, text flips once when the ground's OKLCH L crosses 0.60), so canvas and page never
  disagree. Mix the two grounds in the shader in OKLab too (convert with Björn Ottosson's OKLab matrices, see 02 §12),
  not in linear RGB, or the midpoint goes muddy. Glitch: 120–300 ms, ≤ 3 occurrences per page, RGB offset ≤ 6 px, blocks ≤ 8 % of height.
- **Measured:** Igloo (glitch + fog transition between scenes, 03.12.2026); Lusion's page opens with black corner
  triangles that wipe away from an octagonal frame (screenshot during intro, 03.12.2026).
- **Slop:** every section boundary glitches. **Crafted:** one transition style, used at story beats only.

### 3.24 Postprocessing with dosage
- **What:** the "lens" between scene and eye: grain, vignette, bloom, chromatic aberration, colour grade (LUT), DOF.
- **Build:** use the `postprocessing` library (pmndrs) `EffectComposer` + `EffectPass` that **merges several effects
  into one fullscreen pass**; three.js examples' `EffectComposer` costs one pass per effect. Half-float buffers to
  avoid banding. Antialias: SMAA effect if needed.

Doses are *(studio rule)*, set by eye on the measured references, not measured thresholds.

| Effect | Dose for business sites | Above this it reads as … |
|---|---|---|
| Film grain | only with a concept reason (film, print, darkroom) written in CONCEPT.md; **static** (one noise frame), luma amplitude 0.03–0.05, never above 0.07, blend overlay. Animated grain (24 fps, never 60) only when the concept *is* film | dirty screen |
| Vignette | darkness 0.15–0.25, offset 0.3–0.5 | instagram filter |
| Bloom | threshold 0.85–1.0 (only emissive/specular blooms), intensity 0.2–0.6, radius 0.4–0.7, mipmap blur | 2010 game |
| Chromatic aberration | 0.5–1.5 px, radial (0 at centre), never over text | broken lens |
| LUT / grade | one 33³ LUT made from the brand's photos, mix 40–70 % | "cinematic" preset |
| Depth of field | only on product shots; fake with blurred background plate (3.10) | miniature fake |
| Tone mapping | in the last pass (`ToneMappingEffect`) when post is on, renderer tone mapping off | double tone mapping, grey image |

  Mobile: grain + vignette only, or bake vignette into CSS (`radial-gradient` overlay costs nothing).
- **Slop:** bloom on everything, CA on text, grain that boils at 60 fps, grain "because it looks premium". **Crafted:**
  a viewer cannot name the effect; they only feel the material the concept is about.

---

## 4. Which scene for which business

| Business | First choice | Second | Avoid |
|---|---|---|---|
| Bakery / café | 3.3 breathing photo (oven heat, steam) + 3.1 flour in the beam | 3.12 rising dough, 3.13 grains → loaf | fluid rainbow, glitch |
| Restaurant / bar | 3.4 depth parallax of the room, 3.20 flashlight (bar) | 3.22 splat of the dining room | product turntable of a plate |
| Hotel / guesthouse | 3.16 camera walk, 3.22 room splat | 3.17 fog/snow, 3.21 caustics (pool) | 3.14 3D type |
| Medical practice / therapy | 3.2 calm gradient in practice colours, 3.4 depth of the reception photo | 3.19 contour lines (calm) | particles, glitch, hover distortion, thermal lens on bodies |
| Law firm / tax advisor | 3.2 on dark ink, 3.15 one MSDF word | 3.19 | anything playful |
| Craftsman (joiner, mason, tiler) | 3.12 the material, 3.7 before/after wipe | 3.10 one tool or part | stylised toon if the work is the product |
| Florist / garden | 3.13 petals/leaves, 3.1 pollen | 3.3 wind in leaves | hard-edged tech post |
| Shop with hero product | 3.10 turntable, 3.11 persistent object | 3.24 subtle grade | free-floating void |
| Kids, ice cream, toys | 3.18 toon diorama | 3.13 sprinkles | realistic PBR |
| Studio / agency / tech | free choice, incl. 3.8, 3.23 | – | copying Lusion 1:1 |

---

## 4A. Art direction of award WebGL scenes

The catalogue says *what* to build; this section says how award teams make a scene look *directed*. The rules come
from looking at the measured references frame by frame (§8) and from film practice; where they are our taste rather
than a measurement they are marked *(studio rule)*. The art director reviews a scene against this section the way it reviews a
layout against 04.

### 4A.1 Camera language

A WebGL camera is a film camera with a scroll bar for a dolly track. Every move must be *motivated*: it shows
something new, follows something that moves, or brings the viewer closer to what the copy is talking about.

| Decision | Rule | Seen on |
|---|---|---|
| **Lens** | Product and objects: telephoto, fov 18–28°. Places and walks: 35–45°. Never 75° (the three.js examples default). Wide lenses only for a deliberate "inside the room" feeling, and then the camera stays level. | Oryzo's photoreal desk props (visual impression from the 03.12.2026 screens, lens not measured) |
| **Move vocabulary** | Pick 2–3 verbs for the whole site and keep them: *push-in* (dolly forward, for "come closer"), *crane* (rise/fall, for time passing or revealing a place), *orbit* (limited, ±25° yaw, for "look at it from all sides"), *truck* (sideways, for passing a row of things). No free-fly, no roll except a deliberate ≤ 2° tilt. | Unseen and Igloo travel through spaces; Dogstudio keeps the camera still and changes the light |
| **Outside → inside** | Shot order follows film grammar: establishing (where are we) → medium (what is here) → detail (what makes it special). A scroll story that starts on the detail has nowhere to go. | Film grammar; Igloo's flight through one valley scene (§3.17) is built as a sequence of places |
| **Look target leads** | Animate the aim point a few percent of the path ahead of the position (`aim.getPointAt(p + 0.02)`, §3.16), so the camera "looks where it is going". `lookAt(origin)` on a moving camera reads as a turntable, not a shot. | — |
| **Rest frames** | Where the copy speaks, the camera holds (plateaus in the scroll remap, ~30 % of each segment) and the frame is a finished composition. Text never appears over a moving camera. *(studio rule)* | Oryzo's pinned stretches hold the object while the HTML text block changes |
| **Speed** | Camera speed ≤ the reading speed of the text it carries; a push-in that covers more than half the subject's size per viewport of scroll feels like a crash *(studio rule)*. Damp with k = 5–7 (§2.4); never ease the camera with a bounce. | — |
| **Life without input** | A camera at rest breathes: ±0.15° slow sway or a 0.3 % push over 10 s, so the two-frame test (§1.1) passes even when nobody scrolls *(studio rule)*. | — |

```js
// one shot = position + aim + fov; the scroll script interpolates shots, never raw numbers in update()
const shots = {
  establish: { pos: [0, 2.4, 9],  aim: [0, 0.6, 0], fov: 38 },
  medium:    { pos: [1.2, 1.4, 5], aim: [0, 0.9, 0], fov: 30 },
  detail:    { pos: [0.4, 1.0, 2.2], aim: [0.1, 1.0, 0], fov: 22 },
};
const v = new THREE.Vector3(), a = new THREE.Vector3(), aim = new THREE.Vector3();
function shotBlend(A, B, t, dt) {                    // t from the scroll remap (with plateaus), damped
  v.fromArray(A.pos).lerp(a.fromArray(B.pos), t); camera.position.lerp(v, 1 - Math.exp(-6 * dt));
  v.fromArray(A.aim).lerp(a.fromArray(B.aim), t); aim.lerp(v, 1 - Math.exp(-6 * dt)); camera.lookAt(aim);
  const fov = A.fov + (B.fov - A.fov) * t;
  if (Math.abs(camera.fov - fov) > 0.01) { camera.fov = fov; camera.updateProjectionMatrix(); }
}
```

Naming shots ("establish", "medium", "detail") makes the scroll script readable for the art director and keeps the builder from
inventing a new camera move per section.

### 4A.2 Composition in 3D

The frame is composed in **screen space**, not in world space: what matters is where the subject lands on a 1440 ×
900 and a 390 × 844 screen, next to the DOM headline.

1. **Reserve the text zone first.** Decide where the hero line, lead and action sit (usually bottom-left on desktop,
   lower third on phones), then put the subject's visual weight on the opposite third. The text zone must be the
   calmest area of the frame in every frame of the scroll range (low contrast, little motion) *(studio rule)*.
2. **Fit the subject to a screen rectangle, per aspect.** Phones are not a narrower desktop; they get their own
   shots. Project the subject's bounding sphere and move the camera until it fills the target rectangle:
   ```js
   // fit a bounding sphere (center c, radius r) so it fills `frac` of the viewport height, at a screen offset
   function frame(c, r, { frac = 0.55, offX = 0.18, offY = 0 } = {}) {
     const fov = THREE.MathUtils.degToRad(camera.fov);
     const dist = r / (frac * Math.tan(fov / 2));            // approx. distance where the sphere spans `frac` of the height
     const dir = camera.position.clone().sub(c).normalize();
     camera.position.copy(c).addScaledVector(dir, dist);
     camera.lookAt(c); camera.setViewOffset(innerWidth, innerHeight,   // shift the subject without rotating
       -offX * innerWidth, -offY * innerHeight, innerWidth, innerHeight);
   }
   const portrait = innerWidth / innerHeight < 0.8;
   // desktop: subject right of centre (text bottom-left); phone: subject in the upper half (text in the lower third)
   frame(center, radius, portrait ? { frac: 0.42, offX: 0, offY: 0.14 } : { frac: 0.6, offX: 0.18 });
   ```
   `setViewOffset` moves the subject off-centre like a shifted lens (no perspective change), which is how a
   photographer would leave room for a headline.
3. **Three depth planes.** Foreground (a blurred element close to the lens: dust, a leaf, the edge of a counter),
   midground (the subject, sharp), background (soft, darker or hazier). Without a foreground plane a scene reads
   as a product on a backdrop; Active Theory's out-of-focus bokeh points in front of the emblem do exactly this job.
4. **Scale cues.** Something of known size in or near the frame (a hand, a cup, a door frame, a grain of flour at
   macro scale) tells the viewer how big the subject is. A loaf with nothing around it could be a planet.
5. **Crop with intent.** Let the subject touch or cross one frame edge in at least one shot; it reads larger and more
   confident than a subject floating in the centre with margin on all sides (CRAFT-FLOOR §1: at least one image that
   bleeds). Never crop at a joint of the subject (wrist, neck, the handle of a cup).
6. **Horizon and ground.** Keep the horizon off the centre line (upper or lower third); a visible floor plane with a
   contact shadow (§2.3) anchors objects. A tilted horizon is a choice for one shot, not a default.
7. **Type and scene interlock, they do not fight.** The DOM headline may cross the subject's edge (in front of the
   background, behind nothing important) but never sits on the busiest texture. Measure contrast on the brightest
   frame (§2.6).

### 4A.3 Colour and light

1. **The scene uses the page's palette, nothing else.** Ground, fog and clear colour are the CSS ground token; light
   tints and emissive colours come from 02's palette (sampled from materials). Pass tokens from CSS into the scene once:
   ```js
   const css = (name) => getComputedStyle(document.documentElement).getPropertyValue(name).trim();
   // let the browser resolve any CSS colour (oklch(), hex, color-mix) by painting one pixel, then read sRGB bytes
   const px = Object.assign(document.createElement('canvas'), { width: 1, height: 1 })
     .getContext('2d', { willReadFrequently: true });
   const toThree = (cssColor) => {
     px.clearRect(0, 0, 1, 1); px.fillStyle = cssColor; px.fillRect(0, 0, 1, 1);
     const [r, g, b] = px.getImageData(0, 0, 1, 1).data;
     return new THREE.Color().setRGB(r / 255, g / 255, b / 255, THREE.SRGBColorSpace);  // stored linear
   };
   scene.fog.color.copy(toThree(css('--ground'))); renderer.setClearColor(scene.fog.color, 1);
   ```
   Out-of-sRGB tokens are clipped by the 2D canvas; keep scene colours inside sRGB (02 checks this).
2. **One key temperature, one opposite fill.** A warm key (2,700–3,500 K look: bakery, hotel, wine) with a cool,
   weak fill from the sky side, or the reverse for medical and law (cool key, warm bounce from the floor). The
   difference in temperature, not in brightness, is what makes a render look lit rather than coloured *(studio rule)*.
3. **Value structure first.** Squint (or blur the screenshot 20 px): the subject must be the area of highest local
   contrast, the text zone the calmest. If the background is as bright and busy as the subject, darken or haze it.
4. **The accent is light, not paint.** In the scene the accent colour appears as an emissive or a light (the ember in
   the oven mouth, the seam of light), within the page's accent budget (≤ 4 % of seen pixels outside the one flood).
   Igloo is the measured example: a cold grey world whose glowing seams are the only light colour.
5. **Light follows the page's one variable.** If the variable is time of day, the sun's elevation and colour come from
   it; if it is temperature, emissive intensity does. Dogstudio changes only the coloured light behind its model per
   section: the cheapest, strongest colour story there is.
   ```js
   // variable 0..1 (e.g. 05:00 → 21:00) drives light angle, temperature and exposure together
   const keyWarm = toThree(css('--light-warm')), keyCool = toThree(css('--light-cool'));
   function lightFor(t) {
     const elev = Math.sin(t * Math.PI);                     // sunrise → noon → sunset
     key.position.set(Math.cos(t * Math.PI) * 6, 1 + elev * 7, 4);
     key.color.copy(keyWarm).lerp(keyCool, elev * 0.6);       // low sun warm, high sun neutral-cool
     renderer.toneMappingExposure = 0.75 + elev * 0.4;
   }
   ```
6. **No pure black, no pure white.** Shadows keep the hue of the ground (a crust-brown shadow, a blue-ink shadow);
   only the specular highlight on the hero material reaches near-white (§2.2 exposure rule).
7. **One grade for scene and photos.** The LUT (§3.24) is made from the same reference as the photos' grade
   (CRAFT-FLOOR §1, `grade.py`), so a photo section next to the canvas looks like the same shoot.

### 4A.4 Pacing of reveals

1. **First 3 seconds (06 §1):** poster frame (HTML) → canvas crossfade (600–800 ms, `--ease-soft`) → the scene's
   first motion is already running when it appears → the hero line rises from its mask (`--ease-out`, 05 §0). No
   reveal order is worth delaying the action: the action and the hero line are readable and usable from the first
   paint, the reveal only adds motion to what is already there.
2. **Do not spend the signature in the hero.** The hero shows the world and its first breath; the transformation the
   concept is about (the score opening, the room lighting up, the object changing worlds) happens in the first pinned
   scene, once the visitor has committed to scrolling.
3. **One visual event per viewport of scroll** *(studio rule)*: a light change, a camera shot change, an object state.
   Two events in the same 100 vh compete; zero events for more than 150 vh feels dead.
4. **Hold, then move.** Each beat is *hold* (text readable, frame composed) → *move* (camera or state change) →
   *settle*. The plateau remap of §3.16 is the tool; in GSAP, put `"+=0.3"` gaps between tweens of a scrubbed
   timeline instead of back-to-back tweens.
5. **Escalate, then release.** Intensity (light, density, speed, scale) rises toward the page's peak (usually the
   flood moment or the main pinned scene at 40–60 % of the page) and falls toward the footer, where the scene ends
   the story (the oven cools, night falls). A scene that is equally busy everywhere has no climax.
6. **Reduced motion is a cut, not a slow version:** every beat has a still that tells the same story (05 §35).

### 4A.5 How the scene hands over to the DOM

The canvas is the stage; HTML is the actor who speaks. The hand-over decides whether the page reads as one film or as
a 3D demo glued onto a website.

| Pattern | When | How |
|---|---|---|
| **Ground becomes page** | The scene's air/fog colour continues as the next section's ground | Scrub the fog/clear colour toward the next ground while the CSS ground layer follows 06 §3.1 (`color-mix(in oklch)`, 40–60 vh, text flips at ground L 0.60). Both read the same tokens, so there is no seam. |
| **Object into frame** | The 3D object becomes an image in a DOM layout (product into the price list) | FLIP: read the target `<figure>`'s `getBoundingClientRect()`, fit the object to that rectangle with `frame()` (4A.2) over 60–100 vh of scroll, then swap to the poster `<img>` in the figure and stop rendering. Oryzo's framed canvases are the measured cousin. |
| **Freeze and scroll away** | The scene has finished its job | At the end of the pin render one last frame, replace the canvas by that frame as an `<img>` (or simply stop the loop) and let it scroll off like a normal section. The GPU goes idle. |
| **Push through a surface** | The next section *is* a material in the scene (paper, dough, a wall) | Camera push-in until the surface fills the frame, then the DOM section with the same texture/colour as background takes over under the canvas fade (`--ease-curtain`, 0.6 s or 30–40 vh scrubbed). |
| **Persistent object** | One object accompanies the page (3.11) | Fixed canvas behind HTML; sections with their own photos get an opaque ground so the object is hidden, not fighting them; at most 35 % of the page pinned. |

DOM rules on top of a scene (house constants, 09 §0.1):

- **Hero = one line + one-sentence lead + one action** (an inline capsule counts as the action). No word in italic,
  another family or another weight (owner's rule, 03.12.2026); a label above the headline or a grey or coloured
  second line only when deliberate (CRAFT-FLOOR §2). Emphasis comes from size, line breaks and the scale of the line against the scene.
- Hero line ≥ 96 px at 1440 and ≥ 42 px at 390, line height 0.80–0.95; section display ≥ 72 px; body 17–18 px;
  story paragraphs use the spoken role (24–42 px, 01 `--t-say`).
- Side gutter `clamp(16px, 5vw, 80px)`, the same for the DOM and for the scene's text zone.
- A custom cursor only per 05 §26 (it must mean something in the concept and never replace the system cursor on
  text and form fields); a pointer-reactive scene does not need one.
- Images in DOM sections that sit next to the canvas scale ≤ 1.2 inside their frame; stacked cards that cover each
  other darken with an overlay layer, not with `filter: brightness()`.

**The art director's art-direction questions for a scene** (answer in the critique, one line each): Which 2–3 camera verbs, and
where are the rest frames? Where is the text zone, and is it calm in every frame? What is in the foreground plane?
Which palette tokens light the scene, and where is the accent? Which beat is the climax? Which hand-over pattern ends
the scene, and does the ground blend in OKLCH?

---

## 5. Performance budget (small-business, mid-range phone = the target)

The budget values are **studio targets**, derived from the measured showcases and from headroom reasoning, not
measurements of our own sites; they are verified per site with the real-phone protocol (§5A).

| Item | Desktop | Phone (≈ 2021 mid-range) | Note |
|---|---|---|---|
| Total extra 3D payload incl. three.js | ≤ 2.5–3 MB | ≤ 1.5–2 MB | Measured showcases: Oryzo 15 MB, Igloo 15 MB, Chartogne 8.5 MB, Dogstudio 7.7 MB, Bruno 7.1 MB, Unseen 7.1 MB, Messenger 5.7 MB, Active Theory 0.8 MB |
| three.js core | ≈ 130–180 kB gzip (estimate, depends on version and tree-shaking) | same | import only what you use (`import { … } from 'three'` with a bundler; without bundler the full module loads) |
| Draw calls | ≤ 50 | ≤ 30 | instancing, merged static meshes, baked lighting |
| Triangles on screen | ≤ 300 k | ≤ 100 k | products 30–80 k |
| Texture memory | ≤ 64 MB | ≤ 32 MB | 2048² RGBA uncompressed = 16 MB (+ mipmaps ≈ 21 MB); KTX2 cuts GPU memory 4–8× |
| Texture size | ≤ 2048 | ≤ 1024 | HDRI 1k |
| Fullscreen pixels per frame | ≤ 3 M (1440×900 @ 1.5 = 2.9 M) | ≤ 1.2 M (390×844 @ 1.25 = 0.5 M; @ 3 = 3 M!) | Lusion and Oryzo cap the main canvas at 1.5 on desktop *and* phone; Lando's phone hero runs at DPR 3 = 2.96 M px |
| Frame time | GPU ≤ 8 ms | GPU ≤ 12 ms | leave headroom for Lenis + DOM |
| Postprocessing | 1 merged pass | 0–1 | |
| Lights with shadows | 1 (or baked) | 0 (baked/fake) | shadow map ≤ 1024 |
| First canvas visible | ≤ 1.5 s after LCP | ≤ 2.5 s | poster covers the gap |

Habits measured on the award sites (03.12.2026): MSAA off everywhere; `alpha: false` on fullscreen canvases when the
canvas paints its own ground (Lusion, Oryzo, Active Theory); Draco/Basis decoders as wasm (65–515 kB each, so they only
pay off with several models/textures); one fixed fullscreen canvas plus a few small framed canvases rather than one
canvas per image (Oryzo: 1 fixed + 4 framed; Lando: 2 large + many tiny Rive canvases for UI icons).

**Pausing:** stop the loop when the canvas is off screen (IntersectionObserver), in hidden tabs, and during
`prefers-reduced-motion`; render on demand (only on input/scroll) for scenes that are static at rest (turntable).
**Disposal:** on page leave or section unmount: `geometry.dispose()`, `material.dispose()`, `texture.dispose()`,
`renderer.dispose()`; `renderer.forceContextLoss()` when the canvas is removed for good.
**Context loss:** listen to `webglcontextlost` → show the poster; on `webglcontextrestored` rebuild.
**Fallback test:** open the site with WebGL disabled (Chrome flag or `?nogl`): must look intentional, not broken.

---

## 5A. Real-phone test protocol

Headless Chrome on a Mac (ANGLE/Metal) is not a phone: it has no thermal limit, no Low Power Mode, no collapsing
address bar and a desktop GPU. Every scene is tested on **two real devices** before the art director signs it off, and the result
is written into `DONE.md` (device, OS, browser version, date, numbers).

### 5A.1 Devices and setup

| Device | Why | Browser |
|---|---|---|
| **An iPhone from the last ~4 generations** (DPR 3, 60 Hz or 120 Hz ProMotion) | Every browser on iOS uses WebKit, so this is the Safari test for all iPhone visitors; Low Power Mode and memory limits differ from desktop | Safari, plus one pass in Chrome for iOS (same engine, different address-bar behaviour) |
| **A mid-range Android, ~3 years old** (e.g. a Samsung Galaxy A-series or Pixel "a"-series of that age) | Weaker GPU, DPR ≈ 2.6–3, the real "mid-range phone" of §5 | Chrome, plus Samsung Internet if it is a Samsung |

- Serve the site over the local network (`npx serve site -l 5173`, open `http://<mac-ip>:5173` on the phone, same
  Wi-Fi). Device orientation and some APIs need HTTPS: use the deployed preview URL for those tests.
- **iPhone inspection:** enable Settings → Safari → Advanced → Web Inspector, connect by cable, Safari on the Mac →
  Develop menu → the phone → the page (console, timelines, canvas memory).
- **Android inspection:** enable USB debugging, open `chrome://inspect` on the Mac, inspect the tab (Performance
  panel, FPS meter in Rendering, remote screencast).
- A `?debug` flag in the site shows a small overlay: fps (1 s average and 1 % low), current DPR from the adaptive
  loop, `renderer.info.render.calls`, triangles, `renderer.info.memory.textures`, and the active quality tier.

```js
// ?debug overlay — 1 s average fps and the worst frame, updated twice a second
function debugOverlay(renderer) {
  if (!new URLSearchParams(location.search).has('debug')) return () => {};
  const el = Object.assign(document.createElement('pre'), { style: 'position:fixed;left:8px;bottom:8px;z-index:9999;' +
    'font:11px/1.3 ui-monospace,monospace;background:#000c;color:#fff;padding:6px 8px;margin:0;pointer-events:none' });
  document.body.append(el);
  const frames = []; let shown = 0;
  return (now) => {
    frames.push(now); while (frames[0] < now - 1000) frames.shift();
    if (now - shown < 500) return; shown = now;
    let worst = 0; for (let i = 1; i < frames.length; i++) worst = Math.max(worst, frames[i] - frames[i - 1]);
    const i = renderer.info;
    el.textContent = `fps ${frames.length}  worst ${worst.toFixed(0)} ms  dpr ${renderer.getPixelRatio().toFixed(2)}\n` +
      `calls ${i.render.calls}  tris ${(i.render.triangles / 1000).toFixed(0)}k  tex ${i.memory.textures}`;
  };
}
const afterRender = debugOverlay(renderer);   // in tick() (§2.4): renderer.render(scene, camera); afterRender(now);
```

### 5A.2 The test run (≈ 20 minutes per device)

| # | Test | How | Pass |
|---|---|---|---|
| 1 | **Cold load** | Clear site data, mobile data or throttled hotspot (not office Wi-Fi), load, film the screen | Poster + headline + action visible ≤ 2.5 s; canvas joins ≤ 2.5 s after LCP; no blank rectangle at any moment |
| 2 | **Two-frame test on the phone** | Screenshot the hero twice, 1 s apart, no touch | Visibly different (§1.1) |
| 3 | **Scroll the whole page** | Slow thumb scroll top → bottom, then three fast flicks | ≥ 55 fps iPhone / ≥ 45 fps Android while scrolling the scene; worst frame ≤ 50 ms; no stutter at pin start/end |
| 4 | **Address bar** | Scroll down and up so the browser bar collapses and returns | Canvas does not jump, stretch or re-layout; sized with `100lvh`/`100svh` and height-only resizes < 120 px ignored |
| 5 | **Thermal** | Leave the hero running 3 min, then scroll the page twice | fps after 3 min within 20 % of the first minute; phone not noticeably warm; the adaptive DPR settled, not oscillating |
| 6 | **iPhone Low Power Mode** | Turn it on (iOS then typically limits animation to 30 fps) and reload | Scene still reads correctly at 30 fps (motion is time-based, §2.4); nothing looks broken or half-speed |
| 7 | **Rotate** | Portrait → landscape → portrait | Shots re-fit per aspect (4A.2), no squashed canvas, text zone still calm |
| 8 | **Tab and app switch** | Switch to another app for 30 s, come back | Loop paused while hidden (§2.4); scene resumes without a jump; after a context loss the poster shows and the scene rebuilds |
| 9 | **Memory** | Open the page, scroll to the end, back to the top, three times | No reload of the tab (iOS Safari silently reloads tabs that use too much memory); Web Inspector canvas memory stable |
| 10 | **Touch** | Use the page with thumbs only | Nothing depends on hover; pointer effects mapped to scroll or tap; Lenis on touch uses native scroll (`syncTouch: false`) |
| 11 | **Reduced motion** | iOS: Accessibility → Motion → Reduce Motion; Android: Accessibility → Remove animations | One still frame per scene, same story; no loop running (check fps overlay: 0) |
| 12 | **Data saver** | Android Chrome Lite/data-saver or `?nogl` | Poster only, no three.js download (Network panel) |
| 13 | **Sunlight read** | Screen brightness 50 %, near a window | Hero line and action readable on the brightest frame |
| 14 | **Float textures** | Log `renderer.extensions.has('OES_texture_float_linear')` and `EXT_color_buffer_float` | Fluid and ping-pong passes (3.8) use half-float targets with a fallback when linear float filtering is missing (common on iOS) |

### 5A.3 Budgets on the real device

| Measure | iPhone | Mid Android | If it fails |
|---|---|---|---|
| Scroll fps over the scene | ≥ 55 (≥ 28 in Low Power Mode) | ≥ 45 | lower the phone tier: DPR −0.25, half particles, drop the post pass |
| Worst frame while scrolling | ≤ 50 ms | ≤ 66 ms | move work out of `update()`, pre-compute, avoid shader compiles on scroll (`renderer.compile()` before the crossfade) |
| Canvas visible after LCP | ≤ 2.5 s | ≤ 2.5 s | smaller assets, later import, poster stays longer |
| 3D payload incl. three.js | ≤ 2 MB | ≤ 1.5 MB | KTX2 1k textures, fewer models, splat only on demand |
| fps drop after 3 min | ≤ 20 % | ≤ 20 % | cap the hero at 30 fps when nothing moves fast; render on demand at rest |
| Draw calls / triangles | ≤ 30 / ≤ 100 k | ≤ 30 / ≤ 100 k | instancing, merge, bake |

All values are *(studio rule)* targets. Write the measured numbers next to them in `DONE.md`; a scene that misses two
budgets on the Android device ships in its phone tier (still frame plus the cheapest moving layer), not at desktop
quality.

---

## 6. Slop catalogue specific to WebGL

1. **Floating abstract blob / iridescent sphere** as the hero of a business that sells bread. (Says "template".)
2. **Particles behind the headline** that mean nothing, same size, drifting up.
3. **Default lighting:** `AmbientLight(0xffffff, 1) + DirectionalLight` at default position, no environment, no shadow.
4. **Wrong colour space:** washed-out photos on planes, neon-bright brand colours, crushed shadows.
5. **Wide-angle product:** fov 75 (three.js examples default) on a product: distorted, cheap.
6. **Constant-speed rotation** (`rotation.y += 0.01`) — frame-rate dependent and lifeless. Use time + damping.
7. **Loader with a numeric counter** (or any cover longer than 2.5 s) before a page whose visitor wants opening hours.
13. **A static hero** "because the business is quiet": photo + headline + parallax. Fails CRAFT-FLOOR §5 (§1.1).
14. **Scene and DOM in two palettes:** a canvas ground that differs from the CSS ground, or a hand-over that blends
    in sRGB and goes grey halfway (use 06 §3.1).
8. **Canvas covering the CTA** or text placed on the busiest part of the scene.
9. **Post overdose:** bloom halos on white text, chromatic aberration at 8 px, 60 fps grain.
10. **Same scene on phone at DPR 3** with full particle counts: hot phone, 20 fps, jank on scroll.
11. **Model from a marketplace** that has nothing to do with the client (a generic croissant that is not their croissant).
12. **No poster / no fallback:** blank black rectangle while loading or when WebGL fails. (Three.js Journey's
    landing showed an empty dark area where its hero canvas sits in our headless capture, 03.12.2026 — headless GPU
    may be the cause, not verified; the lesson stands: design the empty state.)

---

## 7. Review checklist before the art director signs off a scene

- [ ] The hero is a scene ≥ L1 that passes IMMERSION §1 (§1.1); no parallax-only or pointer-light-only hero.
- [ ] The scene shows this business's material, light, place or product (one sentence in CONCEPT.md says which).
- [ ] Two frames 1 s apart differ visibly; a frame paused anywhere is a good poster.
- [ ] Art direction answered (§4A): camera verbs and rest frames, calm text zone, foreground plane, palette tokens in
      the scene, the climax beat, the hand-over pattern.
- [ ] Hero DOM: one line + one-sentence lead + one action; no italic/second-family/other-weight word; any
      label or coloured line deliberate; ≥ 96 px at 1440, ≥ 42 px at 390.
- [ ] Pins ≤ 300 vh (phone ≤ 180 vh); pinned + horizontal ≤ 35 % of the page.
- [ ] Ground hand-overs per 06 §3.1 (OKLCH, scrubbed, text flips at ground L 0.60); canvas clear/fog colour = CSS ground.
- [ ] Grain only with a concept reason, static, ≤ 7 %; no loader, or ≤ 2.5 s without a counter.
- [ ] Brand colours in the canvas match the CSS swatches (eyedropper, ΔE ≤ 2).
- [ ] Contact shadows present; light has a direction; highlights not clipped except on purpose.
- [ ] Post effects: name each one and its value; ≤ 3; none on text.
- [ ] Payload and draw calls within §5 (DevTools → Network, `renderer.info.render.calls`).
- [ ] 390×844 @ DPR 3 profile: ≥ 50 fps while scrolling, no long tasks > 50 ms from the GL code.
- [ ] Real-phone protocol done on an iPhone and a mid Android (§5A), numbers in `DONE.md`.
- [ ] Poster in HTML, crossfade, reduced motion = 1 frame, Save-Data = no GL, pause toggle for > 5 s motion.
- [ ] Canvas `aria-hidden` or labelled; all copy in HTML; contrast measured on the brightest frame.
- [ ] Off-screen pause verified (CPU/GPU idle when scrolled away).

---

## 8. Measured references (headless Chrome 1440×900 @ DPR 2 and 390×844 @ DPR 3, 03.12.2026)

Method: the studio's page-measurement script (screenshots, fonts, colours, canvases) plus an own WebGL probe that records requested
context types and attributes, canvas CSS vs backing size (= effective DPR cap), three.js revision (`window.__THREE__`)
and resource weights by type. **Caveats:** weights are `transferSize`, which reads 0 for cross-origin files without
Timing-Allow-Origin (Lando Norris' CDN, parts of Lusion), so those totals are lower bounds; headless GPU (ANGLE/Metal)
may differ from a real phone; canvases inside shadow DOM or created off-DOM are not listed (Igloo, Messenger: contexts
recorded, but 0 canvases found in the DOM).

| Site (measured 03.12.2026) | Award context | three.js rev | Context | Main canvas CSS → backing (eff. DPR) | Payload (lower bound) | What to learn |
|---|---|---|---|---|---|---|
| Lusion (lusion.co) | SOTD 2023 + Dev Award (not re-verified) | r158 | webgl2, AA off, alpha off | 1440×900 → 2160×1350 (1.5); phone 390×844 → 585×1266 (1.5) | 501 kB visible (fonts 186 kB) | DPR 1.5 cap everywhere; instanced parts in 3 materials; numeric counting loader (first canvas 3.1 s desktop; phone counter still low after ≈ 13 s headless); octagonal corner-wipe intro; type Aeonik 36 px intro, h3 38 px |
| Oryzo (oryzo.ai) | Site of the Month 04/2026 (not re-verified) | r178, a Lusion-modified build (per the revision string) | webgl2 ×2, AA off | 1 fixed 1440×900 @ 1.5 + 4 framed canvases @ 2 (phone: framed @ 3) | 15.1 MB (images 7.5 MB, `.sog`/`.buf` 7.1 MB) | Persistent object + section worlds; pinned stretches 7,200–11,925 px; page 56,691 px; H1 123 px Halyard Display, −2.2 px tracking; photoreal cork with gobo light; probable Gaussian splats |
| Igloo Inc (igloo.inc) | Site + Dev Site of the Year 2024 | r165 | webgl2 | not in DOM | 15.0 MB: 45 KTX2 = 10.7 MB, 20 Draco = 543 kB, audio 2.9 MB, App3D JS 413 kB | Fog layering, glowing seams as only light colour, glitch/CA scene transition, mono HUD text in corners |
| Lando Norris (landonorris.com) | Site of the Year 2025 | r174 | webgl2 ×3 | 1440×900 @ 2 and a second @ 1.25; phone hero 390×844 @ 3 | JS 172 kB visible, rest cross-origin (unknown) | Photo hero from diffuse/depth/alpha/shadow KTX2 maps; helmet GLBs + 1k studio HDRI; 21 canvases incl. Rive UI icons; WebGL only in hero + helmet moments, rest HTML; Webflow + Lenis; 0.75 s cubic-bezier on 101 elements |
| Messenger (messenger.abeto.co) | Developer SOTY 2025 | r180 | webgl2 | not in DOM | 5.7 MB: audio 3.6 MB, Draco 492 kB (planet 329 kB), KTX2 559 kB, App3D JS 494 kB | Toon shading + ink outlines; nearly all weight is music — the 3D world itself ≈ 1.5 MB |
| Bruno Simon (bruno-simon.com) | Site of the Month 01/2026 (not re-verified) | r187 | **webgpu** | 1440×900 @ 2 | 7.1 MB: JS 996 kB, wasm 2.3 MB (Draco, Basis, physics), GLB 981 kB, audio 1.9 MB | WebGPU renderer in production; compressed GLBs per object group; handwritten type (Amatic SC) over the world |
| Active Theory (activetheory.net) | studio site (own engine) | own engine | webgl2, AA off, alpha off | 1440×900 @ 2 | 772 kB: JS 401 kB, Draco + Basis wasm 248 kB | A whole WebGL world under 1 MB is possible; bokeh particle field around one glossy emblem; cookie banner offered a reject option |
| Dogstudio (dogstudio.co) | long-standing award reference (FWA/Awwwards; year not verified) | none detected | **webgl1** | 1440×1190 @ **1.0** (no DPR scaling) | 7.7 MB: dog.drc.glb 840 kB, matcap 531 kB, normals 440 kB, two 0.7–0.9 MB PNG backgrounds | Matcap-lit single model, section colour light; heavy PNGs are the waste, not the model |
| Chartogne-Taillet (chartogne-taillet.com) | Bruno Simon with Immersive Garden; award status not re-verified | none detected | webgl2, `preserveDrawingBuffer: true` | 1440×900 @ 2 | 8.5 MB: terrain height image 1.3 MB, 7 GLBs, images 4.4 MB, audio 3.2 MB | Painterly terrain on cream paper; age gate (we did not pass it, so inner scenes not seen) |
| Unseen Studio (unseen.co) | studio site | r143 | webgl2 + webgl | 1440×900 @ 2 | 7.1 MB: KTX2 2.5 MB, room GLBs 364 kB, wasm 764 kB | Entry gate offering to enter without sound (we did not enter); interior-room world built from small GLBs |
| Shopify Editions Winter '26 | product launch (Awwwards record not checked) | not detected | 2 canvases 1440×900 and 1140×648 | – | 12 videos, 345 images | Painted Renaissance scenes + device staging; whether the arcade scene is real-time or video **not verified** |
| Three.js Journey (threejs-journey.com) | course site by Bruno Simon | not detected | canvas 980×820 | – | – | Hero canvas area empty in headless capture → design the empty state (cause not verified) |
| The Drake Hotel (thedrakehotel.ca) | SOTD 02.09.2025 (search result, not re-verified on Awwwards) | – | **no canvas** | – | – | A hotel recognised without WebGL: H1 110 px, −3.3 px tracking, Lenis + Swup page transitions — documented as an L0 benchmark for *sections and page transitions*, not a licence for a static hero (§1.1) |

Measured 03.12.2026, screens and probe data archived internally. Award statuses in the table come from the sites'
own pages and earlier notes and were not re-verified on Awwwards in this run; check before quoting them to a client.
