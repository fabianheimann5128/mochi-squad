# SLOP.md — the tells, why they hurt, what to do instead

Ids in brackets are what `slop_check.py` reports. "(eye)" = only a human/critic can see it.

## A · Look

1. **Purple-to-blue (or pink-to-violet) gradient as the brand** [gradient-ai]. The default "tech" palette of
   every generator. → Take colour from the subject's world: the bakery's crust and flour, the salon's
   terrazzo, the workshop's steel and safety orange. One accent, used rarely.
2. **Inter / Roboto / Arial / Open Sans / Poppins / Montserrat as the display face** [font-default]. Fine for
   UI text, invisible as a voice. → A display face with character (Fontshare, Google Fonts with a point of
   view), paired with a calm text face. Display type is an image, not a label.
3. **Everything centred** (eye). Centred hero, centred headings, centred cards. → A grid with tension:
   asymmetric columns, a hard left edge, type that breaks the column on purpose.
4. **The three feature cards with an icon on top** [cards-three]. → Vary the section families: a list with big
   numbers, a single statement, a horizontal scroll, a split with an image that bleeds, a table, a timeline.
5. **Glassmorphism everywhere** [glass]: `backdrop-filter: blur` on many surfaces. → At most one, and only over
   content that moves behind it.
6. **Soft shadows + 16–24 px radius on every box** [radius-uniform, shadow-soft]. The "SaaS card" look. → One
   shape rule from the concept: sharp, pill, or a single large radius on a few hero elements.
7. **Emoji as icons** [emoji-icon]. → No icon is better than a meaningless one. If icons: one consistent
   stroke set, drawn or chosen for the subject.
8. **Dark mode grey-on-grey** (eye, axe contrast). → If dark: a real ground colour (deep green, ink blue,
   burnt brown), text with AA contrast, an accent that glows.
9. **Every section the same height and padding** (eye). → A rhythm: dense, then a breath; a full-bleed image,
   then a tight list. Spacing scale from the concept.
10. **Stock-photo people smiling at laptops** (eye). → The user's own photos; honest close-ups of material,
    place, hands, product; or typographic/generative compositions. Never fake screenshots built from divs.
11. **Blobs and random floating 3D shapes** (eye). → 3D only when it carries the concept (the product, the
    place, the material), never as wallpaper.
12. **A label over every heading by reflex** (eye): a small upper-case line ("— UNSER VERSPRECHEN",
    "ÜBER UNS") stamped above each section because templates do it. A label above a headline, the hero included,
    is a tool (owner's decision 03.12.2026): keep it where it carries real information (a place, a time, a number,
    a chapter). → Delete the ones that only repeat the heading; the art director judges in critique.
13. **One word in another font, italic or weight inside a headline** [mixed-headline]: "Brot, das *wartet*",
    a serif italic dropped into a grotesk line, a bold word in a light line. The owner rejects it outright
    ("Mischschrift", BLOCK). → One face, one weight, one style per headline; emphasis through size, line break,
    scale and the words themselves. A word or second line in another colour (a grey second line) is allowed when
    it carries a real second thought, never as the reflex accent on every headline.

## B · Structure

12. **Hero = headline + subline + two buttons ("Get started" / "Learn more")** [cta-generic]. → One action
    that is the business's real goal ("Tisch reservieren", "Termin buchen", "Anrufen"), one strong line, a
    visual that only this business could have.
13. **Sections in the default order** (logos → features → testimonials → pricing → FAQ → CTA) (eye). → Order
    by the visitor's questions for *this* business: what is it, is it for me, can I trust it, how do I get it.
14. **Fake social proof** [fake-proof]: "Trusted by 10,000+", star rows, "as seen in" logos the user did not
    give. → Only real proof from `CONTENT-SOURCES.md`. Otherwise leave the section out.
15. **Lorem ipsum, "Your text here", "Company Name"** [placeholder]. → Real copy, or a clearly marked
    `[PLACEHOLDER: …]` that `DONE.md` lists.
16. **A FAQ that nobody asked** (eye). → Only questions the business really gets.
17. **Footer with 30 links to nothing** [dead-link]. → Every link goes somewhere real; `href="#"` is a bug.

## C · Words

18. **Empty claims** [phrase]: Elevate, Unlock, Seamless, Empower, Revolutionize, Next-level, Cutting-edge,
    "Welcome to our website", "We are passionate about", "Your trusted partner", "in today's fast-paced
    world" — and the German ones: "Willkommen auf unserer Webseite", "Ihr kompetenter Partner",
    "Qualität aus Leidenschaft", "maßgeschneiderte Lösungen", "ganzheitlich", "innovativ", "nahtlos".
    → Say the concrete thing: what, for whom, why this one. Numbers and names the user gave.
19. **Rule of three everywhere** ("fast, simple, secure") (eye). → Say the one thing that matters most.
20. **Em-dash cascades and "It's not just X, it's Y"** [dashes, not-but]. → Plain sentences.
20a. **Staccato chains** — „Mehl. Wasser. Zeit.“, "Fast. Simple. Yours." [staccato]. The most common AI tic. → One
     flowing sentence with the concrete facts. See `../seo-conversion/VOICE.md`.
20b. **Mini-question + answer** — „Das Geheimnis? Zeit.“ [mini-question]. → Say it as a thought.
21. **Generic CTA pairs** ("Get Started", "Learn More", "Mehr erfahren", "Jetzt starten") [cta-generic]. →
    Verb + the visitor's goal: "Brot vorbestellen", "Freien Termin sehen".

## D · Honesty (BLOCK when found without a source)

22. **Numbers, ratings, years, prices, opening hours, addresses** not in `CONTENT-SOURCES.md` [fact-check:
    the script lists every number-like claim so the writer can tick each one].
23. **Testimonials and names** not given by the user [fake-proof].
24. **Legal text written by the studio** (Impressum, Datenschutz) (eye). → The user's own, or marked missing.

## E · Code and motion

25. **`fade-up` on every section** [reveal-everything]: the same reveal on everything is no choreography. →
    One motion verb from the concept, applied per role (headline, image, list), and quiet elsewhere.
26. **No `prefers-reduced-motion`** [reduced-motion] when anything animates. → Every effect has a reduced
    path; nothing important is hidden behind animation.
27. **Animating layout properties** (`top/left/width/height/margin`) [animate-layout]. → Transform and
    opacity only; `will-change` sparingly.
28. **Scroll-jacking that fights the user** (eye). → Lenis with gentle settings; never hijack keys; pinned
    sections ≤ 2–3 screen heights.
29. **Runtime requests to Google Fonts or CDNs** [third-party]. GDPR (LG München I, 2022) and speed. → Self-host
    fonts and libraries in `site/assets/`.
30. **`<div onclick>` instead of buttons/links, missing `alt`, missing labels** [a11y-markup]. → Semantic HTML
    first; focus styles visible and designed.
31. **Images without width/height, huge PNG photos** [img-size]. → `width`/`height` or `aspect-ratio`,
    WebP/AVIF, `loading="lazy"` below the fold, `fetchpriority="high"` for the hero image.
32. **Hover that only changes colour** on primary actions (eye). → A felt response: a small move, a fill,
    a magnetic pull, a press state (`:active` scale 0.97), ≤ 200 ms in, slightly slower out.
33. **Custom cursor on a site where it does not mean anything** (eye). → Only when the concept needs it, and
    never on touch devices.
