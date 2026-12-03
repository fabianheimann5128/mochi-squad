# Zecchinon — A domestic scene expands into a room-sized kitchen showroom

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://zecchinon.com/) · àtrio · Awwwards Honorable Mention, 2025-04-24 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/zecchinon)

## The concept from top to bottom

The kitchens first appear in use. Visitors meet people and objects before the manufacturer asks them to study a collection, find a professional contact or open a catalogue.

The visible variable is the scale of the central photograph. Several portrait-shaped room views gather around one image that grows until a single kitchen occupies the entire field.

1. A dot sits on an ivory field while the site starts. A two-line, restrained heading and a wide domestic film follow.

2. A short editorial introduction connects cooking with daily habits. Moving from material to person gives the kitchen a role before it becomes a specification.

3. Several kitchen scenes form an unequal row. As the page advances, the middle image widens while the smaller scenes remain visible at the edges.

4. The middle image occupies almost the whole stage. Dark furniture, a person and the islands now read at near-room scale.

5. Images of the professional lab and the company’s built spaces shift the narrative from lived-in kitchen to manufacturer.

6. A pale catalogue shelf offers cover-shaped objects. The final invitation sits on a dark fitted kitchen, followed by contact details in black.

## First 6 seconds

At ≈0–2.3 s on the timed desktop pass, a small dark dot was visible on pale stock. It changed apparent size during loading.

By ≈4.2 s the upper navigation and serif lines were on screen and the domestic film had started below. The visible consent panel included a refusal action.

At ≈5.8 s the split between upper title field and lower moving image remained. Both full traversals used the Italian reject-all control before scrolling.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#F7F6F1` | ≈24% | Warm page stock and the light ground behind the header and scene gallery. |
| `#141311` | ≈31% | Dark cabinetry, shadows and the near-black closing field. |
| `#6D5843` | ≈11% | Mid-value wood and furnishing details. |
| `#B7A48B` | ≈11% | Light wood and interior highlights. |
| `#D9D5C9` | ≈14% | Grey-beige surfaces and daylight near white. |
| `#634337` | ≈9% | Red-brown accents in wood, clothing and close interior scenes. |

A restrained warm gamut lets a change in image area read as a change in light. An expanding dark kitchen on a cream ground is effectively a value transition.

Itten’s light–dark contrast does more work than a complementary pair here. Low-chroma wood and linen give a quieter baseline for isolated gold-brown details in the footage.

## Colour psychology

The presence of people gives otherwise immaculate dark kitchens domestic scale. The effect relies on a familiar activity, together with a warm material palette that appears consistent across film and stills.

In a German kitchen showroom, dark fronts and muted stone may be read as premium design or as difficult to maintain. Give the visitor finish and care information before assuming either reading.

## Typography

