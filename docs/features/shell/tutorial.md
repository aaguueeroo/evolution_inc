---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[new-run-setup]]", "[[gene-trees-ui]]", "[[event-cards-and-offers]]", "[[society-panel]]"]
updated: 2026-12-25
---

# First-run tutorial and How to play

## Behavior

A first run that teaches by doing.

- **Seven coach marks** on a first run, one at a time and in order. Each shows once; «Skip tutorial» ends them all; Settings can show them again on the next era.

| Beat | Teaches | Shows | The game |
|---|---|---|---|
| Species | It lives on its own; the goal is a civilization | Once life is placed, beside its circle | Paused |
| Map | Zoom, then drag; tap a region | Next; points at the zoom button; also ends when the player moves the map or opens a region | Paused |
| Genes | EP buys genes, which help here and cost food everywhere | Next; points at Genes; its Next opens Genes | Paused |
| Migration | Why life spreads, and the bonus it leaves | First new region settled | Running |
| Complex life | The way to a civilization is a society | After the stage moment; points at the stage | Running |
| Climate | A gene against that heat or that cold is ready in time, and can be dropped later | Inside the first warning of a change of the world's climate that a gene answers in time | Paused by the card |
| Society | Knowledge, and the cohesion that holds it | After the stage moment; points at the stage | Running |

- **The tips follow what the player does.** Nothing is taught twice, and a tip never says something that isn't true any more:
  - The Map beat is over as soon as the player has moved the map, zoomed or opened a region, even before it shows. A drag with the whole map in view, which springs back, doesn't count.
  - The Genes beat is over as soon as the player has opened Genes or has bought a gene, even before it shows; a free mutation doesn't count, as it says nothing of EP. It only shows while a good pick ([[gene-trees-ui]]) can be paid for: it never leads to a screen that says that nothing helps.
  - The Migration beat says nothing of a bonus already collected.
  - The Complex life and Society beats are over once the player opens Stage or Society in World, which is what they ask for, or the next stage is reached, also one left on screen.
- **Play plays.** During a paused beat, Play or a speed ends that beat and time runs at that speed, always; it never opens Genes or stops at the next tip. Opening beats still to come wait for the end of the epoch, then show, paused, if they are still useful.
- **Pause stays.** After the opening beats time goes on, unless the player had paused the game before they came: then it stays paused.
- Opening the menu and tapping Resume comes back to the paused beat, and time runs after it.
- The marks about the map (Species, Map, Migration) wait while a side panel is open and come back when it closes; Play and Resume close it when one of them holds the game.
- The land a mark speaks of is brought into view first, if the map is zoomed in.
- A mark never covers a population or its land's name, and covers as little of that land as it can. Large text scrolls inside it, fading at the edge while there is more, with its buttons always in reach.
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
2. Buy a gene during the Species or the Map beat: the Genes beat never comes. Press 1×, 2× or 4× during each opening beat: time runs at once, Genes stays closed, and a beat still useful shows at the next epoch. Drag the map during the Species beat: the Map beat never comes. Press 1× on the Species beat, open World, wait for the next epoch, pause, close World and end the beats that come: the game is still paused.
3. The map beat ends with Next, dragging once zoomed in, pinching, double tap, the zoom button or opening a region; opening World hides it, and closing its panel brings it back.
4. Start with each origin and on each start land: the species mark stands beside its circle and never over it.
5. The climate tip shows on the first Long Winter, Warm Pulse or similar, naming the heat or the cold, and never on a land bridge or hail.
6. Skipping ends every remaining mark; «Show the tutorial again» restarts them on the next era. Close the app after each beat and come back.
7. 667×375 and 932×430, English and Spanish, text at 100%, 130% and 200%, notch on each side, reduce motion, VoiceOver and TalkBack.

---

## Context for agents

- **Beats:** `TutorialBeat` (`lib/app/tutorial.dart`) holds them in order, with the id saved in `AppSettings.tutorialSeen`. Never reuse or change an id. Id 2 is the Genes beat of when it always came last of the opening: whoever has it is past every opening beat, the map's (7) included. The Genes beat saves 8 now, because it can be over before the map's shows, and that one must still come on Continue.
- **Which one and when:** `TutorialGuide` (`lib/app/tutorial_guide.dart`) keeps the beats to come, the one in turn and those seen; what makes a beat over or not yet useful goes there. A stage's beat has its `stage` in `TutorialBeat`, and is over past it. An opening beat left for later waits for a later epoch, not for an `EpochStarted`: the first tick of an era sends one too. It never takes its turn under a card, a stage moment or, if it speaks of the map, a panel: the game would stop with nothing to say why.
- **Who shows them:** `GameScreen` tells the guide what the player does, pauses and plays for it, and decides the place (`_coachMarkPlace`); `CoachMarkLayer` (`lib/ui/play/coach_mark.dart`) lays the card and its pointer out, and `CoachMarkPlace.card` says beforehand where that will be. The map's beat ends with `MapController.playerMoves`, the map view button or a region selected on the game screen (moving the map during placement doesn't count); a drag that ends where it began isn't a move.
- **On screen or not:** `_beatShown` says it in one place, and `_followTutorial` gives the next beat its turn, pauses or plays, and lights or puts out its land to match. Call it after anything that ends, shows or hides a beat; never set a beat's highlight elsewhere, or it leaks into the next card. A beat that speaks of the map has `onMap`. It also drops a migration beat whose land was lost while it waited; in tests settle a land with `settleIn`, which really puts life and its bonus there (without the bonus the beat says `tutorialMigrationDone`).
- **A region's beat** is placed by `coachMarkByLand` (`lib/ui/play/coach_mark_place.dart`), which tries every side and width and keeps the one that costs least: never over its circle or its name, then off the other populations (and the bonus, for the migration), then with all its text in sight (only up to 130% text), then over the least land. The map says where those stand (`MapController.standsOn`). `test/ui/first_mark_test.dart` checks it for every origin and start land.
- **Paused beats:** `TutorialGuide.holdsGame` is true while an opening beat holds the game. Anything new that plays the game from the strip goes through `GameScreen._play`, which ends that beat and leaves the others for later; anything new that opens Genes goes through `_openGenes`, which ends its beat. `_runsAfterBeat` remembers, when the first of them takes hold, whether time runs after the last: never play the game for a beat without asking it.
- **The tutorial again:** Settings only saves the request (`AppSettings.tutorialAgain`); `SettingsController.beginEra`, called when life is placed, clears the beats seen.
- **The climate tip** shows on the first warning whose event has a `GlobalClimateEffect` (`climateCause` says if it is heat or cold), never by event id, and only while `geneForEvent` is ready before it.
- **How to play** is one screen (`Routes.howToPlay`) from the menu and Settings: 4 × 2 cards from 740 wide up to 130% text, else 2 × 4.
- **Settings rows:** a new switch is one `_Toggle` in the list of `SettingsScreen`, in the order of `docs/design/07-ui-copy.md` §17.12.
- Playtests in phase 7 measure E1 and E4 with real first-time players.
