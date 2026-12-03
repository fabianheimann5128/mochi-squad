# London Architectural Hardware — From a glowing billet to the detail on a completed building

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://www.londonah.com/) · Dazze Studio · Awwwards Honorable Mention, 2025-02-28 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/london-architectural-hardware)

## The concept from top to bottom

A specifier sees three different kinds of evidence in order. Fabrication establishes a capability, finished buildings establish where it has been used, and isolated hardware lets the reader compare the components.

The visible variable is scale of reference. The screen moves from a detail on a workbench to the building and finally back to fittings photographed one at a time.

1. A wide workshop film sits inside a narrow white frame. A piece of red-hot metal is visible against the dark machinery, with the caption at lower right.

2. A short, large-type introduction takes over the white page. A strip of completed buildings moves the scale abruptly from centimetres to metres.

3. A muted olive contact band separates this architectural evidence from the hardware selection. Its repeated invitation remains legible at either edge.

4. Handles, plates and knobs appear on pale fields. Using a common baseline makes the difference between a lever and a round fitting immediately legible.

5. A journal changes the comparison format to photo, date, headline and synopsis. One wide photo of the city returns the reader to architectural scale.

6. A second contact band draws the eye across the page, then an olive footer contains the company address and service routes.

## First 6 seconds

The first sampled desktop frame at navigation commit was white. At ≈0.8 s, the black media field and the small header mark had appeared.

At ≈2.3 s hot metal was visible in the field and the lower-right caption had arrived. At ≈4.2 s the glowing piece turned relative to the frame.

At ≈5.8 s the workshop film cut to a darker tool shot. In another fresh session the desktop black poster remained longer. Video readiness affects how soon the fabrication process can be seen. No cookie notice appeared in either visit.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#FDFDFD` | ≈49% | Almost-white specification sheet and space around finish samples. |
| `#060606` | ≈15% | Ink and the darkest part of the workshop footage. |
| `#575E53` | ≈17% | Representative olive in the bands and final contact panel. |
| `#B6AAA0` | ≈8% | Stone, brass highlights and mid-light construction surfaces. |
| `#D8D6D1` | ≈7% | Neutral product plates and pale facade details. |
| `#89745D` | ≈5% | Warmer metal, brick and exterior details. |

The brightest red is inside the manufacturing film. Its importance comes from a hot surface taking up only a small fraction of a dark frame, an example of contrast of extension.

The navigation stays near-neutral while the red remains in the film. Relative to the grey photographs, olive is enough of a hue change to mark the contact field while preserving a sample-book reading.

## Colour psychology

The contrast between heat and cool neutral paper links workshop labour with the precision a specifier needs. An orange interface would have made it harder to distinguish the hot material from the surrounding product language.

In a German workshop, red on machinery can carry a safety meaning. An image of heated metal and a red status control occupy different contexts. A local adaptation should keep operational status text explicit.

## Typography

