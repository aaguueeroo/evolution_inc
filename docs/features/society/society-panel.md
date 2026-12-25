---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[society-and-civilization]]"]
updated: 2026-12-25
---

# Society meter and sheet

## Behavior

Keeping a society together.

- **Society meter** inside the strip's stage chip from stage 3: cohesion with the mark of the level it needs (warning color below it) and knowledge. Tapping it opens the Society tab.
- **Society tab** of the World panel: status, cohesion with the terms that make it (and where it is heading, while it isn't there yet: it changes little by little), knowledge toward Civilization with its rate or «stopped», and one tip about the largest loss shown. Before stage 3 it says what a society needs.
- Terms that round to 0.00 are not listed, and the tip never talks about something the list doesn't show.

## Copy

`docs/design/07-ui-copy.md` §11 (society sheet, terms, tips).

## Design

`docs/design/08-landscape-ux.md` §2.1 (meter), §6.7 (Society tab); terms and tips in `docs/design/05-ux-ui-spec.md` §5.12.

Components: `SocietyMeter`, `WorldPanel`, `SocietyTab`.

## Screens

| Society tab | What Civilization asks for, in Stage |
|---|---|
| ![](society-panel-screens/society.png) | ![](society-panel-screens/stage-society.png) |

## How to test

1. The terms shown add up to the target; the tip names the largest loss among them.
2. A society with no hunger and one region: no zero lines, no hunger tip.
3. Below the needed level the bar turns warning and knowledge shows «Stopped».
4. Before stage 3 the tab says what is needed and leads to Stage.
5. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- No culture sliders or innovations in the MVP (C34).
- `visibleTerms` is the one rule for what counts: a term that rounds to 0.00 is not listed and never gets the tip (`largestLoss`).
- Before Society the tab says what it is and links to the Stage tab.
