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

Names and descriptions of the achievements are in `assets/data/achievements.json` (EN, ES). Screen texts: `docs/design/07-ui-copy.md` §18 (notebook, news, summary, Title); the places and limits come from `docs/design/08-landscape-ux.md` §10.

## Design

Full layout, sizes and states: `docs/design/08-landscape-ux.md` §6.15 (notebook), §6.16 (news), §6.10 (summary), §6.1 (Title). Mockups: `docs/design/ux/landscape/` 17–20 and 29–48. Icons: `docs/design/ux/notebook/icons/`.

**The idea.** A page of the chart the world is drawn on, that fills in as you play: what you have met is lit, what is missing waits as an outline in its place. Never a trophy shelf, never paper.

### Notebook

*Leaf through what my species has met, and find something I haven't tried.*

```
[‹  Notebook        [Achievements 9/24 • | Genes 11/26 • | World 10/16]]
[ page of entries                      ]│[ pane: mark, name, status, text,  ]
[                                      ]│[ label with date, origin, epoch   ]
```

- **Achievements:** all 24 at once, 6 × 4. Filled hexagon: earned. Hollow: not yet. Dashed with «?»: hidden. Six rays: hard. Dot: new since the last visit.
- **Genes:** Survival, Body and Mind, each with its count, in the places of the Genes tree. Developed, seen (hollow, no advice), unknown («?» and what it grows from); a hidden gene leaves no trace.
- **World:** origins (circles) with the farthest stage per difficulty, rivals (triangles), events (discs). Unmet ones are «?» with their kind.
- **Reading:** a tap shows the entry in the pane; the page stays. It opens on what is newest, or on the one last suggested.
- **First launch:** the page of outlines, and in the pane what the notebook is. **Unreadable file:** one line on top of the page, once.

### While playing

One news line with the filled hexagon, last in the queue. No sound, haptic, pause or tap.

### Summary

The era line becomes a record of the era across the top. Left: tier, story, what was missing, score and rank (or why it doesn't rank). Right: new in this era, then how the score adds up. Above the buttons, one still to do. «Water again» plays the same origin and difficulty in one tap; New era stays the main action. On arrival the era replays while the score grows, then the new marks light up; the buttons work from the first moment and a tap skips it.

### Title

Three tiles: Notebook (with a dot when something is new), Best eras, Settings.

### Changes to existing screens

- **Title:** the row Best eras · Settings becomes three tiles.
- **Summary:** the timeline moves out of the card to the top; the card scrolls; Best eras is a quiet button; «again» is new ([[summary-and-leaderboard]]).
- **Best eras:** the difficulty is a switch, not a column.

## Screens

| Achievements (Spanish) | Genes |
|---|---|
| ![](achievements-screens/achievements-667-es.png) | ![](achievements-screens/genes-667-en.png) |

| World | While playing |
|---|---|
| ![](achievements-screens/world-667-en.png) | ![](achievements-screens/noted-667-en.png) |

## How to test

1. **First era:** start on Normal and reach Complex life (two regions, around epoch 4). One news line, «Noted: More Than Cells»; the game doesn't pause. The summary lists it under what's new, with one still to do.
2. **Kill and Continue:** right after a news line, kill the app before the next epoch, Continue and reach the same point. No second line; the summary lists it once.
3. **Early end:** end an era in epoch 1. The summary says it's too short for Best eras; Best eras doesn't have it; nothing was earned. End one in epoch 4: it is ranked. The same with New era over a saved era.
4. **Dropping:** have a Cold resistance gene, wait until the Long Winter ends, drop it: «Lighter Again» when the drop completes, not when it starts.
5. **No spoilers:** on a fresh install the notebook lists only root genes, dimmed, and «?» for their children. Develop Ember Skin: Heat Vents becomes seen; Furnace Core shows «?».
6. **Harsh:** reach the end of an era on Harsh living in three regions or more: «Stubborn Life» and, if new, «A Whole Era», in the summary only.
7. **Older data:** with a `leaderboard.json` from before this feature, holding a Civilization era, the first start grants its achievements without news and marks the notebook as new.
8. **Damaged file:** truncate `notebook.json`: the backup loads. Truncate both: the notebook says so once, Best eras fills what it can, and play is normal.
9. **Offline and local:** nothing leaves the device.
10. **Design checks:** `docs/design/08-landscape-ux.md` §12, 12–14, at 667×375 and 932×430, both languages, text at 100%, 130% and 200%, reduce motion, VoiceOver and TalkBack.

---

## Context for agents

- Nothing in `lib/sim/` changes. The observer must see every `StepResult`, also inside a frame at 4×, or results depend on the frame rate (ACH-1).
- The era's tally is the `eraTally` key of the run's save, so run and tally always match after a kill.
- `achievements.json` stays out of `ContentCatalog.fileNames` and the content hash.
- **Built:** the logic in `lib/app/achievements/`; the notebook in `lib/ui/screens/notebook_screen.dart` and `lib/ui/notebook/` (pages, reading pane, and what it opens on); its marks in `lib/ui/widgets/notebook_marks.dart`, their drawings in `lib/theme/icons.dart` (`achievementIcon`).
- The screens read plain data: `AppServices.achievements.earned` (news line), `runs.lastEraNews` and `EraRecord.counts` (summary), `IncompatibleSave.counts` (which Title text: false is `titleSaveIncompatibleShort`), `notebook.hasNew` (Title), `notebook.openNotebook()` → `NotebookView` (notebook). A hidden achievement and an unknown gene carry no name, so a widget can't show or read one aloud (a gene's `place` is only for the layout).
- `openNotebook()` also marks everything as seen and notifies: only `Routes.notebook` calls it, from the tap that opens the screen.
- **The news queue replaces a waiting item of the same `kind`** (`NewsQueue.add`): each «Noted» line has its own kind, or a second one would swallow the first. `NewsItem.quiet` puts them last.
- The mark of a hard achievement comes from `tier`, never from a list of ids.
