# THREE.md — 3D and WebGL that serve the concept

## When 3D earns its place

Yes: the product itself (a shoe, a bottle, a bike part), a material that is the brand (glass, dough, wood, steel),
a place (a room, a street, a vineyard) as a light model, a generative image that *is* the concept (flour dust,
coffee steam, ink in water). No: floating blobs, random particles behind text, spinning logos, 3D as wallpaper.

Ask: would the site be weaker as a still image of the same scene? If not, render a still (or a video) instead.

## Setup (no bundler)

```
bash <creative-development>/scripts/fetch.sh three site
bash <creative-development>/scripts/fetch.sh three-addon loaders/GLTFLoader.js site     # if you load models
```

```html
<script type="importmap">
{ "imports": { "three": "./assets/vendor/three/three.module.min.js",
               "three/addons/": "./assets/vendor/three/addons/" } }
</script>
<script type="module" src="assets/js/gl.js"></script>
```

## The scene skeleton

```js
import * as THREE from 'three';
const canvas = document.querySelector('#gl');
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));          // never more than 2
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(35, 1, 0.1, 100);
function size() { const w = canvas.clientWidth, h = canvas.clientHeight;
  renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); }
new ResizeObserver(size).observe(canvas); size();

let visible = true;                                              // pause when not seen
new IntersectionObserver(([e]) => { visible = e.isIntersecting; }).observe(canvas);
document.addEventListener('visibilitychange', () => { visible = !document.hidden; });

const state = { progress: 0, pointer: { x: 0, y: 0 } };          // ONE driver for the concept
gsap.ticker.add((time) => {
  if (!visible) return;
  // map state.progress / time / pointer to the scene here
  renderer.render(scene, camera);
});
ScrollTrigger.create({ trigger: '#gl-section', start: 'top bottom', end: 'bottom top', scrub: true,
  onUpdate: s => { state.progress = s.progress; } });
if (reduce) { /* render one beautiful frame and stop the ticker */ }
```

## Look

- Light it like a photographer: one key, a soft fill, a rim; or an environment map (`RoomEnvironment` from the
  add-ons) for real materials. `MeshPhysicalMaterial` for glass/clearcoat, `MeshStandardMaterial` otherwise.
- Colour from the palette, not from defaults; tone mapping on; background transparent so CSS owns the page colour.
- Shaders for the concept's own effect (a dissolve, a ripple, a grain): keep them small, write the idea in one
  comment, and test on the phone frames.
- Text stays HTML above the canvas.

## Performance

- Models: glTF/GLB, Draco or Meshopt compressed, ≤ 1.5 MB; textures ≤ 2048 px desktop / 1024 px phone, KTX2 if
  available; reuse geometries and materials; dispose on page leave.
- DPR ≤ 2 (≤ 1.5 on phones when the scene is heavy); one canvas per page; render on demand when nothing moves.
- Postprocessing only when it is the look (bloom on glass, film grain); each pass costs.
- Fallback: when WebGL is not available (`renderer` throws) or reduced motion is on, show a still image of the
  scene (`assets/img/scene-still.webp`) — the page must make sense without the canvas.

## Deep reference

`vendor/threejs/` (fundamentals, geometry, materials, lighting, textures, loaders, animation, interaction,
shaders, postprocessing, performance) and `vendor/awwwards/webgl.md` (OGL-based recipes; the ideas carry over).
