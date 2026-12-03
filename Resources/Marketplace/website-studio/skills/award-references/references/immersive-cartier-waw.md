# Cartier Watches & Wonders 2025
- URL: https://cartier-waw-0225.dev.60fps.fr/ · viewed 2 Dec 2026 (URL linked by Awwwards; noindex)
- Award: Awwwards Site of the Month August 2025; SOTD 18 Aug 2025 + Developer Award (https://www.awwwards.com/sites/cartier-watches-wonders-2025, https://www.awwwards.com/websites/sites_of_the_month/)
- Category: immersive (luxury trade-fair event microsite) · Mood: luxurious, serene, architectural
- Tech (as listed): WebGL, 3D, Motion, Scrolling, Gestures / Interaction (Awwwards page; by Immersive Garden and 60fps). Brilliant Cut Pro and Fancy Cut Pro loaded (inspected in browser).

## Concept
The maison's fair novelties as a walk through a sequence of rooms, each built from the design language of one watch.

## Layout and grid
Strict central symmetry: logo top-centre, collection name centred low, a small discover link, dot pager on the right edge. Detail views switch to a white editorial page with a narrow text column and scattered photos.

## Typography
Thin, wide display capitals for collection names, a classic serif for titles and body (both brand faces), tiny uppercase UI labels.

## Colour
Ivory and sand in the hall; each room has its own palette (gold on cream, dark wood and copper).

## Imagery and media
Rendered architecture (arched doorways, curved plaster walls), gold geometry abstracted from watch parts (bracelet links, nested frames echoing a case), product and lifestyle photography in details.

## Motion and interaction
Scrolling moves the camera through doorways from room to room, so section changes feel like walking, not cutting. Discover opens a detail layer with its own hash URL, close button and sticky collection link. Pace is slow and deliberate; sound is opt-in.

## Performance and usability
In my test the start was a blank beige screen for 10–14 s without visible progress. Detail pages are ordinary DOM. French copy sits under an English language tag (inspected), an accessibility slip. Mobile and reduced motion: not verified.

## Navigation and structure
Linear room sequence plus dot pager; each watch has a detail state linking to its collection.

## What makes it memorable
Every environment comes from the product itself, so the 3D is product storytelling, not decoration.

## What transfers to a small business site
Build each section's motif from the product's own shapes (a joiner's grain, a baker's crust). Dot pager plus deep-linkable details keep it navigable.

## Techniques to try
1. Derive a background pattern from product geometry (a repeated link or frame) and reveal it as the section enters.
2. Transition between sections with a camera move through a doorway, not a fade.
3. Add a right-edge dot pager synced to sections.
4. Open details as an overlay with its own hash URL and a sticky call to action.
5. Show visible progress for any load longer than two seconds.
