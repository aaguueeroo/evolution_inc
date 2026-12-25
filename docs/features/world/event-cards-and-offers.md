---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[genes-and-trees]]", "[[events-and-climate]]"]
updated: 2026-12-25
---

# Warning, offer and Civilization cards

## Behavior

The moments the game asks for attention.

- **Cards point at their place:** the lands they talk about stay lit on the map and the camera shows them.
- **Warning card** for global and route events and rival arrivals; **news** for regional warnings, starts, ends, arrivals, settled and lost regions, developed genes and rejected commands.
- **«See genes»** is on a warning only when a gene answers it, and opens that gene: on a change of climate, the best one for it ([[gene-trees-ui]], «One for the event that is coming»); on the hunter's, the next one of Strength. A land bridge, hail, or a species with nothing left to develop for it, has none.
- **Free mutation:** the time left (frozen while paused), the free gene with its main effect, the drawback, its fit now, and last its other effects and its upkeep; Accept or Decline. The drawback is always read whole before Accept. One that can't be accepted says why and offers Close. An expired or withdrawn one closes with a line of news; when the player starts developing its gene, it goes quietly.
- **Civilization** (OI-01): «Keep going» or «End the era now».
- **Cards that need an answer** (free mutation, Civilization) close only with their buttons, never with back or a tap outside. Warnings and rivals also close with back.
- **Pausing for decisions** (UX-05): with the setting on (default), cards pause the game and it resumes at the earlier speed. One card at a time, offers last.
- **A warning never goes stale:** with the pauses off, its card closes by itself when what it warns of starts, and one still waiting behind another is never shown.
- **Nothing is lost:** after closing the app and Continue, the free mutation still on offer and the warnings still pending show their card again.

## Copy

`docs/design/07-ui-copy.md` §10 (offers, warnings, banners), §11 (Civilization card).

## Design

`docs/design/08-landscape-ux.md` §2.3, §6.8; which event gets which presentation, in `docs/design/05-ux-ui-spec.md` §5.10.

Cards that need an answer (the offer, Civilization) close only with their buttons (`PointingCard.needsAnswer`); warnings and rivals also close with back.

Components: `PointingCard` (docked, or `.centered` for Civilization), `ButtonPair`, `NewsLine`.

## Screens

The cards on the small phone (667×375).

| A warning that points at its lands | A new species on its way |
|---|---|
| ![](event-cards-and-offers-screens/card-warning.png) | ![](event-cards-and-offers-screens/card-rival.png) |

| A free mutation | Civilization |
|---|---|
| ![](event-cards-and-offers-screens/card-offer.png) | ![](event-cards-and-offers-screens/card-civilization.png) |

## How to test

1. Every SimEvent in the table of 05 §5.10 produces its presentation.
2. With the setting on, cards pause and resume; with it off, the offer's time runs on the card.
3. «See genes» on a Long Winter, a Warm Pulse and the hunter's card; none on a land bridge, hail or a grazer's.
4. Two cards arriving together show one after the other.
5. Back and a tap outside on each kind of card.
6. With an offer, a warning and a rival warning pending: kill the app, reopen, Continue; each card comes back.
7. With the pauses off, leave a warning and a rival's open until the next epoch, with another waiting: they close by themselves and the news go on.
8. Each card lights its lands and gives the camera back when it closes, also with a panel open.
9. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- Warning texts come from `events.json` (`warningText`); regional banners name the region (OI-33).
- Which gene a warning leads to: `geneForEvent` and `nextGeneOf` (`lib/app/gene_advice.dart`), from the preview and `RivalDef.predator`. No gene, event or rival ids in the code.
- A card points through `MapController`: `highlight` and `moveCamera(FrameRegions)`, then `ReleaseFrame`. World-wide events highlight nothing: every land stays bright.
- On entering the game, the offer and the warnings still pending in the snapshot get their cards again. Which warnings were already read isn't saved, so after Continue a read one shows once more.
- Every card opens through `showGameCard`, which holds touches for `AppMotion.cardHold` with a layer over it, not an `AbsorbPointer`, which would also hold a screen reader. In widget tests wait with `settleCard` before tapping: `pumpAndSettle` alone ends earlier.
- The time an offer has left is in `PointingCard.header`, which never scrolls. `PointingCard` fades its text while there is more below (`ScrollFade`).
- What a card tells stops being true at some point: `_Card.stands` (`game_screen.dart`) says when, for the queue and, through `_WhileItStands` (`cards.dart`), for the card on screen.
