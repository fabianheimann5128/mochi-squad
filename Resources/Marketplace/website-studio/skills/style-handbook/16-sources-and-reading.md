# 16 · Sources and reading

A register of 101 annotated sources behind chapters 16–19 and `../seo-conversion/PERSUASION-AND-EDITING.md`:
books, papers, standards, museum records and official guidance on sales psychology, copy, colour, form, type,
image direction, 3D, light and page architecture. It was contributed as the *Expert Source Handbook* (DE/EN,
research date 03.12.2026) and reviewed for this studio on 03.12.2026: annotations and practical rules are kept,
in our words; no book, paper or PDF text is stored here, only titles, our notes and links to the legal source.
The machine-readable version is [`sources.jsonl`](sources.jsonl) (one record per ID; fields `studio_question`,
`access_studio`, `studio_note`, `file` point into this handbook).

**Who reads it.** The art director when they want the reason behind a rule or a deeper read before a concept; the writer for the
copy and persuasion sources (PS, LP); the builder for 3D, light and image sources (MO, LI, VI). Nobody needs to read a
source to build a site: the chapters carry the working rules.

## 1. How to read a source here

| Kind | What it can establish | What it cannot |
|---|---|---|
| Study, meta-analysis, field experiment | an effect under its own conditions (product, country, task, measure) | an expected uplift for a client's site |
| Standard or specification (W3C, glTF, DIN) | a requirement or the meaning of data | that a design is good; DIN text itself is paid — we only cite its public description |
| Official guidance (GOV.UK, Servicestandard, EU, FTC, Bundeskartellamt) | a tested practice or a regulator's view | German law for US cases (FTC); legal advice |
| Practitioner book | a method and a vocabulary | measured results; where only a sample is free, our note covers only that sample |
| Museum record or essay | facts about a work or movement | a licence to use its images (check each record, §4) |
| Jury framework (Awwwards) | a design judgement | sales outcomes |
| Studio's own account (Codrops case study) | how that team worked | the client's budget or business result |

Rules that follow: a claim in our chapters keeps the source's own limits; where we go beyond a source, the text says
**(studio interpretation)** or "studio proposal"; worked examples are exercises with illustrative facts, never
facts for a client.

## 2. Reading routes

- **A new brief lands:** PS01 → LP01 → VI03 → IA03 — narrow the buying decision, name the visitor's question,
  sketch the image sequence, check the page still reads as a document.
- **The design looks interchangeable:** CF01 → chapter 17 (one movement, one principle) → VI05 → VI09 — pick a
  historical principle and one visible hand-over, then compare against a quieter version of the same layout.
- **The product looks wrong on screen:** MO01 → MO06 → LI01 → LI08 — isolate silhouette, material assignment,
  reflection and browser output, in that order (18 §3.1).
- **German copy is stiff:** LP09 → LP05 (DE) → LP06 → CF12 — comprehensibility, plain wording, one word per state,
  then micro-typography.

## 3. Reading shelf — 23 readings for concrete studio decisions

Grouped by how you can read them. "Verified" = the link was opened on 03.12.2026 and resolves to the named work on
the author's, publisher's, institution's or official host.

### 3.1 Free complete PDFs (legal hosts)

