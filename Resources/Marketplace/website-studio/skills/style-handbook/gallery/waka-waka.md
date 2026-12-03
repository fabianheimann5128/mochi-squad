# WAKA-WAKA — A chair sits between the two halves of its maker’s name

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://wakawaka.world/) · MOUTHWASH Studio · analysed 2026-12-03

## The concept from top to bottom

The homepage resembles a single printed furniture poster. Its visible variable is scale. The name expands
almost to the paper edge, while the chair is close enough to inspect the joint
and the curve of its back.
Shin Okuda’s Los Angeles furniture workshop makes the objects. The separate index gives the poster a
practical counterpart for people who want to compare models.

1. The first large block of black lettering takes up most of the opening width. The navigation and local
   time fit in the much smaller band above.
2. As the page advances, a full chair photograph replaces the letters as the largest object. A smaller
   companion image supplies a second angle or material treatment.
3. By a desktop scroll offset of 710 px, the two image sizes dominate. Their relative scale produces the
   hierarchy without a conventional product-card border.
4. Near 1,420 px the second half of the name enters under the chairs. The identity can be read across the
   length of the page as well as across its width.
5. The home document ends at 1,528 px of displacement. The product class, city, contact and credits fit
   into a narrow horizontal register below the type.
6. The Index opens a named furniture catalogue. On desktop product numbers, names and measurements occupy
   aligned columns. Hovering a row makes its object visible.

## First 6 seconds

- At ≈0.7 s in the repeat desktop run the screen was pale and nearly empty.
- At ≈1.4 s two pale instances of the name occupied different heights.
- At ≈2.3 s they had darkened, still surrounded by considerable negative space.
- At ≈3.2 s a complete miniature poster was identifiable in the centre.
- At ≈4.5 s the name and the picture frames held while the images resolved.
- Close to ≈6 s a chair began to occupy one of the grey image positions. A separate visit showed the
  poster subsequently expanding to the viewport.
- The mobile capture already had both words at ≈2.1 s and a readable chair by ≈3.5 s. These are session
  observations. Asset load time affected the sequence.

## Colour

Desktop sample combines the four home scroll positions, with product photography included. The ground
shifts slightly between the cover and the index.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#EBEBE3` | Warm light paper and close variations | ≈37% |
| `#C3C2BC` | Mid-grey photo backdrop | ≈21% |
| `#242426` | Dense heading ink and image shadows | ≈15% |
| `#B4ADA4` | Warmer middle values around furniture | ≈9% |
| `#D2D1CD` and `#544C44` | Pale highlights and darker material details | ≈18% |

The catalogue’s measured CSS paper is `#EDEAE4`. Its yellow component softens the transition from a
plywood chair to the surrounding page. The opening photograph can change across visits, so the
photographic share varies with the featured object.
Itten’s light–dark contrast holds the poster together. A large quantity of neutral paper makes the much
smaller area of honey-coloured timber perceptually important without a saturated accent.

## Colour psychology

- A neutral workshop-photo background lets an architect judge silhouette and finish. The page can
  communicate care through the visibility of the construction.
- Warm paper resembles a printed product sheet. It gives the small manufacturer some of the authority of
  a catalogue without claiming certification.
- In Germany the ordering numbers and dimensions could recall a trade supplier’s *Werkverzeichnis*. That
  interpretation depends on the information being accurate and consistently formatted.
- Beige alone does little to explain woodworking. The identifiable end of the cylinder and the actual
  colour of the plywood supply the meaning.

## Typography

| Role | Family | Desktop 1440 | Phone 390 | Desktop / phone tracking |
|---|---|---:|---:|---|
| Poster word | Waka Sans, bold grotesk | 560/448 px | ≈149.07/119.25 px | −50.4 / ≈−13.42 px |
| Brand utility | Waka Sans medium | 14/14 px | 10/10 px | −0.42 / −0.30 px |
| Catalogue heading | Waka Sans bold | 80/80 px | 40/40 px | −3.2 / −1.6 px |
| Catalogue product | Waka Sans medium | 24/24 px | 20/20 px | −0.48 / −0.40 px |
| Dimensions | Domaine Text, text serif | 24/24 px | No visible dimensions in compact index | −1.2 px desktop |

