// hero-light.js — a living hero: beams of light over a photo, and particles that only glow while they drift
// through the light (the way dust shows in a sunbeam). Three depth layers, soft bokeh in front, sharp specks behind,
// a slow push-in on the photo, the pointer bends the light and parts the particles, scrolling lifts them away.
//
// Usage (static site, no build):
//   <section class="hero" data-hero-light data-kind="dust" data-tint="#FFE2B0" data-angle="-24">
//     <img class="hero-photo" src="…" alt="…">  …headline, button…
//   </section>
//   and in main.js (a module): import { heroLight } from './hero-light.js'; heroLight(document.querySelector('[data-hero-light]'));
//
// Kinds (pick what belongs to the business; tune tint, angle and count to the photo):
//   dust    flour/dust in a sunbeam (bakery, workshop, library, old house)
//   steam   soft plumes rising and curling (café, kitchen, sauna, tea)
//   embers  sparks rising and fading, warm beams (fire, forge, pizza oven, bar)
//   snow    slow flakes, cool light (winter, mountain, ice cream)
//   motes   tiny bright points floating, no direction (spa, jewellery, perfume, night)
//
// This is a floor, not a ceiling: make the scene the concept's own (colour of the light, where it comes from, what
// happens on scroll). Respects prefers-reduced-motion (one still frame), pauses when off screen, DPR ≤ 2.

const KINDS = {
  dust: { count: 420, size: [0.9, 3.2], speed: 7, rise: -2, swirl: 12, glowIn: 1, glowOut: 0.1, beams: 3, beamAlpha: 0.3, front: 0.08 },
  steam: { count: 30, size: [40, 120], speed: 12, rise: -26, swirl: 18, glowIn: 0.35, glowOut: 0.12, beams: 2, beamAlpha: 0.28, front: 0, soft: true },
  embers: { count: 160, size: [0.9, 3], speed: 22, rise: -34, swirl: 26, glowIn: 1, glowOut: 0.6, beams: 2, beamAlpha: 0.3, front: 0.15, flicker: true },
  snow: { count: 260, size: [1, 3.6], speed: 14, rise: 18, swirl: 12, glowIn: 0.95, glowOut: 0.5, beams: 2, beamAlpha: 0.24, front: 0.18 },
  motes: { count: 180, size: [0.6, 2], speed: 4, rise: 0, swirl: 6, glowIn: 1, glowOut: 0.25, beams: 1, beamAlpha: 0.22, front: 0.1, flicker: true },
};

