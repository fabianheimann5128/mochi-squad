# Ponpon Mania
- URL: https://ponpon-mania.com/ · viewed 2 Dec 2026
- Award: Awwwards Site of the Month October 2025; SOTD 22 Oct 2025 + Developer Award (https://www.awwwards.com/sites/ponpon-mania, https://www.awwwards.com/websites/sites_of_the_month/)
- Category: immersive (interactive web comic, culture) · Mood: loud, funny, musical
- Tech (as listed): WebGL, GSAP, Nuxt.js, Parallax, Storytelling (Awwwards page). Libre Franklin loaded, one canvas (inspected in browser).

## Concept
A comic about a sheep determined to make the world dance, packaged like a music release: chapters are album tracks with covers and running times.

## Layout and grid
Home: a big cloud-shaped stage of layered illustration, logo top-centre, one pill button to start reading. Chapters: album covers in a perspective carousel above a player bar. Reading: cream comic sheets laid side by side and travelled horizontally.

## Typography
A bubbly custom logo; one sans (Libre Franklin) for all UI in small lowercase, so the drawings dominate. Panel lettering belongs to the artwork.

## Colour
Saturated pop: periwinkle (#7E7EFF) and pink (#F894C0) per Awwwards, plus orange sunsets and grainy gradients that change hue per screen.

## Imagery and media
Hand-drawn characters with thick outlines, grain textures, sticker-like covers; real comic panels, not decoration.

## Motion and interaction
The home illustration is split into depth layers that shift with the pointer. Starting to read morphs the stage into the album carousel, neighbouring covers tilted in 3D. Inside a chapter, vertical scrolling moves the reader sideways through pages while the bottom player bar fills like a song's progress. EN/FR switch in the corner.

## Performance and usability
Navigation and labels are real DOM text; a single canvas handles effects. Small spinning-badge loader with a thin progress line. The cookie notice offers a genuine decline. Mobile and reduced motion: not verified.

## Navigation and structure
Home, chapters, single chapter, each with its own URL; "chapters" and "about" stay in the header.

## What makes it memorable
The music metaphor gives a comic rhythm (tracks, runtimes, a player), and every detail carries the same cheeky personality.

## What transfers to a small business site
Borrow a familiar format (album, menu card, ticket, catalogue) so visitors understand the navigation instantly. Give every section a shareable URL.

## Techniques to try
1. Convert wheel input into horizontal travel for one reading section; keep normal vertical scrolling on touch.
2. Split a hero illustration into 3–5 transparent layers and move each differently with the pointer.
3. Show sections as cards in a perspective carousel with a media-player style progress bar.
4. Shift the background colour per chapter and add a grain overlay.
5. Keep one persistent bottom pill as the single primary action.
