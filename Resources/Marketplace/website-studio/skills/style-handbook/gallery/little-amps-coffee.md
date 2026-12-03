# Little Amps Coffee — Coffee retail takes its rhythm from the roaster’s record collection

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://littleampscoffee.com/) · Hello-World · Awwwards Honorable Mention, 2025-12-20 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/little-amps-coffee)

## The concept from top to bottom

A working roastery and a record player occupy the same introduction. The page carries that pairing through shop cards, illustrated subscriptions, a local noticeboard and music in the footer.

The changing variable is how prominently a product interrupts the scene. The opening shows one small featured bag over film. The shop extracts individual bags. Later a larger background image supports two subscription options.

1. A film inside a rounded golden frame moves from workshop machinery to the turntable. The brand name stays in the upper-left corner and a featured coffee appears at the lower right on desktop.

2. A blue shipping strip and small navigation form the hinge below the film. A large statement on near-white paper introduces the neighbourhood business.

3. A large café photo and a featured bag lead into a row of coffees. Origin, flavour dimensions and prices are positioned consistently across cards.

4. A darker full-width image holds a subscription invitation with two illustrated options. A blue-bordered split panel then addresses wholesale buyers separately.

5. Merchandise repeats the product-card structure. A community board uses pictures of people, equipment and events with date and title.

6. A red-orange border encloses the closing paper panel. The wordmark, local addresses and a desktop music embed bring the page back to Harrisburg and the record player.

## First 6 seconds

At ≈0.8 s the desktop sample showed a still-soft workshop shot with a pale product panel already positioned at lower right.

At ≈2.3 s the roasting equipment was sharper and the wordmark was legible. By ≈5.2 s a hand and vinyl record occupied the film, with the crop and external border held fixed.

The email offer appeared on a separate fresh visit and during the phone introduction. We closed it without entering data. The exact delay is **nicht verifiziert**. No separate cookie notice appeared during our visits.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#FFF9F2` | ≈46% | Warm paper colour around product cards and the editorial text. |
| `#522C25` | ≈14% | Espresso brown in display type and product captions. |
| `#8FB6C8` | ≈7% | Representative powder blue in shipping and product treatments. |
| `#BE581B` | ≈12% | Representative orange-red in borders, card states and illustration. |
| `#DBC4A3` | ≈10% | Pale biscuit, packaging stock and film highlights. |
| `#282322` | ≈12% | Deep film and record shadows and dark packaging. |

Warm dark type on slightly warm paper carries the long shop sections. The pale blue label field is cool enough to separate neighbouring products from brown coffee imagery.

The observed brand-statement accents included blue `#89B4CA` and orange-red `#C03001`. Warm–cool and light–dark contrasts coexist because high-chroma colour is largely confined to product surrounds and short highlights.

## Colour psychology

Brown and cream have obvious material referents in a coffee shop. Blue, red and the turntable suggest printed gig flyers and record sleeves, giving the local roaster a different identity from a generic kraft bag.

German independent record shops and cafés may share parts of that visual vocabulary, but local recognition depends on who and what appears on the noticeboard. The palette provides no evidence of increased appetite or purchases.

## Typography

The CSS alias Little Amps resolved in Chrome to Little Amps Serif Regular, a compact, expressive serif. Its maker and licensing terms are **nicht verifiziert**. Inclusive Sans handles product details and Necto Mono appears on small data labels.

