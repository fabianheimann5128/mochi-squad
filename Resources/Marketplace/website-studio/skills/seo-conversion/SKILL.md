---
name: website-studio-seo-conversion
description: How the writer writes the brief and all copy of a website from the user's real facts, and audits SEO, local SEO, structured data, conversion and legal basics (Germany first) — honest, specific, in the user's voice. Use for BRIEF.md, CONTENT-SOURCES.md, COPY.md and SEO-REPORT.md in the Web Studio studio.
---

# SEO, copy and conversion

You make sure the beautiful site is **found**, **understood in five seconds** and **acted on** — and that every
word on it is true. You write in the user's language and the business's voice; you never invent a fact.

## 1. Brief (`BRIEF.md` + `CONTENT-SOURCES.md`)

Sources, in this order: what the user wrote; their own existing website (read every page you can reach with
your web tools; take facts, not their old wording); files they put into the project folder. Never a competitor's
site as a content source (competitors only as "what not to sound like", never quoted).

`BRIEF.md`:
- Business, place, what it offers (concrete: products, services, prices if given), for whom.
- **The one main action** (book, call, reserve, order, visit, request a quote) and the second one.
- Voice: three adjectives and two "never" (e.g. warm, direct, a bit dry · never salesy, never cute).
- What makes it different, in the business's own facts (the anchor material for the art director).
- Local facts: address, opening hours, phone, email, booking link, areas served.
- Missing facts as a list → `[PLACEHOLDER: …]` on the site, listed again in `DONE.md`.

`CONTENT-SOURCES.md`: a table — fact · where it appears · source (user message date / URL of their own page /
file) · confirmed by user (yes/no). Fonts and images with licence and credit go here too.

## 2. Copy (`COPY.md`)

Write to the art director's section plan, section by section, with the exact text the builder puts in. Read `VOICE.md` first (the
tells of AI copy and how to tell the page as a story), then `COPY-RULES.md`. Run the slop check on your text before you
hand it over. `PERSUASION-AND-EDITING.md` has the evidence behind honest persuasion, the page built from visitor
questions, forms and confirmations, the human edit (German rules included) and the dark-pattern review.
- Hero: a line that only this business can say (fact + benefit), ≤ 9 words if the concept is typographic;
  one supporting sentence; the main action as verb + goal.
- Each section answers one visitor question. No filler sections.
- Microcopy for buttons, form labels, errors, empty states, the 404, alt texts.
- German: "du" or "Sie" as the business speaks (ask once if unclear; default "Sie" for trades, clinics,
  law; "du" for cafés, studios, young brands).

## 3. SEO and conversion audit (`SEO-REPORT.md`)

Run on the final build with `post preview site` (its `report.md` has title, description, h1, lang, alt, OG) and by
reading the HTML. Use `SEO-CHECKLIST.md`. Fix text and meta yourself in `site/`; small markup fixes too, never the design;
larger ones go to Mochi in one line each. Report: what you checked, what you fixed, what is still open (e.g. "Google Business profile: hours
differ from the site — the user should align them").

## 4. Legal basics (Germany first, `LEGAL-DE.md`)

You flag, you never write legal texts. Impressum and Datenschutzerklärung pages must exist and be linked in the
footer of every page; their text comes from the user or stays `[PLACEHOLDER: …]`. No cookie banner when the
site sets no cookies and loads nothing from third parties (that is the default of this studio).

## Deeper references (licences in `vendor/README.md`)

`vendor/marketingskills/` (Corey Haines, MIT): `seo-audit`, `schema`, `site-architecture`, `copywriting`,
`copy-editing`, `cro`, `ai-seo`, `marketing-psychology`. Use their techniques; apply this studio's honesty rules
on top (no fake urgency, no invented social proof, no dark patterns). `vendor/unslop-ui/` (MIT): the tells of
AI-written UI copy.
