---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[save-and-resume]]", "[[stages-and-score]]"]
updated: 2026-12-05
---

# Run summary and Best eras

## Behavior

How the era ended, and the player's best eras.

- **Run summary** (`docs/design/05-ux-ui-spec.md` §5.14): outcome tier, one-line story (the cause of extinction when extinct), score with its three parts stage first, each with its detail and points, a 24-epoch timeline strip, facts (origin, seed, genes, peak), «Your best era yet» or its rank; New era, Best eras, Back to title.
- **Best eras** (`docs/design/05-ux-ui-spec.md` §5.15): the local leaderboard (`LeaderboardRepository`, top `LEADERBOARD_SIZE`) with origin filter chips; a row opens its summary read-only; empty state with «Start an era».

## Copy

`docs/design/07-ui-copy.md` §13 (summary, tiers, stories, extinction causes, Best eras).

## Design

`docs/design/05-ux-ui-spec.md` §5.14, §5.15; components `TimelineStrip`, `LeaderboardRow`, `PrimaryButton` (`docs/design/06-design-system.md` §8).

## Screens

Added by QA when the feature passes (`summary-and-leaderboard-screens/`).

## How to test

1. Each tier's summary shows its story; the extinct story names the last cause.
2. A new best shows «Your best era yet» and appears first in Best eras.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Rankings are local only (D-20); no account, no network.
