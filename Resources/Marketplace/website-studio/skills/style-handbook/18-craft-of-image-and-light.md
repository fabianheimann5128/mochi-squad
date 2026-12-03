# 18 · Craft of image and light — photography, motion, 3D models, materials, light

How to make the product, the room and the work look *true* on screen: which shot answers which question, how a
sequence of images tells a story, when motion explains something, how a web model is built and handed off, and how
light, materials and colour management decide whether brass looks like brass. Merged from chapters 05, 06 and 07 of
the contributed *Expert Source Handbook* (reviewed 03.12.2026). The sources are summarised in our words; the
exercises and numbers are **studio tests**, not values from the sources unless a source is named. Source IDs (VI, MO,
LI, KB) resolve in 16 §5.

**Who reads what, when.**

| Part | Who | When |
|---|---|---|
| §1 Image direction and motion | art director (shot list, sequence), writer (alt text, captions), builder (`<picture>`, motion) | concept; build pass 2 and 3 |
| §2 3D models and materials | builder | before building or accepting any 3D asset; build pass 3 |
| §3 Light, camera, rendering | builder, art director | hero scene prototype (playbook step 3); critique of any render |
| §4 Image rights | writer, art director | whenever an image or reference enters `CONTENT-SOURCES.md` or a board |

**House constants that win over anything below** (09 §0.1, 07 §2): the imagery ladder (the user's own photos → free
photos that truly fit → a concept that needs no photos; 09 §0.2, CRAFT-FLOOR §1); one grade for all images
(`../creative-development/scripts/grade.py`); every scene has a poster frame in the HTML, a reduced-motion state and
a phone version; motion uses only the tokens of 05 §0; renderer tone mapping defaults to AgX, Neutral for product
and brand colours that must stay true (07 §2.2); budgets of 07 §5 on a real phone (07 §5A).

## 1. Image direction, photography and motion

### 1.1 Each shot answers one question

The same handle needs three views to be sold: the room shows *where* it sits, a hand on it shows *scale*, raking light
along the edge shows *how it is finished*. Write the shot list as questions, not as subjects (studio method):

| Shot (VI03 shot sizes) | Question it answers | Bakery example | Joinery example |
|---|---|---|---|
| Wide / Totale | Where am I, what kind of place? | the shop at opening | the cabinet in its narrow room |
| Medium / Halbnahe | Who does what? | hands shaping dough | the joint being fitted |
| Detail | What exactly am I buying? | the crumb | the edge under raking light |

Keep white balance and one recurring element (an apron, a workbench) across the set so the shots read as one shoot
(CRAFT-FLOOR §1 "one shoot, not a collage of stock"). For German shoot briefs the terms are *Totale, Halbtotale,
Halbnahe, Nahe, Detail* (VI03, bpb film glossary).

### 1.2 Reviewing a photo before it goes in

Separate three steps (VI01 Getty: description → analysis → interpretation; VI02 Library of Congress: observation,
reflection, question):
1. **Describe** what is visible: gaze, distance, lit area, what is sharp.
2. **Analyse** which of these choices makes the moment understandable.
3. **Interpret** last, and mark any guessed viewer reaction as a hypothesis.

Look at the photo *without* its headline. If someone calls the workshop "handmade", ask which visible step supports
that; if none does, order a closer shot or narrow the claim in the copy (writer). This is the image side of our honesty
rule: an image must not claim what the business has not confirmed.

### 1.3 Sequences: where the turn goes

- **Plan the strongest change at the turning point** (VI04 Block: space, shape, tone and rhythm follow the story).
  Hotel example: two wood-dominated close-ups, then the third frame opens onto the view — the biggest jump in
  brightness sits exactly there. Print the thumbnails in greyscale: the sequence must read without colour.
- **Readers fill the gap between two images** (VI05 McCloud). Two photos of a piece of furniture may skip a step if a
  tool or a joint makes the link legible. Test: three people explain the transition in their own words; if their
  readings differ, brief an in-between shot.