Chrome identified Teodor Light and Rubik Regular. Teodor is a classicist serif from Displaay, available with commercial licences. Hubert & Fischer designed the gently rounded Rubik, available under the SIL OFL. The site’s commercial terms are **nicht verifiziert**. [Teodor](https://displaay.net/typeface/teodor) · [Rubik specimen](https://fonts.adobe.com/fonts/rubik) · [Rubik licence](https://github.com/google/fonts/blob/main/ofl/rubik/OFL.txt)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Two opening lines, Teodor | 60 / 60 px | 30 / 36 px | normal, weight 400 |
| Editorial prose, Rubik | 16 / 24 px | 16 / 24 px | normal, weight 400 |
| Uppercase chapter label, Rubik | 11 / 16.5 px | 11 / 16.5 px | 0.55 px at both widths |

The opening uses two complete lines with matching font settings. Hero movement is carried principally by the film and changing crop.

The uppercase labels farther down act as addresses on the page. The serif is reused in the dark closing invitation, scaled to 50/40 px on desktop and 30/30 px on phone.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Loader → domestic scene | The pale waiting screen opens onto the headline and household footage. | Asset-dependent, completed by ≈4.2 s on one run. |
| Film → introductory text | The film recedes as an ivory text block enters. | Native scroll. No separate easing measured. |
| Introduction → portrait row | Off-centre kitchen images emerge with unequal widths. | Scroll-bound, independently timed entrance **nicht verifiziert**. |
| Portrait row → single room | Continued scrolling expands the dominant middle panel while peripheral panels lose area. | Several desktop wheel steps. Easing **nicht verifiziert**. |
| Full room → lab → factory | The large image gives way to smaller architecture pictures and restrained details about the maker. | Scroll-directed cuts on the same pale stock. |
| Factory → catalogues | The view clears to book-like upright rectangles with room for their covers. | Native scroll, no independent duration. |
| Catalogues → closing kitchen → contact | A wide, dark interior fills the field before the black footer. | Scroll-coupled value change. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Pulsing point | A small dot changes size until the opening media is ready. | `dot.animate([{scale:'.7'},{scale:'1.1'},{scale:'.7'}],{duration:1000,iterations:Infinity})` and cancel at readiness. For a small-business site: no loader by default; if one is needed, ≤ 2.5 s and never a numeric counter (adapted to house constants). |
| Film beneath title | Movement is confined to the image below a comparatively static typographic field. | `film.muted=true; film.playsInline=true` and defer playback until the poster is painted. |
| Room-filling centre frame | One image expands while adjacent images fall outside the field. | `panel.style.inlineSize = (32 + 68 * progress) + 'vw'` for clamped section progress. |
| Peripheral portrait gallery | Side images preserve the alternatives while the centre frame gains emphasis. | `.gallery { display:flex;align-items:center;overflow:clip;gap:2vw }` with fixed-size neighbours. |
| Catalogue shelf | A pair of upright covers interrupts the preceding run of landscape imagery. | `.cover { aspect-ratio:3/4;object-fit:contain;align-self:end }` on a shared baseline. |
| Menu ink over changing rooms | Moving between light and dark scenes triggered menu-link colour transitions of 300 ms and inner menu lettering of 500 ms. | `.menu { transition:color var(--t-ui) var(--ease-soft) }` (adapted to house constants) with `color` defined by the visible scene. |

The desktop traversal created a 2D context. A video element supplied the domestic footage. The visual impression of moving into a room can be recreated with flat image sizing.

Offer the complete centre image directly on short screens or when motion is reduced. Preserve the alternate rooms as ordinary links.

## Imagery and 3D

People in domestic interiors provide scale for counter height, cupboards and lighting. The establishing image includes enough horizontal space to read the fitted units as a system.

The large middle photograph holds its subject while its neighbours disappear. Picking an image with useful detail near all four edges prevents an enlargement from revealing empty staging.

The last kitchen is much darker than the opening. It reuses the room as a stage for finding a dealer or making contact.

## Phone

At 390 px the measured route was about half the desktop document height. The long centre-image expansion gives way to a much shorter, readable sequence.

The opening headline moves left and halves in size. The person in the film stays visible within a tighter crop.

A single kitchen scene can occupy the width before the professional information. Catalogue access and the dealer route survive the shorter edit.

## Lessons for our studio

1. Film one habitual kitchen action before assembling a montage of product angles.

2. Choose a central room photograph with a meaningful subject at both portrait and landscape crops.

3. Storyboard the small panel, intermediate enlargement and full room before coding the scroll.

4. Drive one width or clip variable from progress. Give neighbouring images stable dimensions.

5. Keep the counter, cook and cabinet finish in the selected crop at 390 px.

6. Edit out the long spatial transition for phone while retaining the same destination.

7. Use an actual catalogue cover as the picture for catalogue access.

8. Place the dealer action against a finished kitchen with a quiet corner for the heading.

9. Make the media-ready callback and the loader timeout each reveal the same usable first screen.

**Where imitation breaks down.** Scaling a generic kitchen render adds travel without information. The expansion pays off when new details appear at larger scale and the visitor can still locate the cabinetry in use.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 8,694 and 4,172 CSS px. Approximate film and intro timing varies with media delivery.
