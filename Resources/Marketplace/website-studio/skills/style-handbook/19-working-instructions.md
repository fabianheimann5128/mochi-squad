# 19 · Working instructions — six passes from source knowledge to a finished site

Six reusable instructions from chapter 09 of the contributed *Expert Source Handbook* (reviewed 03.12.2026),
rewritten for our studio and our flow (`../studio-playbook/SKILL.md`). Each says who runs it, at which step, what goes
in, what comes out and which checks from the sources (colour and form: CF; page architecture and review: IA) back it
up. Source IDs resolve in 16 §5. The instructions add to the existing passes; they never replace CRAFT-FLOOR, the
slop check or the chapter checklists.

| # | Instruction | Who | Playbook step | Output |
|---|---|---|---|---|
| 1 | Briefing | writer, then art director | 1 → 2 | `BRIEF.md` questions + the openings in `CONCEPT.md` |
| 2 | Art direction | art director | 2 | one borrowed principle as a rule in `CONCEPT.md` |
| 3 | Colour and form | art director (concept), builder (pass 1–2) | 2, 4 | palette roles, grouping, grid, type proof |
| 4 | 3D and light | builder | 3, 4 (pass 3) | scene prototype + still fallback + approval note |
| 5 | Copy and human voice | writer | 1, 6 | `COPY.md` + list of changed claims and open facts |
| 6 | Acceptance review | art director, writer | 5, 6, done | `CRITIQUE-n.md`, `SEO-REPORT.md`, `DONE.md` |
| 7 | Keeping notes | anyone | after the project | a library note that helps the next project |

## 1. Briefing (the writer, step 1 → the art director, step 2)

**Do.** Read the offer, audience, the evidence that exists (photos, certificates, references) and the visitor's main
question. Rebuild one real transaction with the business (`../seo-conversion/PERSUASION-AND-EDITING.md` §2). Flag
unknown hours, prices and capacity as `[PLACEHOLDER: …]` — never guess.

**Then the art director** drafts the competing openings. The source asks for two; our flow asks for **two or three directions**
(playbook step 2) *(adapted to our flow)*. Each opening gets a reason, a first screen (hero scene + one line + one
sentence + one action, house constants) and one sentence on what a person can do next.

**Source checks.** Turn internal goals into visitor questions (LP01; IA02: ask the front desk which questions callers
cannot answer on the site, then make them tasks — "book a first appointment", "find the step-free entrance"). Two
speeds: a route for the first-time explorer and one for today's arrival (PERSUASION-AND-EDITING §4).

**Done when** `BRIEF.md` lists the questions the page must answer, each with its source, and `CONCEPT.md` has the
openings with their reason and next action.

## 2. Art direction (the art director, step 2)

**Do.** Choose one observable principle from the atlas (17) and name its work or context. Translate **one** feature
into a layout or motion rule. Apply it to a product image, one section hand-over (06) and the phone view. Give a
counterexample: when would the treatment hurt legibility or cultural accuracy? Run the entry's failure test on the builder's
prototype (playbook step 3).

**Adapted.** The rule sits next to the trade recipe (09) and the gallery references (11), not instead of them; the
concept still has to change the recipe's angle or variable (SKILL.md "By moment"). House constants win (17 §0.4).

**Done when** `CONCEPT.md` says "From <work>: <rule>", shows where it appears three times, and the failure test passed.

## 3. Colour and form (the art director at concept, the builder in pass 1 and 2)

**Do.** Derive a **base colour from a real object of the business** and pair it with a **reading colour** (ink on
paper) and a **functional colour** (the action/accent); state each one's job. Check figure and ground at the brightest
and darkest crossing, including over photographs. Give every state a visible label or shape, never colour alone. For
any psychological reading of a colour, write the study type and the limit of the transfer — or mark it **(studio
interpretation)**.

This matches the house method: palette from materials, place and hour in OKLCH (02 §1–§2), accent ≤ 4 % (02 §8),
colour meaning with cited evidence (13).

**Source checks (CF), each a quick test on the prototype:**

