# Messenger
- URL: https://messenger.abeto.co/ · viewed 2 Dec 2026
- Award: Awwwards Developer Site of the Year 2025; SOTD 10 Nov 2025 + Developer Award (https://www.awwwards.com/annual-awards/winners, https://www.awwwards.com/sites/messenger)
- Category: immersive (browser mini-game as studio showcase, by abeto) · Mood: calm, nostalgic, hand-drawn
- Tech (as listed): Three.js, WebGL, WebSockets, 3D (Awwwards page). HTML head preloads a separate 3D app chunk (seen in source).

## Concept
A studio showpiece disguised as a tiny adventure game: you are a courier on a miniature planet-town who overslept and has letters to deliver, so exploring is the point.

## Layout and grid
Title screen: stacked blocky logo over a little planet, one begin button. In game: dialogue box bottom-centre, round icons on the right edge (music, outfit, emote), menu top-right.

## Typography
Custom blocky lettering for logo and buttons, hand-written capitals in dialogue like a comic. No webfonts appear in the DOM (inspected), so text seems drawn in the canvas (not verified).

## Colour
Soft teal sky and sea (#81BFBC), sage green (#C9D5C3) per Awwwards, off-white walls, small warm accents (yellow bag, orange signs).

## Imagery and media
Real-time 3D with a cel-shaded, illustrated look: outlines, flat shadows, painted clouds, props reminiscent of small Japanese towns.

## Motion and interaction
Two-stage loading: a light title scene, then the world after begin, covered by a hand-drawn envelope loader. Dialogue advances by click; the courier walks via keyboard with a third-person camera. Shared presence via WebSockets is listed; I could not confirm which figures were other visitors.

## Performance and usability
Splitting title and world delivers a first impression before heavy assets. Awwwards' dev jury gave WPO 8.8 and accessibility 7.6, high for a game. Still, the screen stayed white ~10 s before the title in my test. Mobile and reduced motion: not verified.

## Navigation and structure
Game flow instead of pages: title, intro dialogue, free roaming with delivery tasks; side icons and menu are the only persistent UI.

## What makes it memorable
Coherent illustrated 3D, an unhurried pace, a small human story.

## What transfers to a small business site
A short narrative frame (a character with a task) turns a services page into a journey. Keep the first screen light; load the heavy part after the visitor opts in.

## Techniques to try
1. Ship a light title scene, then dynamically import the main 3D bundle on the start click (with a modulepreload hint).
2. Use a toon shader plus outline pass so low-poly assets read as illustration.
3. Write onboarding as character dialogue with a clear next arrow.
4. Stack secondary controls as round icons on one screen edge.
5. Paint something (even a static logo) within the first second.
