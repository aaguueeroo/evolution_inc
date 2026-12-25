---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[app-shell]]", "[[world-map]]"]
updated: 2026-12-25
---

# Origin pick and start placement

## Behavior

Starting an era: choose an origin and a difficulty, then tap where life begins on the world map. A first-time player understands each choice at a glance and is told a good first one.

- **Origin pick:** the four origins side by side. Each card says three things: its name, its one strength and its one weakness, in a few words with an icon. A tap chooses one; the bar below says its trait and its ability in full.
- **First era** (life was never placed on this phone): Earth comes chosen, and its card says «Good first start». Going back, or choosing another origin without placing life, keeps it a first era. From the second era on, the last origin played comes chosen and nothing is marked.
- **Difficulty:** Gentle, Normal or Harsh, each with a line on what changes. A first era comes on Gentle; once an era has ended, however short, the picker comes on Normal. A level the player picks, before or after, is the one that stays. The score's formula is the same; Best eras keeps one list per level.
- **Placement:** only the lands where that origin can start are lit. Each has a tag that tells them apart before opening any: whether the life fits there or suffers heat or cold, and how much food it reaches.
- On a first era, the tag of the best start land for the chosen origin (any of the four) says «Good first start» instead of «Fits well», and its panel says why: no heat or cold to fight, a heat or cold that doesn't slow this life, or the most food within reach.
- A tap on a lit land opens its panel: its conditions, how that life fits there, and «Place life here», the only button that places life. Nothing on the map looks like a button. A land it can't use shakes, and the strip says why. With a single start land, its panel is already open and it has no mark.
- With larger text, the panel says how the life fits and how much food it reaches before the land's conditions, so both are read without scrolling.
- The marks are advice: every origin and every start land can be chosen as easily.
- Placing life turns the same map into the game, without a jump: paused on a first run (the tutorial), at 1× otherwise.
- **Back:** the strip's arrow leaves the step; the phone's back closes the panel first. Nothing is saved until the era has begun.
- Quick double taps never choose, place or leave anything by accident.

## Copy

`docs/design/07-ui-copy.md` §17.4, §17.5.

## Design

`docs/design/08-landscape-ux.md` §6.2, §6.3 (cards, bar, start tag, which land is the best), §8 (`AdviceMark`, `StartTag`); decisions LX-30 to LX-34, LX-38, LX-39. Mockups in `docs/design/ux/landscape/`: 08, 09, 49 (first era), 50 (later), 26, 10, 11, 51; 59 and 60 with text at 130%.

## Screens

| Origin pick | Difficulty |
|---|---|
| ![](new-run-setup-screens/origin-pick-667-en.png) | ![](new-run-setup-screens/difficulty-667-en.png) |

| Placement | A land's panel (Spanish) |
|---|---|
| ![](new-run-setup-screens/placement-667-en.png) | ![](new-run-setup-screens/placement-panel-667-es.png) |

| Origin pick, a later era | |
|---|---|
| ![](new-run-setup-screens/origin-pick-later-667-en.png) | |

| Origin pick, text at 130% | Placement, text at 130% |
|---|---|
| ![](new-run-setup-screens/origin-pick-large-text-667-es.png) | ![](new-run-setup-screens/placement-large-text-667-es.png) |

## How to test

