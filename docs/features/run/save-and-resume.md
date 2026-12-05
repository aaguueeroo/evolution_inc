---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[save-format]]", "[[hud-and-speed]]"]
updated: 2026-12-05
---

# Autosave and Continue

## Behavior

The player can always stop and come back.

- **Autosave** (docs/design/02-architecture.md §13.2, §14): on every new epoch and when the app goes to background, silently, to one slot (atomic file write).
- **Continue** (`docs/design/05-ux-ui-spec.md` §5.1): the Title shows the saved era's card (origin, epoch, stage) and Continue; the game opens **paused** (UX-14). «Save and quit» from the pause menu returns to Title.
- **New era with a save** asks first (`dialog.replaceSave`): the saved era is ended and scored.
- **Errors:** an unreadable save shows `title.saveError`; a save from an incompatible major version shows `title.saveIncompatible`, its score already written to Best eras.
- **Run end:** the leaderboard entry is written and the slot cleared.

## Copy

`docs/design/07-ui-copy.md` §2 (save card, errors, replace dialog), §12 (Save and quit).

## Design

`docs/design/05-ux-ui-spec.md` §5.1 (states), §5.13; components `PrimaryButton`, `AppCard` (`docs/design/06-design-system.md` §8).

## Screens

Added by QA when the feature passes (`save-and-resume-screens/`).

## How to test

1. Kill the app mid-epoch, reopen: Continue restores the same state (to the last autosave) and opens paused.
2. «Controller» test of docs/design/02-architecture.md §15: autosave on epoch and lifecycle with fakes.
3. A corrupt save file shows the error and lets a new era start.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- No offline progress (D-19): time only passes while the app is open and running.
