# specs.berlin — From a face wearing the frame to the Berlin shop that fits it

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://specs.berlin/) · Humans & Machines and Raffael Stüken · Awwwards Honorable Mention, 2024-04-02 · analysed 2026-12-03. [Award record and credits](https://www.awwwards.com/sites/specs-berlin)

## The concept from top to bottom

The opening resembles an eyewear campaign and the middle resembles a tray in an optician’s shop. The final addresses make the connection between fashion selection and an actual fitting.

The visible variable is how much context surrounds a frame. A face establishes its scale, a frontal product view exposes its shape and a local store explains how to try it on.

1. Two people wearing different frames share a large portrait. The campaign name is set on its inner edge, with the business introduction in the outer margin.

2. An extreme close-up of sunglasses changes the viewing distance. The next campaign caption moves to the other side of the spread.

3. A short practical introduction clears the image. Three editorial photographs link to sunglasses, opticals and accessories.

4. Rows of isolated frames follow on almost identical light grounds. The repeated bridge height and frontal view invite comparisons of rim thickness and lens shape.

5. Two active lifestyle photographs interrupt the face-on catalogue. The brand directory alternates a column of images with a vertical list of names.

6. Two stores in Berlin receive separate photographs, addresses and directions. A small footer gives language, delivery and legal routes.

## First 6 seconds

At navigation commit the sampled desktop showed paper, the small business introduction, featured name and a reserved pale image rectangle.

At ≈0.8 s the two-person portrait filled its frame. Through ≈2.3, ≈4.2 and ≈5.8 s the crop and title remained in place.

The image appears with the layout already established. The consent interface was declined on both widths. The bottom notice persisted or reappeared on the phone after refusal. An exact image fade curve was **nicht verifiziert**.

## Colour

Approximate area shares group pixels from equally weighted desktop scroll samples by their nearest representative RGB swatch. The groups include photography and antialiasing. A small accent can disappear into a larger colour family.

| Swatch | Approx. area | Role in the composition |
| --- | --- | --- |
| `#F6F6F6` | ≈56% | Pale paper around editorial material and pale product grounds. |
| `#1E1E1E` | ≈8% | Heading ink, dark rims and lens silhouettes. |
| `#BFBDBA` | ≈13% | Near-neutral grey in the brand index and product shadows. |
| `#C59779` | ≈5% | Representative warm portrait highlights. |
| `#765642` | ≈13% | Darker warm clothing, skin, hair and acetate tones. |
| `#B6AA93` | ≈5% | Muted fabric and warm neutral photographic values. |

The opening warm skin and red knitwear sit against muted green clothing. That modest warm–cool contrast makes two people distinguishable without creating two different campaigns.

The retail grid lowers saturation and suppresses background value differences. The lens tint becomes a feature a customer can actually compare. The darkest outlines carry high local contrast against the paper.

## Colour psychology

Portraits communicate how these frames might be worn. Front-on views answer a different question about bridge, lens proportion and outline. Reading taste and practicality in sequence is a design interpretation.

In Berlin, addresses, local area names and fitting access give the spare typographic system local meaning. Swiss-style type alone would be weak evidence of precision or quality in eye care.

## Typography

