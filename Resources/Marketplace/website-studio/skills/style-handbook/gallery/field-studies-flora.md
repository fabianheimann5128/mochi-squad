# Field Studies Flora — A studio film opens onto a numbered botanical field guide

*Contributed analysis (Astra, 03.12.2026), reviewed for house rules.*

[Live site](https://www.fieldstudiesflora.com/) · 1/1 Studio · analysed 2026-12-03

## The concept from top to bottom

The film shows the people and things that the studio collects. The Services article then catalogues the
results in the manner of a field guide. The image’s role changes. First it occupies the
entire page, then it becomes a numbered piece of evidence inside a written account.
The cover occupies one viewport on both devices. The scroll analysis follows the linked Services article,
which reached the footer on both desktop and phone.

1. The cover begins with a pale ground and a small information strip. A film fills the screen. In the
   first sequence the workshop wall, pins and botanical drawings establish a place of work.
2. On desktop, a small left-hand directory overlays the film. On the phone, a masthead and a menu control
   replace this contents page.
3. Opening Services switches to warm paper. A chapter name and a lead paragraph occupy the centre. The
   reading voice changes from film observation to an illustrated essay.
4. The first figure shows the installation in a real room. Its caption identifies materials, location and
   photographer. Client and collaborator lists form parallel narrow columns lower down.
5. The article alternates further interiors, the maker’s history and a list of collaborators who supply
   plant material. The next picture can be located by its figure number.
6. A vessel photograph and the surrounding project notes connect floristry to object design. Farther
   down, an archive preview introduces a larger body of work.
7. Footer credits, a subscription field and a reappearance of the directory close the article. On the
   phone the second directory is large enough to function as the next route.

## First 6 seconds

- ≈0.3 s after the repeat desktop response, the cover showed a warm blank field with a small strip at the
  bottom.
- At ≈0.9 s a grey-to-white transition occupied the frame. The pale wordmark was faintly visible across
  the centre.
- Around ≈2.3 s the wordmark still floated in the luminous field.
- At ≈3.2 s the frame contained the workshop wall with the centred title over it.
- By ≈5.5 s the camera had moved closer to a pinned print. At ≈6 s the directory was visible along the
  left edge.
- The independently opened Services article loaded directly into its reading spread. It has a reading
  hierarchy even before all photographs finish decoding.

## Colour

Desktop Services sample uses five settled article frames from the upper essay, including two photographed
interiors. The opening film has a much wider, time-dependent range.

| Colour | Role | Approximate visible share |
|---|---|---:|
| `#FBF8F1` | Cream paper and close variations | ≈71% |
| `#563C24` | Timber, soil-dark interiors and mixed photograph shadows | ≈17% |
| `#DFDAD0` | Pale furnishings, type edges and image highlights | ≈11% |
| `#FCFAE7` | Remaining pale, warmer highlights | ≈1% |

The leafy green and blue seen in the film do not become interface colours. A pale neutral ground can
accommodate a cool window view and a red-brown room in adjacent figures.
Itten’s light–dark contrast organises the article. A large quantity of high-value paper gives medium-dark
photographs a strong figure–ground edge. The deliberately narrow saturation budget reserves hue changes
for the changing specimens.

## Colour psychology

- Cream and the procedure of numbering figures evoke an illustrated natural-history book. The analogy
  depends as much on the explanatory caption as on the paper colour.
- In this luxury service context, open space gives a visitor time to examine a branch against the room it
  was arranged for. Its value lies in the specificity of that view.
- A German reader could recognise a *Bestimmungsbuch* or horticultural catalogue in this structure. The
  actual plant material and credited suppliers give the allusion credibility.
- Green by itself would provide little evidence of a sustainable practice. Named growers and materials
  carry that informational burden here.

## Typography

| Role | Family | Desktop 1440 | Phone 390 | Desktop / phone tracking |
|---|---|---:|---:|---|
| Chapter title | Caslon Ionic, Ionic serif | 30/32 px | 26/32 px | 6 / 5.2 px |
| Article lead | Henry, Garamond-derived serif | 26/28 px | 20/22 px | −0.13 / −0.10 px |
| Client and collaborator register | Henry | 18/20 px | 14/16 px | −0.18 / −0.14 px |
| Figure caption | Henry | 12/13 px | 12/13 px | Normal, with 0.48 px for the marker |
| Utility details | Simon Mono, typewriter-style mono | 8/10 px | 8/10 px | Up to 0.8 px |

Commercial Type publishes Caslon Ionic. Henry is a commercial family designed by Matthieu Cortat and
published by 205TF. Simon Mono is sold by Actual Source under an organisation-size licence that covers
web use. The client’s contracts are nicht verifiziert. [Henry](https://www.205.tf/henry) · [Simon
Mono](https://actualsource.org/products/simon-mono-full-family) · [Gallery
credits](https://www.siteinspire.com/website/13458-field-studies-flora)
The Roman chapter number sits directly above the Services title.
The display line uses tracking of 20% of its em. The close-set body then feels like reading matter rather
than a second title. A serif italic distinguishes the credit or a term inside a caption.

## Transitions between sections

| Boundary | Trigger and appearance | Timing and easing |
|---|---|---|
| Pale opening → studio film | The moving picture replaces a light field while the title persists | ≈2–3.2 s during this load, with easing **nicht verifiziert** |
| Film → Services | Selection of a directory link changes a full-bleed film into a paper page | Navigation and image load dependent |
| Lead → first figure → registers | Figure and caption enter together before the narrower names follow | Scroll paced |
| Registers → further figures | An image edge punctuates alternating prose and lists | Scroll paced |
| Last full figure → archive | Thin rule and a more open display treatment introduce the thumbnails | Scroll paced |
| Archive → directory | Contact information gives way to narrow columns of routes | Native flow on phone |

## Animation and interaction catalogue

**Film cover with a persistent byline.** Give the picture the viewport and reserve a legible strip for its
credit and sound state. The original film changes shot without moving the directory.

```css
.film-cover { display: grid; min-height: 100svh; grid-template-rows: 1fr auto; }
.film-cover video { width: 100%; height: 100%; object-fit: cover; }
```

**Timed film metadata.** Show elapsed time beside the film credit. Use a button for sound and the native
clock for updates. Keep the information available during a pause in playback.

```js
film.addEventListener('timeupdate', () => {
  const t = Math.floor(film.currentTime)
  clock.textContent = Math.floor(t / 60) + 'm ' + (t % 60) + 's'
})
```

**Numbered photographic essay.** Keep the caption physically attached to the figure, including when a
two-column spread collapses. Increment the figure counter at the figure itself.

```css
.essay { counter-reset: plate; }
.essay figure { counter-increment: plate; }
.essay figcaption::before { content: counter(plate, upper-roman) ' · '; }
```

**Archive handoff.** Introduce the archive after readers know what the initial figures demonstrate. A
short overflow row can preview additional work before the main archive link.

```css
.archive-preview { display: flex; gap: .75rem; overflow-x: auto; }
.archive-preview figure { flex: 0 0 min(68vw, 21rem); }
```

## Imagery and 3D

The film moves through the studio’s walls, collections and work surfaces. The article shows the installed
arrangements from a distance that includes the table, furniture and wall behind the branches.
Soft interior light leaves enough shadow for a dark stem to register against plaster. Plants are
sometimes peripheral in the image because the photograph explains what they do to the room.
Supplier names and photographer credits are part of the imagery system. They let a prospective client
distinguish flowers, vessels and installation sites that might otherwise blend into a mood board.
No canvas/WebGL context was recorded on the inspected cover or Services article. The
foreground–background separation comes from the source photographs.

## Phone

The film’s desktop directory becomes an explicit menu. The credit strip still occupies the bottom edge of
the frame.
The article measured 3,342 px on the initial desktop pass and 6,177 px on the phone. Lazy-loaded pictures
can change the eventual desktop extent. On the phone the prose and captioned photographs form a
continuous reading route.
In the first mobile figure, the room fills most of the content width. The client and collaborator names
still sit side by side, creating a small register within the article. Body type grows in importance while
navigation consumes less space.

## Lessons for our studio

1. Ask the maker for one image of a project in its intended surroundings, not only its studio portrait.
2. Write each caption to identify material, use and photographer before choosing image order.
3. Separate a process film from a detailed service essay so readers can choose their pace.
4. Use a quiet paper that stays plausible beside warm and cool photographs.
5. Keep the two name registers aligned on the same baseline where they can be compared.
6. Reserve wide tracking for large, short section names that still read at a glance.
7. Link a figure to the collaborator or supplier relevant to that particular project.
8. Meet the reader with a practical archive after demonstrating how to read the first few plates.
9. Increase small support text for clients who need addresses or appointment information on the move.

The weak imitation prints an elaborate catalogue with labels that could accompany any picture. A florist
needs an arrangement, a room and a specific reason those two belong together.

[Services article](https://www.fieldstudiesflora.com/services/) · [Selected work](https://www.fieldstudiesflora.com/work/)
