---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[save-and-resume]]", "[[stages-and-score]]"]
updated: 2026-12-24
---

# Run summary and Best eras

## Behavior

How the era ended, what it brought, and the player's best eras.

- **Summary:** the outcome and its story (why the species died out, when it did: what wore it down over its last epochs, not only the last moment), what was missing for the next stage, the score and its rank in that difficulty. The era's record runs across the top: 24 epochs with their stages, world-wide events, rivals and extinction.
- **What shaped it:** the epoch the species recovered the most people in after a fall (from the fifth on), with any regions it settled, and the one it lost the most in, with the main cause when one stands out; in an extinction, the hardest epoch of the fall that ended it. Small changes don't appear, nor do eras from older versions.
- **What the era brought:** the achievements and notebook entries new in it, how the score adds up, and one achievement still to do ([[achievements]]).
- On arrival the era replays while the score grows. The buttons work from the first moment and a tap skips it.
- **Playing on:** New era, or «Water again»: the same origin and difficulty, straight to choosing the land.
- **Best eras:** the 50 best of each difficulty, one difficulty at a time, filtered by origin. It opens on the level last played. A row opens that era's summary, read-only.
- **What counts:** extinction and a full era always; an era the player closes, only once its fourth epoch has begun. Otherwise its summary says why it isn't there (RANK-1, `docs/design/10-achievements.md` §5).
- The parts of the score always add up. Eras from older versions show without the lines they don't have.

## Copy

`docs/design/07-ui-copy.md` §13, §17.10, §17.11, §18.

## Design

`docs/design/08-landscape-ux.md` §6.10, §6.11; mockups 19, 20, 22, 40–43, 45, 46.

## Screens

| Society (Spanish) | Extinct |
|---|---|
| ![](summary-and-leaderboard-screens/summary-667-es.png) | ![](summary-and-leaderboard-screens/summary-extinct-667-en.png) |

| Too short for Best eras | Best eras |
|---|---|
| ![](summary-and-leaderboard-screens/summary-too-short-667-en.png) | ![](summary-and-leaderboard-screens/best-eras-667-en.png) |

## How to test

1. Each outcome shows its story; extinction names the last cause, or, when too few were left, what the species had been dying of and since when, and «what was missing» matches the Stage panel at the end.
2. A species that dies out after Civilization is told so, never that the player closed the era. «What shaped it» names epochs that match the Log.
3. End an era just before and just after epoch 4 begins: only the second is in Best eras.
4. A new best says so and is first in its level's list; the other levels don't change.
5. Tap during the replay: it jumps to the end, and nothing else is pressed.
6. «Water again» twice in a row: a clean era each time, the same origin and difficulty.
7. Close the app during the summary: the era is in Best eras once.
8. 667×375 and 932×430, English and Spanish, text up to 200%, notch on each side, reduce motion, VoiceOver and TalkBack.

---

## Context for agents

- RANK-1 is `EraRecord.counts`, applied by `BestEras.record`: no caller can skip it. An era that doesn't count gets no rank (null, like one below the list); tell them apart with `counts`.
- `EraRecord` also keeps what the next stage asked for (`needs`: the stage's checks at the end, with the era's highest knowledge), so the read-only summary has its «what was missing» too. Older records have none, and show no line. Seed, origin and difficulty identify a run: an era recorded twice after a kill is replaced, not added.
- «What shaped it» comes from `EraEpochs` (`lib/app/achievements/era_epochs.dart`), part of the era's tally: `EraRecord.recovery`, `.hardest` and `.fall` (`EpochChange`). The fall starts after the last epoch that ended at 60% of the species' peak or more, or with a recovery. Each tick's causes are added up from the snapshots in a `CauseStretch` (`cause_stretch.dart`): its `mainLoss` names one only if it took more than any other, counting against it whatever the snapshots don't show. Older records, and eras continued from a save without it, have none.
- The words of an era (story, tier, what was missing) are in `lib/ui/era_words.dart`; the summary comes from `SummaryView`, live or read-only. `Routes.again` starts the same origin and level at the placement. `Routes.begun` removes everything between the Title and the game once life is placed; it needs the app's `RouteStack` observer.
- Rankings are local only (D-20); no account, no network.
