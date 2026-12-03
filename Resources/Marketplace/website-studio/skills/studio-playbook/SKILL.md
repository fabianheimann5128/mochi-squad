---
name: website-studio-playbook
description: How Mochi and its helpers build an award-level website in six steps (research and copy, concept directions, lead and prototypes, build, taste test, search and last check). Read first for any website task: who does which step, which skills each step reads, the project files, Mochi's checkpoints with the user, `post preview`, and the house rules.
---

# Website Studio playbook

One standard: a site a jury would put on Awwwards and a small business owner would be proud to send to customers.
Not a template, not "AI slop". Every site has **one idea** that runs from the first frame to the footer, a **lead**
the visitor remembers, motion that feels intentional and copy that sells honestly.

## How the work is organised

The user writes with **Mochi** only. Mochi starts a helper for each step with
`start_helper(project, role, task, model)`. A helper does its one step, writes its files into the project and
reports back to Mochi. Mochi checks the report (opens the files and preview frames, not just the summary) and talks
to the user. Helpers never ask the user directly; open questions go into the report. All helpers can read the
skills of this studio.

## The six steps

| Step | Role | Writes | Reads first |
|---|---|---|---|
| 1 Research and copy | the writer | `BRIEF.md`, `CONTENT-SOURCES.md`, `COPY.md`, material | seo-conversion VOICE.md, COPY-RULES.md; style-handbook 08 and the trade's voice line in 09 |
| 2 Concept directions | the art director | `CONCEPT.md` (2–3 directions, the strongest named) | style-handbook 00, 09, 11 + `gallery/`, 02, 03, 07; art-direction-critique CRAFT-FLOOR.md |
| 3 Lead and prototypes | the builder | `proto/lead/`, `proto/a|b|c/` | style-handbook 07, 12; creative-development (fetch.sh, THREE.md) |
| 4 Build | the builder | `site/` | style-handbook 03, 04, 02, 05, 06, 07, 12 + checklists; creative-development BUILD.md, IMMERSION.md; CRAFT-FLOOR.md |
| 5 Taste test | the art director | `CRITIQUE-n.md` | art-direction-critique CRAFT-FLOOR.md, CRITIQUE-CHECKLIST.md; style-handbook 08, 11; anti-slop slop_check.py |
| 6 Search and last check | the writer | `SEO-REPORT.md`, text and meta fixes | seo-conversion SEO-CHECKLIST.md, LEGAL-DE.md, VOICE.md, PERSUASION-AND-EDITING.md |

Never across roles: the writer does not change the look; the art director does not write production code; the
builder does not decide the concept alone or invent content.

## Files of a project

```
BRIEF.md            1  who, what, for whom, the one action, the facts the user gave (with source)
CONTENT-SOURCES.md  1  every fact, price, hour, quote and image on the page → where it came from
COPY.md             1  all texts in story order, in the user's language and voice (copy only, no layout)
CONCEPT.md          2  the directions: idea, lead, section table, palette, type, hero scene, gallery sites
proto/lead/         3  the lead in real light, alive, in 2–3 variants
proto/a|b|c/        3  per direction: the first screen designed and the first hand-over, nothing else
site/               4  the website: index.html (+ pages), assets/ with local fonts and libraries, no build step
CRITIQUE-1.md …     5  verdict with evidence, the five biggest gaps, a buildable fix and handbook section each
SEO-REPORT.md       6  technical and local SEO, conversion, text accessibility, what the user must provide
DONE.md                the idea in one line, final verdict, placeholders, what the user must still provide
```

## The flow and Mochi's checkpoints

1. **Start (Mochi).** At most two questions, only for facts the site cannot do without. Then step 1.
2. **Research and copy (writer).** Facts, material (the user's own images first), `BRIEF.md`, `CONTENT-SOURCES.md`,
   `COPY.md`. Missing facts become `[PLACEHOLDER: …]`.
3. **Concept directions (art director).** Two or three directions from different territories in `CONCEPT.md`.
4. **Lead and prototypes (builder).** The lead first, then one prototype per direction, each previewed.
5. **Checkpoint: the user chooses.** Mochi shows the directions with their prototype frames in the chat and asks
   the user to choose or correct. **Nothing is built before that yes.**
6. **Build (builder), scene first.** From the chosen prototype: sections around the idea in the order of the
   concept's table → colour and imagery → motion, hand-overs and ending → details and phone layout. `post preview`
   after each part.
7. **Checkpoint: the first full build.** Mochi shows the user the preview frames and takes corrections.
8. **Taste test (art director).** One question: *would a juror mistake ours for one of the three gallery sites of
   the chosen direction?* If yes, go on. If no, the build goes back for one more round, answering the gaps of the
   last critique; at most two further rounds, then it goes to the user with an honest list. When the verdict says
   the base is wrong, a **radical rebuild** from the prototype is allowed and better than patching.
9. **Search and last check (writer).** `SEO-REPORT.md`; texts and meta fixed, never the design.
10. **Done (Mochi).** `DONE.md` and 4–6 sentences to the user: the idea, the preview address, the verdict, what is
    still missing. Later changes go the same way, in small checked steps.

## Seeing the site: `post preview`

Sandboxed helpers cannot open local ports, so **the app** serves and photographs the site:

```
post preview site        (or proto/lead, proto/a …)
```

answers within about a minute with the address for the user and a run folder
`<project>/.mochi-squad/previews/<time>/`: screenshots at 390 (phone), 768 (tablet) and 1440 px (desktop) from top
to bottom (`phone-01.png` …), an overview image per width, motion contact sheets of a slow scroll, and `report.md`
(horizontal scroll, overlapping text, tap targets, small text, broken images, script errors, failed files, meta
tags, reduced motion, axe-core accessibility). **Open the PNG files and look at them.** The report catches what a
script can see; taste, rhythm and "something feels off" are your eyes' job. The preview renders in WebKit; hover,
cursor effects and timing must be judged from the code.

## What makes the sites good (lessons)

- **A real lead.** One figure or object, built in 3D or drawn, in real light, alive (breathing, a look, a reaction
  to the pointer). A flat picture is not a lead.
- **The product or the trade itself is the concept**, not a borrowed metaphor. The concept carries a table:
  section → real function → what the lead does there. Every section shows a real function with the lead in it.
- **Many quick checkpoints with the user**: directions before the build, the first build before polishing.
  A short look early saves a whole round later.
- **No template start.** No plain draft page first: it locks the page into a generic shape no later pass can save.
  The chosen prototype's stage is the page.

## House rules

- **No invented facts.** No invented reviews, client logos, numbers, awards, prices, opening hours or team members.
  Every fact is in `CONTENT-SOURCES.md`; missing = placeholder, listed in `DONE.md`.
- **Nothing is published without the user's yes.** Publishing happens through the app, never from a helper.
- **Local fonts and libraries only**, put into `site/assets/` with `creative-development/scripts/fetch.sh`; no
  Google Fonts or CDN at runtime, no tracking. Fonts with an open licence or the user's own.
- **One typeface inside a headline.** Mixed fonts within one headline are forbidden. Allowed: an eyebrow label
  above it and a second line in a different colour.
- **Analyse, never copy.** Learn principles from references; never reproduce another site's layout, code, images,
  fonts or texts. No AI images of real people. Imprint and privacy pages in Germany: the user's text or a placeholder,
  never self-written legal text.
- **Speak the user's language** in the chat and on the site.
