---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[genes-and-trees]]", "[[events-and-climate]]"]
updated: 2026-12-06
---

# Warning, offer and Civilization cards

## Behavior

The moments the game asks for attention.

- **Warning card** for global and route events and rival arrivals; **banners** for regional warnings, starts, ends, arrivals, settled and lost regions, developed genes and rejected commands (`docs/design/05-ux-ui-spec.md` §5.10).
- **Offer card** (`docs/design/05-ux-ui-spec.md` §5.9): the free gene with effects and fit preview, the drawback, the timer (frozen while paused); Accept / Decline submit `AnswerOffer`; unacceptable offers show the reason and Close; expired and withdrawn offers close with a banner.
- **Civilization card** (OI-01): «Keep going» or «End the era now» (`EndRun`).
- **Pausing for decisions** (`docs/design/05-ux-ui-spec.md` §6, UX-05): with the setting on (default), offer, warning and Civilization cards pause the game and resume at the previous speed; one card at a time, offers last.

## Copy

`docs/design/07-ui-copy.md` §10 (offers, warnings, banners), §11 (Civilization card).

## Design

`docs/design/08-landscape-ux.md` §2.3, §6.8; which event gets which presentation, in `docs/design/05-ux-ui-spec.md` §5.10.

Cards that need an answer (the offer, Civilization) close only with their buttons (`PointingCard.needsAnswer`); warnings and rivals also close with back.

Components: `PointingCard` (docked, or `.centered` for Civilization), `ButtonPair`, `NewsLine`.

## Screens

iOS, Spanish phone: the Great Flood warned at epoch 16, the game paused, both ends of the route lit behind the scrim.

![](event-cards-and-offers-screens/warning-card-es.png)

## How to test

1. Every SimEvent in the table of `docs/design/05-ux-ui-spec.md` §5.10 produces its presentation.
2. With the setting on, cards pause and resume; with it off, the offer timer runs on the card.
3. Two cards arriving together show one after the other.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Warning texts come from `events.json` (`warningText`); regional banners name the region (OI-33).
- A card points through `MapController`: `highlight` and `moveCamera(FrameRegions)`, then `ReleaseFrame`. World-wide events highlight nothing: every land stays bright.
- On entering the game, the offer and the warnings still pending in the snapshot get their cards again. Which warnings were already read isn't saved, so after Continue a read one shows once more.
- The time an offer has left sits with the buttons, so it never scrolls out of sight.