- **Guided first, then free** (VI07 Segel & Heer, studied on data visualisation): a short guided sequence (the same
  flat by day and at night), then the visitor chooses floor plan or location. Whether that transfer helps an
  apartment comparison is a local test, not a finding.
- **Small multiples compare only with the same scale and viewpoint** (VI06 Tufte). Four finishes of a handle: same
  camera, same light, same neutral ground, same crop — the gold finish does not get a bigger frame for being
  dearer. Label each.

### 1.4 Motion that explains

- **Every effect gets a sentence with a reason** (VI09 Head: orientation, feedback, explanation). Template: "When the
  visitor <does X>, <Y> stays/moves so that <Z> becomes visible." If the "so that" clause is hard to write, compare
  the prototype against a static version; keep the motion only if it wins.
- **Keep identity through change** (VI08 Heer & Robertson): after sorting or filtering, can someone find their
  selected item again? Give it a persistent label and a controlled position change. The study gives no universal
  duration — durations and easings come from 05 §0 (`--ease-out` for reveals, `--ease-quint` for UI, `--t-ui`
  450 ms for panels) *(adapted to house constants)*.
- **A personal gesture is not production scale** (VI10, ToyFight's own case study): one small object can show where a
  business comes from while the list of work stays plain and reachable. A studio portfolio tells nothing about a
  client's budget or results.
- **Acceptance question for any motion scene:** can the visitor answer the page's key question *before* the
  animation has loaded? If yes, image and copy carry the information and motion is an addition, as it should be.

### 1.5 Crops, `<picture>` and alt text

- **Art-directed crops** (VI11 MDN): when desktop and phone need different compositions, use `<picture>` with media
  conditions — the wide shot shows entrance and reception, the portrait crop keeps the door recognisable. Test: is the
  door identifiable at 390 CSS px? (Our previews render 390/768/1440.) The `<img>` carries the alt text.
- **Alt text follows the image's function** (VI12 W3C decision tree): a photo that links to booking needs a link name
  ("Zimmer buchen"); a stand-alone photo showing two steps at the entrance carries information ("Zwei Stufen vor der
  Eingangstür"); the same file repeated as decoration gets `alt=""`. The writer writes these (COPY-RULES 10).
- **Video beside text that runs > 5 s** needs a reachable pause control unless essential (IA07, WCAG 2.2.2); check
  the paused frame too (02 §14 video loops).

### 1.6 Worked example — one shoot brief, two media (studio exercise)

A small furniture maker wants to show that a drawer opens with one hand. Wide shot: the piece in a narrow room.
Close-up: the grip. Last frame: the drawer fully open. The maker confirms the clearance needed; the caption states the
dimension *and* the state in which it was measured. Frame the hand movement **vertically** on the shoot for the phone
page; for reduced motion show the states side by side or stacked. Acceptance question to a visitor: "How much free
depth does the drawer need?" — answerable before any animation runs.

## 2. 3D models and materials

### 2.1 Three views, three jobs

Camera distance decides where geometry, texture and render time pay off. Give each view one job: the **thumbnail**
answers "which product?" (silhouette: a lever handle by its bend, neck and rose), the **three-quarter view** "how is it
made?", the **detail** "which finish am I buying?" (bevel and brushing). Approval basis: one physical dimension, one
frontal reference photo and one comparable photo under grazing light. Numbers below are studio tests.

### 2.2 Find which discipline owns a defect

Render the same view three times — **black silhouette, neutral clay, final material** (MO01 Real-Time Rendering) — and
read the first pass that fails:

| Symptom | Likely owner | Check |
|---|---|---|
| a faceted arc on an armrest | outline / geometry | more segments where the silhouette shows, not everywhere |
| a dent that travels across a flat face | normals | disable the normal map; then tangent basis, channel orientation, UVs, colour space one at a time (MO04) |
| grain that shimmers as the camera recedes | texture filtering | mipmaps and anisotropy |
| a highlight that kinks at a UV seam | tangent basis mismatch between baker and renderer | bake on the final triangulated export mesh; ship or regenerate MikkTSpace tangents for the same UVs (MO04) |

### 2.3 Building the asset

- **Bevels** (MO02 Blender 4.5): a modelled bevel adds a face that can carry a strip of light; custom normals change
  shading, but the mesh still makes the outline. Size the bevel from a measured edge and record the width method
  ("Width" and "Offset" are different measures). Sweep a grazing light over a corner and over a broad face; log
  overlaps at tight radii separately from dents on the front.
- **Decimation** (MO03 Garland & Heckbert): a small geometric error can still erase what makes the product
  recognisable — the gap under a handle, a spectacle rim. Make two lighter candidates, overlay their black masks at
  the smallest card width, and check the hinge at the most oblique allowed view. The verdict holds for those views
  only.
- **Materials** (MO05 Burley): roughness controls how spread the reflection is. Show three samples of the same ash
  and vary *only* roughness (light, base colour and camera locked). If darkening the base colour is the only way to
  make it look matte, the reflection was too weak to see. On varnished wood, grain and gloss sit in different layers;
  core glTF cannot express everything a film material can.
- **glTF facts** (MO06): metres as unit; roughness in **G**, metalness in **B**, occlusion in **R** (may share one
  image); base colour is sRGB, roughness/metalness/normal are linear data. Judge painted or anodised metal by its
  visible surface: an opaque paint layer is a dielectric (metalness 0) even on a metal part. This matches 07 §2.2
  (colour maps `SRGBColorSpace`, data maps `NoColorSpace`).
- **UVs and textures** (MO07 Khronos 3D Commerce guidelines, CC BY 4.0): put seams on real folds; keep names, lot
  codes and logos right-reading and legible; bleed edge colours past island borders and check at small mip levels;
  tiny hidden faces get fewer texels than the printed front.

### 2.4 Optimising for the web (MO08, MO09)

Each step saves a different cost; change **one at a time** and log transferred bytes, time to first interactive view
and draw calls together.

| Step | What it saves | Watch out |
|---|---|---|
| fewer triangles | geometry work | silhouette (2.3) |
| index reordering (meshoptimizer) | vertex reuse | — |
| quantisation | memory, bytes of selected attributes | precision on small parts |
| transfer compression (meshopt/Draco) | download | decoder size and decode time |
| instancing (24 identical lobby chairs) | draw calls | shared mesh and material do not guarantee one draw call; the runtime must instance |
| KTX2 / Basis (MO09) | GPU memory, download | ETC1S is compact and suits colour data; UASTC (optionally Zstd) is the quality choice for normal maps and fine lettering; test the real mobile transcode and the fallback when the decoder is missing — the poster frame must still show the product |

Budgets: 07 §5 and the real-phone protocol 07 §5A win over any number here *(adapted to house constants)*.

### 2.5 Bench test — a brass handle (studio exercise)

The client supplies a sample handle, a dimension drawing and a photo; product card 160 CSS px wide, detail view 640.
If the drawing says 160 mm and the handle covers 128 image px in the small test export, about 1.25 mm projects to one
pixel along the camera-parallel axis (perspective, angle and device pixel ratio change this). So: check finger
clearance and rose as a silhouette first; then one edge at the detail camera. If a smoother curve only raises the
polygon count, keep the lighter model. If the reflected strip breaks into steps, check bevel segments, then imported
normals. Photograph a real brushed sample in the render's orientation.

**Hand-off to the build:** untouched reference model, optimised GLB, the three camera views, the comparison photo.
Measure on the target phone with a cold cache, then a rotation with the model fully loaded — size drift, a material
defect and stutter then show up as three separate findings.

## 3. Light, camera and rendering

### 3.1 Three separate decisions, in this order

1. **Camera and framing** locked.
2. **Light** judged on a neutral (clay) surface: the separation between lit and shaded side.
3. **Material, then the output transform** (tone mapping and exposure).

Only this order shows whether a missing highlight belongs to the light, the material or the output. Start the light
from the detail the visitor must judge: on a brass handle the bright strip traces the bevel, its path the curvature,
its width the source size together with roughness; in a hotel room one visible window explains the light direction
for the whole space.

### 3.2 Light on reflective things

- **Family of angles** (LI01 *Light — Science & Magic*): a mirror-like surface only shows a light source if it sits in
  the directions that reflect into the camera; with polished metal the *shape of the reflected studio* is part of the
  picture. For a chrome tap, move a white card and a black flag while object and camera stay put; the chrome must see
  bright in one region and dark in another. When the metal outline drowns in an even white surround, a second piece
  of dark card helps more than another lamp. In three.js: an environment with a dark band, or a black plane the
  object can reflect.
- **Reference setups** (LI02 Schuy, *Objektfotografie*): for a joinery, two small setups — a brass sample (place the
  reflection so it describes the form) and an ash offcut (show fibre direction and open pores). Sketch camera, light
  surface and flag from above; the sketch helps the builder reproduce the difference. A photo setup gives no shader values;
  those need their own tests.
- **Point vs area light** (LI04 *Physically Based Rendering*): an ideal point source falls off with the square of
  distance (1 m → 2 m = one quarter); an extended source must be integrated over its visible size. Check: a 60 cm
  emitter seen face-on at 1.2 m spans about 28.1°, a 30 cm one about 14.3° (2 · atan(half-width / distance)) — the
  larger one gives the softer shadow edge; real penumbra also depends on object and receiver. In three.js,
  `RectAreaLight` casts **no shadows** (LI08): a small product still needs its own contact shadow (07 §2.3.3).

### 3.3 Honest camera

Moving the camera changes the relation of foreground and background; narrowing the field of view from the same spot
only crops the same perspective (LI03 Brown, *Cinematography*). Compare a hotel room from the door and from inside,
with the bed the same size in both (adjust the FOV), then compare converging edges, wall distance and window
proportions. Choose the view that makes the *real* room understandable: a wide-angle exaggeration misstates its size in
a render as much as in a photo — that is a false claim, and our honesty rule applies to images too.

### 3.4 Grounding a 3D object in a photograph

Capture the light of the real place and light the object with it (LI05 Debevec, image-based lighting). The window
reflected in a coffee pot and the shadow under it must agree with the photographed room. Mark the brightest opening in
the background plate and find its direction on a mirror test sphere; if they disagree after a camera turn, fix the
environment rotation first. A distant environment map neither models a nearby table lamp nor adds contact shadow on
the tabletop — add both explicitly. (House: HDRI for reflections, never as visible background, 07 §2.3.1.)

### 3.5 Colour management from Blender to browser

- **Blender** (LI06): scene values are linear; the view transform (AgX, Khronos PBR Neutral …) decides how they look
  on the display. In the approval note beside every render, write: lighting file, its rotation, exposure, view
  transform, display target. Interpret an EXR by its declared encoding (the extension does not name its primaries);
  keep a display-referred reference JPEG apart from linear scene assets.
- **Tone mapper choice** (LI07 Khronos PBR Neutral): built for faithful product colour under neutral light with bright
  highlights — the right pick for catalogue images where variants must stay comparable (three coloured spectacle
  frames: same camera, grey environment, exposure, transform; judge the largest diffuse area and the strongest
  highlight separately). It does no general gamut mapping and assumes Rec. 709 primaries. A violet lamp may
  legitimately change a red frame; no transform replaces a physical colour sample. **House default stays AgX** for
  food, wood, interiors and warm light; Neutral for product/brand colours (07 §2.2) *(adapted to house constants)*.
- **three.js** (LI08): working space is Linear-sRGB; colour textures get `SRGBColorSpace`, normal/roughness maps stay
  data; with glTF first check what the loader assigned — a blanket sRGB switch on all textures ruins the result.
  Direct output:

  ```js
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.NeutralToneMapping; // product comparison; house default AgXToneMapping (07 §2.1)
  renderer.toneMappingExposure = 1;                // start value; set by eye on the brightest material (07 §2.2)
  ```

  With postprocessing, the output transform happens **exactly once** at the right stage (`OutputPass`, or tone
  mapping in the last pass with renderer tone mapping off — 07 §3.24). `PMREMGenerator` prefilters the environment for
  rough reflections.

### 3.6 Reduced motion and failure paths for scenes

WCAG 2.3.3 (AAA, LI09) covers motion triggered by interaction, with an exception for essential motion; a
scroll-driven camera move is exactly that case. A good alternative **keeps the information** the move conveyed:
three titled still views; the same details reachable with plain buttons by keyboard; if the WebGL context fails, the
static product image, dimensions, material name and the route to buy/enquire stay visible. Checking one criterion is
not a WCAG conformance claim. (House: poster frame + reduced-motion state + phone version for every scene, 09 §0.1.)

### 3.7 Review exercise — two finishes, one lighting decision (studio exercise)

A bakery sells a biscuit tin in matte lacquer and brushed metal; the printed logo must stay legible on a phone. Set a
neutral ground, a locked camera and one elongated bright reflection; the finish name is HTML beside the image.
- **Pass 1:** compare a small and a larger emitter centred on the same direction, grey reference exposure matched so
  extra energy does not decide the result. Metal: width and continuity of the strip. Lacquer: local logo legibility
  and contact at the lid rim.
- **Pass 2:** lock the light; compare the approved view as poster and as live scene inside the finished 390 px page.
  Look for a blown bright edge, double output transform, cropped letters, lost contact shadow. Accept when both
  finishes stay distinguishable and the logo reads without turning the tin.
- **Pass 3:** reduced motion on, then the GPU path off; in both, reach title, capacity, finish choice and the buy
  route by keyboard. File a reference image, the render configuration and device/browser version with the result.

## 4. Image archives and reuse (KB01–KB03)

- For a reference work record: object, year, material, collection link, **our own observation**, and which principle
  it gives (line, printing process, composition). Image reuse is checked on the object record — a metadata licence is
  not an image licence (KB01 Städel).
- The Met marks public-domain images as Open Access (CC0) per object (KB02); check the mark each time. For a
  reference to a painting, link + accession number + our own description is usually enough.
- CC licences differ on attribution, adaptation, sharing and commercial use (KB03). Record licence, notice on the work
  and date checked in `CONTENT-SOURCES.md`. Never use CC BY-NC material on a business site.

## 5. Checklist (the builder before hand-off, the art director in critique)

- [ ] Shot list written as questions (where / who-does-what / which finish); one white balance, one recurring element.
- [ ] Every claim an image implies ("handmade", "spacious") is confirmed; wide-angle does not misstate a room.
- [ ] Sequence: the biggest visual change sits at the turn; greyscale print still reads.
- [ ] Each motion effect has its "so that" sentence; durations/easings from 05 §0 only.
- [ ] `<picture>` crops checked at 390 px; alt text by function; pause control on video > 5 s.
- [ ] 3D: silhouette → clay → material passes done; thumbnail, three-quarter and detail each answer their question.
- [ ] glTF channels and colour spaces right; output transform applied once; tone mapper chosen deliberately.
- [ ] Contact shadow present; HDRI not used as background; reflective objects see both bright and dark.
- [ ] Optimisation steps logged one at a time; KTX2 fallback shows the poster; budgets of 07 §5 met on a real phone.
- [ ] Reduced-motion and no-WebGL paths keep the scene's information and the action.
- [ ] Every image and reference has its licence and date in `CONTENT-SOURCES.md`.