const hexToRgb = (hex) => { const n = parseInt(hex.replace('#', ''), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

// A cheap, smooth 2D value noise for drifting.
function noise2(x, y) {
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
  const h = (i, j) => { const s = Math.sin(i * 127.1 + j * 311.7) * 43758.5453; return s - Math.floor(s); };
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  return (h(xi, yi) * (1 - u) + h(xi + 1, yi) * u) * (1 - v) + (h(xi, yi + 1) * (1 - u) + h(xi + 1, yi + 1) * u) * v;
}

function sprite(rgb, soft) {
  const c = document.createElement('canvas'); const s = 64; c.width = c.height = s; const g = c.getContext('2d');
  const grad = g.createRadialGradient(s / 2, s / 2, 0, s / 2, s / 2, s / 2);
  const [r, gg, b] = rgb;
  if (soft) { grad.addColorStop(0, `rgba(${r},${gg},${b},.55)`); grad.addColorStop(0.5, `rgba(${r},${gg},${b},.18)`); grad.addColorStop(1, `rgba(${r},${gg},${b},0)`); }
  else { grad.addColorStop(0, 'rgba(255,255,255,1)'); grad.addColorStop(0.25, `rgba(${r},${gg},${b},.9)`); grad.addColorStop(1, `rgba(${r},${gg},${b},0)`); }
  g.fillStyle = grad; g.fillRect(0, 0, s, s); return c;
}

export function heroLight(root, options = {}) {
  if (!root) return () => {};
  const kind = KINDS[options.kind || root.dataset.kind || 'dust'] || KINDS.dust;
  const tint = hexToRgb(options.tint || root.dataset.tint || '#FFE2B0');
  const angle = ((options.angle ?? +(root.dataset.angle || -24)) * Math.PI) / 180;
  const count = Math.round((options.count || +root.dataset.count || kind.count));
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const photo = root.querySelector('.hero-photo, img, video');

  const canvas = document.createElement('canvas');
  canvas.setAttribute('aria-hidden', 'true');
  canvas.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:1;mix-blend-mode:screen';
  if (getComputedStyle(root).position === 'static') root.style.position = 'relative';
  root.appendChild(canvas);
  const ctx = canvas.getContext('2d');
  const dot = sprite(tint, !!kind.soft);

  let w = 0, h = 0, dpr = 1, parts = [], running = false, raf = 0, t0 = performance.now(), last = t0;
  const pointer = { x: 0.62, y: 0.3, tx: 0.62, ty: 0.3, inside: false };
  let lift = 0; // 0 at the top, 1 when the hero has scrolled away

  function resize() {
    const r = root.getBoundingClientRect(); dpr = Math.min(2, devicePixelRatio || 1);
    w = Math.max(1, r.width); h = Math.max(1, r.height); canvas.width = w * dpr; canvas.height = h * dpr; ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const n = Math.round(count * clamp((w * h) / (1440 * 900), 0.35, 1.4));
    parts = Array.from({ length: n }, (_, i) => spawn(i, true));
  }
  function spawn(i, anywhere) {
    const depth = Math.random(); // 0 far … 1 near
    const front = Math.random() < kind.front;
    const [a, b] = kind.size;
    return {
      x: Math.random() * w, y: anywhere ? Math.random() * h : (kind.rise < 0 ? h + 20 : -20),
      z: front ? 1 : depth * 0.8, r: front ? b * (6 + Math.random() * 6) : a + (b - a) * depth * Math.random(),
      seed: Math.random() * 1000, life: Math.random(), front,
    };
  }

  // The beams: soft bands along `angle`, their origin swings slowly and leans towards the pointer.
  function beamAt(x, y, time) {
    const cx = (0.55 + Math.sin(time * 0.05) * 0.08 + (pointer.x - 0.6) * 0.25) * w;
    const nx = Math.cos(angle + Math.PI / 2), ny = Math.sin(angle + Math.PI / 2);
    const d = (x - cx) * nx + (y - h * 0.5) * ny; // distance across the beams
    let light = 0;
    for (let k = 0; k < kind.beams; k++) {
      const off = (k - (kind.beams - 1) / 2) * w * 0.16 + Math.sin(time * (0.07 + k * 0.03) + k) * w * 0.02;
      const width = w * (0.07 + 0.035 * k);
      light = Math.max(light, 1 - smooth(0, width, Math.abs(d - off)));
    }
    return light * (1 - 0.6 * lift);
  }
  function drawBeams(time) {
    const cx = (0.55 + Math.sin(time * 0.05) * 0.08 + (pointer.x - 0.6) * 0.25) * w;
    ctx.save(); ctx.translate(cx, h * 0.5); ctx.rotate(angle);
    for (let k = 0; k < kind.beams; k++) {
      const off = (k - (kind.beams - 1) / 2) * w * 0.16 + Math.sin(time * (0.07 + k * 0.03) + k) * w * 0.02;
      const width = w * (0.07 + 0.035 * k);
      const breathe = 0.75 + 0.25 * Math.sin(time * 0.31 + k * 1.7);
      const g = ctx.createLinearGradient(0, off - width, 0, off + width);
      const a = kind.beamAlpha * breathe * (1 - 0.7 * lift);
      g.addColorStop(0, `rgba(${tint[0]},${tint[1]},${tint[2]},0)`);
      g.addColorStop(0.3, `rgba(${tint[0]},${tint[1]},${tint[2]},${a * 0.35})`);
      g.addColorStop(0.5, `rgba(${tint[0]},${tint[1]},${tint[2]},${a})`);
      g.addColorStop(0.7, `rgba(${tint[0]},${tint[1]},${tint[2]},${a * 0.35})`);
      g.addColorStop(1, `rgba(${tint[0]},${tint[1]},${tint[2]},0)`);
      ctx.fillStyle = g;
      // Fades along its length: brightest where the light enters.
      ctx.globalAlpha = 1;
      ctx.fillRect(-Math.hypot(w, h), off - width, Math.hypot(w, h) * 2, width * 2);
    }
    ctx.restore();
    // A warm falloff from the light's source corner.
    const src = ctx.createRadialGradient(w * (0.85 + (pointer.x - 0.6) * 0.1), -h * 0.1, 0, w * 0.85, -h * 0.1, Math.hypot(w, h) * 0.9);
    src.addColorStop(0, `rgba(${tint[0]},${tint[1]},${tint[2]},${0.2 * (1 - lift)})`); src.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.fillStyle = src; ctx.fillRect(0, 0, w, h);
  }
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now; const time = (now - t0) / 1000;
    pointer.x += (pointer.tx - pointer.x) * 0.04; pointer.y += (pointer.ty - pointer.y) * 0.04;
    ctx.clearRect(0, 0, w, h);
    drawBeams(time);
    ctx.globalCompositeOperation = 'lighter';
    const px = pointer.x * w, py = pointer.y * h;
    for (const p of parts) {
      const z = p.z, sp = kind.speed * (0.4 + z);
      const n = noise2(p.x * 0.004 + p.seed, p.y * 0.004 + time * 0.08) - 0.5;
      const m = noise2(p.y * 0.004 - p.seed, p.x * 0.004 - time * 0.06) - 0.5;
      p.x += (n * kind.swirl + Math.cos(angle) * sp * 0.3) * dt * (0.5 + z);
      p.y += (m * kind.swirl + kind.rise * (0.5 + z) - lift * 60) * dt;
      if (pointer.inside) { const dx = p.x - px, dy = p.y - py, d2 = dx * dx + dy * dy; if (d2 < 22000) { const f = (1 - d2 / 22000) * 90 * dt * (0.4 + z); p.x += dx * f * 0.02; p.y += dy * f * 0.02; } }
      if (p.x < -40) p.x = w + 40; else if (p.x > w + 40) p.x = -40;
      if (p.y < -40 || p.y > h + 40) Object.assign(p, spawn(0, false));
      const lit = beamAt(p.x, p.y, time);
      let alpha = kind.glowOut + (kind.glowIn - kind.glowOut) * lit;
      if (kind.flicker) alpha *= 0.65 + 0.35 * Math.sin(time * 6 + p.seed);
      if (p.front) alpha *= 0.35; // out of focus, close to the lens
      const size = p.r * (p.front ? 1 : 1 + lit * 0.8);
      ctx.globalAlpha = clamp(alpha * (0.35 + z * 0.65), 0, 1);
      ctx.drawImage(dot, p.x - size * 2, p.y - size * 2, size * 4, size * 4);
    }
    ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    // A slow push-in on the photo, a breath rather than a zoom.
    if (photo && !reduce) photo.style.transform = `scale(${1.04 + Math.sin(time * 0.12) * 0.015 + lift * 0.06}) translate(${(pointer.x - 0.6) * -10}px, ${(pointer.y - 0.3) * -8 + lift * 30}px)`;
    if (running) raf = requestAnimationFrame(frame);
  }
  const start = () => { if (running || reduce) return; running = true; last = performance.now(); raf = requestAnimationFrame(frame); };
  const stop = () => { running = false; cancelAnimationFrame(raf); };

  resize();
  if (photo) { photo.style.willChange = 'transform'; photo.style.transformOrigin = '60% 40%'; }
  if (reduce) { frame(performance.now()); return () => canvas.remove(); }
  const io = new IntersectionObserver(([e]) => (e.isIntersecting ? start() : stop()), { threshold: 0 }); io.observe(root);
  const ro = new ResizeObserver(() => resize()); ro.observe(root);
  const onMove = (e) => { const r = root.getBoundingClientRect(); pointer.tx = clamp((e.clientX - r.left) / r.width, 0, 1); pointer.ty = clamp((e.clientY - r.top) / r.height, 0, 1); pointer.inside = true; };
  const onLeave = () => { pointer.inside = false; pointer.tx = 0.62; pointer.ty = 0.3; };
  const onScroll = () => { const r = root.getBoundingClientRect(); lift = clamp(-r.top / Math.max(1, r.height), 0, 1); };
  if (matchMedia('(hover: hover)').matches) { root.addEventListener('pointermove', onMove); root.addEventListener('pointerleave', onLeave); }
  addEventListener('scroll', onScroll, { passive: true });
  document.addEventListener('visibilitychange', () => (document.hidden ? stop() : start()));
  return () => { stop(); io.disconnect(); ro.disconnect(); removeEventListener('scroll', onScroll); canvas.remove(); };
}