Olivia King released Inclusive Sans under SIL OFL 1.1. Marco Condello designed Necto Mono for Collletttivo, whose specimen identifies the SIL Open Font License. [Inclusive Sans project](https://github.com/LivKing/Inclusive-Sans) · [Necto Mono specimen](https://www.collletttivo.it/typefaces/necto-mono)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Introductory brand statement | 41 / 41 px | 41 / 41 px | −4.1 px, weight 500 |
| Shop feature title | 51 / 40.8 px | 40 / 32 px | −5.1 / −4 px, weight 500 |
| Coffee card name | 20 / 20 px | 20 / 20 px | −2 px, weight 500 |
| Sensory micro-label | 7 / 7.7 px | 7 / 7.7 px | +0.35 px, weight 400 |

The opening wordmark is art. The following large statement changes colour within its typography. Preserve the sentence rhythm in a studio adaptation.

Measured 7 px micro-labels are a weak transfer candidate. Set tasting details at a size that survives a handheld arm’s-length read (body 17–18 px; data labels never below 12 px) (adapted to house constants), then let the display type provide the density.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Film → strip → introduction | A blue strip and restrained navigation mark the hard cut from moving workshop to stationary prose. | Native scroll. Film timing independent. |
| Introduction → featured coffee → bag row | The prominent photo gives way to equivalent sample cards and specification detail. | Scroll-coupled change of scale. |
| Bag row → subscriptions | The pale catalogue turns into a dark photograph carrying two light illustrations. | Native scroll edge. The image provides the transition. |
| Subscriptions → wholesale | A light panel with a broad blue frame changes the audience to trade buyers. | Scroll-bound, no separately timed wipe observed. |
| Wholesale → merchandise | The copy/image pair exits to several products in a repeated grid. | Native scroll. |
| Merchandise → community | Dated portraits and reporting take the same card rhythm as the shop, with a different caption structure. | Scroll-bound. Horizontal rail dwell is visitor-directed. |
| Community → footer | A deep orange border collects the addresses, music and navigation into one final composition. | Native boundary, no independent easing isolated. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Roaster-to-turntable film | The opening alternates real coffee-making and a record under a fixed brand frame. | `film.muted=true; film.playsInline=true` and use a roaster poster for reduced motion. |
| Featured bag inset | A desktop product ticket remains legible over changing shots. | `.feature { position:absolute;inset:auto 2rem 2rem auto;max-width:22rem }` with an opaque surface. |
| Product hue on interaction | The card under the desktop pointer gains a contrasting coloured field. Phone cards carry distinct coloured surrounds directly. | `.bag:is(:hover,:focus-within) { background:var(--bag-colour) }` with `transition: background-color var(--t-micro) var(--ease-soft)` (adapted to house constants). |
| Subscription picture cards | Two small illustrated choices sit inside a much larger full-width photograph. | `.choices { display:flex;gap:1rem;align-self:end }` with both links outside the background image. |
| Noticeboard rail | Date, person or subject and short headline move together in a horizontal line of stories. | `.board { display:grid;grid-auto-flow:column;grid-auto-columns:min(18rem,75vw);overflow-x:auto }`. |
| Dismissible email offer | A promotional panel covers the page and temporarily interrupts scrolling. Two overlay elements reported 350 ms linear transitions (measured; we would use `--t-ui` / `--ease-quint`, never on arrival) (adapted to house constants). | `dialog.addEventListener('cancel',()=>storeDismissal())` and provide an explicit close button. |
| In-place product preview | A product’s quick-view button opened a modal in the same catalogue. The image and button registered 500 ms ease transitions during card interaction. | `preview.showModal(); opener.addEventListener('focus',restoreCardState,{once:true})` with an explicit close action. |

A live video element handled the opening and a 2D context was created during the route. No WebGL context appeared. The footer music content was visible on desktop. Playback was not required for the visit.

Keep the offer dismissible and the shop reachable with the keyboard. In a studio implementation, the visible record sequence should also make sense with sound muted.

## Imagery and 3D

Window and workshop light give the film yellow highlights and deep shadows. The solitary record and pale product ticket remain legible across different shots because both have clear outlines.

Bag fronts are cropped and scaled consistently, with illustrated packaging doing more identity work than custom 3D would add. The café and wholesale photo panels restore bodily scale.

Producer and team photos on the noticeboard provide specific people and places. The dated captions connect the portraits to the local programme.

## Phone

The film becomes a tall portrait with the wordmark over it, followed immediately by the blue strip and shop controls. The desktop floating product inset is absent from the touched opening layout.

The large brand introduction keeps the 41 px type size, so the text wraps into a longer, much narrower block. Products become successive coloured panels instead of a four-across row.

The two subscription drawings and merchandise occupy much more of each viewport. The footer prioritises addresses and collapsed navigation over the desktop music panel.

## Lessons for our studio

1. Identify one genuine, recurring practice in the business that can connect film, commerce and the footer.

2. Film the roast and the record from distances that remain identifiable in portrait crop.

3. Design a useful first frame for customers with autoplay disabled.

4. Keep one piece of shopping information in the desktop film and give it a solid ground.

5. Choose a single comparison order for origin, sensory notes and roast.

6. Test those data labels at arm’s length before deciding on a compact type size.

7. Give wholesale a separate content block and route from retail subscriptions.

8. Commission two subscription illustrations with distinguishable silhouettes.

9. Populate the community board with real local events or producers and give each item a date.

10. Keep each large statement typographically uniform while borrowing the page’s alternation of image and paper.

**Where imitation breaks down.** A record player, distressed type and random stickers can make any coffee brand look interchangeable. The two Harrisburg locations, sourcing stories, actual packaging and music programme create continuity here.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 6,693 and 10,400 CSS px. Approximate film and intro timing varies with media delivery.
