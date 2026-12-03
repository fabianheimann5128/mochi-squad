# The Largo — A hotel stay unfolds like illustrated correspondence from Porto

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://thelargo.com/) · Checkmate Digitalt Bureau · Awwwards Honorable Mention, 2025-09-07 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/the-largo)

## The concept from top to bottom

The unit of composition is a page in a personal travel album. A view sets the scene, an illustration gives it a human author, and the next photograph suggests something to do.

The visible variable is the amount and position of paper around each image. Full bleed establishes a place, an inset makes a detail feel collected, and three equal columns invite a choice.

1. The first screen is a Porto rooftop panorama. A thin wordmark and booking control share the top edge. The main caption sits low and left.

2. After the first scroll, a red seasonal illustration sits to the left of the current festive offer. Its conspicuous loop of cord is tied to this December issue of the page.

3. A blue botanical drawing takes the opposite side of the next spread. A short introduction places the hotel in its neighbourhood.

4. A bedside image and offer re-establish room scale. Below it a gallery introduces rooms, dining, experiences, art and boating as chapters.

5. A small blue animal illustration precedes a large manager’s statement. Its scale change slows the pace before the activities.

6. Three pictures become three specific outings. The page ends on a navy directory with the address, booking route and newsletter.

## First 6 seconds

At navigation commit the first sampled desktop image already showed the rooftop and distant city. The top navigation became legible over the sky by ≈2.3 s.

By ≈4.2 s the lower-left caption appeared. At ≈5.8 s the skyline and caption still held their positions.

Another fresh run showed the cookie preferences panel within the first six seconds. We used its deny action on desktop and phone. A later hero frame showed an interior by a window.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#FBFBFB` | ≈55% | Representative near-white paper shared by prose and illustration grounds. |
| `#1E325C` | ≈11% | Footer navy and the closest dark-blue family for the ink illustrations. |
| `#262120` | ≈6% | Warm-black text and the deepest image shadows. |
| `#B9ACA5` | ≈11% | Low-saturation stone, bedding and warm greys. |
| `#896A4F` | ≈11% | Timber, furniture and sunlit architectural details. |
| `#BABFC0` | ≈5% | Sky and cooler greys in the Porto photographs. |

Light–dark contrast organises the longer read. The paper absorbs photography of several temperatures because repeated ink blue keeps their surrounds related.

The single red seasonal graphic has greater local saturation than the dark-blue house colour. Its small extent directs attention to an offer without repainting the hotel for Christmas.

## Colour psychology

The still-life room photographs and letterpress-like serif ask the reader to imagine dwelling here. The blue brush marks suggest a host who has chosen the details. This is a reading of the composition.

Portuguese blue-and-white decorative traditions give that ink a possible local reference. German visitors might also recognise blue transferware or stationery. Neither interpretation identifies a historical source or a guest preference.

## Typography

