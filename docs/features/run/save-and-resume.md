---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[save-format]]", "[[hud-and-speed]]"]
updated: 2026-12-06
---

# Autosave and Continue

## Behavior

The player can always stop and come back.

- **Autosave** (docs/design/02-architecture.md §13.2, §14): on every new epoch and when the app goes to background, silently, to one slot (atomic file write).
- **Continue** (`docs/design/05-ux-ui-spec.md` §5.1): the Title shows the saved era's card (origin, epoch, stage) and Continue; the game opens **paused** (UX-14). «Save and quit» from the pause menu returns to Title.
- **New era with a save** asks first (`dialog.replaceSave`): the saved era is ended and scored.
- **Errors:** an unreadable save shows `title.saveError`; a save from an incompatible major version shows `title.saveIncompatible`, its score already written to Best eras.
- **Run end:** the leaderboard entry is written and the slot cleared.
- **Decided while building:** a run awaiting placement is never saved (there is nothing to continue yet). Save and quit writes the run before leaving, and the Title offers it at once. The incompatible-save message shows on the launch that found it; the slot is already cleared, so it doesn't come back. An unreadable save stays on disk until a new era replaces it. Best eras keeps the best 50 by score (`leaderboardSize`), an earlier era first on a tie; each entry holds score, tier, highest stage, epochs, peak population, origin, seed, content version, end date, outcome and whether Civilization was reached. The last finished era and its rank are kept for the run summary.

## Copy

`docs/design/07-ui-copy.md` §2 (save card, errors, replace dialog), §12 (Save and quit).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.1, §6.14; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.1 (states), §5.13; components `PrimaryButton`, `AppCard` (`docs/design/06-design-system.md` §8).

- **Title with a save:** under the tagline, the save card (raised surface, card radius, 12 pt padding: the origin's glyph at 32 pt in accent, then `title.saveCard` in body), Continue (primary), New era (secondary), then Best eras · Settings. The card reads as one element, its «·» read as commas.
- **Unreadable or incompatible save:** the message in body, warning color, centered above New era (primary); no card, no Continue.
- **Title drift:** the background shapes skip any place where they would pass behind the wordmark, tagline, card or buttons, measured from the laid-out screen, so it holds on small phones and with the save card.
- **Replace dialog:** the system alert like «End this era?»: title, body, «Start new era» (destructive text button) and «Keep playing it».

## Screens

iOS, Spanish phone. The saved era after the app was killed mid-epoch, Continue opening it paused, a truncated save file, and New era over a save.

| Title with a save | Continue, paused | Unreadable save | New era over a save |
|---|---|---|---|
| ![](save-and-resume-screens/title-save-es.png) | ![](save-and-resume-screens/continue-paused-es.png) | ![](save-and-resume-screens/save-error-es.png) | ![](save-and-resume-screens/replace-dialog-es.png) |

## How to test

1. Kill the app mid-epoch, reopen: Continue restores the same state (to the last autosave) and opens paused.
2. «Controller» test of docs/design/02-architecture.md §15: autosave on epoch and lifecycle with fakes.
3. A corrupt save file shows the error and lets a new era start.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- No offline progress (D-19): time only passes while the app is open and running.
- `lastDifficulty` lives in the settings, not in the save: settings without it, or with a level this version doesn't know, read as Normal.
- **A saved era is never lost to a failure:** `RunStore` only reads an unreadable slot, and the first save of a new era is written over it (`saved` stays `UnreadableSave` until then). A failed `replaceSaved()` reads the slot again, so `saved` says whether the era is still there; the Title asks again while it is.
- Best eras holds a run once (`EraRecord.isSameRun`), so ending a saved era again after a failure is safe.