Waka Sans is the loaded CSS name. Its maker and licensing terms are nicht verifiziert. Domaine Text is a
commercial family from Klim with a separately published web licence. [Domaine
Text](https://klim.co.nz/fonts/domaine-text/) · [Web licence](https://klim.co.nz/licences/web-fonts/)
In the headline the extreme negative tracking makes four letters into one shape. It would close the
counters in a longer business name. The small catalogue type is set much more openly.

## Transitions between sections

| Boundary | Trigger and appearance | Timing and easing |
|---|---|---|
| Empty paper → miniature | First visit, the two words gain ink and the poster assembles | ≈1–4 s in the observed pass, with easing **nicht verifiziert** |
| Miniature → full poster | Cover opens once the composition is established | Separate expansion observed. Exact duration **nicht verifiziert**. |
| First word → chair → second word | Native scroll along one continuous sheet | User paced, no independent section tween |
| Second word → footer | Small facts enter at the lower edge | Native flow |
| Catalogue row → preview | Pointer enters a different product row | Preview follows selection. Exact fade duration **nicht verifiziert**. |

## Animation and interaction catalogue

**Poster-scale entrance.** Scale a grouped composition from the same origin. A brief transition after the
first image decodes is sufficient for a small workshop.

```js
await leadImage.decode().catch(() => {})
poster.animate([{ transform: 'scale(.46)' }, { transform: 'scale(1)' }],
  { duration: 1000, easing: 'cubic-bezier(.16,1,.3,1)' }) // --ease-out, --t-reveal (adapted to house constants)
```

**Wordmark bookends.** Put the gallery between two display elements in normal flow. Expose one complete
business name to assistive technology.

```css
.poster-word { font-size: clamp(6rem, 39vw, 35rem); line-height: .80; }
.poster-word { letter-spacing: -.085em; }
```

**Catalogue row preview.** Pair a product link with a thumbnail. Update a shared preview on keyboard
focus as well as on pointer entry.

```js
for (const row of productLinks) {
  for (const event of ['focus', 'pointerenter']) {
    row.addEventListener(event, () => { preview.src = row.dataset.photo })
  }
}
```

## Imagery and 3D

The upright chair faces the viewer at a slight angle so the back, seat, rails and legs can all be
identified. The second photograph shows what changes when the same object is seen in another finish or
closer crop.
Diffuse light keeps plywood grain visible and preserves edges against grey. The shots have a common
camera height and ground plane, making the comparison useful to a furniture buyer.
No WebGL context appeared on the home or index in either viewport. The visual weight comes from actual
furniture photographs and the size of the type.

## Phone

The desktop homepage is 2,428 px tall. The phone document measured 928 px, only 84 px longer than the
viewport. The layout changes from a vertical reveal to a near-complete poster.
The large chair crop takes the middle. Both instances of the name remain close enough to be read as a
pair, and small footer facts sit below.
The phone index retains the number and model, while detailed measurement columns drop out of the visible
list. A small preview can overlap the names. The model link needs a usable touch target even when the
preview is present.

## Lessons for our studio

1. Choose one object with an identifiable silhouette before commissioning the cover photograph.
2. Shoot a second view that answers a practical question about finish, construction or scale.
3. Treat the maker’s name as a framing device only if its length and shape can sustain the layout.
4. Start with a two-column catalogue of names and identifiers. Add a measurement column at a width that
   supports it.
5. Keep the preview outside the hit area of its product row.
6. Put image credits directly under the associated photograph.
7. Test the poster before images arrive. The two empty frames should still reserve the correct height.
8. Test the mobile cover as one assembled image as well as one viewport of a long page.
9. Pair an expressive home with a plain index that can answer a repeat customer’s question quickly.

The weak imitation is a gigantic word over stock photography followed by another gigantic word. The chair
must need both the large view and the precise index for this arrangement to earn its space.

[Curatorial and studio credit](https://www.siteinspire.com/website/13414-waka-waka) · [Furniture index](https://wakawaka.world/catalogue)
