# Claude Type — Each face gets a specimen, a real commission and a way to buy

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://claudetype.com/) · International Magic Studio and 27b, UX/UI · 27b and Nicolas Garnier, development · Margot Lévêque, type design · analysed 2026-12-03

## The concept from top to bottom

The face itself changes role as you scroll. An ornamental letterform first appears as an object of
desire, then as an instrument a designer can use. The repeated unit is one type family and its
applications.
Measure the changing ratio of isolated type to contextual imagery. Some views isolate one swash against
an almost empty card. The next view makes it compete with garments, people, packaging or a book cover.

1. Three tall images with rounded arch tops build a shop window. The desktop visitor can compare three
   commissions at once. The phone begins with the middle portrait.
2. The arches leave the view and a pale, softly coloured interval introduces the collection. That
   interval clears the eye of the images’ different colour temperatures.
3. The Romie feature sets a large ornamental sample on light paper, with the family identity and style
   count nearby. Explore, trial and purchase affordances are subordinate to the specimen.
4. Editorial commissions in different proportions fill an irregular grid. A deliberate alternation of
   solid, photographic and typographic tiles slows down the reading.
5. The Kalice feature resets the eye on a dark field. A full-width fashion image follows and smaller
   examples return at different sizes.
6. Ninna receives a light specimen farther down. The repeated sequence lets a returning visitor recognise
   a family launch before reading its name.
7. Trial and correspondence cards give way to a comparatively conventional footer. The closing decorative
   lettering recalls the opening product without asking for another decision.

## First 6 seconds

- At ≈0.6 s a pale grey field occupied the desktop screen.
- Around ≈0.9 s the compact consent strip appeared at the lower edge.
- By ≈1.4 s the three arches were faintly visible as a group.
- At ≈2.3 s they had reached full image contrast and the central navigation was visible.
- The arrangement held through ≈4.9 s in the separate time-stamped run. In the first visit it remained
  recognisable at the six-second boundary.
- The refusal action dismissed the consent strip. The gallery itself required no entry click.

## Colour

Desktop figures aggregate 24 scroll stops across the long home page. Representative cluster centres
include lighting and the coloured artwork inside individual thumbnails.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#E5E4DF` | Warm grey gallery floor and related near matches | ≈28% |
| `#F7F6F4` | Pale specimen, forms and footer | ≈12% |
| `#070404` | Black specimen cards, dark print and image shadows | ≈14% |
| `#886E64` and `#482828` | Skin, burgundy, hair and red-brown commissions | ≈23% |
| `#BAB6AB`, `#D7DBD3`, `#ECD9CD` | Muted imagery and warm highlights | ≈23% |

The interface ground resolves to `#E7E4E0` in computed styles. A light specimen surface resolves to
`#FCFBF7`. Raster sampling shifts both values slightly.
This is Itten’s contrast of extension. A hot pink garment or turquoise sleeve can command a whole screen
for one chapter, yet neither hue needs to become the interface accent.
Dark-to-light alternation identifies family changes even when someone scrolls too quickly to read the
specimen.

## Colour psychology

- The muted surrounds borrow an editorial convention familiar from fashion publishing. It allows
  unrelated art directors’ palettes to retain their own voice.
- The black family card suggests an evening or luxury setting because the neighbouring imagery places it
  in fashion and beauty. Black has no fixed commercial meaning in isolation.
- French fashion-house language can be legible to German designers familiar with specimen books. Other
  readers may interpret a cream fashion spread as clothing retail until the product name becomes
  explicit.
- Presenting the family and style count in ordinary type gives those readers an immediate clue about what
  is actually sold.

## Typography

| Role | Family or rendering | Desktop 1440 | Phone 390 | Tracking |
|---|---|---:|---:|---|
| Opening headline | MagicUIPro, UI sans alias | 18/25.2 px | 18/25.2 px | 0.18 px |
| Opening label | MagicUIPro | 11/11 px | 11/11 px | 0.22 px |
| Menu or cart | MenuFont, UI alias | 14/22.4 px | 14/22.4 px | 0.28 / 0.01 px |
| Specimen identity | MagicUIPro | 18/25.2 px | 18/25.2 px | ≈−0.04 px |
| Footer legal line | MagicUIPro | 11/11 px | 9/9 px | ≈0.02 px |

