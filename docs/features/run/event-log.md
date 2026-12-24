---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]"]
updated: 2026-12-06
---

# Event log

## Behavior

What happened, and where, for players who look away.

- **Log tab** of the World panel, beside the map: the run's significant SimEvents (`RunState.log`, bounded by `LOG_SIZE`, saved with the run), newest first, grouped by epoch, each line in the banner wording with the region named (OI-33) and an icon; population changes carry their main causes.
- Tapping a line about a region selects it on the map and opens its panel.
- The World button's badge counts the entries not seen since the Log was last opened («9+» cap).
- **What has a line:** life placed; your population changes (one line per region and epoch, from the first size to the latest, with its two largest causes in the direction of the change: losses for a fall, gains for a rise); regions settled and left, yours and rivals' (a rival's arrival is one line); genes ready and dropped; free mutations offered, expired or withdrawn; warnings, events starting and ending; climate shifts (warmer, colder, more or less food); rivals warned, arriving, evolving and dying out; stages; society holding together, forming or falling apart. Your own actions (buying, dropping, answering an offer) and bookkeeping that another line already tells (EP bonuses, routes, conditions an event changed, Civilization's second line) have none.
- **Places:** a warning or event on a route names the route («Brimming Basin–Glare Flats»), in the Log and in its banner. A cause inside a sentence («You've left Pale Crown: too few to last.») starts in lower case unless it is an event's name; this fixes the banner too.
- **The engine's log** (decided while building): only your species' population reports go in `RunState.log`, folded per region and epoch, so the log holds a whole era (`LOG_SIZE` 300) instead of a few epochs of reports. The event stream keeps every report (E8).

## Copy

`docs/design/07-ui-copy.md` §10 (banner wording reused for log lines, and the Log's own lines: «Log» table), §5 (Log badge label).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.7; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §3 (navigation), §5.4 (dock badge), §5.10 (wording); components `AppSheet`, `AppBanner` styles for lines (`docs/design/06-design-system.md` §8).

- **Sheet (full height):** header with the Log icon and «Log»; then groups newest first, each headed «Epoch N» (label, secondary, a screen reader heading); the empty state «Nothing has happened yet.»
- **Line (`LogTile`):** the banner's card (raised surface, card radius, 12 pt padding) without its live region: an icon at 20 pt, its column kept on lines without one (rivals spreading or leaving, genes dropped) so every text starts at the same edge (the event's, the trait's, your species' glyph for your population lines, check for a gene ready, spiral for free mutations, stage, society, thermometer or food for climate), the text in body, a second line in caption secondary for a population's main causes, the warning edge (4 pt left, warning color) for warnings, regions you left, a population that fell by half or more in the epoch and a society falling apart, and a chevron when the line opens a region. At least 48 pt tall.
- **Tap:** a line about a region closes the Log, selects the region and opens its Region sheet at peek.
- **Badge:** opening the Log marks every line read, and closing it marks the lines that arrived while it was open.

## Screens

iOS, Spanish phone, a Water run in Society at epoch 16 (debug preview).

| Log badge while playing | Log sheet | A line opens its region |
|---|---|---|
| ![](event-log-screens/log-badge-es.png) | ![](event-log-screens/log-sheet-es.png) | ![](event-log-screens/log-tap-region-es.png) |

## How to test

1. After a resume, the log shows the same entries as before quitting.
2. Every regional line names its region, and tapping it opens that region.
3. The badge counts new lines up to «9+» and clears when the Log opens; with no lines the Log says «Nothing has happened yet.»
4. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- The log reuses the banner texts of the UI copy, so wording stays the same in both places.
