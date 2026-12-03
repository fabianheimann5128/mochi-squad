# Ponpon Mania — A comic chapter doubles as a track on a record

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live first chapter](https://ponpon-mania.com/chapter/1) · Patrick Heng and Justine Soulié · Awwwards Site of the Day, 22 October 2025 · analysed 3 December 2026

## The concept from top to bottom

Page position is the variable. As a new spread takes the centre, the strip below describes it as a place in a track.
The standalone chapter URL is a better teaching reference than the entry page because a visitor can arrive at the actual comic.

1. After the loader, a printed-looking colour cover occupies the middle. Parts of neighbouring pages establish the horizontal direction.
2. Wheel travel shifts the rail sideways. The masthead, chapter navigation and bottom player remain anchored.
3. Early panels carry colour within their borders. Later panels restrict the drawing to black ink on off-white paper.
4. A large single drawing interrupts the small-panel rhythm. The background keeps its pink and orange fields through the jump.
5. In the final run of frames the character fills much more of the sheet. The track-level control stays below the same centre line.
6. The next chapter is offered as a fresh record cover. Further scrolling settles there until the visitor chooses to continue.

## First 6 seconds

1. The first state was cream. A black ring with the shape of the character appeared in the centre.
2. Successive captures showed the face changing inside the same circular footprint.
3. A narrow consent strip appeared at the bottom. The decline option was used.
4. In a desktop run the loader was still visible at ≈6 s. The coloured reading rail appeared after assets resolved.

The uniform cream field makes the small loader legible without a countdown. The timed loop itself was not instrumented.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#E499B4` | ≈41% | Large pink backing areas |
| `#F8E8E1` | ≈20% | Comic stock and light ink gaps |
| `#F57D0E` | ≈16% | Orange bands and colour pages |
| `#201E1E` | ≈12% | Heavy outlines and player |
| `#7C6B67` | ≈11% | Halftone and mixed ink edges |
| `#7A78E5` | ≈0.5% | Violet details, especially in the cover treatment |

These five desktop samples run from opening colour page to next-release cover. Percentages are rounded independently.
Pink and orange have neighbouring warm temperatures. Their value difference lets the broad swathes read separately.
The print panels use Itten’s light–dark contrast for the actual reading. Strong background saturation can therefore persist through monochrome passages.

## Colour psychology

The palette makes sense alongside record sleeves, sticker graphics and independent comics. Its colour decisions feel like choices by a particular illustrator.
For European music or small publishing sites, the record metaphor gives the sequence a recognisable start and finish.
A German reader does not need to assign one universal emotion to pink to recognise the change from colourful cover to black-ink interior.
Whether the rhythm encourages visitors to support the artists was **nicht verifiziert**.

## Typography

The interface declares Libre Franklin, a Franklin-style grotesque by Impallari Type, under the SIL Open Font License.
One registered face was reported as unloaded during capture, so the exact painted fallback for every glyph is **nicht verifiziert**. [Font project and licence](https://github.com/google/fonts/tree/main/ofl/librefranklin)

| Interface role | 1440 px | 390 px |
|---|---|---|
| Upper navigation | 15 px, weight 700, +0.015 px | 12 px, weight 700, +0.012 px |
| Track title | 16 px, weight 800 | 16 px, weight 800 |
| Track secondary text | 12 px, weight 400 | 12 px, weight 400 |
| Desktop counter | 9.5 px, weight 700 | Numerical counter absent from sampled phone labels |

These roles reported normal line height. Dialogue, expressive lettering and title art are embedded in the illustration.
Independent font sizes and foundry rights for the drawn lettering are **nicht verifiziert**.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Loader → first colour sheet | Initialisation uncovers the spread against the coloured field. | Load-dependent. |
| Colour spread → ink spread | Wheel input moves neighbouring sheets sideways without moving the fixed player. | Input-driven lateral movement, settling on a sheet. |
| Small panels → large panel | The physical sheet maintains its size as its internal drawing changes scale. | Same scrolling rule, immediate composition change at the gutter. |
| Last story panel → next-release cover | The rail reaches a graphic resembling a sleeve, and the control offers the following track. | Position-triggered. No independent timed page turn observed. |

## Animation and interaction catalogue


### Lateral comic rail

Use real links for chapters and give each spread a snap point. A CSS rail can reproduce the layout without owning wheel input. On a client page a horizontal section stays within pinned + horizontal ≤ 35 % (adapted to house constants).

```css
.comic { display: flex; overflow-x: auto; scroll-snap-type: x mandatory; }
.comic > figure { flex: 0 0 min(78vw, 65vh); scroll-snap-align: center; }
```


### Looping character loader

Change a small face within one circle while the first spread decodes. Keep the sequence out of the accessibility tree. The site's loader was still up at ≈6 s; ours stays ≤ 2.5 s, none by default (adapted to house constants).

```js
const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches
indicator.style.animationPlayState = still ? 'paused' : 'running'
await firstSpread.decode().catch(() => {})
indicator.hidden = true
```


### Track/player pagination

Map the most visible spread to the player counter. Keep the track title stable as the current page changes.

```js
const visible = entries.filter(entry => entry.isIntersecting)
const lead = visible.sort((a, b) => b.intersectionRatio - a.intersectionRatio)[0]
if (lead) position.value = Number(lead.target.dataset.page)
```


### Next-release cover

Treat the final cover as a destination with a real URL. A static cover is already a useful forward control.

```css
.next-cover { display: grid; place-items: center; scroll-snap-align: center; }
.next-cover:focus-visible { outline: 3px solid currentColor; }
```


## Imagery and 3D

The sheets resemble printed originals. Thick outlines hold the characters together at different scales and irregular margins preserve the artist’s hand.
The background is unlit, with broad orange shapes sliding past pink. No simulated desk or paper texture is needed to explain the book.
WebGL and WebGL2 contexts were acquired in desktop and phone captures. The source of every panel motion is **nicht verifiziert**.

## Phone

At 390 px a single sheet fills nearly the full width. Desktop shows enough of both neighbours to advertise travel.
The wide field of neighbouring pages becomes a tall band of colour above and below the sheet. The track control occupies the lower band.
The navigation still exposes chapters and about. The test reached the next-cover invitation on both layouts.

## Lessons for our studio

1. Choose a unit the client genuinely publishes, such as a menu sheet, album side or sketchbook spread.
2. Design a first panel that explains lateral travel through its neighbours.
3. Keep chapter navigation in a different plane from the moving artwork.
4. Give speech, captions and reading order an accessible HTML equivalent in an adaptation.
5. Budget separate colour systems for the outer stage and the content inside it.
6. Replace several small panels with a single image at a genuine change of pace.
7. Offer the following chapter as a named link once the rail reaches the end.
8. Check the tightest speech bubble at 390 px before finalising artwork.

**Where imitation goes wrong.** A horizontal row of ordinary marketing cards gains little from a record player. Here the music terminology and illustrated character belong to one authored publication.

## Sources and scope

Homepage and chapter 1 were opened. The chapter rail was scrolled to its next-track cover at both sizes. Other chapters were outside this case’s observation route. [Homepage](https://ponpon-mania.com/) · [Dated award and credits](https://www.awwwards.com/sites/ponpon-mania)
