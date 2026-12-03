# Moke Valley Cabin — See one hillside through three apertures before stepping into the view

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://mokevalley.co.nz/) · Sons & Co. · analysed 2026-12-03

## The concept from top to bottom

The single variable is how much landscape the viewer can see. One photograph gives the cabin an address
in the terrain. Three separate openings turn the same terrain into something the guest has to assemble.
The desktop cover is a single 900 px spread. The 390 px version has a 2,636 px document. The following
sequence combines the phone scroll with a visit to the Cabin chapter on each viewport.

1. At desktop width the vertical centre line sets two different viewing distances. To the left, a
   building sits in a rectangular photograph surrounded by olive. To the right, three irregular pieces
   sit in white.
2. On the phone the white field comes first. The name occupies the top edge and a short line sits at the
   bottom. The landscape is initially confined to small islands between them.
3. At a phone scroll offset of 650 px the landscape occupies the width. Dense foliage and a light ridge
   finally join into a continuous scene.
4. At 1,300 px the olive ground enters below the trees. The page changes from looking across the hillside
   to looking at an image mounted on a coloured sheet.
5. The phone reaches its end at 1,792 px. A cabin portrait sits inside olive with a small position
   counter. Arriving at a building is the reward for the preceding landscape.
6. Opening the menu veils the photograph in olive and leaves fine contour outlines around the three
   apertures. Circled numbers are spread across the left field for six destinations. The Cabin chapter
   keeps the divided composition and replaces the first view with cabin footage and practical copy.

## First 6 seconds

- ≈0.7 s after the desktop response started, the two colour fields and edge type were visible.
- At ≈1.7 s the left frame was still an uninterrupted olive plane in the repeat visit.
- At ≈2.3 s the cabin photograph and three landscape fragments were present.
- By ≈6 s the underlying composition held. There was no visible countdown or mandatory entry button.
- Capture timing includes network and decode time. A deliberate delay before painting the photographs is
  nicht verifiziert.

## Colour

Desktop cover, averaged over four settled scroll checks of the same spread. Flat colours are CSS values.
Image colours are representative JPEG clusters.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#FFFFFF` | Paper around the three apertures | ≈37% |
| `#606839` | Olive mount on the cabin side | ≈22% including near matches |
| `#21221B` | Shadow and dark tree masses | ≈15% |
| `#ADB0AA` | Mountain, sky and pale stone | ≈9% |
| `#6A6C54` and nearby greens | Mid-value terrain and mixed image edges | ≈17% |

The broad warm olive and the cool pale ridge make Itten’s warm–cool contrast visible inside a low-chroma
range. White increases the apparent depth of each dark fragment by surrounding it with an unbroken high
value.
At the cabin, computed background values include timber brown `#514034` and light sand `#E3D8BE`. Those
colours extend the building materials into the interface. A separate bright action colour plays no
prominent part in this spread.

## Colour psychology

- Olive resembles dry hillside grass because actual grass occupies the neighbouring photograph. Its
  meaning here is tied to a place that the visitor can see.
- White margins suggest a photographic print or field notebook. That interpretation describes an
  editorial convention, not a measured booking effect.
- For a German guest, the dark green and stencil could also recall outdoor equipment or military surplus.
  A visible domestic interior and the size of the cabin give the colours a more specific reading.
- To test the idea for a rural hotel, remove the name and ask whether a guest can still distinguish this
  landscape from a generic alpine stock image.

## Typography

| Role | Family and classification | Desktop 1440 | Phone 390 | Tracking |
|---|---|---:|---:|---|
| Name | Macan Stencil, stencil grotesk | 22.5/22.5 px | 16.25/16.25 px | 1% |
| Numbered menu | Macan Stencil | 19/22.8 px | 19/22.8 px | 1% |
| Cabin prose | Macan Stencil | 15/21 px | ≈11.38/15.93 px | 3% |
| Image position | Macan Stencil | Hidden in cover sample | ≈11.38/16.25 px | 3% |

