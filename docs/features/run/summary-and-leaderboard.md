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

How the era ended, and the player's best eras.

- **Run summary** (`docs/design/05-ux-ui-spec.md` §5.14): outcome tier, one-line story (the cause of extinction when extinct), score with its three parts stage first, each with its detail and points, a 24-epoch timeline strip, facts (origin, seed, genes, peak), «Your best era yet» or its rank; New era, Best eras, Back to title.
- **Best eras** (`docs/design/05-ux-ui-spec.md` §5.15): the local leaderboard (`LeaderboardRepository`, top `LEADERBOARD_SIZE` of each difficulty level) with origin filter chips; a row opens its summary read-only; empty state with «Start an era». An era the player closes enters only after `minEraEpochs` (3) whole epochs, that is, from the fourth (RANK-1, `docs/design/10-achievements.md` §5); extinction and a full era always count.
- **Decided while building:** each Best eras entry now keeps what its summary needs (the epoch it ended in, the epoch of Civilization, genes owned, the cause that took the last population, the timeline's markers), so a row opens the same summary read-only. An era closed early before Civilization says «You closed the era in epoch N, with your species still alive.»; a save scored from an older version says so; extinction also names heat and a population too small to last, and any other cause generically. The score's peak part is the score minus the other two, so the three always add up. The timeline marks stages, world-wide events, rival arrivals and extinction, one marker per epoch (extinction, then stage, then event, then arrival), and reads them as one list. A row shows the epoch the era reached, a full era «Epoch 24». Rows keep their place in Best eras when filtered by origin.

## Copy

`docs/design/07-ui-copy.md` §13 (summary, tiers, stories, extinction causes, Best eras).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.10, §6.11; where it differs from the lines below, it wins. It was completed with [[achievements]]: the era record across the top (instead of `TimelineStrip` in the card), what was missing, what is new in this era, the nudge, «too short for Best eras», playing the same origin and difficulty again in one tap, and how it comes in. Best eras shows one difficulty at a time, chosen with a switch; rows don't repeat it. Mockups 19, 20, 22, 40–43, 45, 46.

`docs/design/05-ux-ui-spec.md` §5.14, §5.15; components `TimelineStrip`, `LeaderboardRow`, `PrimaryButton` (`docs/design/06-design-system.md` §8).

- **Summary:** the tier icon (48 pt; ✕ in danger for Extinct, ✓ Survivor, society, stage for Civilization) and name in display, the story centered in body secondary; the score card (surface, card radius, 24 pt padding): «Score» label, the number in display with tabular figures, three part rows (label · detail in secondary, points right in tabular); the timeline (24 cells of 10 pt, lived in accent, the extinct epoch in danger, markers 14 pt above, «1» and «24» under); facts in caption; the rank note in body strong accent; New era (primary), Best eras (secondary), Back to title (text).
- **Read-only:** the same page under a header with back and the tier's name; no rank note, no buttons.
- **Best eras:** header with back; filter chips (All, then each origin with its glyph; selected in accent); rows on raised cards: rank, tier icon, «3,259 · Society» and «Epoch 16 · peak 575k», origin glyph and date on the right; at least 48 pt; each row one screen reader element.

## Screens

iOS, Spanish phone. A Water era closed in epoch 16 from the pause menu, then Best eras and the same era read-only.

| Run summary | Best eras | Read-only from Best eras |
|---|---|---|
| ![](summary-and-leaderboard-screens/summary-es.png) | ![](summary-and-leaderboard-screens/best-eras-es.png) | ![](summary-and-leaderboard-screens/summary-read-only-es.png) |

## How to test

1. Each tier's summary shows its story; the extinct story names the last cause.
2. A new best shows «Your best era yet» and appears first in Best eras.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- RANK-1 is `EraRecord.counts`, applied by `BestEras.record`: no caller can skip it. An era that doesn't count gets no rank (null, like one below the list); tell them apart with `counts`.
- `EraRecord` also keeps what the next stage asked for (`needs`: the stage's checks at the end, with the era's highest knowledge), so the read-only summary has its «what was missing» too. Older records have none, and show no line. Seed, origin and difficulty identify a run: an era recorded twice after a kill is replaced, not added.
- The words of an era (story, tier, what was missing) are in `lib/ui/era_words.dart`; the summary comes from `SummaryView`, live or read-only. `Routes.again` starts the same origin and level at the placement.
- Rankings are local only (D-20); no account, no network.