The loaded aliases were NeueHaas-Regular and NeueHaas-Medium, both neo-grotesque sans settings. The names are consistent with Neue Haas Grotesk. The exact text/display cut, vendor and site licence are **nicht verifiziert**. Chrome exposed a generic sanitised internal PostScript name, which did not resolve the cut. [Commercial Type family specimen](https://commercialtype.com/uploads/0216/405780ca46447a5a57f3744121e0994aef1a1f75cfab758d3c76fb24906e5588/Neue_Haas_Grotesk-collection.pdf)

| Role | 1440 px, size / line height | 390 px, size / line height | Tracking |
| --- | --- | --- | --- |
| Visible campaign title | 38.4 / 43.78 px | 19.75 / 24.69 px | 1.152 / 0.198 px, weight 600 |
| Business introduction | 16 / 20 px | 15.8 / 19.75 px | 0.32 / 0.316 px, weight 400 |
| Category title | 16 / 20 px | 15.8 / 19.75 px | 0.16 / 0.158 px, weight 600 |

The campaign category appears on its own line above the featured name. The H1 also assigns the domain suffix a different weight (not for us: owner's rule).

Carry forward the way the complete title meets the inside edge of a photograph. A uniform setting of the campaign name can create the same visual hinge.

## Transitions between sections

Thresholds follow the desktop route. A scroll-bound cut has no independent clock. Rebuild timings below are explicitly marked where the live curve could not be isolated.

| Boundary | Visible change and trigger | Timing and easing |
| --- | --- | --- |
| Campaign one → campaign two | The image and caption trade sides around a shared axis. | Timed by ordinary scrolling, no separate easing measured. |
| Second campaign → introduction → categories | A near-empty paper band clears the lens close-up before three faces and accessories arrive. | Native scroll. |
| Categories → arrivals | Full images give way to a front-on grid with repeated alignment. | Native scroll boundary without a separate delay. |
| Arrivals → sport campaigns | People in motion replace isolated objects as two labelled image blocks. | Scroll-coupled change in image scale. |
| Sport → brand directory | A muted grey index occupies the right side opposite a narrow image column. | Entry with scroll. Two matching featured-brand lists registered 25 s linear animations. |
| Directory → visits → footer | Photography widens again for individual stores before a smaller utility row. | Scroll-bound. The large pauses arise from layout spacing. |

## Animation and interaction catalogue

The recipes are original implementation sketches. Each uses local component references. Example timings belong to the proposed implementation unless a live timing is identified.

| Effect | What changes and when | Own mini-recipe |
| --- | --- | --- |
| Alternating campaign hinge | The caption is aligned with the inner edge of the photograph on successive spreads. | `.spread { display:grid;grid-template-columns:1fr 1fr }` and place the second photograph in column one. |
| Portrait-to-flat comparison | A chapter edge exchanges worn eyewear for front-facing product photos. | `.frame-view img { width:100%;aspect-ratio:4/3;object-fit:contain }` with consistent optical baselines. |
| Compact product rail | On phone, multiple neighbouring frames remain visible in a horizontally accessible run. | `.tray { display:flex;overflow-x:auto;scroll-snap-type:x proximity }` plus `scroll-snap-align:start` on each frame. |
| Brand index beside portraits | The desktop index sets names down a grey column opposite editorial photos. | `.brands { display:grid;grid-template-columns:1fr 1fr }` with real text links in its list. |
| Store contact pair | A portrait and explicit address turn the campaign into a local fitting route. | `.locations { display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,24rem),1fr)) }`. |
| Featured-label loop | Two matching brand-name lists cycle with a live 25 s linear interval. One duplicate makes the join continuous. | `names.animate([{translate:'0 0'},{translate:'0 -50%'}],{duration:25000,iterations:Infinity})` after duplicating a decorative track. |
| Service notice ticker | A narrow strip moves the returns information along the header on a measured 24 s linear cycle. | `notice.animate([{translate:'0 0'},{translate:'-50% 0'}],{duration:24000,iterations:Infinity})` with a stationary accessible description. |

The main effect comes from moving between two photographic conventions, editorial and catalogue. There were no canvas contexts in either measured route.

A stationary first frame and a uniform camera angle make this a particularly transferable example for an optician with a modest interaction budget.

## Imagery and 3D

The first portrait puts different glasses on two different faces at the same camera distance. The next close-up isolates bridge and lens material in almost the opposite crop.

White product grounds protect visible silhouettes. Later cycling and wraparound frames reintroduce a task and environment.

The local section returns to people wearing the product. Pairing these images with precise addresses is what makes the fashion shoot serve the physical business.

## Phone

The company introduction moves above the portrait. The campaign caption moves below the image into its own pale band instead of covering the glasses.

The category images fill the width one by one. Product thumbnails remain narrower than a screen, preserving an at-a-glance comparison on the small display.

The long desktop brand directory becomes a much more compact illustrated entry. Each local store gets its own vertical photo, hours and directions block.

## Lessons for our studio

1. Photograph the same type of item both on a face and on a neutral field.

2. Choose two faces with enough separation to read the shape of both frames.

3. Put the complete campaign name at the edge shared by type and image.

4. Reserve image aspect ratio before the first campaign photo arrives.

5. Use one camera angle for the entire frontal comparison row.

6. Show at least one neighbouring frame when the phone tray is horizontally scrollable.

7. Give each location a separate identifier, opening hours and directions link.

8. Keep appointment access visible while readers compare labels.

9. Test German brand names and store addresses before setting the width of the directory.

**Where imitation breaks down.** Centred type over an arbitrary fashion picture turns into campaign wallpaper. The optician earns that first picture by following it with comparable silhouettes and two real places to try them on.

**Viewing record.** Chrome viewport 1440 × 900 and touch viewport 390 × 844. After scrolling, the respective document heights were 8,151 and 7,346 CSS px. Approximate film and intro timing varies with media delivery.
