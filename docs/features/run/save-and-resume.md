---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[save-format]]", "[[hud-and-speed]]"]
updated: 2026-12-25
---

# Autosave and Continue

## Behavior

The player can always stop and come back.

- **Autosave:** as soon as life is placed, on every new epoch and when the app goes to the background, silently, to one slot. If it fails, a line of news says so and the era goes on.
- **Continue:** the Title shows the saved era (origin, epoch, stage); the game opens **paused**. «Save and quit» in the menu returns to the Title.
- **New era with a saved one** asks first: the saved era ends now and gets its score. If it can't be ended, the player is told and can try again or keep playing it.
- **A save that can't be read** says so on the Title. Its file stays until life is placed in a new era, so opening the app again may still recover it.
- **A save from an incompatible version** says so once; its score is already in Best eras.
- **At the end of an era** it is written to Best eras and the slot is cleared. Killed at any moment, an era is never recorded twice.

## Copy

`docs/design/07-ui-copy.md` §2 (saved era, errors, replacing it), §17.9 (menu and saving).

## Design

`docs/design/08-landscape-ux.md` §6.1, §6.14.

## Screens

| With a saved era (Spanish) | Without one | A save that can't be read (Spanish) |
|---|---|---|
| ![](save-and-resume-screens/title-saved-667-es.png) | ![](save-and-resume-screens/title-667-en.png) | ![](save-and-resume-screens/title-unreadable-667-es.png) |

## How to test

1. Close the app in the middle of an epoch, and with the first tips still on screen, reopen: Continue goes back to the last autosave, paused.
2. Close it during a card, a stage moment, the last epoch and the summary.
3. Damage the save file: the message shows; New era, then back: it's still there. Place life in a new era: replaced.
4. New era over a saved one: keep it, then replace it; its score is in Best eras once.
5. With the phone's storage full: the game says the era couldn't be saved, and playing goes on.
6. 667×375 and 932×430, English and Spanish, text up to 200%, VoiceOver and TalkBack.

---

## Context for agents

- No offline progress (D-19): time only passes while the app is open and running.
- `lastDifficulty` lives in the settings, not in the save: settings without it, or with a level this version doesn't know, read as Normal.
- **A saved era is never lost to a failure:** `RunStore` only reads an unreadable slot, and the first save of a new era is written over it (`saved` stays `UnreadableSave` until then). A failed `replaceSaved()` reads the slot again, so `saved` says whether the era is still there; the Title asks again while it is.
- Best eras holds a run once (`EraRecord.isSameRun`), so ending a saved era again after a failure is safe.
- An ended era that Best eras couldn't store stays in `RunStore` and is tried again before the next save and in `replaceSaved()`. Until it is stored, nothing is written over the slot (its last save), so closing the app loses only what came after that save. `resumeSaved()` drops it: the era goes on.
