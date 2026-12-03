# David Whyte Experience — Reading a landscape as a page of poetry

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live experience](https://davidwhyte.com/experience/) · Immersive Garden · Awwwards Site of the Day, 31 December 2024 · analysed 3 December 2026

## The concept from top to bottom

The paper is the constant. The distance between the reader and the painted landscape is the variable.
A verse-sized column in a broad field gives the picture room to finish an idea after the text.

1. The first settled spread places a green tree on the right, with a slender column of verse well left of centre.
2. A scroll moves the tree out of its privileged position. Small painted landforms appear as islands in a pale field around the next lines.
3. The low horizon travels under the text. A stationary reader can still inspect brush edges and a distant architectural silhouette.
4. The scenic route gives way to a subscription introduction. Its left-aligned text uses the same breathing room as the poetry.
5. The emphasis moves right for the list of archive benefits. A low painted bridge or viaduct continues behind the page.
6. The questions become discrete editorial rows. The ending exchanges these small repetitions for two large text links over the same washed ground.

## First 6 seconds

1. A dark field and a fine signature were visible in the opening capture.
2. Pale paper replaces the dark field. A thin circle holds a small loading message in its centre.
3. The supporting line under the circle sets up the archive. There is no need to read a changing percentage.
4. The tree and verse are the first settled content. Completion in the first 6 s was **nicht verifiziert**.

The signature, ring and tree are three different scales. They do more work than a line of celebratory copy could.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#E6E7E2` | ≈64% | Paper and broad light wash |
| `#D8DAD6` | ≈22% | Clouded backing and soft transitions |
| `#BCBFBA` | ≈9% | Receding land and stone |
| `#939586` | ≈3% | Olive foliage and darker wash |
| `#030303` | ≈1% | Deepest lettering and controls |
| `#303030` | ≈1% | Secondary edges and ink |

The opening green has a specific address in the tree. The later sky blue spreads out without taking over the page.
In Itten’s terms, the main contrast is light against dark. Low saturation leaves enough difference between the ink and the almost-colourless setting.
The muted ground can swallow a thin rule. Test interface text on the most active part of the picture it can cross.

## Colour psychology

Cream, graphite and olive can evoke an illustrated book in a European literary setting.
The link to poetry is carried by the recognisable forms of paper, ink and a reading column.
Germany has traditions of illustrated nature writing, but there is no evidence here of a distinct German emotional response.
Treat calm as an interpretation. Nobody’s reading speed or preference was measured.

## Typography

Canela Text is a commercially licensed text face with flared, serif-like forms. Roobert is Displaay’s commercial geometric sans.
The deployment’s contract terms are **nicht verifiziert**. [Canela Text](https://commercialtype.com/catalog/canela/canela_text) · [Roobert](https://displaay.net/typeface/roobert-collection/roobert/)

| Rendered role | 1440 px | 390 px |
|---|---|---|
| Archive section heading | 52 / 64.48 px | 52 / 64.48 px |
| Benefit title | 32 / 40 px | 32 / 40 px |
| FAQ question | 32 / 38.4 px | 20 / 28 px |
| Ending author link | 86 / 86 px | ≈49 / 49 px |

The measured editorial roles use normal tracking. The 20 px navigation wordmark uses −0.5 px.
Poem lettering inside the visual scene did not expose a reliable CSS size. Its precise metrics are **nicht verifiziert**.
The containing scene travels while the rendered words retain an upright baseline.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Signature → ring → painting | Initial load replaces black with paper and resolves into the illustration. | Asset-dependent. The exact curve is **nicht verifiziert**. |
| Tree → scattered landscape | Scroll moves the painted field relative to the column. | Continuous with wheel travel. No fixed duration. |
| Landscape → archive offer | The low horizon survives while the larger commercial heading enters. | Position-driven vertical exchange. |
| Offer → benefits → FAQ | A two-column arrangement becomes a sequence of horizontal rows. | Native page distance controls each boundary. |
| FAQ → ending | Consecutive rules fall away and two oversized links enter above the bridge. | Scroll-bound, without a separate timed wipe. |

## Animation and interaction catalogue


### Watercolour parallax

Wheel progress changes the distance travelled by a near and a far painted plane.
Use independently commissioned transparent washes. Keep the text in the document.

```js
const drift = Math.min(1, Math.max(0, chapterProgress))
near.style.translate = `0 ${-36 * drift}px`
far.style.translate = `0 ${-10 * drift}px`
```


### Circular loading indicator

The ring appears between signature and spread. Its role is to hold the eye in the empty centre until the illustration is ready.
Drive visibility from image readiness and let the underlying heading render immediately. On a small-business site: no loader by default, ≤ 2.5 s if any, no numeric counter (adapted to house constants).

```js
await firstWash.decode().catch(() => {})
statusRing.hidden = true
```


### Reading plane over wash

The commercial content returns to normal scrolling above a continuous painted base.
Put the ground and the content in separate grid layers, then taper the paint at the edge facing the text.

```css
.reading-ground { grid-area: 1 / 1; align-self: end; }
.archive-copy { grid-area: 1 / 1; position: relative; }
```


### FAQ rows

Expansion controls were visible. Their timing and motion after activation are **nicht verifiziert**.
A local adaptation can use a native disclosure and open the text instantly when motion is reduced.

```css
details[open] > summary { margin-block-end: 0.75em; }
summary { cursor: pointer; }
```


## Imagery and 3D

The leaves have many edges but no hard cutout border. A distant structure can almost disappear into the page.
WebGL contexts were acquired during the visit. The maker also identifies dynamic watercolour rendering.
Lighting is suggested with white paper and a small range of pigment values. There is no need for a reflective 3D material.
The scene’s atmospheric depth survives in a still image, which makes a single painted fallback plausible.

## Phone

At 390 px the subscription material takes the full column. The ending puts the archive and author links on separate lines.
Question titles shrink substantially while section titles retain their 52 px size. The page changes its rhythm through those unequal reductions.
A separate narrow-width visit reached the landscape after the loading ring, then the offer, benefits, FAQ and final links.
Touch latency and physical-device GPU behaviour are **nicht verifiziert**.

## Lessons for our studio

1. Commission one recognisable local landmark in two distances before designing transitions.
2. Keep the reading lane free of high-frequency brushmarks in every frame.
3. Let the landscape finish one thought before changing the line of text.
4. Use the same ground behind editorial content and the commercial offer.
5. Give FAQs a distinct text scale at 390 px and check a two-line question.
6. Put contact or booking links back into the regular document at the end of the experience.
7. Build a readable first spread from one flattened artwork as a fallback.
8. Test the path in greyscale. It should still separate text, foreground and sky.

**Where imitation goes wrong.** A generic watercolour filter applied to stock images gives the visitor no particular place to remember. The bridge and the tree earn their space because each organises a different reading distance.

## Sources and scope

The live route was scrolled at 1440 × 900 and 390 × 844. Measurements come from computed styles in the visited states.
The studio distinguishes its visual work from the sound contribution. Sound quality was **nicht verifiziert**. [Studio project](https://immersive-g.com/projects/david-whyte-experience/) · [Dated award](https://www.awwwards.com/sites/david-whyte-experience)
