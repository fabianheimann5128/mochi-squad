# Union Boulangerie — Follow the bread from the baker’s hands to a neighbourhood address

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://unionboulangerie.com/) · View Source, development and UX · analysed 2026-12-03

## The concept from top to bottom

The bakery treats the page as communal stationery. A working bakery is filmed, marked up like a notebook,
then reduced to practical cards that tell customers where to go. The changing variable is distance from
the counter.

1. The opening film shows production at arm’s length. Hands, flour, trays and pastry fill the view. Two
   branch links already give local visitors a short route.
2. One scroll down, the moving footage leaves a saturated blue page of type. A short statement takes the
   place of the film’s continuous action.
3. A wide sequence of process pictures enters from the paper section. Large and small frames show the
   workforce as well as the finished bread.
4. Close product photographs sit beside tiny explanatory notes and hand-drawn marks. Empty paper
   separates one observation from the next.
5. The location section changes medium. Separate framed branch photographs with address actions resemble
   snapshots pinned to a neighbourhood noticeboard.
6. A contact form sits between narrow photographic strips. The warm paper gives quiet, predictable
   positions to the fields.
7. The bottom returns to blue. Ingredient outlines collect across the field and the newsletter form
   occupies a subordinate position beneath.

## First 6 seconds

- At ≈0.3 s on a repeat desktop visit, the initial paint was a warm paper colour.
- At ≈0.9 s a narrow edge of footage appeared at the bottom of the field.
- At ≈2.3 s the full photographic frame showed a warm interior.
- At ≈3.2 s a worker occupied the frame. By ≈4.1 s the displayed packages and hands had changed.
- At ≈5.4 s the heading and small controls were readable over the process shot.
- Around the six-second boundary a consent panel appeared in that run. Its refusal action was exercised
  separately. The bakery film continued into later shots.

## Colour

Representative desktop scroll frames include photography. Similar JPEG bins have been grouped. The exact
interface blue is a measured CSS value.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#2259EC` | Blue manifesto, stickers and closing field | ≈29% |
| `#F2EEED` | Pink-tinged paper and light variants | ≈35% |
| `#747081` | Cool middle values inside process shots | ≈12% |
| `#C6BFB6` | Flour, stainless surfaces and image highlights | ≈11% |
| `#413D45`, `#F5D9BC` | Shadows and warm pastry values | ≈13% |

The page also sets text to `#55270A`, a dark baking brown. Small orange labels interrupt blue and paper.
Their exact area falls inside the mixed image bins.
The cold field emphasises warm crust and butter by temperature contrast. Orange and blue approach a
complementary pair. Giving them very different areas avoids an equal-strength colour vibration.
Distribution matters more than a single hero swatch. The form comes after the busiest photography and
returns to a soft ground. The strong blue only returns when the long page needs a firm ending.

## Colour psychology

- Brown pastry under real light supplies the appetite cue. Blue is a recognisable part of the bakery’s
  graphic identity, with no need to assign it a physiological effect.
- A strong blue can resemble printing or workwear. The photographed clothing and flour sacks support that
  association.
- In a German neighbourhood, a map link and an ordinary storefront photo can communicate everyday
  availability more directly than any particular colour.
- Orange looks like a small applied sticker here because it sits in a tight rectangle. Reusing the orange
  for a large warning panel would change that reading.

## Typography

| Role | Measured family | Desktop 1440 | Phone 390 | Desktop / phone tracking |
|---|---|---:|---:|---|
| Opening headline | Serial Blur, display sans | 40/40 px | 24/24 px | −1.6 / −0.96 px |
| Blue manifesto | Serial Blur | 72/72 px | 36/36 px | −2.88 / −1.44 px |
| Location heading | Serial Blur | 56/56 px | 32/32 px | −2.24 / −1.28 px |
| Body | Shinka, mono text face | 16/19.2 px | 14/16.8 px | −0.16 / −0.14 px |
| Handwritten aside | Kiddo, informal script | 16/19.2 px | 12/14.4 px | −0.8 / −0.6 px |

