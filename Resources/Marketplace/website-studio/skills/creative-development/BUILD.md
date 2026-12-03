# BUILD.md

## Structure

```
site/
  index.html            semantic HTML first: header (skip link, nav), main > section*, footer
  impressum.html, datenschutz.html   (Germany: required; text from the user or [PLACEHOLDER])
  404.html              designed, in the concept
  assets/css/base.css   tokens (from CONCEPT.md), reset, type scale, layout primitives
  assets/css/site.css   sections, components, states
  assets/js/main.js     module: motion setup, interactions; imports from ./motion.js, ./gl.js
  assets/img/           WebP/AVIF, sized; hero ≤ 250 KB; others ≤ 150 KB
  assets/fonts/         woff2 only, ≤ 2 families, ≤ 4 files, font-display: swap, preload the hero face
  assets/vendor/        third-party files from fetch.sh, untouched
  robots.txt, sitemap.xml, favicon.svg, og.jpg (1200×630)
```

One page or several: follow `CONCEPT.md`. Every page shares one motion language and one transition style.

## HTML rules

- `<html lang>`, `<meta name="viewport" content="width=device-width, initial-scale=1">`, one `<h1>`, headings in
  order, landmarks, a skip link as the first focusable element.
- Buttons are `<button>`, links are `<a href>` to real targets. `tel:`, `mailto:`, map links for local businesses.
- Every `<img>` with `alt` (empty only for decoration), `width`/`height`, `loading="lazy"` below the fold,
  `decoding="async"`; the hero image `fetchpriority="high"`. Use `<picture>` for art direction between phone and
  desktop.
- Forms: labels, `autocomplete`, `inputmode`, visible errors in words. No form without a working target: if the
  user has no backend, use `mailto:` or a link to their booking tool, and say so.
- Text lives in HTML, never in images or canvas only (SEO, accessibility, translation).

## CSS rules

- Tokens as custom properties: colours by role (`--ground`, `--ink`, `--muted`, `--line`, `--accent`), spacing
  scale, radius rule, durations and easings from the motion verb.
- Fluid type with `clamp()`; display sizes can be huge (10–18vw) when the concept is typographic — but check 390
  px: no word may break out of the viewport (`overflow-wrap: anywhere` as a last resort, better a smaller clamp).
- Layout with grid and `subgrid`, container queries for components; no fixed heights for text blocks.
- `:focus-visible` designed, not removed. Hover only behind `@media (hover: hover)`.
- `@media (prefers-reduced-motion: reduce)`: no parallax, no auto-playing motion, no scroll-jacking; content
  fully visible.
- Dark/light: one deliberate scheme from the concept; a second only if asked.

## Budgets (the preview report and the art director check them)

| | Target |
|---|---|
| First view, phone | meaningful content < 1.5 s on a good connection; no loader unless the concept earns one (and then ≤ 1.2 s) |
| Total page weight | ≤ 1.5 MB without 3D, ≤ 3 MB with 3D (models compressed, textures ≤ 1024 px on phone) |
| JS of our own | ≤ 60 KB minified; libraries only when used |
| Layout shift | none visible: sizes reserved for images, fonts with matching fallback metrics |
| Frame rate | 60 fps while scrolling; WebGL paused when off screen or tab hidden |
| Accessibility | axe: no serious/critical; contrast AA; everything works by keyboard |
| Tap targets | ≥ 44 × 44 px on phone; body text ≥ 16 px |

## Before you send "Build ready"

- [ ] `post preview site`: no horizontal scroll, no text overlapping text, no script errors, no failed files.
- [ ] You looked at **every frame** at 390, 768, 1440: alignment, rhythm, nothing cut off, nothing awkward.
- [ ] `slop_check.py site`: no BLOCK; every WARN fixed or justified in `CONCEPT.md`.
- [ ] Reduced motion: set `<html class="reduce">` temporarily (the starter switches on it) and preview: all
      content visible.
- [ ] Keyboard: Tab through the page in your head from the HTML order: skip link, nav, main action, sections.
- [ ] Every placeholder marked `[PLACEHOLDER: …]`, listed for `DONE.md`.
- [ ] Fonts and libraries are local files; `CONTENT-SOURCES.md` lists fonts, images and their licences.
