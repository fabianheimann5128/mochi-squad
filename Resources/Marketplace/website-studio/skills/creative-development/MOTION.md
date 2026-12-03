# MOTION.md — choreography, not decoration

## 1. Principles

- **One motion verb** from the concept ("rises like dough", "slides like a film strip", "snaps like a
  shutter", "settles like paper"). Every movement on the site is a variation of it: same family of easings,
  durations in one range, one direction logic.
- **Motion per role, not per element.** Headline: a split reveal. Images: a mask/clip reveal or a slow scale from
  1.08 → 1. Lists: a stagger. Numbers: a count only if real. Everything else: still.
- **One signature moment** that only this site has (the bread rising as you scroll, the menu as a film strip,
  the product assembling itself). Spend 50 % of the motion effort here; keep the rest quiet and exact.
- **Continuity.** Intro flows into the hero, sections hand over to each other, pages transition. No hard cut,
  no "everything fades up".
- **Every static frame is a poster.** Pause anywhere: the composition must hold. Motion amplifies, it never
  rescues a weak layout.
- **Respect.** `prefers-reduced-motion`, no blocked scrolling, no motion that delays reading by more than 1 s.

## 2. Timing and easing

| Role | Duration | Ease (GSAP) |
|---|---|---|
| Micro (hover, press) | 120–220 ms in, 200–320 ms out | `power2.out` / `power3.out` |
| UI (menu, modal, accordion) | 300–500 ms | `expo.out`, `power4.inOut` for the curtain |
| Reveal (headline, image) | 700–1200 ms | `expo.out`, `power4.out`; stagger 0.03–0.08 per letter/line |
| Signature / hero intro | 1.2–2.2 s total | custom (`CustomEase` is free) or `expo.inOut` |
| Scroll-linked | `scrub: 0.6–1.2` | `none` inside a scrubbed timeline |

Distances: 20–60 px for text, 8–15 % for images; never animate from off-screen by default.

## 3. Setup (the starter already does this)

```js
// main.js (module) – Lenis drives the scroll, ScrollTrigger listens to it, one ticker for both
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches || document.documentElement.classList.contains('reduce');
gsap.registerPlugin(ScrollTrigger, SplitText);
let lenis = null;
if (!reduce) {
  lenis = new Lenis({ lerp: 0.1, wheelMultiplier: 1, touchMultiplier: 1.2 });
  lenis.on('scroll', ScrollTrigger.update);
  gsap.ticker.add(t => lenis.raf(t * 1000));
  gsap.ticker.lagSmoothing(0);
}
```

Load order in HTML: `assets/vendor/lenis.css`, then at the end of body `gsap.min.js`, `ScrollTrigger.min.js`,
`SplitText.min.js`, `lenis.min.js`, then `<script type="module" src="assets/js/main.js">`.

## 4. Recipes (write your own variations; these are starting points)

**Split headline reveal (masked lines)**
```js
document.querySelectorAll('[data-split]').forEach(el => {
  SplitText.create(el, { type: 'lines,words', mask: 'lines', autoSplit: true, onSplit(self) {
    return gsap.from(self.words, { yPercent: 110, duration: 1, ease: 'expo.out', stagger: 0.04,
      scrollTrigger: { trigger: el, start: 'top 85%', once: true } });
  }});
});
```
`autoSplit` re-splits on resize and font load — no broken lines after the fonts arrive.

**Image clip reveal**
```js
gsap.utils.toArray('[data-reveal-img]').forEach(img => {
  gsap.timeline({ scrollTrigger: { trigger: img, start: 'top 80%', once: true } })
    .from(img, { clipPath: 'inset(100% 0% 0% 0%)', duration: 1.1, ease: 'expo.out' })
    .from(img.querySelector('img'), { scale: 1.15, duration: 1.4, ease: 'expo.out' }, 0);
});
```

**Pinned scroll story (the signature moment pattern)**: one driver value 0→1 mapped to every visual of the concept.
```js
const story = gsap.timeline({ scrollTrigger: { trigger: '#story', start: 'top top', end: '+=200%', pin: true, scrub: 0.8 } });
story.to('.loaf', { scale: 1.25, ease: 'none' }, 0)            // the dough rises
     .to('.crust', { opacity: 1, ease: 'none' }, 0.3)            // the crust appears
     .fromTo('.steps li', { opacity: 0.2 }, { opacity: 1, stagger: 0.3, ease: 'none' }, 0);
```
Keep pins ≤ 2–3 screen heights; on phones consider `ScrollTrigger.matchMedia` with a simpler version.

**Horizontal strip**: pin the section, translate the track by `-(track.scrollWidth - innerWidth)`; give
`invalidateOnRefresh: true` and a function for the distance.

**Page transition (multi-page, no framework)**: intercept same-origin link clicks, play a curtain (`clipPath` or a
solid panel `yPercent: 0 → -100`), then `location.href`; on load, play the reverse. Or use the View Transitions
API (`@view-transition { navigation: auto; }`) where supported and a plain fade elsewhere.

**Magnetic button (desktop only)**
```js
if (matchMedia('(hover: hover) and (pointer: fine)').matches && !reduce) {
  document.querySelectorAll('[data-magnetic]').forEach(btn => {
    const x = gsap.quickTo(btn, 'x', { duration: 0.4, ease: 'power3.out' });
    const y = gsap.quickTo(btn, 'y', { duration: 0.4, ease: 'power3.out' });
    btn.addEventListener('pointermove', e => { const r = btn.getBoundingClientRect();
      x((e.clientX - r.left - r.width / 2) * 0.25); y((e.clientY - r.top - r.height / 2) * 0.35); });
    btn.addEventListener('pointerleave', () => { x(0); y(0); });
  });
}
```

**Marquee / ticker**: `gsap.to(track, { xPercent: -50, repeat: -1, duration: 30, ease: 'none' })` with the content
doubled; speed up slightly with scroll velocity (`ScrollTrigger.create({ onUpdate: s => tl.timeScale(1 + Math.abs(s.getVelocity()) / 1500) })`),
pause on hover and under reduced motion.

**Counter**: only real numbers from `CONTENT-SOURCES.md`; `gsap.from(obj, { val: 0, snap: { val: 1 } })`.

## 5. Buttons that feel good

Every primary action has four states designed: rest, hover (desktop), press, focus. Recipe:
- Rest: clear contrast, generous padding (≥ 14 × 22 px), label = verb + goal.
- Hover: a fill that moves (background slides in from the pointer side, or a pill grows), label shifts 2–4 px or
  rolls to a duplicate line (two stacked spans, `yPercent: -100`), 180–220 ms.
- Press: `transform: scale(.97)` 80 ms; release springs back.
- Focus: an outline in the accent with offset, never removed.
- Touch: no hover dependence; the press state is the feedback.

## 6. Cursor, scroll, sound

- Custom cursor only when the concept needs it (a lens over a photographer's work); hide on touch, keep the
  system cursor for text fields.
- Smooth scroll (Lenis) yes; scroll-jacking (snapping every section) no.
- No sound by default. If the concept needs it: off until the visitor turns it on.

## 7. Mistakes the critic will catch

- The same `fade-up` on every block; motion that starts before the fonts load (text jumps); pinned sections that
  trap phone users; parallax on text; animations on `top/left/width/height`; layout shift when SplitText runs
  before fonts (use `autoSplit` or `document.fonts.ready`); infinite animations that never rest; intros that hold
  the page hostage.
