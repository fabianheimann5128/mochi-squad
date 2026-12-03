# Igloo Inc
- URL: https://www.igloo.inc/ · viewed 2 Dec 2026
- Award: Awwwards Site of the Year 2024 + Developer Site of the Year 2024; SOTD 23 Jul 2024 (https://www.awwwards.com/annual-awards/hall-of-fame/2024, https://www.awwwards.com/sites/igloo-inc)
- Category: immersive (WebGL brand world, holding company) · Mood: frozen, technical, hushed
- Tech (as listed): 3D, Animation, Infinite Scroll, Transitions (Awwwards page, no library named; by abeto). IBM Plex Mono declared (inspected in browser).

## Concept
A holding company for crypto brands appears as an igloo on a snowy ridge; scrolling dismantles it until each brand sits frozen inside its own ice crystal.

## Layout and grid
Full-bleed canvas, no columns. Short UI text is pinned to the four corners like a heads-up display; the centre stays free for the 3D object.

## Typography
One monospaced family for all UI copy, small and airy like instrument readouts. Text first shows random glyphs, then decodes into words — fitting for crypto.

## Colour
Cold greys (#b6bac5, #383e4e per Awwwards) with white glow on block seams. No accent; light and fog carry the mood.

## Imagery and media
All real-time 3D: snowy terrain, an igloo of separate blocks, ice shards with a mascot or logo inside, annotated with leader lines like a scan.

## Motion and interaction
Scroll is the timeline. Blocks lift out of the dome with glowing gaps; a haze and colour-fringe transition leads into the portfolio, where crystals float with callouts and an explore prompt. Camera moves feel slow and damped. Sound is opt-in.

## Performance and usability
A loader of cycling text glyphs keeps the wait on-brand. The DOM exposes no text, links or buttons (inspected), so assistive tech and search see almost nothing; Awwwards' dev jury gave accessibility 6.6 versus 9.6 for animation. In mobile emulation the loader never finished within ~25 s (real devices not verified). Reduced motion: not verified.

## Navigation and structure
One linear scroll story (intro, mission, portfolio crystals, an ice-block emblem); no menu.

## What makes it memorable
One metaphor carried to the end, plus material craft: frost, glow, fog.

## What transfers to a small business site
Pick one physical metaphor for the business and let the hero object open to reveal the offer; corner-anchored micro copy keeps it readable.

## Techniques to try
1. Build the hero from parts; map scroll progress (0–1) to an outward offset per part with staggered starts.
2. Pin short copy to the corners and keep the centre free for the visual.
3. Add a text-scramble reveal: random glyphs per character for a few hundred ms before settling.
4. Use heavy post effects (fog, colour fringing) only at chapter boundaries.
5. Mirror canvas-drawn text in real HTML for accessibility and SEO.
