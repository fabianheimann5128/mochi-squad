# SEO-CHECKLIST.md

## On every page
- [ ] `<title>` 50–60 characters: what + where + who ("Bäckerei Korn – Sauerteigbrot in Berlin-Spandau").
- [ ] `<meta name="description">` 140–160 characters with the promise and the main action.
- [ ] One `<h1>` with the main topic; h2/h3 in order; headings contain the words people search for, naturally.
- [ ] `<html lang>`, viewport meta, canonical URL (`<link rel="canonical">` once the domain is known).
- [ ] Open Graph: `og:title`, `og:description`, `og:image` (1200×630, designed in the concept), `og:type`.
- [ ] Favicon (SVG + 180 px apple-touch-icon).
- [ ] Images: descriptive file names (`roggenbrot-kruste.webp`), alt text, sizes, WebP/AVIF, lazy below the fold.
- [ ] Links: descriptive text, no "hier"; internal links between related pages; external links to the user's
      profiles with `rel="noopener"`.
- [ ] Speed: report.md has no failed files and the page weight fits BUILD.md budgets.

## Site
- [ ] `robots.txt` (allow all, sitemap line), `sitemap.xml` with every page (absolute URLs once the domain is
      known; until then mark `[PLACEHOLDER: domain]`).
- [ ] Clean URLs: `leistungen.html` or folders with index.html; lower-case, hyphens.
- [ ] A designed `404.html`.
- [ ] Impressum and Datenschutz linked from every footer (LEGAL-DE.md).

## Structured data (JSON-LD in `<head>`, only with real facts)
- Local business: `LocalBusiness` or the closest subtype (`Bakery`, `Restaurant`, `CafeOrCoffeeShop`,
  `HairSalon`, `Dentist`, `Electrician`, `Plumber`, `Store`…): name, address (`PostalAddress`), `telephone`,
  `openingHoursSpecification`, `geo` if known, `url`, `image`, `priceRange` if given, `sameAs` (their profiles).
- Restaurant: `servesCuisine`, `menu` (URL), `acceptsReservations`.
- Products: `Product` with `offers` only for real prices. Events: `Event` with date, place, offers.
- No `Review`/`AggregateRating` markup unless the reviews are on the page and real (Google penalises fakes).
- Validate the JSON by reading it: valid JSON, no placeholders inside JSON-LD (leave a block out rather than
  ship a placeholder in it).

## Local SEO
- [ ] Name, address, phone exactly the same on the site, in JSON-LD and (tell the user) on their Google Business
      profile and directories (NAP consistency).
- [ ] Opening hours visible as text (not only in an image or a map); holidays if given.
- [ ] Area words people use ("in Spandau", "Berlin-West") in title, h1 or first paragraph — once, naturally.
- [ ] A map: a static image linked to the user's Google/Apple Maps place (no embedded Google Map by default —
      it sets cookies and loads third parties; offer it behind a click if the user wants it).
- [ ] `tel:` link for the phone, `mailto:` for email, route link.

## Conversion (the visitor's path)
- [ ] The main action visible in the first screen on the phone and repeated at the natural end of the page.
- [ ] Value proposition understood in 5 seconds (test: headline + subline + button alone).
- [ ] Trust where the decision happens: real photos of the place/people/product, real reviews with source,
      certifications, years in business — only from CONTENT-SOURCES.md.
- [ ] Friction: forms with as few fields as possible; booking via the user's existing tool; phone number tappable.
- [ ] Sticky action on the phone only if it does not cover content (check the frames).
- [ ] Nothing that tricks: no pre-ticked boxes, no fake scarcity, no confirm-shaming.

## AI search (ChatGPT, Perplexity, Google AI answers)
- [ ] Clear, quotable facts in text: what, where, when, how much — a short "Auf einen Blick" block helps.
- [ ] FAQ only with questions the business really gets (and then `FAQPage` markup is fine).
- [ ] See `vendor/marketingskills/ai-seo/` for more.
