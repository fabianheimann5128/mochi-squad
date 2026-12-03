# Yucca Packaging — A buyer sorts packaging by what goes inside it

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://yucca.co.za/) · Estrela Studio and Zulik · Awwwards Site of the Day, 2026-01-31 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/yucca-packaging)

## The concept from top to bottom

A food-service buyer, processor and grower can each enter the catalogue through a different use for the same basic object. Those three routes recur from the first photograph to the last link.

The visible variable is the relationship between container and contents. An empty tray reads as a shape, a filled cup as a use case, and a labelled product as an item one could order.

1. A small pale tray on deep green introduces the object before the catalogue appears.

2. A neutral studio set holds iced drinks. Three translucent sector tiles sit across the bottom of the image.

3. Two lines of moving words cross a sand field. A short invitation to view products occupies the otherwise empty stretch below.

4. The three sector choices return on food photography. Moving the pointer into the central tile brought forward a light information card against raw ingredients.

5. The page switches to two text columns for the company introduction, then horizontal rows for its purpose and direction.

6. Four product entries expose sizes, silhouettes and variations. A dark-green invitation changes the question from choosing stock to commissioning packaging.

7. Standards and questions occupy the light field below. A large diagonal arrow and the three sector doors reappear on sand at the foot.

## First 6 seconds

At navigation commit the sampled desktop frame was already deep green. No site navigation was drawn in this frame.

At ≈3.3 s the same field held the centre clear. At ≈4.2 s a small pale brand mark occupied that point.

At ≈5.8 s the mark and a shallow translucent tray shared the centre. The settled homepage then cut to a full-width drinks photograph. The hand-off time after six seconds varied across runs. No cookie prompt appeared on the inspected route.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#DFDAC6` | ≈47% | Sand behind the moving words and closing navigation. |
| `#FFFDF5` | ≈28% | Light catalogue stock, text panels and the standards section. |
| `#12271D` | ≈6% | Forest-green loader, custom enquiries and graphic arrow. |
| `#1D1D1B` | ≈7% | Neutral near-black lettering and image shadows. |
| `#A6947C` | ≈7% | Representative warm middle value in photos and translucent surfaces. |
| `#79614E` | ≈6% | Coffee, brown contents and deeper neutral photographic tones. |

Sand and cream are separated mainly by value. The forest band has enough area to punctuate a change of commercial intent without requiring a second saturated interface colour.

Itten’s contrast of extension is visible in the small dark controls against long light fields. The red in food photographs is much more saturated than either ground.

## Colour psychology

Viewed in the company’s context, cream and sand recall stock and kraft material. Clear cups and actual contents let a buyer evaluate the packaging. The palette alone says little about its material composition.

A German buyer familiar with green environmental marks may read the forest panel as a sustainability cue. Use specific material or certification descriptions beside any environmental claim. That interpretation is a local design hypothesis.

## Typography

