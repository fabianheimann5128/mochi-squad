# Overworld Audio — the studio's logo is the landscape you explore

https://overworldaudio.com/ · built in-house (Awwwards credits Rogier de Boevé) · Awwwards Site of the Day 15.10.2026 (7.38; Dev Award 7.36, Animations/Transitions 8.6; Users 9.05) · captured 03.12.2026
Stack (verified): Nuxt + Three.js (one canvas, no video elements), Sanity CMS per Awwwards. No GSAP/Lenis globals found; motion is CSS transitions plus a hand-built WebGL camera.
Captured four times: desktop without and with the gate click, a marker click plus the Studio panel, and phone (390×844).

## The concept from top to bottom
The one idea: the logo mark (a circle with a nested chevron/"A") is not a badge but a topography.
When you enter, the thin line logo turns into a night-time 3D terrain whose ridges are the logo's rings. Projects are coloured lights placed on the ridges like sound sources.
The site works more like a game overworld map than a page, which suits a studio that makes audio for games.
The one visible variable: **camera position over the same world**. There is no page scroll (document height = viewport, 900 px).
Wheel or drag moves the camera, a marker click flies to a project, and a menu click flies the camera into the ground behind a dark panel. Colour, type and chrome stay the same. Only the view changes.
Journey:
1. Gate (0–~9 s): an almost black navy screen (#13151F) with the line logo in hairlines at about 8 % opacity and the wordmark spaced out in the middle. A progress hairline sits at the bottom.
   Then two choices appear: an outlined "enter with sound" button and a small underlined text link to enter without sound.
2. Entry (click → ~1.2 s): on phone the frames show the logo outline filling with light from inside, extruding into the ridges and tilting back into perspective.
   The logo becomes the terrain (clearest in the phone capture). Desktop shows the same thing compressed: a glow at the base of the mark, then the lit world.
3. Overview: the camera sits about 45° above the spiral ridges and rivers in volumetric fog. A three-line serif headline sits top left at column 2.
   The chrome is very small: wordmark top left, three tracked nav items top centre, a round sound toggle top right, an "explore our work" outlined button bottom left and a 9 px hint "drag or scroll" bottom right.
4. Wheel down (each 110 px tick): the camera pitches down and pulls back over about 30 ticks. The near rim rises into view, then a foreground of pine silhouettes and a lake. The headline stays fixed.
   The camera has soft limits: after about 35 ticks it stops and only drifts.
5. Marker hover → click: the hovered light grows a vertical light beam (about 0.3 s). On click the camera flies about 1.6 s along an ease-out arc to the marker.
   A glowing orange "portal" sphere appears above it with the game's items floating inside.
   The headline dissolves, and a centred caption block fades up at the bottom: client in small sans, game title in serif 32 px, an outlined "view project" button.
   Prev/next arrow buttons sit bottom right. The rest of the world desaturates by contrast: everything else stays blue.
6.
   Studio (nav): the headline fades out (about 0.5 s), the camera dives into the terrain, and a dark panel (the --panel-cut variable, starting about column 5) covers about 62 % of the width from the right.
   The left 38 % shows a blurry extreme close-up of the blue ground. The panel scrolls internally: statement, services in two columns, a monochrome blue-graded studio photo, two promises, © line.
7. Back: a "to overview" outlined button bottom left reverses the dive.

## First 6 seconds (desktop, frame every 0.5 s)
- 0.0–1.0 s: solid #13151F. The wordmark "OVERWORLD / AUDIO" appears at the centre in 9 px caps with very wide tracking (about 0.4em). A 50 px hairline progress bar with a small counter sits at the bottom centre.
- 1.0–2.0 s: the bar fills. The background gets a slight film grain (visible as noise on all later frames).
- 2.0–2.5 s: the bar disappears. Two concentric ring hairlines and the chevron of the mark fade in at about 5 % contrast behind the wordmark (the mark is about 340 px wide).
- 2.5–4.0 s: a soft blue light (about #2A6FD0, blurred about 20 px) travels along the ring hairlines, sometimes clockwise, sometimes along the chevron leg. It works like a sonar sweep and repeats every 3–4 s while you wait.
- 3.5 s: the gate buttons fade in (opacity 0→1, about 0.8 s, quint-out): a 120×24 outlined "enter with sound" button (1 px border, about 15 % white) and a teal-grey underlined text link at the right edge.
- The click is only accepted after loading. An early click at 6 s did nothing in my probe; at about 10 s it worked. Unverified whether this is intentional.

## Colour
Tokens from CSS (verified): --off-black #13151F, --off-white #E9ECEE, --color-secondary #AAB9C7, --gray #6E8799, --dark-gray #4C5E6B, --surface #1A1A1A, --border hsla(0,0%,91%,.1). Scene colours are estimated from screenshots.
| Hex | Role | Area share (overview) |
|---|---|---|
| #13151F | gate, panel, vignette corners | 100 % gate, about 25 % in the world |
| ~#1F3550 / #2B4A6B | shadowed terrain, fog | ~45 % |
| ~#6F9CC4 / #A9C8E2 | fog highlights, water, rim light | ~20 % |
| #E9ECEE | headline, active nav, button text | ~2 % |
| #AAB9C7 / #6E8799 | body copy / labels, inactive nav | ~1 % |
| marker accents: magenta ~#E04AD0, yellow ~#F5C842, cyan ~#3FE0F0, green ~#3BD07A, violet ~#8A5BFF, orange ~#FF8A3A | one per project | <1 % each |
| portal ~#F5A63A → #C8602A | the selected project | ~6 % when open |
Along the journey the palette never changes. Only the lighting does: an occasional lightning-like underglow (seen twice in the desktop capture) briefly brightens the lake to about #9FD6FF for 0.3–0.5 s.
Why it works: a **monochromatic cool-blue world with complementary point accents**. The blue, value-graded only, recedes.
The saturated warm-and-neon markers are the only chroma, so the eye finds the projects without labels.
The selected project's orange portal is the direct complement of the blue (about 30° vs about 210°), so selection reads as heat.
Text is a tinted off-white, never #FFF, and the darks are a blue-black, never #000, so even the UI belongs to the night palette. The film grain unifies WebGL and HTML.

## Typography
- **IvarHeadline** (Ivar family by Letters from Sweden, commercial): a sharp contemporary serif with high contrast, used only at weight 500 for headlines.
  1440: h1 38 px / line height 34.2 px (0.9, very tight, three short lines); studio h2 40/38; service titles 22/22; project title 32 px.
  390: h1 stays 38 px (it fills about 60 % of the width in three lines).
- **PP Frama** (Pangram Pangram, commercial): a grotesk with quirky details, weights 400/600. UI labels are 8–9 px uppercase with tracking 0.4em (nav, buttons, wordmark).
  Body copy is 12 px / 22.56 px (1.88, very airy) in #AAB9C7. The hint text is 9 px / 13.5. The base size is clamp(16px, 1.11vw, 20px).
- The pairing is a serif voice for statements and microscopic spaced sans for interface, like the HUD of a game. There are only five sizes on the whole site.
- Movement: the headline fades and blurs out letter-cluster by letter-cluster when the camera moves to a project (one captured frame shows partial glyphs), and fades back in the same way.
  Panels fade in with --quint-out cubic-bezier(.23,1,.32,1). Nav items switch colour #6E8799 → #E9ECEE (0.3 s ease).
- Observed: the Studio panel puts a tracked 8 px label ("STUDIO", "SERVICES", "FACILITIES") above each heading.

## Transitions between sections
1. Gate → world: click, then the mark fills with light and extrudes into the terrain while the camera tilts from top-down to about 45°. About 1.2–1.5 s, ease-out.
   The UI chrome fades in after, staggered about 0.1 s. This is the signature: the transition **is** the concept.
2. Overview → project: hover gives a light beam on the marker (0.3 s).
   Click flies the camera about 1.6 s, probably expo-out (the CSS token --expo-out cubic-bezier(.14,1,.34,1) is used for UI in sync).
   The headline dissolves in about 0.4 s, the portal sphere scales from 0 with a swirl and the caption block fades up 12 px.
3. Project → project: the arrows bottom right fly the camera along the spiral to the next marker. Inferred from UI, not captured.
4. World → Studio: the camera dives into the ground (the view becomes an abstract blue texture) while the panel fades in from 0 opacity with a 1 px left edge. About 0.8 s.
   The world stays alive behind it, so there is no page change and no white flash.
5. Studio → overview: the "to overview" button reverses the move.

## Animations and interaction catalogue
1. **Sonar sweep on the hairline logo** (idle, gate). Recipe: draw the mark as an SVG with stroke 1 px at 8 % opacity, and duplicate it with a stroke gradient mask.
   Animate a conic-gradient mask angle 0→360° over 3 s with an ease-in-out between random start angles, and add filter blur(6px) plus a blue colour on the copy.
2. **Logo-to-terrain extrusion** (on enter). Recipe: build the terrain heightmap from the logo SDF (rings + chevron = ridges) plus noise.
   Start the camera orthographic top-down so the ridges line up with the 2D mark, cross-fade the SVG out, animate the camera pitch 90°→45° and the fog density up over 1.4 s.
3. **Scroll = camera rig, not scroll position** (wheel/drag). Recipe: no document scroll. Wheel delta feeds a target pitch/dolly value clamped to [min, max], and the camera lerps to it at 0.06 per frame, which gives the floaty damping.
4. **Project markers as light sources** (always). Small emissive sprites with a pulsing bloom (about 2 s sine), one hue per project.
5. **Hover beam** (pointer over a marker). A vertical additive quad grows from 0 to about 120 px in 0.3 s, and the cursor becomes a pointer.
6. **Fly-to + portal reveal** (click). Recipe: tween the camera position/target along a Bezier with expo-out, 1.6 s. A sphere with a swirl shader (fresnel orange rim, items as billboards inside) scales 0→1 with a slight overshoot.
7. **Headline dissolve** (camera leaves the overview). Split into spans, then stagger opacity and blur(0→8px) at 0.02 s per glyph, 0.4 s each.
8. **Ambient weather** (idle). Drifting fog layers (two noise planes moving at different speeds), sparkle on the water, occasional lightning flashes that light the lake from below for 0.3 s.
9. **Film grain overlay** (always). A full-screen noise texture at about 6 % opacity, re-seeded every frame, on top of both canvas and HTML.
10. **Sound toggle** (top right circle, 32 px). The "enter with sound" choice sets the ambient score. It is only verified as a button labelled "Sound off/on"; audio could not be heard in the automated capture.
11. **Nav state** (click). Inactive #6E8799, active #E9ECEE, 0.3 s.

## Imagery and 3D
- One Three.js scene: a stylised mountain island shaped like the logo, with rivers that follow the rings, pine trees in the foreground, and mountains on the horizon lost in fog.
- Lighting: moonlight from top centre, strong height fog, rim-lit ridges (blue-white highlights on the edges), no hard shadows, heavy vignette (the corners fall to #13151F).
  It reads like a matte painting from a game: low contrast in the middle, deep in the corners.
- Grade: everything pushed into blue/teal. The only warm light comes from the project markers and the portal.
- The single photo (the studio room on the Studio panel) is desaturated and toned cold blue to match the world.
- Staging: the headline always sits in the empty fog area top left. The markers are spread over the middle band, and the bottom 15 % is kept dark for the UI.

## Phone (390×844)
- The same gate, but the mark fills about 90 % of the width and the buttons stack centred ("enter with sound" 140×28, the text link below it).
- The entry transition is clearer here: the mark glows, extrudes and becomes a vertical view of the ridges.
- The nav collapses to wordmark + chevron toggle + outlined "MENU" button (60×28). The headline is still 38 px serif, three lines, set over the sky at about 24 % of the height.
- Wheel/drag moves the camera along a vertical path: ridges first, then the forest and lake in the lower half. The "explore our work" button stays at the bottom left as an icon square.
- The world is cropped to portrait rather than rebuilt; the markers are fewer in view. The headline is fixed, so the content does not reflow.

## What our studio should learn
1. **Make the logo the world.** Derive the main visual (terrain, architecture, pattern) from the brand mark so the first transition can morph one into the other. Concept and identity become the same thing.
2. **Pick one visible variable and only move that.** Here it is the camera over one scene. Colour, type and chrome never change. Write the variable in one sentence before designing.
3. **A gate earns attention.** A sound choice plus a 2–3 s loader with an idle animation turns waiting into a ritual. Keep it under 4 s and make the idle state beautiful, not a spinner.
4. **Monochrome field + complementary accents.** Grade the whole world in one hue family (here blue-black to fog-white). Reserve saturated complementary colours for the things to click.
5. **No pure black or white.** Blue-black #13151F and blue-white #E9ECEE plus 6 % grain make HTML and WebGL feel like one material.
6. **Serif voice + micro sans HUD.** One characterful serif for statements (38–40 px with 0.9–0.95 line height) and one sans at 8–9 px uppercase with 0.4em tracking for every control. Five sizes total.
7. **Navigation as camera moves.** Menu items fly the camera to a place instead of loading a page. Content panels slide over a still-alive scene (keep about 35 % of the world visible beside the panel).
8. **Damped input.** Map wheel/drag to a clamped target and lerp toward it (factor about 0.06). It feels expensive with almost no code.
9. **Light tells the story.** Hover = beam, selection = warm portal, idle = lightning and fog drift. Use light changes instead of UI badges.
10. **Hairline UI.** 1 px borders at 10–15 % white, outlined buttons, 40 px margins. The chrome stays out of the picture.
11. **Two easing tokens only.** expo-out (.14,1,.34,1) for big moves and quint-out (.23,1,.32,1) for UI. Consistency reads as craft.
Slop if imitated badly: a generic Three.js terrain with random noise and markers (no link to the brand). A gate without a reason (no sound, slow loader). Fog that hides low-quality models.
Neon markers on a grey world without a value plan. 8 px text over a busy image with no contrast check. Scroll hijacking that ends nowhere: Overworld at least clamps and offers buttons and arrows.
Our version must always have a visible way back ("to overview") and a non-WebGL fallback.
Not verified: the exact audio behaviour and project detail pages ("view project" not opened); the scene colours are estimated from screenshots.