| Check | Test | Source |
|---|---|---|
| Neighbours change colour | Keep the product photo identical and change only the surround; if a sand glaze turns pink, check it against a neutral reference. Identical hex ≠ identical appearance. | CF01 Albers |
| Name the contrast | Critique with Itten's questions: hue, value, temperature, complement, neighbour effect, saturation, area (02 §0.2). Swap the areas of a large muted field and a small bright price tag: what is seen first, do the numerals still read? | CF02 Itten |
| Saturation raises arousal — in a lab | Saturated, bright stimuli got higher *reported* arousal (62 adults, isolated colour fields). For a programme page, test a version with less high-chroma area around the schedule: do people find the start time? The study raises the question; the test answers it. | CF03 Wilms & Oberfeld |
| Anchor colour in an object | Average colour preference follows how people rate objects of that colour. Ask which object anchors the brand colour (the hotel's green key fob, red door); show regulars the colours without logo and ask what they recall. | CF04 Palmer & Schloss |
| Associations are partly shared, partly local | 4,598 people in 30 countries: shared patterns and differences by language and region, for colour *words*. White can feel calm in a gallery and administrative on a bare form: ask local people, record impression and next action separately (02 §0.5, 13). | CF05 Jonauskaite et al. |
| Contrast and colour-only meaning | WCAG 2.2: 4.5:1 normal text, 3:1 large (≥ 18 pt, or 14 pt bold); colour-coded information needs a second visible cue. Measure numerals over the brightest part of an image or gradient, the selected state and the focus ring. **House: body ≥ 7:1 plus APCA (02 §5)** *(adapted to house constants)*. | CF06 W3C |
| Spacing groups, rules are not needed | A weekly menu without lines: dish, allergens and price grouped by space alone. Start with `--s-1` (4 px) inside a unit and `--s-5` (24 px) between units, then tune with real text; with a two-line dish name, does the next price still belong to the right dish? *(source proposed 4/20 px; adapted to the token set of 04)* | CF07 Wertheimer |
| Common region only when needed | Two projects with image and dimension side by side: version A grouped by proximity, B adds a tint. If both give the same clear answer, keep the simpler A (no card around every fragment, 08). | CF08 Palmer |
| Shape symbolism has limits | Sound–shape matching is robust across 25 languages; "round buttons are more trustworthy" is **not** shown. For a product range, vary one silhouette feature at a time and check at 24 px which items stay distinguishable. | CF09 Ćwiek et al. |
| Space must carry a relation | Asymmetric layout works when distance makes a relation readable; a vast gap with no relation only pushes the next thing down. Move a label closer to its sample than to the next sample; hide all rules: does the pairing survive? (04 rhythm) | CF10 MoMA, New Typography |
| Grid from the hardest content | Size the time column to the widest time, give the title the rest, let the venue wrap below when its column would become unreadable; keep one left edge from schedule to purchase. | CF11 Müller-Brockmann |
| German type proof | Proof with the things that break real work: house number 1I, 0/O in a product code, „deutsche Anführungszeichen“, a price with decimal comma, the longest double surname. Compare two families at equal size, then at equal apparent x-height. Hero in **one** face, weight and style (owner's rule); categories and prices may have their own roles below. | CF12 Forssman & de Jong |
| User text spacing | At 390 px with the longest product names, apply line-height 1.5, paragraph spacing 2×, letter 0.12 em, word 0.16 em: nothing may be cut off behind a fixed label. | CF13 W3C 1.4.12 |
| Source order | Write the room comparison in DOM order (name, photo, occupancy, price, availability); place side by side only visually; narrow the window and tab through — focus reaches the right room's availability. | CF14 W3C CSS Grid |

**Hotel booking, all together (studio exercise).** (1) Photograph one room from the threshold and from the window; try
a dark and a light surround; keep the one that separates timber, wall paint and daylight. (2) Use the rectangular
floor plan as the recurring contour: it changes when the guest changes room, stays when only the date changes; price
and occupancy share one region. (3) Body measure: start at the house default 62ch (03 §10, 55–68ch for German) and test
the longest German paragraph and its English version *(source proposed 58ch; within the house range)*. (4) A guest
picks a room for two and names the total — again at 390 px, with CF13 spacing and with images off; record colour
remembered, line read and correct room separately.

## 4. 3D and light (the builder, step 3 and build pass 3)

**Do.** Name the difference the object must reveal (shade depth, brushed vs lacquered, joint type). Start with a
silhouette from the working camera and **one** material sample. Light comparison views from the same direction. Keep the
simplest useful still ready as the poster frame. Check the final asset in the browser at its real size and note how it
differs from the reference photo.

**Adapted.** The still is the poster frame in the HTML, plus the reduced-motion state and phone version (09 §0.1); the
light/tone-mapping defaults are those of 07 §2 (AgX; Neutral for product colours); budgets of 07 §5 on a real phone.
Details and exercises: 18 §2–§3.

**Done when** the prototype shows the difference at phone width, the still fallback carries the same information, and
the approval note lists lighting file, rotation, exposure, view transform and display target (18 §3.5).

## 5. Copy and human voice (the writer, steps 1 and 6)

**Do.** Use only verified product details and statements approved by the person responsible. Replace each generic
judgement with an observable fact. The button names the actual next action. After editing, list **which factual claims
changed and which facts are still missing** (into `DONE.md`).

**Adapted.** Write in the user's language (playbook); a second language only if the site is bilingual — then German and
English are written as independent texts from one fact list (PERSUASION-AND-EDITING §10). VOICE.md, COPY-RULES.md and
the slop check run first; the human edit (PERSUASION-AND-EDITING §6) runs last.

**Done when** every claim in `COPY.md` has a line in `CONTENT-SOURCES.md`, button/error/confirmation name the same
action, and the open facts are listed.

## 6. Acceptance review (the art director, step 5; the writer, step 6; Mochi at the end)

**Do (source).** A new visitor makes the main decision; a returning visitor does the shortest task. Record the first
wrong turn, where orientation returns, and the reduced-motion state. End with the concrete change, who owns it, and what
the next test should show.

**Adapted to our flow.** The studio has no test users: the art director walks both paths on the `post preview` frames (390/768/1440)
and the motion capture, as a first-time and as a returning visitor, and writes the findings into `CRITIQUE-n.md` with
owner (builder/writer/art director) and the handbook section for each fix. A real test with 3–5 people is recommended to the user in
`DONE.md` (PERSUASION-AND-EDITING §8).

**Source checks (IA), added to the art director's and the writer's lists:**
- Headings alone tell the journey; landmarks exist without images and video (IA03).
- 320 px reflow with enlarged text, in addition to 390 px; a floor plan may stay two-dimensional, price, address and
  description may not (IA06).
- Auto-playing video > 5 s next to text has a pause control; the paused view is checked (IA07).
- A sticky bar never covers the focused element; Tab and Shift-Tab through the whole form (IA08).
- Cinematic opening: when does the poster appear (LCP), does the main action respond while loading (INP), no layout
  shift (CLS) (IA09; budgets of 07 §5 and 05 §36 win).
- Score with the jury's four criteria — Design, Usability, Creativity, Content — one finding tied to one screen each
  (IA10; the same four scores as `../art-direction-critique/SKILL.md`). If Content is weakest, first ask whether the visitor can tell the offers
  apart. A jury lens judges craft, not sales.
- The dark-pattern review of PERSUASION-AND-EDITING §9 passes.

**Done when** both paths work, the reduced-motion state is checked, and every finding has an owner and a retest.

## 7. Keeping notes — the library record

A note is worth keeping if it improves a decision on a later project. Store with each principle: **the problem, the
source (ID), a counterexample and an observable check.** Two projects can then read the same source and reach
different, defensible designs.

- Source records live in `sources.jsonl` (stable ID, survives a URL or edition change; original titles; bilingual
  notes; `studio_question`, `studio_note`). Look up by ID, chapter or term (`roughness`, `Rauheit`, `scarcity`).
- **Project decisions are stored separately** (project, task, observed result), so a new observation never gets
  attributed to the original source.
- For a reference work: object, year, material, collection link, our own observation, and whether the principle comes
  from line, printing process or composition; image rights checked on the object record (18 §4).

### Worked example — a lighting workshop (studio exercise, fictional)

A small workshop offers one wall light in two shade depths. Approved facts: "flat" and "deep". Unknown: material,
electrical data, light distribution, lead time — none of these may appear as a product claim.
- **Concept (art director):** two profile views share wall line, camera distance and image scale; choosing a variant visibly
  changes only the depth. The page continues with the light in a room and the enquiry; mounting instructions only after
  technical approval. (Atlas link: AR04, fixed viewpoint.)
- **Images (Mochi → user; builder):** ask for a real profile photo of both variants under identical side light; check the
  difference is visible at phone width. A 3D model earns its time only if it adds a relevant viewpoint that can be
  checked. The reduced-motion view keeps both labelled profiles.
- **Copy (writer):** see PERSUASION-AND-EDITING §7 (wall light).
- **Acceptance (art director):** someone identifies the variant that sits closer to the wall and finds the dimensions enquiry. If
  they assume the flat one gives less light, the page lacks a sentence on what the comparison shows. Store the
  observation and the fix together.
