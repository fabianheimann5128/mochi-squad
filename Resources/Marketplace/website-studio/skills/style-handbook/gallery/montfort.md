# Montfort — A commodity group seen at mountain, planetary and human scale

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://mont-fort.com/) · Immersive Garden · Awwwards Site of the Day, 23 June 2025 · analysed 3 December 2026

## The concept from top to bottom

Altitude is the changing variable. The site gives an organisation with intangible operations three observable scales.

1. The opening places an airy horizontal wordmark to the left of a mountain summit. The mountain occupies the light field to its right.
2. The lettering leaves first. The summit persists as the introduction rises through a bank of cloud.
3. Divisions appear through the cloud layer. Brief action links sit under compact statements and keep the path to each business visible.
4. The mountain gives way to the curvature of Earth. A geography of trade hubs replaces the isolated summit.
5. Ethics and operating commitments take the reader down to darker scenes. Foliage and human photographs accompany the later social topics.
6. The terrain ends abruptly at a white directory. Individual addresses align in columns and the small wordmark returns at the bottom.

## First 6 seconds

1. The first captured state was white. A small blue mark then appeared before the landscape.
2. On the first visit a cookie choice occupied the lower edge. The repeat visit used the denial option.
3. The peak and widely spaced wordmark resolved through the mist.
4. The settled desktop view had navigation across its top and a scroll cue near its foot. Asset timing varied between captures.

The exact moment at which the mountain became interactive within the first 6 s is **nicht verifiziert**.

## Colour

Approximate screenshot clusters from the desktop route. Each sampled view has equal weight.
Centres describe rendered pixels, including imagery and antialiasing. They are unsuitable as exact brand tokens.

| Representative hex | Area | Visible role |
|---|---:|---|
| `#D6E0E6` | ≈25% | Pale aerial haze |
| `#29414A` | ≈22% | Earth, water and dark foliage |
| `#F7FAFC` | ≈20% | Snow, highlights and directory |
| `#AFBEC7` | ≈16% | Intermediate cloud blue |
| `#4F6468` | ≈11% | Shaded land and canopy |
| `#8A9183` | ≈6% | Olive-grey reflected light |

The opening is high-value and cool. The globe lowers the value without leaving the same blue family.
A muted yellow-green enters only near the ground. This relative warm–cool shift makes the later photographs register as a new subject.
The palette spends its saturation in the landscape. Navigation and directory information need few additional colours.

## Colour psychology

The alpine landscape can suggest a Swiss location to a German-speaking audience. The Geneva office listing makes that reading specific.
Blue greys share a convention with engineering and financial reporting. Ice and cloud add a sense of distance appropriate to global trading.
Green foliage accompanies corporate commitments. It is an editorial association and supplies no independent evidence of environmental performance.
An SME with one service area could use its actual surrounding terrain to give that association a checkable referent.

## Typography

The wordmark uses Josefin Sans, a geometric sans by Santiago Orozco, released under the SIL Open Font License.
Century Gothic, a commercial Monotype geometric sans, carries the longer statements. Deployment entitlements are **nicht verifiziert**.
[Josefin Sans licence](https://github.com/google/fonts/blob/main/ofl/josefinsans/OFL.txt) · [Century Gothic publisher information](https://learn.microsoft.com/en-us/typography/font-list/century-gothic)

| Sample | 1440 px | 390 px |
|---|---|---|
| Opening wordmark | 62 px, +19.84 px tracking | 18 px, +5.76 px |
| Supporting paragraph | 24 / 38.4 px, +0.48 px | 20 / 32 px, +1.28 px |
| Menu | 12 / 14.4 px | 12 / 14.4 px |

Both wordmark sizes use weight 300 and normal line height. Tracking stays at 0.32 em.
A narrow-screen statement uses 36 / 50.4 px with +1.44 px tracking. Long uppercase lines consume several screens on the phone.
Letters remain level while the virtual viewpoint moves around them.

## Transitions between sections

| Boundary | Trigger and movement | Timing / easing evidence |
|---|---|---|
| Logo → mountain | Loading resolves a light field into a bright landscape. | Completion follows asset readiness. |
| Mountain → group introduction | Initial scroll lowers the summit within a bank of moving cloud as the statement enters. | Input-driven. A preset duration is **nicht verifiziert**. |
| Introduction → divisions | Global atmospheric field holds while short division statements appear at different scroll positions. | Continuous camera travel with legible stopping points. |
| Divisions → geography | The light field deepens to a dark globe whose surface fills the frame. | Scroll-bound approach, with an eased-looking settle. Exact curve **nicht verifiziert**. |
| Geography → commitments → images | The strong curved horizon gives way to lower-key scenery and forest foliage. | Indexed to page travel. |
| Images → directory | A straight edge separates canopy from white contact information. | Native vertical reveal, with a persistent strip of foliage at the seam. |

## Animation and interaction catalogue


### Mountain dolly

Tie one scalar to camera distance, then calculate the view before rendering each frame.

```js
const u = Math.min(1, Math.max(0, mountainProgress))
camera.position.z = 16 + (8 - 16) * u
```


### Cloud veil

A cloud can conceal the junction between two businesses. Increase its density only around the handover.

```glsl
float crest = 1.0 - abs(2.0 * progress - 1.0);
vec3 visibleScene = mix(sceneColor, fogColor, smoothstep(.3, 1., crest));
```


### Orbital globe

The later view converts a single mountain location into a global frame. Trigger the change on arrival at the geography chapter.

```js
const angle = globeProgress * Math.PI * 0.45
earth.rotation.y = startLongitude + angle
```


### Foliage handover

A dark canopy gives compact copy a consistent backing, then moves away with the section to reveal the directory.

```css
.commitments { background-position: 50% 35%; background-size: cover; }
.directory { position: relative; background: white; }
```


## Imagery and 3D

Atmospheric perspective does most of the compositional work. Far ridges are blue-grey and low-contrast while foreground foliage can almost silhouette.
The globe supplies a second unmistakable silhouette. News or social photographs enter only when the subject moves towards people.
A WebGL2 context was acquired in both viewport sizes. The exact divisions between rendered geometry, baked scenes and video are **nicht verifiziert**.

## Phone

The phone compresses the masthead to a small mark and a menu. The mountain occupies a much larger share of the central vertical strip.
A global statement becomes a tall text column over the globe. At the end, a series of full-width address blocks replaces the desktop directory grid.
Desktop used 16,886 CSS px of page height in the measured run. The phone used 16,039 px, so an almost equally long trip must accommodate much shorter lines.

## Lessons for our studio

1. Assign each change of scale a named business question before commissioning the environment.
2. Place the peak off-centre so the first words have their own controlled backdrop.
3. Render a static sky for visitors who reduce movement.
4. Use fog where two scenes share a plausible atmosphere.
5. Switch to an actual map form when the copy starts naming places.
6. Introduce human photographs alongside an identifiable project, with a caption.
7. Use normal text links for every office so addresses can be selected.
8. Test the longest German division name in the narrow statement treatment.

**Where imitation goes wrong.** Grand landscapes feel anonymous when a small business has no connection to the terrain. A local quarry, cutting table or delivery district could supply the same sequence of scales.

## Sources and scope

The award credits the maker. The homepage, division passages, globe, commitments and directory were visited on desktop and at 390 px. [Dated award and project credit](https://www.awwwards.com/sites/montfort)
