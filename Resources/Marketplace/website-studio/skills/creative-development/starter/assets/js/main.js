// Plumbing for motion: one switch for reduced motion, Lenis driving ScrollTrigger, two helpers.
// The choreography itself (signature moment, intro, transitions) is written per site from CONCEPT.md.
const reduce = document.documentElement.classList.contains('reduce');
const { gsap, ScrollTrigger, SplitText, Lenis } = window;
gsap.registerPlugin(ScrollTrigger, SplitText);

export let lenis = null;
if (!reduce) {
  lenis = new Lenis({ lerp: 0.1, touchMultiplier: 1.2 });
  lenis.on('scroll', ScrollTrigger.update);
  gsap.ticker.add((time) => lenis.raf(time * 1000));
  gsap.ticker.lagSmoothing(0);
}

// [data-split]: headline lines rise out of a mask once, when they come into view.
export function splitReveal(root = document) {
  if (reduce) return;
  root.querySelectorAll('[data-split]').forEach((el) => {
    SplitText.create(el, { type: 'lines,words', mask: 'lines', autoSplit: true, onSplit(self) {
      return gsap.from(self.words, { yPercent: 110, duration: 1, ease: 'expo.out', stagger: 0.035,
        scrollTrigger: { trigger: el, start: 'top 88%', once: true } });
    } });
  });
}

// [data-magnetic]: primary actions lean towards the pointer on desktop.
export function magnetic(root = document) {
  if (reduce || !matchMedia('(hover: hover) and (pointer: fine)').matches) return;
  root.querySelectorAll('[data-magnetic]').forEach((el) => {
    const x = gsap.quickTo(el, 'x', { duration: 0.4, ease: 'power3.out' });
    const y = gsap.quickTo(el, 'y', { duration: 0.4, ease: 'power3.out' });
    el.addEventListener('pointermove', (e) => { const r = el.getBoundingClientRect();
      x((e.clientX - r.left - r.width / 2) * 0.25); y((e.clientY - r.top - r.height / 2) * 0.35); });
    el.addEventListener('pointerleave', () => { x(0); y(0); });
  });
}

document.fonts.ready.then(() => { splitReveal(); magnetic(); ScrollTrigger.refresh(); });