The browser identified the rendered face as Adobe Caslon Pro Regular and loaded its project stylesheet from Adobe’s Typekit service. Caslon Pro is an old-style serif drawn by Carol Twombly for Adobe Originals. Adobe offers commercial web use through its hosted service. The hotel’s agreement is **nicht verifiziert**. [Adobe specimen](https://fonts.adobe.com/fonts/adobe-caslon)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Hero | 60.99 / 73.19 px | 39.01 / 46.81 px | normal, weight 400 |
| Editorial section title | 39.01 / 46.81 px | 39.01 / 46.81 px | normal, weight 500 |
| Prose | 16 / 22.4 px | 16 / 22.4 px | normal, weight 400 |

The live hero switches one short word into italic (not for us: owner's rule). Keep a full caption in one cut when adapting the low-left placement.

Section titles, paragraphs and small navigation share the family. Much of the hierarchy comes from occupied width, case and margins. The manager’s large, justified passage opens visibly uneven spaces on the phone.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Panorama → season | White margin enters below the image, followed by poster and text. | Vertical scroll, no independent easing. |
| Season → neighbourhood | Bright red exits. Blue plant and left-aligned text exchange sides. | Scroll-coupled editorial cut. |
| Neighbourhood → room offer | The botanical drawing yields to a portrait crop of bedding. | Scroll-coupled. The editorial cut has no independent timer. |
| Room offer → chapter photos | The framed room gives way to a broader sequence of images. | Viewport entry, exact gallery dwell **nicht verifiziert**. |
| Chapters → manager | Space opens around one blue drawing before quotation-sized text enters. | Natural scroll, no independent timer isolated. |
| Manager → three activities | Large type clears to a strip of three equal image heads. | Scroll-bound, no overlay. |
| Activities → directory | Three columns meet a navy field containing addresses and booking. | A single scroll edge. The boundary itself has no duration. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Rotating panorama | A stationary lower-left caption survives the change from terrace to room view. The stacked image wrappers reported 1000 ms ease-in-out opacity transitions. | `next.animate([{opacity:0},{opacity:1}],{duration:400,easing:'cubic-bezier(.25,.46,.45,.94)',fill:'both'})` (= `--ease-soft`) over an existing image (adapted to house constants). |
| Reversible header ink | The overlay header switches from light over photos to dark on paper. The logo layers reported 300 ms opacity transitions on the standard material ease-in-out curve (measured). | `.nav[data-ground=paper] { color:var(--ink); transition:color var(--t-ui) var(--ease-soft) }` (adapted to house constants), driven by an IntersectionObserver over page grounds. |
| Alternating illustrated spread | Copy and image exchange sides between consecutive editorial sections. | `.spread:nth-of-type(even) .art { grid-column:2 }` at the two-column breakpoint. |
| Illustration pause | A small blue motif arrests the gallery rhythm before a long statement. | `.interlude { display:grid;place-items:center;min-height:32svh }`. |
| Three-way activity cut | A continuous image band becomes three separately labelled activities. | `.outings { display:grid;grid-template-columns:repeat(3,minmax(0,1fr)) }` with one anchor per card. |
| Activity image hover | Images at the lower end of the page ease slightly in scale as the pointer crosses them. Live transform duration 1000 ms ease-out. Link caption clip-path reported 500 ms ease-in-out. | `.activity:is(:hover,:focus-within) img { scale:1.02 }` with `transition:scale var(--t-reveal) var(--ease-out)` (adapted to house constants). |

The page did not request a canvas or include a video element on either width. The hero changed among still photographs.

For an adapted gallery, ship an immediately visible poster, add previous and next controls, and keep a stationary image when reduced motion is requested.

## Imagery and 3D

The terrace view contains roof tiles, table surfaces and the skyline at three depths. It locates the visitor more precisely than a generic interior photograph.

Side light on bedding describes fabric through folds and shadows. The seasonal cord, plant and animal illustrations remain flat on paper, giving the photographs somewhere quiet to end.

Food and river images arrive only after the hotel has been placed in its city. Their captions turn atmospheric promises into visitable experiences.

## Phone

The vertical panorama crops away much of the terrace. The booking route and small wordmark survive at the top, while the destination caption stays near the bottom edge.

The red poster becomes a full-width portrait before its explanatory copy. The blue botanical drawing also moves ahead of its adjacent paragraph, establishing a sequence of illustrations and letters.

Three horizontal activities become three individually captioned stops. The direct booking action remains in the header while readers move through the much longer phone page.

## Lessons for our studio

1. Photograph a recognisable neighbourhood before photographing amenities.

2. Set one still as the complete default hero and make further views optional.

3. Commission two or three illustrations that can occupy empty page space at different scales.

4. Use a seasonal accent on one asset with its own start and expiry date.

5. Give each service image a destination and a visible caption.

6. Retain booking access while the narrative takes a detour through editorial material.

7. Render the entire hero caption in the same cut when borrowing its position.

8. Check justified quotations at 390 px and switch to ragged right when gaps become conspicuous.

9. Place a real address beside the booking link in the final directory.

**Where imitation breaks down.** An empty serif layout and a spray of blue doodles will resemble a stationery template. The host’s words, local drawings and three bookable activities give this sequence its subject.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 7,113 and 9,927 CSS px. Approximate film and intro timing varies with media delivery.
