# Siena Film Foundation
- URL: https://siena.film/ · viewed 2 Dec 2026
- Award: Awwwards Site of the Month March 2025; SOTD 18 Mar 2025 + Developer Award (https://www.awwwards.com/sites/siena-film-foundation, https://www.awwwards.com/websites/sites_of_the_month/)
- Category: immersive (film production house, culture) · Mood: cinematic, dark, vintage
- Tech (as listed): Infinite Scroll, Transitions, Filters and Effects, Microinteractions (Awwwards page). One WebGL canvas; Neue Brucke, P22 Parrish Roman, NB International loaded (inspected in browser).

## Concept
The site behaves like a cinema: a title card, films as stacked posters, a ticket stub showing what is playing.

## Layout and grid
Each film fills a large rounded card inset from the edge, neighbours peeking above and below. Inside: year, festival laurel, poster title and credits table on the left; press quotes with stars on the right; an explore button bottom-right.

## Typography
A condensed, flared display face (Neue Brucke) for titles, a classic roman (P22 Parrish) for press outlets, a neutral grotesque (NB International) for credits and UI — together they read like a film poster.

## Colour
Black and warm cream (#000000, #FAF7EF per Awwwards); colour comes from warm, grainy, dim stills.

## Imagery and media
Full-bleed film stills with grain and vignette, laurel badges, poster thumbnails.

## Motion and interaction
Logo on black with an enter button. Films move by scroll, drag or menu; cards slide like frames on a reel with softly bent edges. Titles split into horizontal slices that slip sideways and re-form. The cursor becomes a round scroll badge. A closable onboarding card cycles hints with mini animated demos.

## Performance and usability
Film data and quotes are real HTML. The hint card solves the "how do I use this?" problem of experimental navigation. Some credit text over stills is small, low-contrast and crowded. Reduced motion: not verified.

## Navigation and structure
A ticket-shaped dropdown jumps between films; the burger opens a ticket-styled panel (work, about, contact). Each film leads to a case study.

## What makes it memorable
Ticket and poster grammar turn the client's world into the interface itself.

## What transfers to a small business site
Turn an everyday artefact of your trade into UI (receipt, ticket, recipe card, work order). Add a dismissible hint card whenever navigation is unusual.

## Techniques to try
1. Build a vertical card stack that snaps one card per scroll or drag, neighbours peeking in.
2. Apply a slight bend or colour-split shader only while the stack moves; settle clean at rest.
3. Style menus as perforated tickets with notched corners via CSS masks.
4. Create a rotating onboarding toast with tiny looping demos per gesture.
5. Slice a headline into horizontal strips and offset them briefly during transitions.
