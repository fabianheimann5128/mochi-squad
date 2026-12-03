# CRITIQUE-CHECKLIST.md — look at every frame with these questions

## First screen (phone-01, tablet-01, desktop-01)
- In 3 seconds: do I know what this is, for whom, and what to do? Is the one main action visible without scrolling
  on the phone?
- Is it unmistakably *this* business (the anchor), or could it be any bakery/salon/studio?
- Is there one focal point? Where does the eye go first, second, third?
- Does the headline break well at 390 px (no orphan word, no word cut off, no hyphen soup)?
- **Is the hero alive?** Record two frames a second apart: does something move that belongs to the subject (light,
  particles, steam, a turning object, letters assembling)? A still photo with a headline is a blocker (IMMERSION §1).
- **Is the scene this site's own?** If it is `hero-light.js` with only tint and angle changed, it is the floor, not a
  signature: ask for the concept's own gesture (what the light falls through, what it reveals, what scrolling does).
- **Craft bugs a jury sees in seconds:** text clipped by an image edge, hyphenated product names or labels, a number
  separated from its word ("höchstens / 8"), a headline shown twice, the same fact repeated on the page, a hairline
  or seam across a photo. Each one is a Major.

## Composition (every frame)
- **Collisions:** text on text, text on a busy image part, elements touching the viewport edge, the header
  covering content, a sticky element covering a button. (Report says "Text overlaps text" — verify and also look
  for overlaps a script cannot see: text over images.)
- **Alignment:** does everything hang from the grid? One edge broken on purpose is design; three by accident are
  mess.
- **Rhythm:** do sections vary in density and height? Any two neighbours with the same layout family?
- **Dead zones:** empty areas that look forgotten rather than intended, especially on tablet.
- **Crowding:** paddings too tight on the phone; text running full-bleed without gutters.
- **Hierarchy:** headline sizes clearly stepped; not five things shouting.

## Type
- Display face has a voice and fits the concept; text face reads easily at 16–18 px.
- Line length 45–75 characters on desktop; leading 1.4–1.6 for text, 0.95–1.1 for display.
- No faux bold/italic, no more than 2 families, no tracking on lower-case body text.

## Colour and image
- Palette from the concept, accent used rarely; contrast AA (axe in report.md).
- Photos: real, consistent in light and colour, sharp, not stretched; no stock clichés; crops intentional.
- Dark sections: real colour, not grey on grey.

## Motion and interaction (from the code and the frames)
- Is there a recognisable motion verb, or random effects? Is the signature moment actually built and visible
  in the frames (mid-scroll frames show its states)?
- Do reveals hide content in the screenshots (text at opacity 0 in a frame = a blocker: it means the content
  depends on an animation)?
- Buttons: four states in the CSS (rest, hover, press, focus)? Hover more than a colour swap on primary actions?
- `report.md` says reduced motion is handled? Pins short on the phone?

## Content and conversion
- Every claim sourced (`CONTENT-SOURCES.md`); placeholders marked, not disguised.
- Local business: address, opening hours, phone (tap to call), route, booking — findable within one scroll on
  the phone and in the footer.
- The words: concrete, in the business's voice, no SLOP.md phrases.

## Technical (report.md)
- No horizontal scroll, no script errors, no failed files, no broken images, one h1, meta description, lang.
- Page height sane (phone frames: is the page endlessly long because of empty pinned space?).

## Phone is not a squeezed desktop
- Different order where it helps, thumb-reachable main action, no hover-only information, no tiny 3D scene
  pretending to be useful.