The live family is named Helvetica Neue. Chrome identified the rendered face as HelveticaNeue-Light. It is a neo-grotesque sans. Monotype records Stempel’s redesign for Linotype. Commercial web licensing applies to its retail versions. The site’s delivery licence and individual agreement are **nicht verifiziert**. [Monotype type library](https://www.monotype.com/fonts/library)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Workshop headline | 54 / 64.8 px | 24 / 28.8 px | normal, weight 300 |
| Introductory paragraph styled as headline | 41 / 49.2 px | 18 / 21.6 px | normal, weight 300 |
| Shop route | 14 / 20 px | 12 / 18 px | normal, weight 300 |

The thin setting occupies the corner of the film without masking the tooling. The introductory paragraph uses the same family at a width generous enough to read as a single thought.

Plain small navigation and compact captions keep product photography dominant. The conspicuously animated text is the contact band, which operates at an entirely different scale.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Film → introduction | Movie leaves the frame and an unboxed statement enters above the projects. | Scroll-coupled. No independent ease isolated. |
| Introduction → buildings | Building photographs rise on a light field beneath the textual block. | Live project-entry wrapper, 600 ms linear opacity and transform. |
| Buildings → olive band | A moving contact line cuts across the edge of the architectural grid. | Scroll entry, horizontally looping independently. |
| Band → hardware | The olive bar exits to pale product photographs on equal centres. | Scroll-bound, no overlay. |
| Hardware → journal | Frontal objects give way to larger photographs with denser captions. | Live journal-entry wrapper, 600 ms linear opacity and transform. |
| Journal → second contact band → footer | A second line of moving text gives way to solid olive. | Native scroll for the cut. Loop period **nicht verifiziert**. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Workshop film aperture | A moving metalworking detail occupies a stable inset frame on load. | `film.style.objectFit='cover'; film.muted=true; film.playsInline=true` with a representative forge poster. |
| Building-to-part comparison | Progress through the page exchanges four building images for consistently staged fittings. | `.hardware img { width:100%;aspect-ratio:1;object-fit:contain }` inside a track of equal cells. |
| Contact ticker | A repeated enquiry line travels through a narrow contrasting band. | `line.animate([{transform:'translateX(0)'},{transform:'translateX(-50%)'}],{duration:28000,iterations:Infinity})`. |
| Project rail | Multiple architectural views share a horizontal row. On phone a single project takes priority. | `.projects { display:grid;grid-auto-flow:column;grid-auto-columns:var(--card);overflow-x:auto;scroll-snap-type:x proximity }`. |
| Journal plate reveal | Changing from isolated objects to built context signals a switch from buying to learning. | `.journal { display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,22rem),1fr)) }`. |
| Rising project and fitting plates | When a product, case or article nears the viewport, its full card rises and becomes opaque over 600 ms, linear. | `plate.animate([{opacity:0,translate:'0 12px'},{opacity:1,translate:'0 0'}],{duration:1000,easing:'cubic-bezier(.16,1,.3,1)'})` (`--ease-out`; opacity done within 40 %, 05 Rule 0.1) on first intersection. Linear is measured on the site, not for our reveals (adapted to house constants). |
| Retracting navigation | Downward travel moved the desktop navigation out of its header. The transform reported 500 ms ease-in-out. | `.nav[data-away=true] { translate:0 -100% }` with `transition:translate var(--t-ui) var(--ease-quint)` (adapted to house constants). Restore it on keyboard focus. |

The movie contains real material changing under a tool. A freeze-frame still needs enough contrast against white caption text, particularly during the brightest part of the billet shot.

Expose contact with a static link as well as a moving line. A reduced-motion version can leave the line aligned with the product grid.

## Imagery and 3D

Large photographs establish the facade and site around a finished project. Product photographs remove this environment so the specifier can compare the outline of each fitting.

Warm reflected light on metal and cool painted backgrounds separate profile from finish. Keep product lighting constant when the visitor is comparing finishes.

No WebGL context appeared during the inspected route. The principal immersive surface was the film.

## Phone

Tall portrait footage crops the workshop tighter. The caption still occupies its lower-right edge, at less than half the desktop font size.

The project area leads with one building. The fittings reorganise into two columns, keeping adjacent handles near each other for comparison.

The journal presents one large article above the next. The contact strip and olive footer preserve the rhythm despite the smaller number of simultaneous images.

## Lessons for our studio

1. Film the part at one visually significant moment in manufacture.

2. Shoot a still from the same workshop setup for the no-video state.

3. Keep the location, result and specification in three separate image types.

4. Frame the finished building far enough back to identify its use.

5. Photograph individual components from matching angles on equal fields.

6. Use one enquiry treatment between examples and again after the journal.

7. Show two distinct fittings next to each other on a phone.

8. Write captions that distinguish component, finish and installed location.

9. Provide the company’s direct contact information below the travelling message.

**Where imitation breaks down.** A dramatic forge film followed by generic case studies only establishes mood. The sequence earns its scale changes when photographed components can be traced to credible applications.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 4,461 and 4,402 CSS px. Approximate film and intro timing varies with media delivery.
