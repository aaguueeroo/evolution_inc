---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[new-run-setup]]", "[[gene-trees-ui]]", "[[event-cards-and-offers]]", "[[society-panel]]"]
updated: 2026-12-05
---

# First-run tutorial and How to play

## Behavior

A first run that teaches by doing.

- **Six coach marks** (`docs/design/05-ux-ui-spec.md` §7) on a first run: your species, the Genes button, the first migration, Complex life, the first global warning, Society. The game pauses for beats 1–2 and 5. Each shows once; «Skip tutorial» ends them; Settings can show them again.
- **How to play** (`docs/design/05-ux-ui-spec.md` §5.17): six short sections with small diagrams, from the pause menu and Settings.

## Copy

`docs/design/07-ui-copy.md` §14 (tutorial beats, How to play).

## Design

`docs/design/05-ux-ui-spec.md` §5.17, §7; component `CoachMark` (`docs/design/06-design-system.md` §8).

## Screens

Added by QA when the feature passes (`tutorial-screens/`).

## How to test

1. A new player goes from New era to their first developed gene in under 60 s following the marks (E1).
2. Skipping ends every remaining mark; «Show the tutorial again» restarts them on the next run.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Playtests in phase 7 measure E1 and E4 with real first-time players.
