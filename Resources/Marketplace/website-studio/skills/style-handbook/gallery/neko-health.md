# Neko Health — A single clinic visit unfolds into a record of change over time

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[UK English route](https://www.nekohealth.com/gb/en) · G—W Studios with Neko Design Labs, web and motion design · analysed 2026-12-03

## The concept from top to bottom

The site first explains what happens in one appointment and then changes the unit of time. A rotating
point on a circle gives repeated visits a visual form. The composition moves from a person in a room to a
record that can be revisited.
This is the UK service as inspected. The observations concern presentation. No clinical outcome, safety
or efficacy was tested.

1. A patient’s face appears against the smooth curved wall of a scanning room. A compact summary
   identifies duration, results and the price quoted on this route.
2. Four views break the appointment into views covering skin and body, heart and circulation, blood
   work, and consultation. Each has a person, instrument or clinician attached to it.
3. On pale yellow, a short proposition gains contrast progressively as the reader moves down. It makes a
   pause between the list of procedures and the reasoning behind them.
4. The current stage changes from technology to care and results. Desktop pairs a large photograph with a
   tabbed explanation. Selecting Care produced a staff portrait in the left frame.
5. A light field introduces a circle. The dot advances between stages and the text changes as the visitor
   scrolls. A complete loop makes a repeat visit easier to imagine than a second feature grid would.
6. After the diagram the page reduces to a single quotation, then a short list of UK locations. The long
   explanation ends in concrete destinations.
7. A press feature, publication marks and a final waitlist action lead into a yellow footer with a dark
   base. The primary action uses the same cyan as at the opening.

## First 6 seconds

- At ≈0.6 s on the repeat desktop run the headline, header and primary cyan action were already visible
  on a light field.
- At ≈1.6 s the patient photograph filled the hero. The typography kept its position when the image
  arrived.
- At ≈2.7 s the consent panel appeared in the lower left. The refusal action was used.
- In the first desktop capture the hero held through the six-second boundary. There was no visible
  countdown or cinematic entry gate.
- On the phone, the face, centered headline and link were readable in the first second of the initial
  pass. The panel appeared later in that session.

## Colour

Representative areas group similar colours from 20 desktop scroll frames. Subtle yellow gradients
generate many near-white values. Swatches for the small action are sampled from the solid button face.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#FFFFFF` and nearby whites | Reading areas, diagram surround and location register | ≈40% |
| `#FFFBD0` and `#FFFDF2` | Warm gradients around steps and diagram | ≈29% |
| `#C9C5AB` and `#EDE9D6` | Clinic surfaces, warm image midtones | ≈21% |
| `#615E55` | Mid-dark photograph and type/shadow cluster | ≈9% |
| `#019EC9` | Primary action, sampled cyan | ≈1% or less across sampled frames |

At the close the footer reaches a much more definite lemon, sampled near `#FEF596`. Its broad light value
keeps black links readable. The hue gains significance by repeating the glow used in the diagram.
Itten’s warm–cool and quantity contrasts work together. A concentrated cool action remains locatable
among broad warm surfaces. Dark text and white space do more structural work than saturation.

## Colour psychology

- Pale yellow and warm room light place the scanner close to domestic or hospitality imagery. Soft light
  may support the intended sense of approachability. Patient mood was **nicht verifiziert**.
- The cyan action gives a precise repeatable signal for joining the service. Keeping it on controls
  prevents confusion with chart or clinical-status meanings.
- In Germany, strong yellow can signal caution in a medical or industrial setting. The pale, continuous
  light field and the absence of hazard-strip geometry change the context.
- A medical practice transferring this palette still needs labelled results, clinical explanations and
  factual appointments. A reassuring colour carries no evidence about the result.

## Typography

| Role | Family | Desktop 1440 | Phone 390 | Tracking |
|---|---|---:|---:|---|
| Hero | Orleans, calligraphic display sans | 94/94 px | 40/44 px | Normal |
| Major section | Orleans | 64/64 px | Size of this exact heading nicht verifiziert | Normal |
| Scroll-read passage | Orleans | 44/52 px | 32/40 px | Normal |
| Hero body | IBM Plex Sans | 17/24 px | 16/24 px | −0.1 px |
| Location links | Orleans | 32/40 px | 18/20 px | Normal |

Commercial Type describes Orleans as a calligraphic sans. The stroke modulation can make it look like a
serif in small thumbnails. IBM publishes Plex Sans under SIL OFL 1.1. The licence held for the site’s
Orleans file is nicht verifiziert. [Orleans
specimen](https://commercialtype.com/uploads/1021/f9de1ab708ff939ff8d5ce2649fade6b6fd87e0c620a3a695a99d08f87ef869e/Orleans-family.pdf)
· [IBM licence](https://github.com/IBM/plex/blob/master/LICENSE.txt)
The four procedure names stay readable at a glance because the serif-like modulation belongs to whole
headings. The subsequent reading passage progressively emphasises individual words. An adaptation can increase the opacity of complete sentences while retaining
full baseline contrast.

## Transitions between sections

| Boundary | Trigger and appearance | Timing |
|---|---|---|
| Hero → procedure overview | Large image gives way to a warm field and four close-up cards | Scroll distance |
| Procedures → proposition | Cards leave and a short passage occupies the available white space | Scroll-linked text contrast, with the curve **nicht verifiziert** |
| Proposition → evidence | Paired image and tab content enter on a pale neutral panel | Scroll-driven entry, followed by a click to select a theme |
| Evidence → ongoing record | Image block leaves and a centred circle takes visual priority | Scroll distance |
| Record → quotation → locations | The moving point yields to static text and ruled choices | User paced |
| Locations → press → waitlist | A wide evidence image gives way to publication marks, then a yellow field | Native vertical travel |

## Animation and interaction catalogue

**Break an appointment into visible operations.** Use four captioned views with a consistent frame. On
the phone each image precedes its explanation in reading order.

```css
.scan-steps { display: grid; gap: 1rem; grid-template-columns: repeat(4, 1fr); }
@media (max-width: 46rem) { .scan-steps { grid-template-columns: 1fr; } }
```

**Paired evidence tabs.** Replace the selected photograph and its corresponding explanation together.
Keep the name of the selected tab available to assistive technology.

```js
function selectEvidence(i) {
  tabs.forEach((tab, k) => tab.setAttribute('aria-selected', String(k === i)))
  panels.forEach((panel, k) => { panel.hidden = k !== i })
}
```

**Scroll-governed orbital diagram.** Clamp the section progress to one turn, move one dot, and update the
accompanying stage. A static numbered list can carry the same information for reduced motion.

```js
const p = Math.max(0, Math.min(1, progress))
const angle = p * 2 * Math.PI
dot.setAttribute('cx', 50 + 42 * Math.cos(angle))
dot.setAttribute('cy', 50 + 42 * Math.sin(angle))
```

**Persistent action colour.** Keep the waitlist link aligned to an edge as sections change. Use a real
focus ring that remains identifiable on the light yellow region.

```css
.booking-link { position: sticky; inset-block-start: 1rem; }
.booking-link:focus-visible { outline: 3px solid currentColor; outline-offset: 3px; }
```

## Imagery and 3D

- The opening includes an eye-level face and the rounded clinic architecture. Their overlap conveys that
  a person will inhabit the room.
- Procedural detail shots move closer to skin, a hand, the testing apparatus and a clinician. Their
  shared pale illumination makes the steps feel connected.
- The circular information graphic is distinct from clinical imaging. Its change over time carries an
  explanation, while the photographs show equipment and people.
- No WebGL context appeared on the inspected UK home route. The precise implementation of the moving dot
  is **nicht verifiziert**. The SVG recipe above provides an independent build option.

## Phone

The patient’s face moves below the opening text and fills most of the lower image. Three short visit
facts sit on a contrasting band. The 94 px desktop opening becomes 40 px with a 44 px line box.
The four overview tiles become an ordered run of images and captions. The desktop image/text pair becomes
a sequence of larger photographic panels with a stage marker so the selected stage can use the whole width.
In the orbit sequence the circle remains above while the stage explanation occupies its own block below.
The geometry is not shrunk until it contains an unreadable paragraph.
A long page still needs a direct visit action. In the phone run the compact header kept a route available
even while the sequence occupied most of the view.

## Lessons for our studio

1. Show an identifiable person in the room where the service occurs.
2. Describe an appointment in concrete steps and pair each one with a corresponding picture.
3. Put cost, duration and outcome format together in a short facts band.
4. Reserve one cool action colour for the same decision wherever it appears.
5. Match every stage in a diagram with a heading and a readable text equivalent.
6. When the diagram gets narrower, move its explanation outside the circle.
7. Test a visitor who scrolls straight past the presentation and wants only the nearest location.
8. Give photographic evidence and attributed quotations different display treatments.
9. Keep reduced-motion readers on the same set of service information and action links.

An orbit that spins without saying what changes between visits turns a clear explanation into a loading
indicator. For a smaller practice, the number of real, explainable stages should determine whether to
draw a circle at all.

[2026 design team case study](https://g-w.studio/en/projects/neko-health) · [Earlier Siteinspire feature](https://www.siteinspire.com/website/12947-neko-health)
