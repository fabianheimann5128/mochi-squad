# Chapter 10 · Effect index

> For the builder (pick techniques after the motion score is written, 00 §3) and the art director (check that every effect on a page has
> a reason and is not on its trade's "never" list). One table of every effect, technique and scene described in
> chapters 02–07, 09 and 11 (with the gallery studies), then a catalogue of 30 original artistic moments grouped
> by mood.
>
> More observed techniques and per-site hand-overs from twenty small-business studies: [14-effects-catalogue.md](14-effects-catalogue.md).
>
> References give the chapter, the section number **and** the section title, because the chapters are revised in
> parallel and numbers can move; if a number no longer matches, search for the title. "Fits" and "never for" are
> short forms of each section's own fit/not-fit text plus the house constants of 09 §0.1. Where an entry is marked
> *(studio rule)* it is studio opinion, not a measurement.

---

## Legend

| Cost | Meaning |
|---|---|
| **CSS** | stylesheet only (incl. `animation-timeline`, `@property`, `clip-path`, `mask`) with a no-support fallback |
| **JS** | small script or GSAP/ScrollTrigger/Lenis; no canvas |
| **2D** | Canvas 2D or SVG driven by script (07 §1 level L1) |
| **GL2** | one fullscreen WebGL plane / fragment shader (L2) |
| **GL3** | small three.js scene (L3, 0.3–1.2 MB) |
| **GL4** | real model, PBR, splat or post chain (L4, cap 1.5–3 MB) |
| **Build** | done once offline (grading, data preparation), nothing at runtime |

House constants that override any row: easing only by token (`--ease-out`, `--ease-curtain`, `--ease-quint`,
`--ease-snap`, `--ease-soft`, 05 §0); hero = scene ≥ L1 passing IMMERSION §1, one line + one-sentence lead + one
action, one face/weight/style per headline; inner image scale ≤ 1.2; pins ≤ 300 vh (phones ≤ 180 vh), pinned +
horizontal ≤ 35 %; accent ≤ 4 % outside one flood; grain only with a concept reason, static, ≤ 7 %; loaders default
none, ≤ 2.5 s, no numeric counter; custom cursor per 05 §26; ground hand-overs per 06 §3.1.

**Banned in headlines (owner's rule, 03.12.2026), listed so nobody looks for them:** a word or phrase switched to
italic, another family or another weight inside an h1/h2. A label above a headline (the hero included) and a grey
or coloured word or second line are allowed tools when deliberate (CRAFT-FLOOR §2).

---

## 1 · The index

| Effect | Ref (§ · title) | What it does (≤ 8 words) | Fits | Never for | Cost |
|---|---|---|---|---|---|
| **Colour and light (02)** | | | | | |
| Day pacing | 02 §7 · The page is a day | ground runs light → dark like a day | any page with a time variable | alternating `#fff`/`#f5f5f5` sections | CSS + JS |
| Accent flood | 02 §8 · Accent discipline; 06 §3.4 | the one full-screen accent moment | offer or contact, once per page | more than one per page | CSS + JS |
| Pointer light | 02 §9a · Colour in motion | warm light pool follows the pointer | dark sections, bars, workshops | photo heroes as the only scene | JS |
| Drifting gradient field | 02 §9b; 07 §3.2 | palette colours drift slowly as a field | hotel, practice, lake, greenhouse | rainbow mesh behind everything | GL2 |
| Colour arrives with image | 02 §9c | duotone photo gains colour on arrival | archives, mixed photo sets | every image on the page | CSS + JS |
| Grain / noise | 02 §10 · Grain, noise and material | static fine noise gives a surface | film or print concepts, dark gradients (≤ 7 %) | clinical brands; as a default; animated outside "film" | CSS |
| Duotone / tritone | 02 §11 · Duotone, tritone and the scrim | maps image luminance onto palette colours | weak or mixed photos, team portraits | the client's own product shots | CSS / Build |
| Scrim | 02 §11 | palette gradient under text on images | text over photo or video | pure black 50 % overlays | CSS |
| One-look grading | 02 §12 · Grading every image to one look | matches every photo to the hero's look | every page with photos | — | Build |
| Video loop | 02 §14 · Video loops | silent loop as hero or ground | process and atmosphere (steam, candle, lake) | weak generic footage, no poster frame | CSS |
| Dark section | 02 §16 · Dark sections done right | a night chapter with lifted ink | evening, oven, cellar beats | practices (no drama) | CSS |
| **Typography (03)** | | | | | |
| Container-fitted type | 03 §3.2 · Container-fitted type | headline exactly fills its column | wordmarks, one-word sections | body copy | CSS / JS |
| Outline type | 03 §5.3 · Outline / stroke type | contours only, layered or repeated | ≥ 120 px marquees behind images | < 80 px; anything read at a glance; inside the hero line | CSS |
| Oversized type as image | 03 §6 · Oversized type as image | letters become a cropped visual wall | client name, one strong word | the H1 sentence itself | CSS |
| Line mask reveal | 03 §7.1 · Line mask reveal | lines rise from behind a mask | headlines and statements | paragraphs | CSS + JS |
| Word / char cascade | 03 §7.2 · Word and character cascades | words or letters arrive one by one | names ≤ 14 letters | typewriter on paragraphs | JS |
| Scroll-driven type | 03 §7.3 · Scroll-driven type | weight, width or drift follows scroll | one wide word, a pinned statement | every heading drifting | CSS |
| Hover type (roll, swell) | 03 §7.4 · Hover type | letters react to the pointer | the one word that deserves it | every link and button | CSS |
| Tabular numerals | 03 §8 · Numerals and tabular figures | counters and tables stop wobbling | prices, hours, readouts | — | CSS |
| **Space and architecture (04)** | | | | | |
| Hanging lines | 04 §2.2 · Hanging lines | text hangs from an asymmetric line | editorial calm, practices, law | — | CSS |
| Modular grid | 04 §2.3 · The modular grid | content in cells, not columns | menus, product indexes | a row of equal cards | CSS |
| Broken grid | 04 §2.4 · The broken grid | one element breaks the column structure | collages, proof sections | forms and tables | CSS |
| Poster hero | 04 §3.1 · The poster hero | one scene, one line, one action | every hero | reflex eyebrow, guarantee rows, two buttons | CSS |
| Collage | 04 §3.2 · Collage composition | overlap, scale contrast, z-depth | proof, people, places | stock images passed as the client's | CSS |
| Type crossing image edge | 04 §3.3 · Type crossing image edges | headline sits across a photo border | statements, chapter openers | text losing contrast mid-word | CSS |
| Dense/empty rhythm | 04 §3.4 · Rhythm of dense and empty | alternates crowded and near-empty screens | every page (tallest ÷ shortest ≥ 4) | — | CSS |
| Overlap / rising panel | 04 §4.2 · Hand-overs; 06 §3.2 | next section rises over the last | calm trades, offer sections | three times in a row | CSS |
| Marquee band | 04 §4.2; 05 §23 | rotated band of moving type | shops, bakeries, events | practices, law, tax | CSS |
| Hard cut with silence | 04 §4.2 | a short empty ground before a chapter | before or after the loudest scene | more than twice per page | CSS |
| Big word as door | 04 §4.2 | the next section's name enters first | studios, venues, long pages | short pages (< 10 screens) | CSS |
| Quiet nav | 04 §5.1 · The quiet nav | 11–14 px nav that stays out of the way | every page | — | CSS |
| Docked pill action | 04 §5.2 · Single pill action and the dock | main action reachable from any point | booking, orders, enquiries | two competing pills | CSS + JS |
| Chapter markers | 04 §5.3 · Chapter markers | quiet section names along the edge | long journeys (≥ 12 screens) | as an eyebrow above a hero | CSS |
| Concept progress line | 04 §5.4 · Progress indicators; 05 §19 | the variable shown as a margin line | pages with pins | a generic top bar | CSS |
| Footer as ending | 04 §6 · Footers as endings; 06 §7 | closing scene with all contact data | every page | grey four-column link grid | CSS |
| Mobile recomposition | 04 §7 · Mobile composition | re-compose for 390, do not stack | every page | — | CSS |
| **Motion and scroll (05)** | | | | | |
| Masked line rise | 05 §1 · Masked line rise | text lines rise out of a mask | headlines, statements | body paragraphs | CSS + JS |
| Clip-path wipe | 05 §2 · Clip-path wipe | image uncovered by a moving edge | images, chapter cuts | every image on the page | CSS |
| Shaped mask | 05 §3 · Shaped mask | reveal in the subject's silhouette | the signature object (arch, loaf, door) | generic circles and blobs | CSS |
| Inner scale-settle | 05 §4 · Inner scale-settle | image settles from ≤ 1.2 to 1 | photos entering frame | scale > 1.2 | CSS |
| Blur-in | 05 §5 · Blur-in | content focuses as it arrives | fog, glass, focus concepts | large areas on phones | CSS |
| Character stagger | 05 §6 · Character stagger | letters arrive with a short stagger | names, one-word heroes | sentences | JS |
| Counter roll (odometer) | 05 §7 · Counter roll | digits roll to a sourced number | real figures from CONTENT-SOURCES | invented stats; loaders | JS |
| Number ticker | 05 §8 · Number ticker | number tweens to its value | readouts of the variable | unsourced numbers | JS |
| Text scramble | 05 §9 · Text scramble / decode | random glyphs resolve into text | tech studios, security, codes | bakery, practice, law, tax | JS |
| SVG path drawing | 05 §10 · SVG path drawing | a line draws itself | signatures, plans, routes, cuts | decorative squiggles | CSS + JS |
| Drawing underline | 05 §11 · Link underline that draws | underline draws in, leaves the other way | text links | buttons | CSS |
| Pinned scrubbed scene | 05 §12 · Pinned, scrubbed scene | one progress value transforms a stage | the signature moment, 1–2 per page | pinned text or forms; > 300 vh | CSS / JS |
| Sticky storytelling | 05 §13 · Sticky storytelling | text scrolls past sticky media | steps, process, history | phones without recomposition | CSS |
| Image sequence scrub | 05 §14 · Image sequence (and video) scrub | frames scrubbed by scroll | process stories (rise, crack, pour) | > 2 MB of frames on phones | JS |
| Horizontal section | 05 §15 · Horizontal scroll section | vertical scroll moves a row sideways | galleries, timelines | phones (no horizontal pin) | JS |
| Stacking cards | 05 §16 · Stacking cards; 06 §3.7 | cards stack, earlier ones darken by overlay | steps, services, hours | `filter: brightness()` darkening | CSS + JS |
| Parallax depth | 05 §17 · Parallax depth layers | layers move at 0.8–1.2 | collages, places | as the hero's only motion | CSS / JS |
| Ground handover (old) | 05 §18 · Ground handover | superseded: use 06 §3.1 | — | time-triggered `background-color` between hex | — |
| Persistent element | 05 §19 · Scroll progress and persistent elements | clock, gauge or counter rides along | every journey with a variable | generic progress bar | CSS / JS |
| Expand to full bleed | 05 §20 · Expand to full bleed | framed image grows to the edges | proof → people, arrival of a place | inner scale > 1.2 | CSS + JS |
| Velocity skew | 05 §21 · Velocity skew | content skews with scroll speed | studios, fashion, music | practices, law, older audiences | JS |
| Velocity stretch / bend | 05 §22 · Velocity stretch and WebGL bend | images bend with scroll speed | galleries in studios and shops | calm trades | JS / GL2 |
| Scroll-coupled marquee | 05 §23 · Marquee coupled to scroll | marquee speeds and reverses with scroll | names, products, events | more than one per page | JS |
| Magnetic button | 05 §24 · Magnetic button | main action leans toward the pointer | the one primary action | every button | JS |
| Directional fill + label roll | 05 §25 · Button fill from the pointer side | fill enters from the pointer's side | primary and secondary actions | letter-roll everywhere | CSS + JS |
| Custom cursor (meaningful) | 05 §26 · Custom cursor | cursor says Drag, Play, price, lens | carousels, video, a menu magnifier | dot-and-ring follower everywhere; `cursor:none` on forms; blend-difference | JS |
| Hover image trail | 05 §27 · Hover image trail | images spawn along the pointer path | studios, photographers | practices, law, product shops | JS |
| List hover with image | 05 §28 · List hover with a following image | list row shows a following image | menus, services, projects | touch devices (needs a tap state) | JS |
| 3D tilt | 05 §29 · 3D tilt | card tilts a few degrees to pointer | physical objects (cards, tags, labels) | text blocks | JS |
| Pointer spotlight / second image | 05 §30 · Pointer spotlight | pointer reveals a second image | before/after, sketch/finished | content hidden until searched | CSS + JS |
| Preloader → hero handoff | 05 §31; 06 §2.4 | loader shape becomes the hero | only when assets truly need it (≤ 2.5 s) | numeric counters; fake waits | CSS + JS |
| Page transitions | 05 §32; 06 §4 | pages hand over instead of blinking | multi-page sites | adding a router for one page | CSS / JS |
| Smooth scroll | 05 §33 · Smooth scroll with Lenis | damped scroll as the base layer | pages with scrubbed scenes | forms-heavy pages if it fights inputs | JS |
| Motion score | 05 §37 · The motion score; 00 §3 | the page planned as a film | every page | — | — |
| **Transitions and loaders (06)** | | | | | |
| Intro timeline | 06 §1.3 · Recipe: intro timeline | first seconds ordered around real loading | every hero | holding content for a show | CSS + JS |
| Loader: word or line build | 06 §2.3c · The families | positioning line writes itself while loading | practices, law (if a loader at all) | — | CSS + JS |
| Loader: logo build | 06 §2.3b | mark warms up while loading | brands with a strong mark | scramble on small-business sites | CSS + JS |
| Loader: image stack | 06 §2.3d | images flash, last one becomes hero | photographers, studios | slow phones | JS |
| Loader: counter 000 → 100 | 06 §2.3a | documented, not a recipe | — | all small-business sites (no numeric counter) | — |
| Loader: scene assembling | 06 §2.3e | documented, not a recipe (15 MB) | studio showcases only | business sites | GL4 |
| Ground colour scrub (canonical) | 06 §3.1 · Ground colour interpolation on scroll | ground blends in OKLCH, text flips at L 0.60 | every ground change | sRGB hex mixes; < 30 vh travel | JS |
| Sheet | 06 §3.2 · The sheet | next section slides over the previous | calm trades, offers, booking | three in a row | CSS |
| Curtain / colour wipe | 06 §3.3 · Curtain / colour wipe | brand panel crosses, next section beneath | chapter changes, page cuts | between every section | CSS + JS |
| Circle from a point | 06 §3.4 · Clip-path circle from a point | colour grows from an object | the one flood | more than once | CSS + JS |
| Image grows into next | 06 §3.5 · Image that grows | last image becomes next section's ground | proof → people | inner scale > 1.2 | CSS + JS |
| Type becomes headline | 06 §3.6 · Type that becomes the next headline | a word travels into the next title | statements → sections | the hero line | JS |
| Zoom-through | 06 §3.8 · Zoom-through | camera flies through a shape | an oven door, a window, a letter counter | more than once per page | CSS / GL3 |
| Shared-element morph | 06 §3.9 · Shared-element morph on scroll | scattered pieces assemble the next layout | shops, studios, hotels | — | JS |
| View Transitions (same doc) | 06 §4.2 | filter or tab switches morph | menus, shop filters | — | CSS + JS |
| View Transitions (cross doc) | 06 §4.3 | multi-page static site morphs between pages | subpages, Impressum | — | CSS |
| JS router transitions | 06 §4.4 · Barba/Swup/Taxi-style | full choreography between pages | studios with many pages | one-pagers | JS |
| Menu lifts the page | 06 §5.2 · Recipe: full-screen menu | page lifts, menu beneath, on `--ease-snap` | multi-page sites | one-pagers with four links | CSS + JS |
| Drawer / modal / lightbox | 06 §6 · Modal and drawer motion | short travel, fast exit, tinted backdrop | booking, cart, hours sheet | pure black backdrop | CSS + JS |
| Bookend wordmark | 06 §7.3 · Recipes | wordmark fills the width, rises at the end | every footer | — | JS |
| Curtain footer | 06 §7.3 | page lifts off a sticky footer | every footer | footers taller than 100 vh | CSS |
| Story ending | 06 §7.3 | the variable reaches its end state | every journey | — | — |
| **WebGL and three.js (07)** | | | | | |
| Dust in a beam | 07 §3.1 · Dust, flour or pollen lit only inside a beam | particles glow only inside light | bakery, café, workshop, florist | practices; particles ignoring light | GL3 |
| Living gradient | 07 §3.2 · Palette-locked living gradient | domain-warped noise in palette colours | practice, law, hotel | rainbow, fast motion | GL2 |
| Breathing photo | 07 §3.3 · Breathing photo | heat shimmer, water, wind on the hero | bakery (oven), lake hotel | people's faces | GL2 |
| Depth-map parallax | 07 §3.4 · Depth-map parallax | 2.5D movement inside one photo | rooms, receptions, restaurants | as the only hero motion | GL2 |
| Hover distortion | 07 §3.5 · Hover distortion on images | ripple or liquid push under pointer | studios, fashion | practices (no RGB split on bodies) | GL2 |
| Scroll-velocity bend | 07 §3.6 · Scroll-velocity bend | DOM-synced images bend with speed | studio galleries | calm trades | GL2 |
| Image-to-image transition | 07 §3.7 · Displacement wipe / noise dissolve | one image dissolves into the next | before/after, craft results | slideshows on every section | GL2 |
| Pointer fluid | 07 §3.8 · Ink, milk, smoke | pointer stirs ink, milk or smoke | café, studio, tattoo | practices, law | GL2 |
| God rays | 07 §3.9 · Light shafts / god rays | volumetric shafts through an occluder | church-like rooms, bakery windows, forests | flat brands | GL2 |
| Product turntable | 07 §3.10 · Product turntable with depth of field | one object turns with scroll | shops with one hero product | a plate of food | GL4 |
| One persistent object | 07 §3.11 · One persistent object, many worlds | same object, a new world per section | product launches, a signature tool | pages without a protagonist | GL4 |
| The material itself | 07 §3.12 · The material itself | procedural dough, wood, stone, linen | bakers, joiners, masons | material as wallpaper | GL2 |
| Instanced scatter | 07 §3.13 · Instanced scatter | grains, beans, petals assemble | roasters, florists, bakers | pills in medical heroes | GL3 |
| 3D text | 07 §3.14 · Text in 3D | extruded or curved type in scene | toys, events (rarely) | hotels, practices | GL3 |
| MSDF text in scene | 07 §3.15 · MSDF text inside the scene | one sharp word lives in 3D | law firm on dark ink | body text | GL3 |
| Scroll camera path | 07 §3.16 · Scroll-driven camera path | camera walks a miniature place | hotels, architects, routes | phones without a 2D version | GL3 |
| Atmosphere | 07 §3.17 · Fog, haze, snow, rain on glass | weather layer over a scene | alpine hotels, winter, lakes | over body text | GL2 |
| Toon diorama | 07 §3.18 · Toon-shaded diorama | illustrated 3D world | ice cream, kids, toys | when the real work is the product | GL3 |
| Contour field | 07 §3.19 · Contour lines / topographic field | 1 px lines of a terrain | wineries, hiking, architects, practices (calm) | neon on black | GL2 |
| Flashlight / lens | 07 §3.20 · Pointer flashlight / reveal lens | pointer reveals a second truth | bars, architects, restorers | hidden content; thermal lens on bodies | GL2 |
| Caustics | 07 §3.21 · Caustics and water light | water light dances on surfaces | pools, spas, lakes | dry trades | GL2 |
| Gaussian splat | 07 §3.22 · Real place as Gaussian splat | a scanned real room or terrace | hotels, restaurants with a real scan | faked places | GL4 |
| WebGL section transitions | 07 §3.23 · Curtain, melt, glitch | GPU curtain or melt between sections | studios | glitch on any calm trade | GL2 |
| Post with dosage | 07 §3.24 · Postprocessing with dosage | bloom, grade, grain, vignette in small doses | finishing a GL scene | animated grain outside "film" | GL3 |
| **Trade scenes and moments (09)** | | | | | |
| Bakery hero: dough and blade stroke | 09 §9.1 · Bakery "Der Einschnitt" | procedural dough, cut widens near pointer | bakery | — | GL2 |
| Bakery moments | 09 §9.1 | crumb portraits from recipe data; cut becomes underline | bakery | — | GL2 / JS |
| Café hero: crema from above | 09 §9.2 · Café "28 Sekunden" | procedural crema in a framed cup | café, roaster | — | GL2 |
| Café moments | 09 §9.2 | crema portraits per roast; ring stain as map pin | café | — | GL2 / CSS |
| Restaurant hero: heat-lamp cones | 09 §9.3 · Restaurant "Der Pass" | lamp cones over the pass | restaurant, wine bar | — | GL2 |
| Restaurant moments | 09 §9.3 | ticket rail in real HTML; squeegee wipe | restaurant | — | CSS + JS |
| Practice hero: breathing line | 09 §9.4 · Medical "Atemzug" | gradient swells once per breath | practice, osteopath | — | GL2 |
| Practice moments | 09 §9.4 | walked floor-plan route; the pause | practice | — | 2D |
| Physio hero: abstract joint | 09 §9.5 · Physiotherapy "Bewegungsumfang" | two segments and a hinge, no body | physio, sports physio | — | 2D |
| Physio moments | 09 §9.5 | band you can pluck; spine line straightens | physio | — | 2D |
| Joinery hero: planed oak | 09 §9.6 · Carpenter "Maß" | pointer planes a board, shaving curls | joiner | — | GL3 |
| Joinery moments | 09 §9.6 | dimension-drawing form; dovetail border | joiner | — | CSS + JS |
| Electrician hero: schematic | 09 §9.7 · Electrician "Stromlauf" | single-line schematic powers up | electrician, plumber variant | — | 2D |
| Electrician moments | 09 §9.7 | real switch CTA; wall chase reveal | electrician | — | CSS + JS |
| Salon hero: hanging strands | 09 §9.8 · Hair salon "Die Linie" | Verlet strands respond like hair | hair salon | — | 2D / GL2 |
| Salon moments | 09 §9.8 | combing; colour travels root to tip | hair salon | — | 2D |
| Hotel hero: real horizon | 09 §9.9 · Hotel "Eine Nacht" | landscape at the hotel's horizon line | hotel, guesthouse | — | GL3 |
| Hotel moments | 09 §9.9 | key-tag pendulum; window light changes | hotel | — | 2D / GL2 |
| Winery hero: real contours | 09 §9.10 · Winery "Ein Jahr am Hang" | contour field from real elevation data | winery | — | GL2 |
| Winery moments | 09 §9.10 | the real slope; digging down the soil | winery | — | GL2 / CSS |
| Law hero: statute text | 09 §9.11 · Law firm "Schwärzung" | full screen of real statute text | law firm, notary | — | CSS / 2D |
| Law moments | 09 §9.11 | redaction lifts; wax seal on send | law firm | — | CSS + JS |
| Tax hero: receipt slips | 09 §9.12 · Tax advisor "Vom Schuhkarton zum Bescheid" | instanced receipts sort themselves | tax advisor | — | GL3 |
| Tax moments | 09 §9.12 | self-sorting receipts; next real deadline | tax advisor | — | GL3 / JS |
| Architect hero: massing models | 09 §9.13 · Architecture studio "Sonnenstand" | white massing under a moving sun | architects, interior designers | — | GL3 |
| Architect moments | 09 §9.13 | sun study; section cut through drawing | architects | — | GL3 / CSS |
| Florist hero: parametric flower | 09 §9.14 · Local shop / florist "Heute im Eimer" | translucent petals open | florist, plant shop | — | GL3 |
| Florist moments | 09 §9.14 | diagonal-cut borders; 52-week seasonal ring | florist | — | CSS / 2D |
| **Award gallery (11, gallery/)** | | | | | |
| Diegetic chrome | 11 §1.1 · The metaphor becomes the interface; gallery/zrk.md, huxley-saga.md, arc-marumo.md | nav, cursor, progress speak the concept | café timer, electrician schematic, architect drawing set | practices, law (costume) | CSS + JS |
| One device everywhere | 11 §1.2 · One device used everywhere; gallery/two26-studio.md, chande-bootcamp.md, kiss-branding.md | one shape is loader, divider, button, footer | every trade (from 09's gestures) | a device unrelated to the trade | CSS / 2D |
| Logo becomes the world | 11 §1.3 · The logo is the world; gallery/overworldaudio.md, polpharma-biologics.md | brand mark extrudes into the scene | brands with a strong mark | weak logos (use the trade device) | GL3 |
| One object, many states | 11 §1.4; gallery/pragen-hatlen.md, zrk.md | one object changes state per section | joiner, bakery, café, florist, product shops | pages without a protagonist | Build + JS |
| Colour as selection state | 11 §2.2 item 4; gallery/arc-marumo.md, overworldaudio.md | grey = not chosen, colour = chosen | menus, rooms, product variants | body content | CSS |
| Accent arc to the flood | 11 §2.2 item 5; gallery/two26-studio.md, zrk.md, casa-momo.md | accent area climbs to one flood | any page with an offer moment | accent > 4 % from the first screen | CSS + JS |
| One-hue OKLCH ramp | 11 §2.3 · How to build a gallery-grade palette | 7 steps of one hue, ink to paper | every page | neutral `#000` ink | CSS |
| Two type voices | 11 §3.1–§3.2; gallery/daddy-yankee.md, huxley-saga.md, overworldaudio.md | display with character + tracked micro chrome | every page | Inter alone; a third face | CSS |
| Slot roll title | 11 §3.3; gallery/carterogunsola.md, arc-marumo.md | title swaps inside a one-line window | carousels, menus, project indexes | long headlines | CSS + JS |
| Changing-digit roll | 11 §4.1 · Digit roll; gallery/daddy-yankee.md, zrk.md | only changed digits roll | years, sourced counts, hours | unsourced numbers | CSS + JS |
| Read-along fill (one colour) | 11 §3.3; gallery/casa-momo.md, where-opportunity-takes-root.md | words go tint → ink by scroll | two statements per page | coloured front or word left in accent by accident | CSS / JS |
| Scale hand-off | 11 §3.3; gallery/polpharma-biologics.md | lead word shrinks into the paragraph | statement → body | the hero line | JS |
| T1 Rising arc | 11 §4 T1, §4.1; gallery/la-boite-a-slides.md | next ground rises as a wide arc | colour-slide pages: café, florist, events | practices | CSS + JS |
| T2 Material edge | 11 §4 T2, §4.1; gallery/daddy-yankee.md | trade-material silhouette rises over | bakery (crust), joiner (kerf), florist (stem) | law, tax; > 6 per page | CSS + JS |
| T3 Blinds | 11 §4 T3; gallery/chande-bootcamp.md | palette bands stack like shutters | hotels, studios, events | more than twice | CSS + JS |
| T4 Slice-over | 11 §4 T4, §4.1; gallery/preymaker.md | sticky panel's edge slices the old title | dishes, projects, salon looks | text-heavy sections | CSS + JS |
| T5 Seed grows | 11 §4 T5, §4.1; gallery/where-opportunity-takes-root.md, walton.md | thumbnail in a field grows to full bleed | hotel, winery, architect, florist | seeds that never grow | CSS + JS |
| T6 Window closes | 11 §4 T6; gallery/walton.md | full bleed shrinks, paper grows inward | end of a pinned chapter | the first border | CSS + JS |
| T8 Mask between words | 11 §4 T8, §7 I2; gallery/casa-momo.md | two-word name splits, film opens between | hero intro, two-word names | hero lines that must stay readable | CSS + JS |
| T9 Wedge from the mark | 11 §4 T9, §4.1; gallery/kiss-branding.md | flood leaves from the brand mark | the one flood, menu open | anything but the flood | 2D |
| T10 Ink dissolve | 11 §4 T10; gallery/daddy-yankee.md | noise-threshold mask reveals the next scene | café, print shop, winery, tattoo | practices | GL2 / 2D |
| T12 Through black, same spot | 11 §4 T12; gallery/kiss-branding.md | page cut keeps the title in place | multi-page sites | one-pagers | CSS + JS |
| T13 Signal cut | 11 §4 T13 and note; gallery/zrk.md, arc-marumo.md | static, blocks, `steps()` | machine or media concepts only (pending owner) | every calm trade | CSS / 2D |
| T15 Letterbox opens | 11 §4 T15; gallery/pragen-hatlen.md, huxley-saga.md | footage strip opens to full height | macro and workshop films | stills | CSS |
| T16 Defocus out | 11 §4 T16; gallery/polpharma-biologics.md | object blurs out as the page turns | object chapters, practices | text | CSS |
| T17 Stepped ground | 11 §4 T17; gallery/pragen.md | ground lightens one step per chapter | process chapters, pinned scenes | the same border as 06 §3.1 | CSS |
| T19 Fogged glass | 11 §4 T19; gallery/polpharma-biologics.md | old scene greys as a panel rises | practice, physio, spa | photos of people | CSS |
| T21 Re-formation | 11 §4 T21; gallery/la-boite-a-slides.md, polpharma-biologics.md | one 3D set re-arranges per section | florist, café, tax (07 §3.13) | more than four layouts | GL3 |
| T22 Flight to a place | 11 §4 T22; gallery/overworldaudio.md | camera flies to a marker, panel over live scene | hotel map, winery slope, architect | no 2D fallback | GL3 |
| Becoming loader | 11 §7 I1, I5; gallery/chande-bootcamp.md, where-opportunity-takes-root.md | loader turns into header or monogram | any page that needs a loader | numeric counters | CSS + JS |
| Logo-merge flood intro | 11 §7 I3; gallery/polpharma-biologics.md | logo shapes merge, dot floods to hero | brands with a two-part mark | > 2.5 s | CSS + JS |
| Diagonal wedge intro | 11 §7 I10; gallery/preymaker.md | hero film arrives through a slanted mask | film heroes | slow phones without poster | CSS |
| Data drawn on photos | 11 §5; gallery/where-opportunity-takes-root.md | hairline arcs and nodes carry each number | tax, winery, practice facts | decorative circles | 2D |
| Cut-out objects at three depths | 11 §5; gallery/casa-momo.md | the client's real objects float past | hotel, café, shop | stock cut-outs | CSS + JS |
| Living chrome (honest) | 11 §5; gallery/artemii-lebedev.md, zrk.md | one live detail: open now, hours | every page with hours | fake presence or telemetry | JS |
| Silence screen | 11 §6.2 item 2; gallery/kiss-branding.md, walton.md | ≤ 14 words alone before the loudest scene | every long page (≤ 2) | short pages | CSS |
| Bookend | 11 §6.2 item 5; gallery/preymaker.md, daddy-yankee.md | the opening returns in its end state | every journey | — | — |
| Taste test | 11 §11 · The taste test | our six moments next to three gallery sites | every critique round | — | — |

**Credits for well-known techniques.** 07 §3.9 god rays follow the volumetric-light-scattering post-process
published in *GPU Gems 3* (NVIDIA, 2007) with its usual density/decay/weight constants. 07 §3.2 and every
"domain-warped fbm" in this book use Inigo Quílez's domain-warping formulation. 02 §2 and §12 (OKLCH/OKLab
conversion and grading) use Björn Ottosson's OKLab. The `sin(dot(…)) * 43758.5453` hash is shader folklore.

---

## 2 · Catalogue: 30 artistic moments

Each moment is original to this handbook, tied to one trade (it transfers to its neighbours, 09 §9.15), and names
the technique rows above that build it. None uses a headline that changes face, weight, style or colour mid-line;
IMMERSION §3's "one word replaced by an image" is the only word-level move allowed, and only below the hero.
Moments are proposals, not measurements. Pick two per page (CRAFT-FLOOR §5) and write them into the score (00 §3).

### 2.1 Calm — slows the visitor down

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 1 | **The clearing pane** | GP practice | the frosted door glass clears one step per question answered (00 §6) | 05 §5 blur-in, 07 §3.20 lens | GL2 |
| 2 | **The waiting-room clock** | dental practice | a wall clock's second hand slows as the visit is explained, then sits at the appointment time | 05 §19, 05 §10 | 2D |
| 3 | **Ink settles** | tax advisor | a drop of ink in water stops swirling when the deadline section is reached; the calm water shows the date | 07 §3.8 fluid, damped | GL2 |
| 4 | **Linen breathes** | physiotherapy | a linen sheet over the treatment bench lifts and falls once per 8 s in the "first session" section | 07 §3.12 material, 05 §12 | GL2 |
| 5 | **Fog lifts off the lake** | lake hotel | in the arrival section the fog thins as you scroll and the jetty appears | 07 §3.17, 06 §3.1 | GL2 |

### 2.2 Warm and sensory — you almost smell it

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 6 | **The rising lid** | bakery | a proving basket's linen cover lifts slowly with scroll; underneath, the dough has doubled | 05 §12, 05 §14 | JS |
| 7 | **Steam writes the hours** | café | steam from the cup drifts into the shape of today's opening hours, then dissolves | 07 §3.1, 07 §3.17 | GL3 |
| 8 | **The candle count** | wine bar | candles light one by one down the page as the evening's dishes pass; the last one is the booking | 02 §9a, 05 §19 | 2D |
| 9 | **The sauce line** | restaurant | one sweep of sauce across the plate draws itself, becoming the divider into the menu | 05 §10, 06 §3.9 | CSS + JS |
| 10 | **Petals in the draught** | florist | when the visitor opens the shop door section, a few petals blow across from the left, lit by the window | 07 §3.13, 07 §3.1 | GL3 |

### 2.3 Precise — the trade's exactness becomes the image

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 11 | **The pencil ring** | joinery | the cross-section's last ring is drawn in carpenter's pencil: the visitor's piece (00 §7) | 07 §3.12, 05 §10 | GL2 |
| 12 | **Spirit level** | tiler | a bubble in a level drifts as you scroll and centres exactly on the services table | 05 §19, 05 §29 | JS |
| 13 | **Plumb line** | mason | a plumb bob swings into the page, settles, and its string becomes the column line of the next section | 05 §10, Verlet 2 points | 2D |
| 14 | **The torque click** | car workshop | the enquiry button clicks like a torque wrench at its setting: one visible snap on `--ease-snap` | 05 §24, 05 §25 | CSS + JS |
| 15 | **Paragraph by paragraph** | notary | a deed's clauses initial themselves in the margin as each is read | 05 §10, 01 §7.6 reading | CSS + JS |

### 2.4 Playful — a toy the visitor wants to touch

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 16 | **Scoop counter** | ice-cream parlour | each flavour you hover stacks a scoop on the cone; the cone tips at five | 07 §3.18, 05 §28 | GL3 |
| 17 | **Shelf you can tidy** | bookshop | spines lean when the pointer brushes them and straighten back slowly | 05 §29, 2D physics | 2D |
| 18 | **Paw prints** | veterinary practice | a line of small prints walks from the street door to the reception desk, scrubbed | 05 §10, 09 §9.4 route idea | 2D |
| 19 | **The flipped sign** | corner shop | the door sign flips from "Geschlossen" to "Geöffnet" at the real current opening time | 05 §29, live hours | CSS + JS |
| 20 | **Bike bell** | bicycle workshop | the main action is a bell: press rings a visible ring wave, and the sound plays only after an explicit opt-in | 05 §24, 06 §3.4 | CSS + JS |

### 2.5 Dramatic and nocturnal — one big moment of light

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 21 | **Forge glow** | metalworker | a bar heats from grey to straw to orange as the process scene scrubs; the colour is the temperature | 05 §12, 02 §9 | GL2 |
| 22 | **Oven door** | pizzeria | the oven mouth grows until the camera passes through into the menu (zoom-through) | 06 §3.8 | CSS / GL3 |
| 23 | **Last light on the slope** | winery | sunset runs along the real contour lines; the footer is the vineyard at dusk | 07 §3.19, 06 §3.1 | GL2 |
| 24 | **Stage light** | theatre or event venue | one spotlight finds the date of the next performance in an otherwise dark section | 07 §3.20, 02 §9a | GL2 |
| 25 | **Breaker panel** | electrician | rooms of a drawn house light up circuit by circuit; the last circuit is the contact form | 05 §10, 06 §3.4 flood | 2D |

### 2.6 Quietly proud — craft that does not shout

| # | Moment | Trade | What happens | Built from | Cost |
|---|---|---|---|---|---|
| 26 | **Thread count** | tailor | one seam stitches itself along the section border, stitch length true to the tailor's own | 05 §10, 04 §4.2 shared object | CSS + JS |
| 27 | **The patina** | restorer | a pointer lens shows the object before restoration under the finished one | 05 §30, 07 §3.20 | GL2 |
| 28 | **Proof marks** | print shop | crop marks and colour bars appear around each image as it settles, like a press sheet | 05 §2, 05 §10 | CSS |
| 29 | **The shoe last** | shoemaker | a wooden last turns slowly while the fitting steps scroll past; it stops toe-forward at the booking | 07 §3.10, 05 §13 | GL4 |
| 30 | **One word, one image** | hair salon | in a section headline (never the hero), the word for the cut is replaced by a small photo of the cut itself, same height as the capitals | IMMERSION §3, 03 §6 | CSS |

**Using the catalogue.** A moment belongs to the page only if it moves the variable or closes it. Moment 20's sound
and any other audio: off by default, opt-in, visible state (sound policy is still open, REVIEW §4). Every number a
moment shows (hours, dates, temperatures, stitch lengths) comes from `CONTENT-SOURCES.md`.
