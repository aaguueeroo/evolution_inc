---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[society-and-civilization]]"]
updated: 2026-12-06
---

# Society meter and sheet

## Behavior

Keeping a society together.

- **Society meter** in the HUD's second row from stage 3: cohesion bar with the `C_MIN` tick (warning color below it) and knowledge bar.
- **Society sheet** (`docs/design/05-ux-ui-spec.md` §5.12): status (forming, holding together, falling apart), cohesion with its terms from `cohesionTerms`, knowledge toward Civilization with its rate or «stopped», and the tip from the largest negative term.

## Copy

`docs/design/07-ui-copy.md` §11 (society sheet, terms, tips).

## Design

`docs/design/08-landscape-ux.md` §2.1 (meter), §6.7 (Society tab); terms and tips in `docs/design/05-ux-ui-spec.md` §5.12.

Components: `SocietyMeter`, `WorldPanel`, `SocietyTab`.

## Screens

iOS, Spanish phone, a Water run in Society at epoch 16 (debug preview).

| HUD with the society meter | Society sheet |
|---|---|
| ![](society-panel-screens/hud-society-es.png) | ![](society-panel-screens/society-sheet-es.png) |

## How to test

1. The terms shown add up to the target; the tip names the largest negative term.
2. Below `C_MIN` the bar turns warning and knowledge shows «Stopped».
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- No culture sliders or innovations in the MVP (C34).
- `visibleTerms` is the one rule for what counts: a term that rounds to 0.00 is not listed and never gets the tip (`largestLoss`).
- Before Society the tab says what it is and links to the Stage tab.