Siteinspire identifies Shinka Mono by Aeiou Tools and Serial Blur by Dum Dum Studio. Each foundry offers
commercial web licensing. Kiddo’s foundry and terms are nicht verifiziert.
[Shinka](https://aeiou.tools/purchase/shinka) · [Serial](https://dumdum.studio/collections/serial)
The closing phrase of the opening headline alternates between the main face and handwritten lettering
(not for us: owner's rule). Keep handwriting in a separate annotation when adapting the system.

## Transitions between sections

| Boundary | Trigger and visible change | Timing |
|---|---|---|
| Film → manifesto | Scrolling carries footage up and exposes a full blue field | Native displacement, with separate easing **nicht verifiziert** |
| Manifesto → team | An edge of process images connects blue to the pale paper | User paced |
| Team → product notes | The image sizes diverge as margins expand between close-ups | Native displacement |
| Notes → locations | The section resets to a central title, then framed branch photos | Scroll paced |
| Locations → enquiry | Snapshot cards leave the frame and narrow strips hug the form | Scroll paced |
| Enquiry → collection | The form ends and a solid blue field takes the entire width | Hard colour boundary, user paced |

## Animation and interaction catalogue

**Bakery film as an opening clock.** Cut together three different operations and let the headline remain
stable over the changing work. Preserve a photo for reduced motion.

```js
const stillOnly = matchMedia('(prefers-reduced-motion: reduce)').matches
if (!stillOnly) leadFilm.play().catch(() => {})
```

**Variable-weight navigation.** The navigation declares a 300 ms weight transition with an ease-in-out
curve (measured). Limit the change to the control as a whole; in our build use `--t-micro` / `--ease-quint` (adapted to house constants).

```css
.branch-link { transition: font-weight var(--t-micro) var(--ease-quint); } /* tokens 05 §0 */
.branch-link:is(:hover, :focus-visible) { font-weight: 650; }
```

**Ingredient collection.** Small ingredient illustrations recur on the journey and reappear as outlines
together at the end. The flour icon opened a detail popup in a separate pass and its collection control
was activated. The visitor can read the source without leaving the page.

```js
function markIngredient(id) {
  found.add(id)
  list.querySelector('[data-id="' + id + '"]').dataset.found = 'true'
}
```

**Branch snapshots.** Build one figure per address, attach the directions link to its caption, then tilt
only the decorative photo mount. The address itself stays level and selectable.

```css
.branch figure { background: white; padding: .6rem .6rem 1.5rem; }
.branch:nth-child(even) figure { rotate: 1deg; }
```

## Imagery and 3D

The hero cuts between workers, tools and ingredients, using medium views and tight crops. Lower pictures
shift from the intensity of a working surface to legible street-facing façades.
Product pictures preserve flakes, cut edges and the soft texture of cream. Mixed lighting makes the
bakery feel inhabited. The blue artwork and labels unify the photographs across different rooms.
The inspected page requested a 2D canvas context. The screen contains moving film, flat drawings and
photography. No WebGL context was observed.

## Phone

The opening headline wraps into a compact block rather than spanning three horizontal positions. Two
small branch actions stay near the bottom of the film, while language switching moves into a corner.
The note-and-image composition remains deliberately uneven. A cake can sit to one side with its caption
below while the next detail enters at a different width.
Shop cards turn into a vertical route past individual doors. The ingredient footer becomes a small grid
of outlined objects. The contact fields grow into a single readable path between them.
Measured phone scroll travel reached 8,407 px. Keep a direct directions link available at the top even if
the transfer project adopts a similar long narrative.

## Lessons for our studio

1. Identify the two most common local questions and answer both from the first view.
2. Film a real hand operation at a distance where its outcome remains legible on a phone.
3. Reserve the full brand colour for one statement and its return at the end.
4. Write annotations with the baker and attach them to the photograph where their subject is visible.
5. Give each branch a photograph a passer-by could recognise from the street.
6. Make the direction link its own stable control even if the photo mount is tilted.
7. Keep ingredient origins available as plain text alongside any collection interaction.
8. Assign the display, reading and annotation faces one job each.
9. Use a colour field to quiet the layout before presenting an enquiry form.

The weak imitation is a page of stickers with no ingredient knowledge, no identifiable doorway and an
elaborate game between the visitor and the opening hours. The neighbourhood information must work on its
own.

[Studio and type credits](https://www.siteinspire.com/website/13641-union-boulangerie)