Romie, Kalice and Ninna are Claude Type’s ornamental commercial families, designed by Margot Lévêque. The
foundry publishes its licensing terms. The measured UI aliases’ foundry and separate licence are nicht
verifiziert. [Foundry](https://claudetype.com/about) · [Licensing](https://claudetype.com/licensing)
The large rendered specimens have varied sizes and substantial overhanging glyphs. A single computed
headline size for lettering baked into the displayed visual is nicht verifiziert.
A small category line sits above the opening headline.
The word shapes carry the motion: curves, steep thick–thin transitions and extended swashes change from
family to family while the caption voice stays constant.

## Transitions between sections

| Boundary | Trigger and movement | Timing |
|---|---|---|
| Grey field → three arches | Initial content resolves progressively into contrast | ≈1–2.3 s in this run |
| Arches → collection introduction | Scrolling carries solid photographs into a soft multi-hue field | Distance-driven |
| Introduction → Romie → examples | The isolated specimen fills the page, then image rows enter | User paced |
| Examples → Kalice | Grid gives way to a single dark specimen and a full-width image | Native or smoothed travel. Curve **nicht verifiziert**. |
| Kalice → Ninna | Repeated grid ends in a pale reset with a new large sample | User paced |
| Last family → trial and footer | Rectangles contract to compact tools while the light page holds | Scroll paced |

## Animation and interaction catalogue

**Arched shop window.** Frame three images in equal vertical bays, with a radius large enough to close
the top. Add one clean opacity transition after the first image is ready.

```css
.window img { width: 100%; aspect-ratio: 2 / 3; object-fit: cover; }
.window img { border-radius: 50% 50% .4rem .4rem / 33% 33% .4rem .4rem; }
```

**Specimen-to-commission rhythm.** Give each family a repeatable structure with one image allowed to span
the complete grid. A family change is marked by a new ground colour.

```css
.commissions { display: grid; grid-template-columns: repeat(6, 1fr); gap: .75rem; }
.commissions > * { grid-column: span 2; }
.commissions > .lead { grid-column: 1 / -1; }
```

**Persistent compact navigation.** Float a restrained menu on an opaque-enough background. A measured
link declares a 150 ms colour transition with a standard ease-out-like curve.

```css
.collection-nav { position: sticky; inset-block-start: .6rem; width: fit-content; }
.collection-nav a { transition: color var(--t-micro) var(--ease-soft); } /* tokens 05 §0 */
```

**Paired specimen actions.** Keep details and purchase actions together inside the specimen boundary so
the alternatives travel with the family under consideration.

```css
.specimen { display: grid; grid-template-rows: auto 1fr auto; }
.specimen-actions { display: flex; justify-content: center; gap: .4rem; }
```

## Imagery and 3D

The arches combine fashion photography and printed work. Curated examples include a beauty portrait,
bags, graphic applications and small pieces of printed matter. Several tiles use type as the entire
image.
The displays alternate shallow high-key portraits with darker, heavily cropped images. Setting each art
direction on warm grey limits the amount of brand-colour matching needed.
Only a 2D context was recorded. No WebGL scene was observed in the inspected route. Some apparent depth
comes from the silhouette of the arch, photography and typography with extreme contrast.

## Phone

The opening sacrifices the two lateral images so the central portrait can be large enough to read. The
navigation becomes a menu control, centred identity and cart.
Inside each family, a specimen nearly fills the width. Full-width fashion images often become tall crops
and examples can still occupy two columns, so the editorial beat survives the narrower field.
A 10,698 px phone document replaces the 16,915 px desktop page. The smaller total height reflects
different selection and composition as well as a reduced width. The desktop trial action was absent
beside Explore and Buy in the sampled phone card.

## Lessons for our studio

1. Decide what counts as a specimen and what counts as evidence of use before laying out a product page.
2. Give every product family exactly one uninterrupted sample on a plain background.
3. Photograph the same material in a real commission to show how it behaves beyond the catalogue.
4. Repeat the order of information across all three families.
5. Change background value when a new family enters, even if the collection shares one overall brand.
6. Give speculative display lettering ample room above and below for overshoots.
7. Design a first-choice phone image instead of scaling a three-image contact sheet until it becomes
   illegible.
8. Keep ordinary navigational words in one readable family throughout the shop.
9. Keep printable trials, price and licensing links out of the way of the specimen while making them easy
   to locate.

The imitation fails when every tile acquires an arbitrary outline and the visitor cannot tell which
family is on sale. Shape and colour should support comparisons that matter to an actual buyer.

[Project team’s launch credit](https://www.linkedin.com/posts/27bureau_congrats-on-the-launchmargot-l%C3%A9v%C3%AAque-meet-activity-7421865862879641600-rW_p) · [Founder’s account](https://margotleveque.substack.com/p/how-i-built-claude-type) · [Curatorial listing](https://www.siteinspire.com/website/13351-claude-type)
