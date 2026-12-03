# The Boat — A drawn page takes on the motion of the sea

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live graphic novel](https://www.sbs.com.au/theboat/) · SBS, with Matt Huynh adapting Nam Le’s story · analysed 3 December 2026

## The concept from top to bottom

The relation between the horizon and the page margin is the changing variable. Once the sheet tilts, a reader physically feels a shift in the scene without needing an explanatory icon.
This is a work about people fleeing Vietnam. Its subject is integral to the visual choices.

1. Thin, slanting rain crosses a dark entrance. A deliberate start action opens the illustrated story.
2. The first storm places a small boat against very broad weather. White lines of narrative occupy a comparatively stable area.
3. The world shifts to white paper and a drawn portrait. Frames and caption lines tip away from the straight edge of the browser.
4. Several small illustrated cells replace one large view. Blank intervals separate faces, dialogue and narrative text.
5. The dark hold of a crowded vessel occupies the frame. Later pages isolate a single figure on white so that the reader’s distance from the subject changes.
6. An additional desktop pass reached archival monochrome footage within a rough dark border. Its photographic detail resets the relation between illustration and witness.
7. At the end of the phone route, the document exposed publication references. The rendering of the final field on that narrow emulation was incomplete.

### Follow-through at 1440 × 900

- A continuous wheel pass recorded all six chapter selections. Chapter two adds pale coral flowers beside handwriting, a brief exception to the monochrome field.
- In chapter three a small white panel holds a lone rower against a dark expanse. By chapter four the wider vessel sits beside separate inset drawings.
- Chapter five changes distance from a crowded deck to a close view of hands and then isolates an embracing pair against dark ink.
- In chapter six, small drawings and figures occupy widening white intervals. The page reverses to a black reading field before returning to a narrow strip of outlined cells on white.
- At the internal scroll limit of 174,308 CSS px, the sixth chapter remained selected. After input stopped, archival shots continued from a packed bow to people at the rail and a wider view across the water.
- With the wheel idle, the crowded bow reappeared about 45 seconds after its first sampled appearance. The ending therefore has a repeating image sequence rather than one last still.
- A separate 390 × 844 touch-emulated run also reached its scroll limit. The final drawn cells had passed, leaving white above the broadcaster’s footer. Publication links remained in the document; the archival film was only visually confirmed on desktop.

## First 6 seconds

1. At ≈1.4 s a desktop capture showed black.
2. At ≈3 s an understated loading prompt and a small headphone graphic appeared in the centre and below it.
3. By ≈6 s diagonal rain covered the black field and the start action was visible.
4. Starting deliberately brought up the storm and the story controls. The reader decides how long the entrance lasts.

These are timestamps from one cold run. They are unsuitable as performance targets.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#FEFEFE` | ≈48% | Bare paper and light sky |
| `#191B1D` | ≈14% | Dense ink and dark surround |
| `#E6E6E6` | ≈13% | Diluted wash and pale figures |
| `#4D4D4D` | ≈10% | Hulls, rain and dark drawing |
| `#7D7E7E` | ≈9% | Midtone modelling and photographic detail |
| `#B1B1B1` | ≈7% | Light ink edges and weather |

The ten sampled desktop images cover the opening storm and later illustrated pages. The separate archival-film pass was excluded from the sample.
The alternation runs from ink-heavy field to large white gutter, then back to massed black. Itten’s light–dark contrast supplies both subject hierarchy and pacing.
The saturation budget is almost zero. A slightly blue-black surround can still be distinguished from the neutral drawing without a separate brand colour.

## Colour psychology

European readers may recognise monochrome as an editorial or archival treatment. The switch to footage supports that reading through a change in evidence.
Black against white can feel severe here because the bodies and exposed vessel have already supplied context.
No German-specific emotional response was measured. A European studio should be especially careful about transporting documentary signifiers into promotional storytelling.
The transferable design decision is how to change the distance between reader and subject. The historical subject and imagery stay with their makers.

## Typography

Plantin Infant W01 is the primary narrative face recorded in the page, a book serif from the Plantin family.
The site also loaded Hand of Huynh Regular Italic and Bold Italic. The names identify the deployed assets. Their web licensing and foundry are **nicht verifiziert**.
Plantin is a commercial Monotype design. The deployment agreement is **nicht verifiziert**. [Monotype family information](https://www.myfonts.com/collections/plantin-font-monotype-imaging)

| Measured role | 1440 px | 390 px |
|---|---|---|
| Prominent narrative text | 32 / 45 px | 32 / 45 px |
| Smaller story copy | 23 / 32 px | 23 / 32 px |
| Emphatic hand-drawn text | 42 / 48 px | 42 / 48 px |
| Desktop sound control | 10 / ≈14.3 px | Corresponding label absent from narrow sample |

These roles reported normal tracking. Some caption baselines tilt with their parent panel, making geometry part of the typography.
The same declared font metrics do not guarantee the same visible area once the story stage is scaled or cropped.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Rain entrance → storm illustration | The visitor presses the start control and the picture emerges from the dark field. | Input-triggered, exact reveal duration **nicht verifiziert**. |
| Storm → white paper | Forward movement exchanges an all-over weather field for a figure surrounded by paper. | Scroll-bound change of value and scale. |
| Portrait → sequence of cells | An angled page enters, followed by several smaller cells. | Reading progress moves the composition through the viewport. |
| White gutters → dark hold | The image changes from isolated faces to the crowd. | No independent wipe needed. Darkness supplies the boundary. |
| Handwriting → solitary rower | A pale coral floral detail on paper gives way to a lone figure in a small light rectangle on dark. | Chapter two into three, reader-controlled travel. |
| Rower → wider vessel → hands | More of the craft becomes visible beside insets before closer crops isolate hands and then an embracing pair. | Chapters three to five, no separate clock measured. |
| Drawn figures → black reading field → outlined strip | Expanding white intervals exchange with a black ground, then a short run of outlined cells returns. | Chapter six, scroll-directed. |
| Illustration → archival imagery | At the desktop scroll limit, drawn panels gave way to a moving photographic sequence in a rough surround. On the phone, white remained above the footer. | One crowded-bow shot recurred ≈45 s after its first sampled appearance. Exact loop period and transition curve **nicht verifiziert**. |

## Animation and interaction catalogue


### Rain field

Slanted marks cross the entrance continuously while the start control stays stationary. Use a single clipped layer behind the interactive text.

```js
const dropY = (seedY + elapsedSeconds * 180) % stageHeight
const dropX = seedX - 0.3 * dropY
ctx.fillRect(dropX, dropY, 1, 7)
```


### Rocking panel frames

A tilted panel makes the sheet respond to the sea. Preserve a legible text alternative and cap the tilt of actual reading copy.

```js
const tilt = Math.sin(pageProgress * Math.PI * 2) * 2.4
panel.style.rotate = reducedMotion ? '0deg' : `${tilt}deg`
```


### Ink-density reversal

Change the amount of paper between chapters and exchange type colour at the same boundary. A local adaptation can use two section classes.

```css
.open-paper { background: #fff; color: #202020; }
.ink-field { background: #1c1c1c; color: #fafafa; }
```


### Gutter-paced reading

Blank intervals separate some single figures and paragraphs from the denser multi-panel pages. Give the important pauses their own adjustable spacing.

```css
.story-beat + .story-beat { margin-block-start: clamp(2rem, 11svh, 8rem); }
.story-beat.pause { margin-block-start: clamp(5rem, 28svh, 18rem); }
```


## Imagery and 3D

The illustrations use ink pools, wash, hatching and bare white stock. Rain lines are legible because their angle differs from the horizon.
Perspective belongs to the drawings. A WebGL context ran during the visits, with 2D and illustrated layers making up much of the visible experience.
The archival passage uses a rough-edged frame that recalls damaged or projected film. The exact footage source for each shot is **nicht verifiziert**.

## Phone

At 390 px a face can dominate the stage where the wide view includes the whole tilted panel. In some positions text and pictures reached or passed the edge.
A second portrait visit with a mobile user agent presented a more complete drawn spread but ended on a mostly white visual field as the DOM exposed publication links.
The final narrow field was confirmed again in touch emulation. Behaviour on physical hardware is **nicht verifiziert**. An adaptation should make its full text readable independently of the stage.

## Lessons for our studio

1. Draw an explicit relationship between the movement and the subject before adding a particle layer.
2. Reserve a steady region for the start action while the background moves.
3. Alternate one large image with a denser set of cells to change reading distance.
4. Let white space perform the pause between emotionally distinct passages.
5. Give speech, captions and sound an equivalent reading order in HTML.
6. Cap tilt and remove it entirely for reduced-motion visitors.
7. Use primary archival material only with context and rights appropriate to the story.
8. Check every portrait crop with a real caption at its longest line length.

**Where imitation goes wrong.** Adding rain and distressed edges to an unrelated sales message borrows the visual language of distress. A maker’s process can justify motion through the movement of a tool or material on its own terms.

## Sources and scope

The source of discovery is the broadcaster’s studio portfolio. The public interactive was opened, entered and scrolled on two viewport sizes. Audio content was **nicht verifiziert**. [SBS Labs](https://www.sbs.com.au/labs/) · [Interactive and adaptation credits](https://www.sbs.com.au/theboat/)
