# ToyFight — A toy console introduces a studio, then yields the screen to its work

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://toyfight.co/) · ToyFight · Awwwards Site of the Day, 11 June 2024 · analysed 3 December 2026

## The concept from top to bottom

The defining variable is the frame around moving work. It begins as a miniature screen, becomes a reel, then settles into project cards.

1. An off-white field supports a handheld console above the title. Most of the viewport around the object is empty.
2. The device’s screen changes picture while the small plastic case stays in place. The viewer can separate showcase content from the thing presenting it.
3. Scroll lifts the console and title away together. A sharp black section brings in a right-aligned statement.
4. A studio introduction sits to the left, while a showreel occupies its own rectangle on the right.
5. Two dark project cards take markedly different widths against the returning cream ground. A compact news and recruitment area occupies the slack space.
6. The footer reuses the headline vocabulary in much smaller pieces. It feels like the sign-off on the same toy.

## First 6 seconds

1. A dark load state held a short row of miniature pills near the centre.
2. A grey handheld resolved against the cream background. The screen was initially dark in one capture.
3. Moving work appeared inside that screen while body geometry stayed legible.
4. A tiny yellow contact treatment occupied a bottom corner. The loaded device makes the hero understandable without it.

In the slower trace the complete hero arrived after 6 s (observation; our first frame is usable at once, intro ≤ 2.5 s (adapted to house constants)). Exact durations of the individual pill changes are **nicht verifiziert**.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#F9F2ED` | ≈46% | Warm off-white stage |
| `#121114` | ≈35% | Reel chapter and case-study mattes |
| `#787362` | ≈7% | Midtone product imagery and shadows |
| `#BAB4AD` | ≈6% | Plastic housing and photographic highlights |
| `#36354E` | ≈5% | Dark blue-purple moving images |
| `#772EC8` | ≈2% | Saturated reel highlights |

The equal-weight frame sample includes moving content, so its purple share changes with the instant sampled.
The pale stage and black reel create successive light–dark contrasts. Small acid yellow and pink details stay local to controls and objects.
The surrounding cream is warm enough to distinguish the silvery housing without a heavy border.

## Colour psychology

A handheld console can recall toys and early personal electronics for some European audiences. The coloured plastic and screen make the reference legible without a specific brand.
Black in the next chapter resembles the surround of a screening room. It gives the work a more formal presentation before business information appears.
The same colours need different associations for a German medical practice. A specialised device tied to a real examination would give a client-relevant starting point.

## Typography

FK Raster Grotesk is a commercial pixel-based sans by Květoslav Bartoš, published by Florian Karsten Typefaces.
Luzi Type supplies the Spezia family. Loaded declarations included Spezia Condensed and Spezia Mono. Site-specific agreements are **nicht verifiziert**.
[FK Raster Grotesk](https://fonts.floriankarsten.com/fk-raster-grotesk) · [Spezia web typography](https://luzi-type.ch/blog-web-typography)

| Rendered sample | 1440 px | 390 px |
|---|---|---|
| Short hero word | 58 / 63.8 px, −1.74 px | ≈28.5 / 31.3 px, −0.85 px |
| Long hero word | ≈81.5 / 73.3 px, −8.59 px | ≈36.6 / 33 px, −3.68 px |
| Navigation | 11 / 11 px, −0.22 px | 11 / 11 px, −0.22 px |
| Mono micro label | 10 / 11 px, +0.4 px | 10 / 11 px, +0.4 px |

Word-sized tiles have individual colour fields and visibly different treatments (not for us: owner's rule).
In a studio adaptation, apply one type treatment to the whole headline and let the console supply the changes of colour.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Loading pills → console | The dark background gives way to the pale stage. | Load-dependent. Exact easing **nicht verifiziert**. |
| Console → studio statement | The cream section scrolls past a straight black edge. | Native page travel. No independent fade duration. |
| Statement → reel | Both occupy the black chapter, with the reel entering as the viewer descends. | Continuous relative to scroll. |
| Reel → two projects | Cream returns under dark project mattes. | A hard tonal seam crosses the viewport. |
| Projects → footer | The last card rises to a quiet neutral field with smaller text pieces. | Scroll controls the duration. |

## Animation and interaction catalogue


### Miniature screen-in-screen

Run one moving surface inside a stable object. The changing rectangle is the visual sample of the studio’s output.

```js
const texture = new THREE.VideoTexture(demoClip)
screenMesh.material.map = texture
screenMesh.material.needsUpdate = true
```


### Inverted reel chapter

Put the reel and its explanatory caption within one large dark region. The boundary needs no entrance script.

```css
.reel-room { background: #141317; color: #faf4ed; }
.reel-room video { width: 100%; aspect-ratio: 16 / 9; }
```


### Asymmetric showcase

Two cards have different scales. Give the supporting card less width on desktop and reserve an intentional reading order on phones.

```css
.work-pair { display: grid; grid-template-columns: 1.5fr 1fr; gap: 7vw; }
@media (width < 700px) { .work-pair { grid-template-columns: 1fr; } }
```


### Cycling contact greeting

A short greeting beside the contact address changes language. The actual address stays still and selectable.

```js
const phrase = greetings[Math.floor(elapsed / 3) % greetings.length]
if (greeting.textContent !== phrase) greeting.textContent = phrase
```

The 3 s interval above is a proposed rate. The live interval and transition curve are **nicht verifiziert**.

## Imagery and 3D

The hero housing looks like matte light-grey plastic, with a dark directional control and small pale coloured buttons.
A view slightly from one side makes the thickness of the hardware readable. Content inside the inset screen has much stronger saturation.
Desktop acquired WebGL2. At 390 px the console was visibly present without a WebGL context in the tested route. Its fallback encoding is **nicht verifiziert**.

## Phone

The phone changes the order of information. The reel is above the longer studio introduction, and the latest notices appear before the stacked project cards.
The console has more width relative to the headline, which wraps into additional rows. Desktop navigation and contact corner condense into two small upper controls.
The page grew from 2,987 to 3,737 CSS px in the two runs. That difference came partly from sequence and relative size.

## Lessons for our studio

1. Choose an object the client has a reason to own before opening a modelling tool.
2. Give the inset display one specific job such as previewing three recent commissions.
3. Keep the rest of the housing visible when the inset goes to black.
4. Render a static object with an independently moving screen for smaller devices.
5. Use one abrupt colour inversion to mark the reel.
6. Place a plain-text explanation next to moving portfolio material.
7. Order mobile notices and projects deliberately in the source structure.
8. Give a changing greeting a stable address beside it and hide decorative changes from live announcements.

**Where imitation goes wrong.** A toy on a site for a firm that never makes playful things becomes a costume. Tiny pixel labels also lose their point if the visitor needs them to complete a serious task.

## Sources and scope

The dated award corresponds to the console edition. The separate 2016 listing describes an earlier site. The current homepage was inspected at 1440 × 900 and 390 × 844. [Console edition award](https://www.awwwards.com/sites/toyfight-1)