Chrome identified Magnetik ExtraLight, Light and Regular. The contemporary geometric sans is published by Hanken Design Co. The catalogue lists it as a licensed commercial family. The site’s individual agreement is **nicht verifiziert**. [Foundry specimen](https://hanken.co/products/magnetik-typeface)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Hero | 73.33 / 84.33 px | 49.92 / 57.41 px | normal at both widths, weight 200 |
| Company section | 53.33 / 58.67 px | 37.44 / 41.18 px | normal, weight 300 |
| FAQ entry | 20 / 26 px | 18.72 / 24.34 px | normal, weight 300 |

The desktop hero breaks into three lines, the phone version four. The light weight remains readable because the type sits over the pale left part of the photograph.

Moving words belong to a separate band. The hero’s lines share a common treatment. A service-closure strip above the navigation carries operational information.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Intro → hero | The green field gives way to a lit studio still as loading completes. | Independent fade curve **nicht verifiziert**. |
| Hero → word bands | The drinks and cards slide out at the top as the sand field enters. | Scroll-coupled, no separate duration. |
| Word bands → invitation | The colour holds while moving letters give way to a centred product route. | Scroll distance determines the pause. |
| Invitation → sectors | Food photography expands to the width of the layout. Pointer entry selects a sector. | Live figure motion reported 600 ms, decelerating. |
| Sectors → company | The photographic field clears to cream and dark copy. | Native scroll boundary. |
| Company → products | Horizontal rules lead to the silhouettes of individual packages. | Scroll entry, image actions reported 800 ms, ease-out. |
| Products → custom work → standards | A full green surface divides two pale working sections. | Ordinary scroll edge, no timed colour dissolve isolated. |
| Standards → FAQ → footer | Short rules carry into questions, then give way to a large sand field. | Scroll-bound, active footer tile reported 1000 ms, ease-out. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Object prelude | An isolated tray appears against forest before content. The loader image registered a 1200 ms linear transform/opacity animation. | `tray.animate([{opacity:0},{opacity:1}],{duration:400,easing:'cubic-bezier(.25,.46,.45,.94)',fill:'both'})`; on a small-business site no loader by default, ≤ 2.5 s if any, no numeric counter (adapted to house constants). |
| Two-line word band | Repeated terms traverse the sand field independently of the visitor’s reading speed. | `strip.animate([{transform:'translateX(0)'},{transform:'translateX(-50%)'}],{duration:26000,iterations:Infinity})` |
| Sector hover card | Pointer entry brings a pale card above the image for that buyer group. | `card.onpointerenter = () => deck.dataset.sector = card.dataset.sector` and mirror on focus. |
| Photo behind selectors | The active sector changes what the background photograph depicts. | `next.animate([{opacity:0},{opacity:1}],{duration:400,easing:'cubic-bezier(.25,.46,.45,.94)'})` (`--ease-soft`) above the previous image (adapted to house constants). |
| Footer route reprise | A closing tile repeats a sector and changes on focus or hover. | `.route:is(:hover,:focus-visible) .preview { opacity:1 }` with `transition:opacity var(--t-ui) var(--ease-soft)` (adapted to house constants). |
| FAQ expansion | Clicking the international-delivery question expanded its answer body from 0 to ≈60 px within the 666 ms sampling interval. Precise easing **nicht verifiziert**. | `details.open = !details.open` for a native disclosure controlled by an external button, or use its built-in summary. |

A live WebGL context was created on both widths. The browser reported other transitions separately on ordinary images and figures. The specific render pass responsible for the tray is **nicht verifiziert**.

Keep sector links available before the image swaps. For reduced motion, show the three sector names in one stationary line and use an ordinary poster for the intro.

## Imagery and 3D

Bright side-lit drinks make the cup edge and condensation visible. The table surface and the drinks beside the cups establish their physical scale.

The processing section instead uses overhead or close views of meat and produce. The raw ingredients demonstrate why seal, clarity and fit differ across industries.

The footer arrow changes scale dramatically. It works as part of the existing brand vocabulary and points toward actual choices.

## Phone

The opening headline fills most of the width, with the drinks shifted behind its lower portion. The three translucent desktop tiles become three horizontal bars.

The next collection of sector links becomes an ordered vertical run with its own arrows. A buyer can identify routes by their labels without hovering.

The big closing arrow occupies an entire horizontal slice, followed by touch-friendly sector doors. The catalogue stays accessible in ordinary page order.

## Lessons for our studio

1. Interview buyers to find three distinct use cases before drawing a category card.

2. Shoot one empty and one filled package to distinguish shape from use.

3. Leave a naturally light area of the photographic set for dark display type.

4. Retain category names and order at the start, comparison stage and footer.

5. Make a touch version of each hover-dependent door during prototyping.

6. Use one dark commercial interruption when the purchasing model changes to bespoke work.

7. Buy one light family only after testing it against the actual hero photograph.

8. Build the typed navigation first so the moving background can fail independently.

9. Test three routes with a procurement buyer, including the route from the bottom of the page.

**Where imitation breaks down.** A glass panel over unrelated stock photography makes a frosted menu. The useful work here is matching a real buyer, a pictured material problem and a destination.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 6,745 and 7,968 CSS px. Approximate film and intro timing varies with media delivery.
