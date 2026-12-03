# Hatom — One creature changes state across five product phases

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://www.hatom.com/) · Immersive Garden · Awwwards Site of the Day, 4 November 2024 · analysed 3 December 2026

## The concept from top to bottom

The state of an egg is the initial variable. Expansion from egg to creature, architecture and sky supplies a physical scale for a set of financial concepts.

1. The loader diagrams an egg on white. After the entry action, a luminous egg floats above a dark valley and an introductory service heading sits left.
2. An approach towards the shell takes it from a small central accent to an object nearly filling the frame.
3. The second phase brings in a ring and the sense of a breaking shell. Text changes sides while the warm centre of the egg persists.
4. The third phase shows a dark griffin-like creature and a brighter band of energy. A closer view makes the body read as armour.
5. The fourth phase pulls the focus towards vertical structures. Their silhouette gives a stable reference behind the new product heading.
6. The fifth phase expands the horizon into a group of bright orbital bodies and a vertical shaft of light. The final state holds after further scroll input.

## First 6 seconds

1. In one desktop run the white loading field and line drawing were visible at ≈1.2 s.
2. The numeric counter had advanced by ≈3 s (observation; numeric loader counters are not for small-business sites, house constants). A separate narrow run was still showing the loader at ≈6 s.
3. A black wordmark and entry invitation replace the small loading readout once assets are ready.
4. Entering resolves the white stage into the valley. The brighter object stays close to the loader’s centre of gravity.

The visitor initiates this last step. Its position on a stopwatch depends on both loading and input.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#0E0A18` | ≈33% | Deepest sky and silhouettes |
| `#31274E` | ≈22% | Violet atmosphere and water |
| `#19132B` | ≈18% | Mountain and architectural shadow |
| `#483579` | ≈16% | Blue-violet midtone illumination |
| `#745A9D` | ≈8% | Lit volume and reflected light |
| `#C3A5AE` | ≈4% | Mixed warm highlights |

The nine sampled views exclude the white preloader. Very small lime phase marks and orange energy highlights merge into nearby groups.
Blue-violet occupies the area, orange occupies the luminous core. The opposing temperatures make it possible to find the object on approach.
White text has its clearest moments over uninterrupted sky. The larger creature creates more difficult local contrast on phones.

## Colour psychology

Purple, luminous rings and hard-edged terrain borrow from fantasy and science-fiction game art.
For software audiences, those conventions can make ecosystem growth tangible. They convey no information about the safety or performance of a financial product.
In a German-language B2B context, a comparable visual argument would be easier to substantiate with a real material transformation such as casting, milling or firing.
The measured evidence concerns colour and navigation. Audience trust and financial judgement are **nicht verifiziert**.

## Typography

OC Mikola is a commercial grotesque from Otherwhere Collective. The foundry records that the retired family’s distinctive forms live on as alternates in OC Oly.
Any original webfont agreement is **nicht verifiziert**. [Foundry history and current availability](https://otherwherecollective.com/fonts/mikola/)

| Rendered role | 1440 px | 390 px |
|---|---|---|
| Phase headline | 42 / 42 px, weight 500 | 24 / 24 px, weight 500 |
| Phase number | 9 / 9 px, weight 500 | 9 / 9 px, weight 500 |
| Scene description | 14 / 17.5 px | 12 / 15 px |
| Loading caption | 10 / 10 px, +2 px tracking | 10 / 10 px, +0.6 px |

The small lime phase label sits above the first scene headline.
The headline words have normal tracking. Alternating the text block’s position is sufficient to signal a new phase in a studio adaptation.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Entry → phase 1 | User activates entry and the white surround opens onto a dark environment. | Event-triggered reveal. A phone frame caught an irregular intermediate edge. |
| Phase 1 → 2 | Forward scroll pushes towards the egg, then opens the frame around the shell. | Tracks virtual travel, with continuous perspective change. |
| Phase 2 → 3 | Bright shell fragments give way to a dark creature and armoured details. | Input-linked, exact interpolation **nicht verifiziert**. |
| Phase 3 → 4 | The animal recedes and vertical architecture becomes dominant. | Scroll-bound handover with a new text position. |
| Phase 4 → 5 | The frame opens to several luminous bodies around a bright vertical axis. | Scrubbed approach followed by a hold at the route endpoint. |

## Animation and interaction catalogue


### Outline-to-object entrance

Give the loader the same outline as the hero’s first subject. Remove it only when the entry action can reveal that subject.

```js
await firstSceneReady
enterButton.disabled = false
enterButton.onclick = () => { intro.hidden = true; world.hidden = false }
```


### Camera-led hatching

Set a continuous camera distance and a separate, bounded shell-opening parameter. The object can grow large before the event happens.

```js
const opening = Math.max(0, Math.min(1, (progress - 0.3) / 0.22))
shellLeft.rotation.z = opening * 0.5
shellRight.rotation.z = opening * -0.5
```


### Phase-side alternation

Move the whole heading group across the composition at the chapter change. Keep the small-screen text anchor consistent.

```css
.phase:nth-of-type(even) .copy { margin-inline-start: auto; }
@media (width < 700px) { .phase .copy { margin-inline: 0 auto; } }
```


### Hold-to-listen affordance

A listening cue was visible on desktop. Playback and exact hold duration are **nicht verifiziert**. In an adaptation supply a conventional play/pause button too.

```js
hold.addEventListener('pointerdown', () => voice.play().catch(() => {}))
for (const event of ['pointerup', 'pointercancel', 'pointerleave']) {
  hold.addEventListener(event, () => voice.pause())
}
```


## Imagery and 3D

A dark ground plane reflects the isolated light of the shell. Ridges stay in silhouette so that the orange core stays identifiable even on a small object.
The animal has much sharper edges than the surrounding landscape. The later sky returns emphasis to circles, visually recalling the initial egg.
WebGL and WebGL2 contexts were acquired at desktop and phone widths. Immersive Garden credits Aura Productions on the project.

## Phone

The desktop caption alternates left and right. At 390 px the first three observed captions share an upper-left anchor while the egg and creature move underneath.
The egg can become larger than the portrait frame. In the closer shots the text overlays detail that sat clear of it at 1440 px.
The small portrait description hugs the lower edge. The desktop listening cue was absent from the corresponding phone samples.

## Lessons for our studio

1. Use an object whose transformation can express at least three real services.
2. Sketch each phase in silhouette before choosing materials.
3. Keep the primary action reachable before entering an extended product story.
4. If a loader is unavoidable, give it a geometric relationship to the first live frame; never a numeric counter, ≤ 2.5 s, and no entry gate on a small-business site (adapted to house constants).
5. Decide the maximum camera approach against the phone crop.
6. Set aside a fixed quiet region for every heading, including the brightest phase.
7. Make the final state readable while the visitor stops scrolling.
8. Offer a text route through service details and put substantive claims there.

**Where imitation goes wrong.** A fantasy animal gives a product no credibility by itself. A fabrication shop could tell a better story with a billet becoming a finished joint and let each cut correspond to a real operation.

## Sources and scope

The desktop journey reached all five numbered phases. Rendering was checked at 390 × 844 as well. The analysis covers public presentation only. [Studio project](https://immersive-g.com/projects/hatom/) · [Dated award](https://www.awwwards.com/sites/hatom)
