---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[genes-and-trees]]"]
updated: 2026-12-24
---

# Genes and species

## Behavior

Choosing genes, the player's main action.

- **Genes** fills the screen, from its corner button. **Time stops while it is open** and goes on as it was when it closes.
- **At the top:** how many genes are developing, the three trees (Survival, Body, Mind), help with what the marks mean, and the EP.
- **The tree** at the left: tiers from left to right. Each gene shows its name, its trait and level, and its price or state. A gene not found yet is a «?» and says how genes are revealed when tapped.
- **The gene** at the right, one tap away: its effects and its upkeep, apart; whether it helps or hurts the player's populations now, and where; good when and bad when; the coming event it answers. Its action is always in reach: develop, with price and time; the reason it can't be developed; the progress; or drop, which asks first.
- **Your species** shows there when no gene is chosen: origin and ability, traits, upkeep, where EP come from. The strip's population and EP open the same in a panel beside the map.
- **While the species collapses** ([[hud-and-speed]]), that panel starts with what hurts it and what can help: at most two genes of the trait that answers the cause (heat, cold, hunger: Efficiency, a hunter: Strength). First one already on its way, then those that can be developed now or once there is EP or a free slot, by how many populations their preview helps, never one that hurts more than it helps. With hunger and no such gene, a resistance no land it lives in needs, now or in the climate that is coming, to drop. Else, to hold on.
- A warning's «See genes» opens the gene that answers it.
- The button's badge counts the genes that became affordable since Genes was last opened.

## Copy

`docs/design/07-ui-copy.md` §17.7, §8 (blocked reasons, effects, drop dialog), §9 (species).

## Design

`docs/design/08-landscape-ux.md` §6.6 and §6.7, decision LX-01; mockups 06, 07 and 25 in `docs/design/ux/landscape/`.

## Screens

| A tree with no gene chosen: the species | A gene that helps the society |
|---|---|
| ![](gene-trees-ui-screens/genes.png) | ![](gene-trees-ui-screens/genes-society.png) |

| Large phone, 932×430 |
|---|
| ![](gene-trees-ui-screens/genes-en.png) |

## How to test

1. Every state of a gene: affordable, too dear, locked, not found, developing, developed, being dropped, pinned.
2. Open Genes from a running and from a paused game: time stops, and closing gives back the state and speed.
3. Develop, stay on the screen, develop another; the third says why it can't, and its node «Slots busy».
4. Drop asks first; a pinned gene shows no Drop.
5. Each reason a gene can't be developed matches `blockedBy`.
6. «See genes» from the Long Winter, the Warm Pulse and a rival's warning.
7. The effect counts match the populations on the map, and tapping them names the regions.
8. Mind at 667 and 844 wide: it scrolls and nothing is cut.
9. Design checks: 667×375, 844×390 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- `Routes.genes` opens `GenesScreen`; only `GameScreen._openGenes` calls it, because it pauses the game and puts it back as it was (LX-01).
- `GeneTree` places a gene by its tier (column) and `_rows` (row). A gene missing from `_rows` takes the next free row: add new genes there.
- With four tiers, nodes narrow down to `AppSize.geneNodeMinWidth`; below that the tree scrolls sideways.
- `GenePane` pins its action. Over 130% text only the button or bar stays pinned, and its notes move to the top of the text.
- `FitPreview` shows today's counts and, from `GenePreview.during`, those of the event that is coming.
- What a gene does for the society comes from `GeneView.society`: `GeneTexts.societyFacts` chooses and words it, once, for the pane, the drop question, the offer card and the node's label. The node's mark is `requirement != null`.
- Whether a modifier is good news is `GeneTexts._goodWhenMore`; the ▲ or ▼ before a text is `directionMark`, which a screen reader skips.
- The advice is `genesAgainst` and `spareGene` (`lib/app/decline_advice.dart`). Checked by playing 20 seeds of each origin on Gentle and Normal with and without following it (2026-12-24): three epochs later a competent player had more people in 37 eras and fewer in 16, five later in 39 and 3; one who otherwise buys nothing, in 150 and 5. Final scores barely move for the competent one. Check it again if genes or balance change.
- `EffectList`, `FitPreview` and `SocietyLine` (`gene_bits.dart`) are shared with the free mutation card; `SpeciesDetails` with the Species panel; `SegmentTabs` with the World panel.
- What the badge has already counted is `RunStore.genesSeen`, saved with the run, so Continue doesn't count it again.
- «See genes» on a warning: `traitFor` reads the event's effects, `firstUsefulGene` picks the gene. No gene or event ids in the code.
- Effects and the Permanent line are built from `genes.json` and `traits.json`, never typed into ARB.
