---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[new-run-setup]]", "[[gene-trees-ui]]", "[[event-cards-and-offers]]", "[[society-panel]]"]
updated: 2026-12-06
---

# First-run tutorial and How to play

## Behavior

A first run that teaches by doing.

- **Six coach marks** (`docs/design/05-ux-ui-spec.md` §7) on a first run: your species, the Genes button, the first migration, Complex life, the first global warning, Society. The game pauses for beats 1–2 and 5. Large text scrolls inside the mark, with its buttons always in reach. Each shows once; «Skip tutorial» ends them; Settings can show them again.
- **How to play** (`docs/design/05-ux-ui-spec.md` §5.17): six short sections with small diagrams, from the pause menu and Settings.
- **Decided while building:** one beat at a time, in order. Beat 1 outlines the population just placed and beat 3 the first new region; their card sits on the other half of the map from the region (the map tells the screen where each region is drawn). Beat 2 points down at Genes; its Next, or a tap on Genes, opens the Genes screen and starts the game at 1×. Beats 4 and 6 wait for the stage moment to finish, then point up at the stage chip and the society meter. Beat 5 is a tip inside the first world-wide warning card (the card already pauses), not a route's (no gene readies you for a land bridge). Beat 3 waits for a real migration: the placed population settling at home doesn't count. A run reopened between beats 1 and 2 starts at beat 2. The placement screen starts the clock only when both opening beats were seen. How to play is a full-height sheet in the game and a screen from Settings; its pictures are the game's own icons.

## Copy

`docs/design/07-ui-copy.md` §14 (tutorial beats, How to play).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.12, §6.13; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.17, §7; component `CoachMark` (`docs/design/06-design-system.md` §8).

- **CoachMark:** a raised card with an accent border and shadow, the beat's text in body, «Skip tutorial» (label, secondary) and «Next» (button, accent) on the right; an 8 pt accent pointer toward its target; inside the screen margin; announced as a live region.
- **Warning tip (beat 5):** an accent-bordered box with the genes icon and the tip, between the warning text and the buttons.
- **How to play:** six rows, each a 48 pt raised tile with the section's icon and the text with its bold lead-in.

## Screens

iOS, Spanish. Beat 1 for a Fire start (population low, card on top) and an Air start (population high, card at the bottom), beat 2 pointing at Genes, and How to play from the pause menu.

| Beat 1, Fire | Beat 1, Air | Beat 2 | How to play |
|---|---|---|---|
| ![](tutorial-screens/beat1-fire-es.png) | ![](tutorial-screens/beat1-air-es.png) | ![](tutorial-screens/beat2-genes-es.png) | ![](tutorial-screens/how-to-play-es.png) |

## How to test

1. A new player goes from New era to their first developed gene in under 60 s following the marks (E1).
2. Skipping ends every remaining mark; «Show the tutorial again» restarts them on the next run.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- **Beats:** `TutorialBeat` (`lib/app/tutorial.dart`) holds them in order, with the id saved in `AppSettings.tutorialSeen`. Never reuse or change an id. The map's beat has id 7 and counts as seen once the Genes beat is, so whoever went past the opening of the six-beat tutorial doesn't get it.
- **Who shows them:** `GameScreen` queues them and decides the place (`_coachMarkPlace`); `CoachMarkLayer` (`lib/ui/play/coach_mark.dart`) lays the card and its pointer out. A region's beat asks the map where its circles are (`MapController.populationsAt`); the map's beat ends with `MapController.playerMoves` or the map view button.
- **The climate tip** shows on the first warning whose event has a `GlobalClimateEffect`, never by event id.
- **How to play** is one screen (`Routes.howToPlay`) from the menu and Settings: 4 × 2 cards from 740 wide up to 130% text, else 2 × 4.
- **Settings rows:** a new switch is one `_Toggle` in the list of `SettingsScreen`, in the order of `docs/design/07-ui-copy.md` §17.12.
- Playtests in phase 7 measure E1 and E4 with real first-time players.