Computed tracking is given in the browser’s percentage notation. TIGHTYPE publishes Macan and Macan Mono
as commercial families. Siteinspire also lists Macan Mono. Its use on the measured text above is nicht
verifiziert. [TIGHTYPE](https://tightype.com/typefaces/macan-mono/)
The name holds its position while imagery changes. The tiny type leaves room for the mountain. The phone
body measurement exposes the cost of applying the same scale to reading matter.

## Transitions between sections

| Boundary | Trigger and movement | Timing |
|---|---|---|
| White apertures → continuous landscape | Phone wheel/touch enters the next full-width image | Distance-driven, user paced |
| Landscape → olive mount | A hard horizontal colour edge enters from below the photograph | No independent tween visible |
| Olive mount → cabin portrait | The generous top margin delays the image within the same scroll | User paced |
| Cover → menu | Opening the menu fades the picture toward olive, exposes contour outlines, and places six numbered destinations across the spread | The intermediate state was visible ≈0.5 s after a click. Total duration and easing **nicht verifiziert**. |
| Cover → Cabin | Menu link opens a chapter that reuses the split and adds information | Navigation latency and easing nicht verifiziert |
| Cabin exterior → interior | The imagery advances inside a stable frame | Time-based footage, exact shot lengths nicht verifiziert |

## Animation and interaction catalogue

**Three openings, one landscape.** Keep all apertures inside one clipping definition so their image
registration survives resizing. Rebuild the shapes from the client’s own terrain.

```css
.fragments { clip-path: url(#local-ridge-shapes); }
.fragments img { width: 100%; height: 100%; object-fit: cover; }
```

**A two-page spread becomes a route.** Lay out the stations as actual elements in reading order. Give the
small screen a full-image station between the mask and the framed portrait.

```css
.spread { display: grid; grid-template-columns: repeat(2, 1fr); }
@media (max-width: 46rem) { .spread { grid-template-columns: 1fr; } }
```

**Landscape-to-menu overlay.** Keep the same silhouette positions. Fade the landscape behind the
navigation and draw a high-contrast outline so the before and after frames visibly belong together.

```css
.map.is-open .photo { opacity: .08; }
.map .photo { transition: opacity var(--t-ui) var(--ease-soft); } /* tokens 05 §0 */
```

**Stable chapter film.** Change the shot inside one box and keep captions outside the moving pixels where
contrast is uncertain. Use a poster for reduced motion.

```js
if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
  cabinFilm.pause()
}
```

## Imagery and 3D

- The portrait places the dark building below a bright mountain face. That establishes scale without a
  diagram or aerial fly-through.
- The white spread makes foliage, rock and sky legible as materials. Three openings preserve differences
  in silhouette that a rectangular contact sheet would lose.
- The Cabin chapter includes exterior, valley and interior views. Dark cladding and window openings
  repeat the language of apertures already introduced.
- No canvas or WebGL context appeared on the inspected cover or Cabin chapter. The depth in the pictures
  is photographic.

## Phone

The desktop median is a hard cut between two simultaneous viewpoints. Phone composition gives those
viewpoints an order and supplies a continuous, full-bleed view between them.
The 390 px frame has space for a single centred name, a small menu affordance and a counter near the
cabin. The wide two-column menu is absent from the closed cover.
At 650 px of displacement the imagery communicates without any long paragraph. In a reproduction, place
occupancy and accessible arrival information in a separately readable location.

## Lessons for our studio

1. Photograph the approach, the threshold and the interior on the same visit so a visual route survives
   editing.
2. Select one ridge or roof geometry that gives the aperture a reason to exist.
3. Put the widest geographical view between two tighter views on phone.
4. Allow an entire panel to use one site-specific mid-value colour sampled from an ordinary day.
5. Give a two-person property a concise occupancy and amenities panel in the second chapter.
6. Test the menu on the first frame, before the imagery has decoded.
7. Give visitors a still image and chapter links if motion is reduced.
8. Enlarge cabin facts beyond the observed phone size when reproducing this pattern for guests: body 17–18 px (adapted to house constants).
9. Keep the aspect ratio of cottage photographs consistent between menu destinations.

An imitation fails when the shapes could have been applied to any hotel. A bank of anonymous masks, a
delayed booking link and tiny room facts turn a distinct landscape into extra work for the guest.

[Gallery credit and type references](https://www.siteinspire.com/website/13384-moke-valley-cabin) · [Cabin chapter](https://mokevalley.co.nz/cabin)