| ID | Reading | Lang | Host | Read it when … |
|---|---|---|---|---|
| PS01 | Chernev, Böckenholt & Goodman, *Choice overload* (2015) | EN | [author's site](https://chernev.com/wp-content/uploads/2017/02/ChoiceOverload_JCP_2015.pdf) (verified) | before cutting a product range: check whether the options are hard to *compare* first |
| PS09 | Bundeskartellamt, *Sektoruntersuchung Nutzerbewertungen* (2020) | DE | [bundeskartellamt.de](https://www.bundeskartellamt.de/SharedDocs/Publikation/DE/Sektoruntersuchungen/Sektoruntersuchung_Nutzerbewertungen_Bericht.pdf?__blob=publicationFile&v=3) | designing a review block: who can post, how entries are checked, what the order implies |
| LP05 | EU Commission, *Klar und deutlich schreiben / How to write clearly* | DE, EN | [DE](https://op.europa.eu/de/publication-detail/-/publication/725b7eb0-d92e-11e5-8fea-01aa75ed71a1/language-de) · [EN](https://op.europa.eu/en/publication-detail/-/publication/725b7eb0-d92e-11e5-8fea-01aa75ed71a1/language-en) | final copy edit: put the person doing the work and the next step into the sentence |
| CF07 | Wertheimer, *Untersuchungen zur Lehre von der Gestalt II* (1923) | DE | [Gesellschaft für Gestalttheorie](https://www.gestalttheory.net/download/Wertheimer1923_Lehre_von_der_Gestalt.pdf) (verified; public domain) | prices in a list seem to belong to the wrong item: test spacing, not rules |
| MO03 | Garland & Heckbert, *Surface Simplification Using Quadric Error Metrics* (1997) | EN | [author](https://www.mgarland.org/files/papers/quadrics.pdf) | before decimating a mesh: compare the silhouette at the real camera angle |
| MO05 | Burley, *Physically-Based Shading at Disney* (2012) | EN | [Disney Animation](https://media.disneyanimation.com/uploads/production/publication_asset/48/asset/s2012_pbs_disney_brdf_notes_v3.pdf) | matching a lacquer or varnish: vary roughness only, light locked |
| LI05 | Debevec, *Rendering Synthetic Objects into Real Scenes* (1998) | EN | [author](https://www.pauldebevec.com/Research/IBL/debevec-siggraph98.pdf) | putting a 3D object into a photo: plan a light and shadow reference |
| VI07 | Segel & Heer, *Narrative Visualization* (2010) | EN | [Stanford vis group](https://vis.stanford.edu/files/2010-Narrative-InfoVis.pdf) | a story page with data: mark where the reader explores on their own |

### 3.2 Open books and web readings

| ID | Reading | Lang | Link | Read it when … |
|---|---|---|---|---|
| LI04 | Pharr, Jakob & Humphreys, *Physically Based Rendering*, 4th ed. (complete, free HTML) | EN | [book](https://pbr-book.org/4ed/contents) · [point lights](https://pbr-book.org/4ed/Light_Sources/Point_Lights) · [area lights](https://pbr-book.org/4ed/Light_Sources/Area_Lights) | a packshot's shadow edge: small vs large emitter |
| MO07 | Khronos 3D Commerce, *Real-time Asset Creation Guidelines* (CC BY 4.0) | EN | [guide](https://github.com/KhronosGroup/3DC-Asset-Creation/blob/main/asset-creation-guidelines/RealtimeAssetCreationGuidelines.md) | before handing off a web model: agree UV, texture and material checks |
| AR05 | The Met, *Woodblock Prints in the Ukiyo-e Style* | EN | [essay](https://www.metmuseum.org/essays/woodblock-prints-in-the-ukiyo-e-style) | planning a layered illustration: which shapes come from paper, which from ink |
| IA05 | GOV.UK Design System, *Check answers* | EN | [pattern](https://design-system.service.gov.uk/patterns/check-answers/) | a high-value enquiry: review and edit one answer before sending |
| IA11 | Servicestandard des Bundes, *Kennzahlen festlegen* | DE | [method](https://servicestandard.gov.de/handbuch/anleitungen/daten-zur-nutzung-erheben-kennzahlen-festlegen/) | the business wants to measure: define what a *completed* enquiry is |
| KB01 | Städel Museum, *Digitale Sammlung* | DE, EN | [DE](https://sammlung.staedelmuseum.de/de/konzept) · [EN](https://sammlung.staedelmuseum.de/en/concept) | a reference board: record object, stable link and image rights separately |

### 3.3 Free excerpts and previews (the full book is paid)

| ID | Reading | Lang | Free part | Read it when … |
|---|---|---|---|---|
| VI04 | Block, *The Visual Story*, 3rd ed. | EN | [chapter 9, Routledge](https://www.routledge.com/rsc/downloads/Chapter_9_from_The_Visual_Story_3e_9781315794839.pdf) (verified) | a six-frame storyboard: where the turning point changes space, tone or rhythm |
| MO01 | Akenine-Möller et al., *Real-Time Rendering*, 4th ed. | EN | [intro, contents, index (authors)](https://www.realtimerendering.com/Real-Time_Rendering_4th-TOC_Preface_Intro_Bib_Index.pdf) · [publisher](https://www.routledge.com/Real-Time-Rendering/Akenine-Moller-Haines-Hoffman-Pesce-Iwanicki-Hillaire/p/book/9781138627000) | diagnosing a rendering artefact: find the right chapter via the index |
| LP09 | Langer, Schulz von Thun & Tausch, *Sich verständlich ausdrücken* | DE | [publisher sample](https://www.reinhardt-verlag.de/53522_langer_sich_verstaendlich_ausdruecken/) | before editing a dense German offer: a reader explains the process from the subheadings alone |
| LP08 | Kohavi, Tang & Xu, *Trustworthy Online Controlled Experiments* | EN | [front matter, Cambridge](https://assets.cambridge.org/97811087/24265/frontmatter/9781108724265_frontmatter.pdf) | only if the business already runs tests (see PERSUASION-AND-EDITING §8) |

### 3.4 Books to buy or borrow

| ID | Book | Lang | Publisher / record | Look it up when … |
|---|---|---|---|---|
| CF11 | Müller-Brockmann, *Rastersysteme / Grid Systems* | DE + EN | [Niggli](https://niggli.ch/products/rastersysteme-fur-die-visuelle-gestaltung) | time, title and place compete in a listing: build the grid from the longest real title |
| CF12 | Forssman & de Jong, *Detailtypografie* | DE | [Hermann Schmidt](https://typografie.de/produkt/detailtypografie/) | a German price list: quotes, numerals, spaces, breaks (03 §9) |
| LI02 | Schuy, *Objektfotografie* (2014) | DE | [DNB record](https://d-nb.info/1051805309) · [contents PDF](https://d-nb.info/1051805309/04) | building small reference setups for metal and wood (18 §3) |
| LP03 | Podmajersky, *Strategic Writing for UX*, 2nd ed. | EN | [O'Reilly](https://www.oreilly.com/library/view/strategic-writing-for/9781098174323/) | a booking form: button, error and confirmation name the same action |
| PS07 | Cialdini, *Influence* (new ed. 2021; German edition) | EN, DE | [author](https://cialdini.com/books) · [HarperCollins DE](https://www.harpercollins.de/products/influence-wie-man-andere-uberzeugt-nutzliche-erkenntnisse-der-psychologie) | before using testimonials: only documented experiences, with permission — and none of the scarcity/urgency moves unless they are true |

Library tip: title, author and edition are enough for a library catalogue; loans depend on local holdings.

## 4. Rights notes (apply to every source)

- **Links and our own notes only.** We never paste book, article or PDF text into a skill file; at most one short
  line (under 15 words) per source, in quotation marks with the author named. None was needed in chapters 16–19.
- **A museum record is not an image licence.** Metadata licence and image licence differ (KB01). Only images marked
  Open Access/CC0 on the object record (KB02) may be reused; others are for study and reference boards
  (`capture.mjs` boards are for the user's eyes only, never shipped). The CC licences differ in attribution,
  adaptation and commercial use (KB03); record the licence, the notice and the date checked in
  `CONTENT-SOURCES.md`.
- **What was verified (03.12.2026).** Six "free PDF / free excerpt" links were opened and checked against title,
  authors and host: PS01 (author's site), PS02 (Stanford lab copy of the journal version; DOI added as the primary
  reference), PS03 (authors' 2014 manuscript on harvard.edu), CF07 (1923 original, Gesellschaft für Gestalttheorie,
  public domain), LI01 (34-page publisher preview via pageplace), VI04 (chapter 9 on routledge.com). All resolve to
  legitimate hosts; none looked like a pirated copy, so none was dropped. Other links were taken over as given and
  are not re-verified.

## 5. Source register (101 entries)

Atlas entries AR01–AR23 are listed with their museum links in chapter 17 and in `sources.jsonl`.

### Sales psychology (honest persuasion) (10) → used in ../seo-conversion/PERSUASION-AND-EDITING.md §3

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| PS01 | Chernev, Böckenholt & Goodman — Choice overload: A conceptual review and meta-analysis | EN | free PDF, author's site (verified) | [1](https://chernev.com/wp-content/uploads/2017/02/ChoiceOverload_JCP_2015.pdf) | Should we cut the range shown, or make the options easier to compare? |
| PS02 | Goldstein, Cialdini & Griskevicius — A Room with a Viewpoint: Using Social Norms to Motivate Environmental Conservation in Hotels | EN | free PDF, Stanford lab copy of the journal version (verified); DOI 10.1086/586910 | [1](https://sparq.stanford.edu/sites/g/files/sbiybj19021/files/media/file/goldstein_et_al._2008_-_a_room_with_a_viewpoint.pdf) | Can we say "most guests choose X" — and what data would back it? |
| PS03 | Hainmueller, Hiscox & Sequeira — Consumer Demand for Fair Trade: Evidence from a Multistore Field Experiment | EN | free manuscript, Harvard host (verified) | [1](https://starlab.wcfia.harvard.edu/publications/consumer-demand-fair-trade-label-evidence-multi-store-field-experiment) · [2](https://www.hbs.edu/faculty/Shared%20Documents/conferences/2014-launching-the-star-lab/FT_final_2_20.pdf) | How do we present a certification (Fair Trade, Bio, Meister) honestly? |
| PS04 | Mathur et al. — Dark Patterns at Scale: Findings from a Crawl of 11K Shopping Websites | EN | free paper (arXiv) + project page | [1](https://webtransparency.cs.princeton.edu/dark-patterns/) · [2](https://arxiv.org/abs/1907.07032) | What counts as a dark pattern in a review? (checklist of what we never build) |
| PS05 | Federal Trade Commission — Bringing Dark Patterns to Light | EN | free agency report | [1](https://www.ftc.gov/reports/bringing-dark-patterns-light) | Is the path price → confirmation → cancellation clear before commitment? |
| PS06 | DellaVigna & Linos — RCTs to Scale: Comprehensive Evidence From Two Nudge Units | EN | journal (DOI) + free NBER working paper | [1](https://doi.org/10.3982/ECTA18709) · [2](https://www.nber.org/system/files/working_papers/w27594/w27594.pdf) | How big an effect can a nudge realistically have? (small — set baselines first) |
| PS07 | Robert B. Cialdini — Influence: The Psychology of Persuasion | DE/EN | paid book; author and German publisher pages | [1](https://cialdini.com/books) · [2](https://www.harpercollins.de/products/influence-wie-man-andere-uberzeugt-nutzliche-erkenntnisse-der-psychologie) | Which credential or proof actually matters for this job, and who can verify it? |
| PS08 | Werner Kroeber-Riel & Andrea Gröppel-Klein — Konsumentenverhalten | DE | paid book; free front matter PDF | [1](https://beckassets.blob.core.windows.net/product/inhaltsverzeichnis/27653267/inhaltsverzeichnis-kroeber-riel-groeppel-klein-konsumentenverhalten-9783800660339.pdf) | Client interview: what info is missing, who co-decides, what constraint governs the decision? |
| PS09 | Bundeskartellamt — Sektoruntersuchung Nutzerbewertungen | DE | free agency report PDF (DE) | [1](https://www.bundeskartellamt.de/SharedDocs/Publikation/DE/Sektoruntersuchungen/Sektoruntersuchung_Nutzerbewertungen_Bericht.pdf?__blob=publicationFile&v=3) | How do we show reviews/testimonials without overstating what they prove? |
| PS10 | Gerd Bohner & Lena E. Schlüter — A Room with a Viewpoint Revisited: Descriptive Norms and Hotel Guests’ Towel Reuse Behavior | EN | open-access article (PLOS ONE) | [1](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0104086) | Does a plain explanation already do what a social-norm line promises? (replication in German hotels) |

### Landing pages, copy and editing (10) → used in ../seo-conversion/PERSUASION-AND-EDITING.md §4–§7

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| LP01 | Government Digital Service — Identify user needs | EN | free guidance (GOV.UK) | [1](https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/plan-manage-content/identify-user-needs/) | What is the visitor actually trying to do — turned into a testable question? |
| LP02 | John Morkes & Jakob Nielsen — Concise, Scannable, and Objective: How to Write for the Web | EN | free article with methods (NN/g, 1997) | [1](https://www.nngroup.com/articles/concise-scannable-and-objective-how-to-write-for-the-web/) | Why structure and factual wording help visitors find answers |
| LP03 | Torrey Podmajersky — Strategic Writing for UX | EN | paid book; free overview and contents | [1](https://www.oreilly.com/library/view/strategic-writing-for/9781098174323/) | Do button, error and confirmation name the same action? |
| LP04 | Daniel M. Oppenheimer — Consequences of erudite vernacular utilized irrespective of necessity: Problems with using long words needlessly | EN | journal abstract free (DOI) | [1](https://doi.org/10.1002/acp.1178) | When is a technical term useful and when is it just inflated wording? |
| LP05 | Europäische Kommission, Generaldirektion Übersetzung — Klar und deutlich schreiben / How to write clearly | DE/EN | free official PDFs, DE and EN | [1](https://op.europa.eu/de/publication-detail/-/publication/725b7eb0-d92e-11e5-8fea-01aa75ed71a1/language-de) · [2](https://op.europa.eu/en/publication-detail/-/publication/725b7eb0-d92e-11e5-8fea-01aa75ed71a1/language-en) | Plain-writing rules for both languages; what must survive translation |
| LP06 | DIN — DIN 8581-1:2024-05, Einfache Sprache – Anwendung für das Deutsche – Teil 1: Sprachspezifische Festlegungen | DE | paid standard; free description | [1](https://www.dinmedia.de/de/norm/din-8581-1/377238273) | German plain-language check: one word per state (Termin / Beratung / Anfrage) |
| LP07 | W3C Internationalization — Declaring language in HTML / Angabe der Sprache in HTML | DE/EN | free guidance, DE and EN | [1](https://www.w3.org/International/questions/qa-html-language-declarations.de) · [2](https://www.w3.org/International/questions/qa-html-language-declarations.en) | Is `lang` set right for the page and for passages in another language? |
| LP08 | Ron Kohavi, Diane Tang & Ya Xu — Trustworthy Online Controlled Experiments: A Practical Guide to A/B Testing | EN | paid book; free front matter PDF | [1](https://assets.cambridge.org/97811087/24265/frontmatter/9781108724265_frontmatter.pdf) | If the business already measures: how to run an honest A/B test |
| LP09 | Inghard Langer, Friedemann Schulz von Thun & Reinhard Tausch — Sich verständlich ausdrücken | DE | paid book; free sample (publisher) | [1](https://www.reinhardt-verlag.de/53522_langer_sich_verstaendlich_ausdruecken/) | German comprehensibility edit: simplicity and structure |
| LP10 | Anil R. Doshi & Oliver P. Hauser — Generative AI enhances individual creativity but reduces the collective diversity of novel content | EN | open article + preprint | [1](https://doi.org/10.1126/sciadv.adn5290) · [2](https://arxiv.org/abs/2312.00506) | Why AI drafts converge — collect the business's own details before drafting |

### Colour, form, grouping, type and grid (14) → used in 19 §3 (and 02, 03, 04)

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| CF01 | Josef Albers — Interaction of Color | EN | paid book; publisher page | [1](https://yalebooks.yale.edu/book/9780300179354/interaction-of-color/) | Why the same colour reads differently on different grounds |
| CF02 | Johannes Itten — Farbenkugel in sieben Lichtstufen und zwölf Tönen | EN | free museum record (MoMA) | [1](https://www.moma.org/artists/2843-johannes-itten) | Itten's questions for a palette critique (hue, value, temperature, area …) |
| CF03 | Lisa Wilms & Daniel Oberfeld — Color and emotion | EN | publisher abstract free (DOI) | [1](https://doi.org/10.1007/s00426-017-0880-8) | What saturation/brightness do to reported arousal — and the limits of that |
| CF04 | Stephen Palmer & Karen Schloss — An ecological valence theory of human color preference | EN | free PDF, authors' lab archive | [1](https://palmerlab.berkeley.edu/pdf/Palmer%26Schloss%282010%29.pdf) | Which object anchors a brand colour? |
| CF05 | Domicele Jonauskaite et al. — Universal Patterns in Color-Emotion Associations | EN | public abstract | [1](https://www.psychologicalscience.org/journals/psychological-science/0956797620948810/) | Colour-emotion associations across 30 countries: shared patterns, local differences |
| CF06 | W3C — Contrast (Minimum) und / and Use of Color | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) · [2](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) | Contrast minimums and the "not by colour alone" rule |
| CF07 | Max Wertheimer — Untersuchungen zur Lehre von der Gestalt II | DE/EN | free PDF, Gesellschaft für Gestalttheorie (verified, 1923, public domain); EN translation York U. | [1](https://www.gestalttheory.net/download/Wertheimer1923_Lehre_von_der_Gestalt.pdf) · [2](https://psychclassics.yorku.ca/Wertheimer/Forms/forms.htm) | How spacing alone groups content (price list, menu) |
| CF08 | Stephen E. Palmer — Perceptual Grouping: It’s Later Than You Think | EN | free PDF, author's lab | [1](https://palmerlab.berkeley.edu/pdf/Palmer.pdf) | Common region: when a tinted area helps grouping and when proximity is enough |
| CF09 | Aleksandra Ćwiek et al. — The bouba/kiki effect is robust across cultures and writing systems | EN | free PDF, university repository | [1](https://diposit.ub.edu/items/aea96b18-1e9a-46f9-92ce-bf195101f3be) | Shape-sound matching — and why it does not prove "round buttons sell" |
| CF10 | The Museum of Modern Art — The New Typography | EN | free exhibition essay (MoMA) | [1](https://www.moma.org/calendar/exhibitions/1013) | Asymmetric layout and empty space that carries a relationship |
| CF11 | Josef Müller-Brockmann — Rastersysteme für die visuelle Gestaltung / Grid Systems in Graphic Design | DE/EN | paid bilingual book; publisher page | [1](https://niggli.ch/products/rastersysteme-fur-die-visuelle-gestaltung) | Building a grid from the hardest real content |
| CF12 | Friedrich Forssman & Ralf de Jong — Detailtypografie | DE | paid book (DE); publisher page | [1](https://typografie.de/produkt/detailtypografie/) | German micro-typography proof: quotes, numerals, spacing, breaks |
| CF13 | W3C — Understanding Text Spacing | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html) | Does layout survive user text-spacing overrides? |
| CF14 | W3C — CSS Grid Layout, source order | EN | free W3C specification | [1](https://www.w3.org/TR/css-grid-1/#order-accessibility) | Does the visual grid order match DOM and keyboard order? |

### 3D modelling and materials (9) → used in 18 §2

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| MO01 | Tomas Akenine-Möller et al. — Real-Time Rendering, Fourth Edition | EN | paid book; free author PDF of intro/contents/index | [1](https://www.realtimerendering.com/Real-Time_Rendering_4th-TOC_Preface_Intro_Bib_Index.pdf) · [2](https://www.routledge.com/Real-Time-Rendering/Akenine-Moller-Haines-Hoffman-Pesce-Iwanicki-Hillaire/p/book/9781138627000) | Which discipline owns a rendering defect: outline, normals or filtering? |
| MO02 | Blender Documentation Team — Blender 4.5 LTS Manual, Bevel Modifier and Seams | DE/EN | free docs (Blender 4.5) | [1](https://docs.blender.org/manual/en/4.5/modeling/modifiers/generate/bevel.html) · [2](https://docs.blender.org/manual/en/4.5/modeling/meshes/uv/unwrapping/seams.html) · [3](https://docs.blender.org/manual/de/4.5/modeling/modifiers/generate/bevel.html) | Bevel width/segments and UV seams on a real product |
| MO03 | Michael Garland & Paul S. Heckbert — Surface Simplification Using Quadric Error Metrics | EN | free author PDF | [1](https://www.cs.cmu.edu/~garland/quadrics/quadrics.html) · [2](https://www.mgarland.org/files/papers/quadrics.pdf) | How far can we decimate before the silhouette breaks? |
| MO04 | Morten S. Mikkelsen — MikkTSpace | EN | open source + notes | [1](https://github.com/mmikk/MikkTSpace) · [2](https://github.com/mmikk/MikkTSpace/blob/master/mikktspace.h) | Why a highlight kinks at a UV seam (tangent basis mismatch) |
| MO05 | Brent Burley — Physically-Based Shading at Disney | EN | free PDF, studio publication | [1](https://www.disneyanimation.com/publications/physically-based-shading-at-disney/) · [2](https://media.disneyanimation.com/uploads/production/publication_asset/48/asset/s2012_pbs_disney_brdf_notes_v3.pdf) | What roughness does, and how layered finishes (varnish on wood) read |
| MO06 | Khronos 3D Formats Working Group — glTF 2.0 Specification | EN | free specification | [1](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html) | glTF units, channel packing, sRGB vs linear data |
| MO07 | Khronos 3D Commerce — Real-time Asset Creation Guidelines | EN | free guide, CC BY 4.0 | [1](https://github.com/KhronosGroup/3DC-Asset-Creation/blob/main/asset-creation-guidelines/RealtimeAssetCreationGuidelines.md) · [2](https://github.com/KhronosGroup/3DC-Asset-Creation) | Hand-off contract for a web model: geometry, UVs, materials, textures |
| MO08 | Arseny Kapoulkine — meshoptimizer and gltfpack | EN | open source docs | [1](https://meshoptimizer.org/) · [2](https://github.com/zeux/meshoptimizer/blob/master/gltf/README.md) | Which optimisation step reduces which cost (bytes, draw calls, decode)? |
| MO09 | Khronos 3D Formats Working Group — KHR_texture_basisu | EN | free specification | [1](https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_texture_basisu) | KTX2/Basis: ETC1S vs UASTC for colour vs normal data |

### Light, camera and rendering (9) → used in 18 §3

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| LI01 | Fil Hunter, Steven Biver, Paul Fuqua & Robin Reid — Light — Science & Magic | EN | paid book; publisher preview PDF (verified, 34 pp.) | [1](https://www.routledge.com/Light-Science--Magic-An-Introduction-to-Photographic-Lighting/Hunter-Biver-Fuqua-Reid/p/book/9780367860264) · [2](https://api.pageplace.de/preview/DT0400.9781000342673_A41248188/preview-9781000342673_A41248188.pdf) | Lighting reflective products: the family of angles, white card and black flag |
| LI02 | Eberhard Schuy — Objektfotografie | DE | paid book (DE); library record + free contents PDF | [1](https://d-nb.info/1051805309) · [2](https://d-nb.info/1051805309/04) | Object photography studies (cutlery, chair, spectacles) as reference setups |
| LI03 | Blain Brown — Cinematography: Theory and Practice | EN | paid book; publisher companion site | [1](https://www.routledge.com/Cinematography-Theory-and-Practice-For-Cinematographers-and-Directors/Brown/p/book/9780429353239) · [2](https://routledgetextbooks.com/textbooks/9780367373450/) | Camera position vs field of view: an honest room view |
| LI04 | Matt Pharr, Wenzel Jakob & Greg Humphreys — Physically Based Rendering: From Theory to Implementation | EN | free full book online (HTML) | [1](https://pbr-book.org/4ed/contents) · [2](https://pbr-book.org/4ed/Light_Sources/Point_Lights) · [3](https://pbr-book.org/4ed/Light_Sources/Area_Lights) | Point vs area light: why bigger emitters soften shadows |
| LI05 | Paul E. Debevec — Rendering Synthetic Objects into Real Scenes | EN | free author PDF | [1](https://www.pauldebevec.com/Research/IBL/) · [2](https://www.pauldebevec.com/Research/IBL/debevec-siggraph98.pdf) | Grounding a 3D object in a photo: environment light and shadow direction |
| LI06 | Blender Documentation Team — Blender 4.5 LTS Manual, Color Management | DE/EN | free docs (Blender 4.5) | [1](https://docs.blender.org/manual/en/4.5/render/color_management.html) · [2](https://docs.blender.org/manual/de/4.5/render/color_management.html) | View transform and exposure when comparing Blender and browser |
| LI07 | Khronos Group — Khronos PBR Neutral Tone Mapper | EN | free specification | [1](https://github.com/KhronosGroup/ToneMapping/blob/main/PBR_Neutral/README.md) · [2](https://www.khronos.org/gltf/pbr/) | When the Neutral tone mapper is the right choice (product colours) |
| LI08 | Three.js contributors — Color Management and renderer API | EN | free docs (three.js) | [1](https://threejs.org/manual/pages/color-management.html) · [2](https://threejs.org/docs/pages/OutputPass.html) · [3](https://threejs.org/docs/pages/PMREMGenerator.html) | Colour spaces, output transform once, PMREM, RectAreaLight limits |
| LI09 | W3C WAI — Understanding SC 2.3.3, Animation from Interactions | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html) · [2](https://www.w3.org/TR/WCAG22/#animation-from-interactions) | What a reduced-motion alternative to a scroll camera must keep |

### Image direction, photography and motion (12) → used in 18 §1

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| VI01 | J. Paul Getty Museum — Exploring Photographs | EN | free museum education text | [1](https://www.getty.edu/education/for_teachers/curricula/exploring_photographs/background1.html) | How to review a photo: describe, then analyse, then interpret |
| VI02 | Library of Congress — Analyzing Photographs & Prints | EN | free PDF, Library of Congress | [1](https://www.loc.gov/static/programs/teachers/getting-started-with-primary-sources/documents/Analyzing_Photographs_and_Prints.pdf) | Separating observation from interpretation in image critique |
| VI03 | kinofenster.de — Einstellungsgrößen | DE | free film glossary (DE, bpb) | [1](https://www.kinofenster.de/unterrichten/filmglossar/20886/einstellungsgroessen) | Shot sizes for a shoot brief (Totale, Halbnahe, Detail) |
| VI04 | Bruce Block — The Visual Story | EN | free publisher chapter PDF (verified); book paid | [1](https://www.routledge.com/rsc/downloads/Chapter_9_from_The_Visual_Story_3e_9781315794839.pdf) | Where the strongest visual change goes in a sequence |
| VI05 | Scott McCloud — Understanding Comics / Comics richtig lesen | DE/EN | paid book (EN/DE); author and publisher pages | [1](https://scottmccloud.com/2-print/1-uc/) · [2](https://www.carlsen.de/softcover/comics-richtig-lesen/978-3-551-74817-1) | What readers infer between two images; when a step can be left out |
| VI06 | Edward Tufte — Envisioning Information | EN | paid book; author page | [1](https://www.edwardtufte.com/book/envisioning-information/) | Small multiples: same scale, same viewpoint for comparisons |
| VI07 | Edward Segel & Jeffrey Heer — Narrative Visualization | EN | free author PDF | [1](https://idl.uw.edu/papers/narrative) · [2](https://vis.stanford.edu/files/2010-Narrative-InfoVis.pdf) | Guided sequence vs reader exploration in a story page |
| VI08 | Jeffrey Heer & George Robertson — Animated Transitions in Statistical Data Graphics | EN | free author PDF | [1](https://idl.uw.edu/papers/animated-transitions) · [2](https://vis.stanford.edu/files/2007-AnimatedTransitions-InfoVis.pdf) | Can people track an item through an animated change? |
| VI09 | Val Head — Designing Interface Animation | EN | paid book; publisher page | [1](https://rosenfeldmedia.com/books/designing-interface-animation/) | What job does each animation do (orientation, feedback, explanation)? |
| VI10 | ToyFight — Case Study: ToyFight — 2024 | EN | free article (Codrops) | [1](https://tympanus.net/codrops/2024/06/11/case-study-toyfight-2024/) | A studio's own account of combining 3D, film and playful details |
| VI11 | MDN contributors — The picture element | DE/EN | free docs (MDN), DE and EN | [1](https://developer.mozilla.org/de/docs/Web/HTML/Reference/Elements/picture) · [2](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/picture) | Art-directed crops per viewport with `<picture>` |
| VI12 | W3C WAI — An alt Decision Tree | DE/EN | free W3C tutorial, DE and EN | [1](https://www.w3.org/WAI/tutorials/images/decision-tree/de) · [2](https://www.w3.org/WAI/tutorials/images/decision-tree/) | What alt text an image needs, by its function |

### Page architecture and review (11) → used in 19 §1, §6 and PERSUASION-AND-EDITING §4

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| IA01 | Louis Rosenfeld, Peter Morville & Jorge Arango — Information Architecture: For the Web and Beyond | EN | paid book; publisher preview | [1](https://www.oreilly.com/library/view/information-architecture-4th/9781491913529/part01.html) | Two routes to the same item (by material, by room) |
| IA02 | Servicestandard des Bundes — Nutzende verstehen und Bedürfnisse erkennen | DE | free guidance (DE) | [1](https://servicestandard.gov.de/punkte/1-nutzende-verstehen-und-beduerfnisse-erkennen/) | Turning front-desk questions into tasks the page must solve |
| IA03 | W3C WAI — Page Structure Tutorial | EN | free W3C tutorial | [1](https://www.w3.org/WAI/tutorials/page-structure/) | Does the scroll journey still read as a document (headings, landmarks)? |
| IA04 | Government Digital Service — Question pages | EN | free pattern (GOV.UK) | [1](https://design-system.service.gov.uk/patterns/question-pages/) | One demanding question per step in an enquiry form |
| IA05 | Government Digital Service — Check answers | EN | free pattern (GOV.UK) | [1](https://design-system.service.gov.uk/patterns/check-answers/) | Review-and-edit step before a consequential submit |
| IA06 | W3C WAI — Understanding Reflow, SC 1.4.10 | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html) | 320 px reflow check in addition to 390 px |
| IA07 | W3C WAI — Understanding Pause, Stop, Hide, SC 2.2.2 | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html) | Pause control for auto-playing video longer than 5 s |
| IA08 | W3C WAI — Understanding Focus Not Obscured (Minimum), SC 2.4.11 | EN | free W3C guidance | [1](https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html) | Sticky bars must not hide the focused element |
| IA09 | Google Chrome team — Web Vitals | DE/EN | free docs, DE and EN | [1](https://web.dev/articles/vitals?hl=de) · [2](https://web.dev/articles/vitals) | LCP / INP / CLS for a cinematic opening |
| IA10 | Awwwards — Evaluation System | EN | public jury criteria | [1](https://www.awwwards.com/about-evaluation/) | Critique vocabulary: design, usability, creativity, content |
| IA11 | Servicestandard des Bundes — Daten zur Nutzung erheben: Kennzahlen festlegen | DE | free method (DE) | [1](https://servicestandard.gov.de/handbuch/anleitungen/daten-zur-nutzung-erheben-kennzahlen-festlegen/) | What counts as a completed enquiry (if the business measures) |

### Image archives and reuse rights (3) → used in 18 §4, 19 §7

| ID | Author — title | Lang | Access | Link | Studio question it answers |
|---|---|---|---|---|---|
| KB01 | Städel Museum — Digitale Sammlung / Digital Collection | DE/EN | free collection, DE and EN | [1](https://sammlung.staedelmuseum.de/de/konzept) · [2](https://sammlung.staedelmuseum.de/en/concept) | Recording a reference work: object, rights and our own observation |
| KB02 | The Metropolitan Museum of Art — Open Access | EN | free; check each object record | [1](https://www.metmuseum.org/hubs/open-access) | Which museum images are CC0 |
| KB03 | Creative Commons — The CC licenses | EN | free overview | [1](https://creativecommons.org/cc-licenses/) | What each CC licence allows (attribution, adaptation, commercial) |
