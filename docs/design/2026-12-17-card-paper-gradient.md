# Card paper, gradient and tab artwork (2026-12-17)

## Intent
The calendar cards read flat and slightly harsh: flat paper fill, hard grey hairline, tiled artwork
competing with the day numerals, and SF Symbols in the tab bar that feel generic next to the folk
motifs. Goal: soften every card surface, keep text contrast, and give the three tabs their own
hand-drawn icon.

## Approaches considered
1. Only tune the calendar card (pick A). Cheapest, but the rest of the app keeps the harsh surfaces,
   so the calendar would look like a different app.
2. Same treatment through the design-system choke points (pick C). One shared paper component plus
   three tab icons; every `VNCard`, the tab bar, the calendar card and the year mini-cards inherit it.
3. Per-screen bespoke backgrounds. Best possible fit per screen, far too much code to maintain.

## Design (chosen: C)
- `VNPaperBackground` (new, VNCalendarDesignSystem): paper at a configurable opacity, a warm
  `LinearGradient` from paper into a 30%-gold surface at the bottom-trailing corner, a thin top
  sheen, and the scene's folk artwork at low opacity, radially masked so the middle of the card
  stays clean under text.
- Scene comes from a `\.vnAmbientScene` environment value, set once per tab root. `VNCard` reads it
  and uses `VNPaperBackground`, so every existing card call site picks it up unchanged.
- Artwork opacity drops 0.24 → 0.12 inside cards, 0.10 for generic `VNCard`s. Cards stay legible
  first, decorated second.
- Borders: hairline gold-tinted stroke replaces the flat grey one on paper cards; the selected tab
  pill and bar chrome become gradients instead of flat fills.
- New SVG assets (template, single colour): `tab-calendar` (tờ lịch xé), `tab-memorial` (lư hương +
  nhang), `tab-family` (gia phả nodes), `ornament-corner` (vine quarter flourish drawn top-trailing
  on paper cards at very low opacity).
- Year mini-months move to 0.92 paper so the twelve cards keep a visible edge.

## Non-goals
No layout, typography or navigation changes. No new dependencies. Marketing copy untouched.

## Verification
`xcodebuild build`, then gallery cases `testCalendar`, `testCalendarCard`, `testCalendarYear`,
`testTimeline`, `testFamilyTree`, `testSettings` in light and dark, reviewed as screenshots.
