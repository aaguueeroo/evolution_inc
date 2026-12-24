---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
depends: ["[[summary-and-leaderboard]]", "[[save-and-resume]]", "[[stages-and-score]]"]
updated: 2026-12-24
---

# Achievements and the field notebook

## Behavior

Reasons to come back: 24 achievements, each a different way to play, and a notebook that keeps what the player has met across eras. They give recognition and discovery, never an advantage (D-19). Full rules, the list and the storage format: `docs/design/10-achievements.md`; the data: `assets/data/achievements.json`.

- **Achievements.** 6 that a first era can earn, 12 in the middle, 6 hard (three on Harsh). Each is earned once, at the moment its condition is met; two wait for the end of the era. One is hidden until it happens.
- **During the era:** one line of news when one is earned («Noted: {name}»). Never a card, never a pause. Several at once share the line.
- **Summary:** the achievements new in this era, how many new notebook entries, and one still to do as the nudge for another era. It changes from era to era and is never the hidden one.
- **Title:** a way into the notebook, marked when something is new.
- **Notebook:** achievements, genes by tree, origins, rivals and events, with counts. A gene never seen in play is not listed; one the game has shown as «?» shows what it grows from, naming only parents already seen.
- **Closing the app** loses nothing and gives nothing twice: what was earned stays earned even if the era continues from an earlier autosave.
- **An era ended early** keeps what it earned. It enters **Best eras** only from its fourth epoch; before that its summary says why it isn't ranked. Extinction and a full era always count.
- **Players from earlier versions:** what Best eras can prove is granted silently at the first start; genes start empty.
- **A notebook file that can't be read** is set aside, the backup is used, and Best eras fills what it can. The game always starts.

## Copy

Names and descriptions of the achievements are in `assets/data/achievements.json` (EN, ES). Screen texts are proposed in `docs/design/10-achievements.md` §7. Both await the writer.

## How to test

1. **First era:** start on Normal and reach Complex life (two regions, around epoch 4). One news line, «Noted: More Than Cells»; the game doesn't pause. The summary lists it under what's new, with one still to do.
2. **Kill and Continue:** right after a news line, kill the app before the next epoch, Continue and reach the same point. No second line; the summary lists it once.
3. **Early end:** end an era in epoch 1. The summary says it's too short for Best eras; Best eras doesn't have it; nothing was earned. End one in epoch 4: it is ranked. The same with New era over a saved era.
4. **Dropping:** have a Cold resistance gene, wait until the Long Winter ends, drop it: «Lighter Again» when the drop completes, not when it starts.
5. **No spoilers:** on a fresh install the notebook lists only root genes, dimmed, and «?» for their children. Develop Ember Skin: Heat Vents becomes seen; Furnace Core shows «?».
6. **Harsh:** reach the end of an era alive on Harsh: «Stubborn Life» and, if new, «A Whole Era», in the summary only.
7. **Older data:** with a `leaderboard.json` from before this feature, holding a Civilization era, the first start grants its achievements without news and marks the notebook as new.
8. **Damaged file:** truncate `notebook.json`: the backup loads. Truncate both: the notebook says so once, Best eras fills what it can, and play is normal.
9. **Offline and local:** nothing leaves the device.

---

## Context for agents

- Nothing in `lib/sim/` changes. The observer must see every `StepResult`, also inside a frame at 4×, or results depend on the frame rate (ACH-1).
- The era's tally is the `eraTally` key of the run's save, so run and tally always match after a kill.
- `achievements.json` stays out of `ContentCatalog.fileNames` and the content hash.
- **Built:** the logic, in `lib/app/achievements/`. **Not built:** the four screens' parts and their texts.
- The screens read plain data: `AppServices.achievements.earned` (news line), `runs.lastEraNews` and `EraRecord.counts` (summary), `notebook.hasNew` (Title), `notebook.openNotebook()` → `NotebookView` (notebook). A hidden achievement and an unknown gene carry no name, so a widget can't show or read one aloud.
- `openNotebook()` also marks everything as seen and notifies: call it once, from the tap that opens the screen.
