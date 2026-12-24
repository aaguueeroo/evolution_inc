---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[new-run-setup]]", "[[gene-trees-ui]]", "[[event-cards-and-offers]]", "[[society-panel]]"]
updated: 2026-12-24
---

# First-run tutorial and How to play

## Behavior

A first run that teaches by doing.

- **Seven coach marks** on a first run, one at a time and in order. Each shows once; «Skip tutorial» ends them all; Settings can show them again on the next era.

| Beat | Teaches | Shows | The game |
|---|---|---|---|
| Species | It lives on its own; the goal is a civilization | Once life is placed, beside its circle | Paused |
| Map | Drag, zoom, tap a region | Next; points at the zoom button; also ends when the player moves the map | Paused |
| Genes | EP buys genes, which help here and cost food everywhere | Next; points at Genes; its Next opens Genes | Paused |
| Migration | Why life spreads, and the bonus it leaves | First new region settled | Running |
| Complex life | The way to a civilization is a society | After the stage moment; points at the stage | Running |
| Climate | A heat or cold gene now is ready in time | Inside the first warning of an event that changes the world's climate | Paused by the card |
| Society | Knowledge, and the cohesion that holds it | After the stage moment; points at the stage | Running |

- During a paused beat, Play or a speed counts as Next and keeps that speed; opening the menu and tapping Resume comes back to the paused beat.
- The marks about the map (Species, Map, Migration) wait while a side panel is open and come back when it closes; Play and Resume close it when one of them holds the game.
- The land a mark speaks of is brought into view first, if the map is zoomed in.
- A mark never covers a population or its land's name, and covers as little of that land as it can. Large text scrolls inside it, with its buttons always in reach.
- Closing the app between beats goes on with the next one; closed while a stage beat shows, it shows again on Continue.
- «Show the tutorial again» starts with the next era, never in the one being played.
- **How to play:** one screen with eight cards, from the menu and from Settings.

## Copy

`docs/design/07-ui-copy.md` §17.13, §17.14.

## Design

`docs/design/08-landscape-ux.md` §6.12, §6.13 (mockup 23); component `CoachMark` (`docs/design/06-design-system.md` §8).

## Screens

| Species (Spanish, 667×375) | Map (932×430) |
|---|---|
| ![](tutorial-screens/species-667-es.png) | ![](tutorial-screens/map-932-en.png) |

| Genes (Spanish, 667×375) | Migration (Spanish, 932×430) |
|---|---|
| ![](tutorial-screens/genes-667-es.png) | ![](tutorial-screens/migration-932-es.png) |

| Climate (Spanish, 932×430) | How to play (667×375) |
|---|---|
| ![](tutorial-screens/climate-932-es.png) | ![](tutorial-screens/how-to-play-667-en.png) |

## How to test

1. A new player goes from New era to their first developed gene in under 60 s following the marks (E1).
2. The map beat ends with Next, dragging, pinching, double tap or the zoom button; opening a region hides it, and closing the region's panel brings it back.
3. Start with each origin and on each start land: the species mark stands beside its circle and never over it.
4. The climate tip shows on the first Long Winter, Warm Pulse or similar, and never on a land bridge or hail.
5. Skipping ends every remaining mark; «Show the tutorial again» restarts them on the next era. Close the app after each beat and come back.
6. 667×375 and 932×430, English and Spanish, text at 100%, 130% and 200%, notch on each side, reduce motion, VoiceOver and TalkBack.

---

## Context for agents

- **Beats:** `TutorialBeat` (`lib/app/tutorial.dart`) holds them in order, with the id saved in `AppSettings.tutorialSeen`. Never reuse or change an id. The map's beat has id 7 and counts as seen once the Genes beat is, so whoever went past the opening of the six-beat tutorial doesn't get it.
- **Who shows them:** `GameScreen` queues them and decides the place (`_coachMarkPlace`); `CoachMarkLayer` (`lib/ui/play/coach_mark.dart`) lays the card and its pointer out, and `CoachMarkPlace.card` says beforehand where that will be. The map's beat ends with `MapController.playerMoves` or the map view button.
- **On screen or not:** `_beatShown` says it in one place, and `_followBeat` lights or puts out its land to match. Call it after anything that shows or hides a beat; never set a beat's highlight elsewhere, or it leaks into the next card. A beat that speaks of the map has `onMap`. It also drops a migration beat whose land was lost while it waited; in tests settle a land with `settleIn`, which really puts life there.
- **A region's beat** is placed by `coachMarkByLand` (`lib/ui/play/coach_mark_place.dart`), which tries every side and width and keeps the one that costs least: never over its circle or its name, then off the other populations (and the bonus, for the migration), then with all its text in sight (only up to 130% text), then over the least land. The map says where those stand (`MapController.standsOn`). `test/ui/first_mark_test.dart` checks it for every origin and start land.
- **Paused beats:** `_tutorialPaused` is on while an opening beat holds the game. Anything new that plays the game from the strip goes through `GameScreen._play`, so it counts as Next.
- **The tutorial again:** Settings only saves the request (`AppSettings.tutorialAgain`); `SettingsController.beginEra`, called when life is placed, clears the beats seen.
- **The climate tip** shows on the first warning whose event has a `GlobalClimateEffect`, never by event id.
- **How to play** is one screen (`Routes.howToPlay`) from the menu and Settings: 4 × 2 cards from 740 wide up to 130% text, else 2 × 4.
- **Settings rows:** a new switch is one `_Toggle` in the list of `SettingsScreen`, in the order of `docs/design/07-ui-copy.md` §17.12.
- Playtests in phase 7 measure E1 and E4 with real first-time players.
