# Lando Norris
- URL: https://landonorris.com/ · viewed 2 Dec 2026
- Award: Awwwards Site of the Year 2025 (also Users' Choice); SOTD 17 Nov 2025 + Developer Award (https://www.awwwards.com/annual-awards/winners, https://www.awwwards.com/sites/lando-norris)
- Category: immersive (athlete personal brand, by OFF+BRAND.) · Mood: energetic, personal, sporty
- Tech (as listed): WebGL, GSAP, Webflow (Awwwards page). Brier and Mona Sans loaded, Lenis marker present (inspected in browser).

## Concept
The driver's own artefacts are the brand: face, helmet livery, handwritten signature. The site swings between the person and the racer, tied together by a neon hand-drawn line.

## Layout and grid
Centred hero portrait, then loosely scattered photos with tiny off-grid captions, then a split fork into on-track and off-track content. Minimal header: logo left, store and menu right; a next-race card bottom-left.

## Typography
A sharp high-contrast serif (Brier) mixed word by word with a heavy grotesque (Mona Sans) inside one uppercase headline; key words switch face and colour. Captions are tiny, tracked capitals.

## Colour
Off-white paper with faint topographic contour lines, alternating with deep olive-black. Acid lime (#D2FF00 per Awwwards) is the only accent.

## Imagery and media
Cut-out studio portrait, candid race and lifestyle photos, helmet close-ups.

## Motion and interaction
In the hero the pointer is a lens revealing a wireframe helmet over the face; on phones it becomes a draggable lens with a tap-to-lock button. Later, scroll draws the signature as a lime stroke over a portrait while quote lines run horizontally behind. The menu opens as a dark overlay with photo tiles and huge links.

## Performance and usability
Content is real HTML with ordinary images (133 counted), so it degrades better than a pure-canvas site. Touch gets its own version of the hero effect. Reduced motion: not verified.

## Navigation and structure
Home, On Track, Off Track, Calendar, plus a persistent Store button; socials and business enquiries in the menu footer.

## What makes it memorable
Personal marks become interface elements, so the site could belong to nobody else.

## What transfers to a small business site
Animate the owner's real signature or a hand-drawn mark as an accent. A two-door fork ("what we do / who we are") suits any personal brand.

## Techniques to try
1. Draw an SVG signature by tying stroke-dashoffset to section scroll progress.
2. Build a pointer lens: a circular mask follows the cursor and shows a second image; on touch make it draggable with a lock toggle.
3. Mix serif and sans in one headline by wrapping key words in spans with another family and the accent colour.
4. Use a faint topographic SVG as background texture.
5. Reserve one loud accent colour for interactive elements only.