1. From New era to a placed population in under 30 s (part of E1).
2. **First era**, on a clean install: Earth is chosen and marked, on Gentle. Choose Air, tap «Choose Air», go back to the Title and press New era: Earth is chosen and marked again. Place life, quit, New era: the origin just played is chosen, and there is no mark on the cards or on the map.
3. On a first era, the marked land and its reason: Air and Water, Brimming Basin (food); Fire, Cinder Terraces (climate: it is Hot, and the line says that heat doesn't slow this life); Earth, Folded Ridges (climate).
4. Every origin on every one of its start lands; every other land refuses, and says so.
5. The tag, the panel's lines and what then happens there agree (cold, heat, reach). The tag alone tells the start lands apart, also in grayscale. In a second era the same lands have the same tags, with «Fits well» where the mark was.
6. Tap the tag itself: it opens the land's panel, like the rest of the land. Zoomed in, a start land has one food bar, its tag's.
7. Each difficulty: it is the one shown in the menu, the summary and Best eras, and the one offered next time.
8. Double tap on New era, on a card, on «Choose…», on a land and on «Place life here», fast and slow. Back at every step, with the panel open and while the page is sliding.
9. 667×375, 812×375, 844×390, 932×430 and an Android phone 360 high, English and Spanish, text at 100%, 110%, 130% and 200%, notch on each side, VoiceOver and TalkBack.
10. Design checks: the strengths and the weaknesses start at the same height in the four cards, with lines of one and of two; choosing another origin moves nothing in the cards nor resizes them; on each of those phones, up to 130%, the four cards are whole without scrolling, «Good first start» included; at 200% the chosen card opens in sight; the start tags never cover a name, a temperature, another tag or the ✕ of a closed route, for each origin.

---

## Context for agents

- The fit lines come from `StartRegionView`; never compute fit in the widget.
- **Placement turns into the game without leaving its route:** `PlacementScreen` keeps the map under one `GlobalKey` and hands it to `GameScreen(mapKey:)`. A second map, a `map.reset()` or a cover of zero while placing makes the world jump.
- **The map is made ready before the route is pushed** (`Routes.placement` → `showStartRegions`), never in `initState`: a placement that is still sliding away listens to it.
- `TouchesWhenShown` keeps a double tap from acting on the page it opens. `Routes` wraps the origin pick and the placement in it.
- `MapController.selected` is the only record of the chosen land; the panel, the hint and the outline are derived from it.
- The difficulty chip has no state of its own: it reads and writes `AppSettings.lastDifficulty`, which `newRun` takes. The setting stays null until the player picks a level or an era ends: null reads as Gentle, and `BestEras.onEraEnded` → `SettingsController.eraEnded` then stores Normal. A stored value is always kept, so there is no separate «has finished an era» (OI-63).
- **First era** is `AppSettings.firstEra` (`lastOrigin == null`). For that, the origin is stored when life is placed (`SettingsController.beginEra`), never when it is chosen; `PlacementScreen` keeps the advice from `initState`, before it is stored.
- **Which origin is good for a first era is data:** a flag on it in `origins.json` (`firstEra`, CR-31; at most one). Why Earth: simulated first-time players on Gentle reach Civilization in 87% of eras with it, 58% with Fire, 45% with Air and 37% with Water (60 seeds per origin, 2026-12-25). Check it when balance changes.
- **The best start land is worked out, never listed:** the rule is in 08 §6.3 and reads only `StartRegionView` (stress, reach) and the Food dial. `bestStart` (`lib/app/start_advice.dart`) gives the land and which criterion decided. The map gets it in `MapHighlight.starts(best:)`; `startFit` there is the one reading of «fits, hot, cold».
- **`StartTag` finds its place while painting** (`LandSpots.startTag`), once every name and chip of the map has its own: near the `marks` anchor, free because no population is drawn before placing. It takes the cheapest place, not the first free one: with large text on a phone 360 high there may be none, and then it has to cover the least. The weights are `MapSize.tagCovers`, `tagCrowds` and `tagHangs`; change them only while looking at Air, Fire and Water in Spanish at 130%. `new_era_fit_test` checks the rest.
- **The reason line of a best land that isn't Mild** has its own texts: «No heat or cold to fight here.» under a chip that says «Hot» was read as a mistake.
- A tag may hang over the coast, so a tap asks for a tag first (`startTagAt`) and then for the land.
- In a test, `find.text` sees what is read, not what is drawn, in the lines with ▲ or ▼ and in the bar («Strength +1, Rock Feeding»).
- The origins' cards are buttons behind one table with their texts, so a row starts at the same height in the four. In a test, a tap on a card's text needs `warnIfMissed: false`.
- **The cards' look depends on the height left, not on the phone or the text size:** `FirstThatFits` lays out each look, from the roomiest, and shows the first that fits. The bar grows with the text and the insets eat the height, so a threshold in points failed at 812×375 and 360 high. Two steps don't depend on it: from 115% (`AppSize.notebookLargeText`) the glyph is always beside the name; above 130%, two columns, and the ability's text after them instead of in the bar.
- The bar's height comes from the longest of the four abilities at the text size there is, not from the chosen one: the four are in an `IndexedStack`.
