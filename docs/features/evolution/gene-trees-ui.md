---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[hud-and-speed]]", "[[genes-and-trees]]"]
updated: 2026-12-25
---

# Genes and species

## Behavior

Choosing genes, the player's main action.

- **Genes** fills the screen, from its corner button. **Time stops while it is open** and goes on as it was when it closes.
- **At the top:** how many genes are developing, the three trees (Survival, Body, Mind), help with what the marks mean, and the EP.
- **The tree** at the left: tiers from left to right. Each gene shows its name, its trait and level, and its price or state. A gene not found yet is a «?» and says how genes are revealed when tapped.
- **What each gene would do now is on its card,** without opening it, for every gene the player could get (found, and waiting for nothing or only for EP or a free slot). One mark, the most relevant: brings the next stage closer · helps, and how many populations · opens regions, and how many · will help in the event that is coming · hurts, and how many · no change. If it also hurts someone now, how many follows the mark, always: where both don't fit, the mark's text gets shorter.
- **The best picks** (at most three over the three trees) stand out on their card, and each tab shows whether its tree has one. On opening Genes, the pane lists them, each with its mark and price; a tap opens the gene in its tree.
- **When nothing is a good pick,** the pane says so, and that keeping the EP is a good move too. When the picks can't be paid for yet, it calls them worth saving for.
- **It is advice, never an order.** It comes from the same preview the gene's pane shows, says under the list that every gene costs food everywhere, and never develops, hides or blocks anything.
- **The gene** at the right, one tap away: its effects and its upkeep, apart; which regions it would open; whether it helps or hurts the player's populations now, and where; good when and bad when; the coming event it answers. Its action is always in reach: develop, with price and time; the reason it can't be developed; the progress; or drop, which asks first.
- **Your species** shows there when no gene is chosen, under the picks: origin and ability, traits, upkeep, where EP come from. The strip's population and EP open the same in a panel beside the map, without the picks.
- **While the species collapses** ([[hud-and-speed]]), that panel starts with what hurts it and what can help: at most two genes of the trait that answers the cause (heat, cold, hunger: Efficiency, a hunter: Strength). First one already on its way, then those that can be developed now or once there is EP or a free slot, by how many populations their preview helps, never one that hurts more than it helps. With hunger and no such gene, a resistance no land it lives in needs, now or in the climate that is coming, to drop. Else, to hold on.
- A warning's «See genes» opens the gene that answers it.
- The button's badge counts the genes that became affordable since Genes was last opened.

### The best picks

**Who can be one:** a found gene that can be developed now or only lacks EP. While both slots are busy there are none.

**Its reason** is the first of these that is true; with none, it isn't a pick:

1. **It answers a collapse.** While the species collapses, it is one of the genes «What can help» offers to develop.
2. **It brings the next stage closer.** Not while the species collapses.
3. **It helps.** It helps at least one population, and no fewer than it hurts.
4. **It opens regions,** at least as many as the populations it hurts. Only until the species is a society: from then on, spreading costs cohesion.

When an event is coming that changes them, 3 and 4 count the populations of the event, not today's, and 4 only the regions the event won't close again.

**Which are chosen:** the first three, with at most two of the same reason, so that aiming for a society never hides what keeps the species alive. In this order:

1. By reason, in the order above.
2. Within the same reason:
   - collapse: as «What can help» orders them;
   - next stage: a trait the stage still asks for, before knowledge or cohesion; then the one that hurts fewer;
   - helps: the most helped once the hurt are taken away;
   - opens: the most regions; then the one that hurts fewer.
3. One that can be developed now, before one that lacks EP.
4. The cheaper.
5. The order of `genes.json`.

**On the list,** those of them that can be developed now go first: whoever follows the first one never waits for EP while another would already help.

## Copy

`docs/design/07-ui-copy.md` §17.7, §8 (blocked reasons, effects, drop dialog), §9 (species).

## Design

`docs/design/08-landscape-ux.md` §6.6 (the marks, the picks, the pane) and §6.7, §8; decisions LX-01, LX-30, LX-35 to LX-37, LX-40. Mockups in `docs/design/ux/landscape/`: 06, 52, 55 and 56 (on opening), 07 and 53 (a gene), 54 (nothing helps), 57 and 58 (text at 130%), 25 (the game).

## Screens

| A tree with no gene chosen: the species | A gene that helps the society |
|---|---|
| ![](gene-trees-ui-screens/genes.png) | ![](gene-trees-ui-screens/genes-society.png) |

| Large phone, 932×430 |
|---|
| ![](gene-trees-ui-screens/genes-en.png) |

## How to test

1. Every state of a gene: affordable, too dear, locked, not found, developing, developed, being dropped, pinned; with and without the state of a good pick.
2. Open Genes from a running and from a paused game: time stops, and closing gives back the state and speed.
3. Develop, stay on the screen, develop another; the third says why it can't, and its node «Slots busy».
4. Drop asks first; a pinned gene shows no Drop.
5. Each reason a gene can't be developed matches `blockedBy`.
6. «See genes» from the Long Winter, the Warm Pulse and a rival's warning.
7. The effect counts match the populations on the map, and tapping them names the regions.
8. Mind at 667 and 844 wide: it scrolls and nothing is cut.
9. **Marks:** each of the six, with and without «▼ n», in the narrowest node (667 wide) in Spanish: «Nueva etapa ▼ 2» and «Abre 3 ▼ 1» read whole, never under 10 pt; the card, its pane and the map agree. None on locked, unknown, developing or developed genes.
10. **First gene of a first era** (Earth, Folded Ridges): without opening any card, it's clear which genes help and which open a region; the pane names that region, and it is one the species can then live in.
11. **Picks:** never more than three, nor more than two of the same reason; each tab with a bookmark has one; the list and the cards agree. They are worked out again after developing or dropping, and disappear with both slots busy.
12. No good pick; picks that are all too dear; no gene left to get; a warned Long Winter (a cold gene rises, a heat gene falls); a collapse (the picks start with the genes of «What can help»).
13. In Complex life, a gene the society needs that hurts today says «Next stage» and how many it hurts.
14. Design checks: 667×375, 844×390 and 932×430, both landscape directions; four rows without scrolling at 100% text; Spanish names of two lines with a mark; no name under a pick's disc («Mente Perenne», «Clan Arraigado», «Cilios Remeros»), nor the disc cut by the strip in the first row; text at 130% (strip, tree and map) and 200% (panels and cards), scrolling the tree to its fourth row; the tabs' bookmarks don't push anything out of the strip at 130% in Spanish; reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- `Routes.genes` opens `GenesScreen`; only `GameScreen._openGenes` calls it, because it pauses the game and puts it back as it was (LX-01).
- `GeneTree` places a gene by its tier (column) and `_rows` (row). A gene missing from `_rows` takes the next free row: add new genes there.
- **The marks and the picks are decided in one place,** pure and tested, beside `decline_advice.dart` in `lib/app/` (it reads the snapshot and the content, no widgets). The node, the pick rows, the tabs and the pane only show its answer. It uses `genesAgainst` for the collapse, without the genes already on their way, and must not repeat its rule.
- **No thresholds:** the rule only compares counts the snapshot has. If a tuning number seems needed, it belongs in the engine's preview.
- Any change to the rule is checked by playing it, like the collapse advice: scripted eras that follow the first pick against those that don't, for each origin on Gentle and Normal. A pick that makes a first-time player do worse is a bug.
- `opens` (`GenePreview.opens`, CR-30; also in `during`): regions within reach where the species isn't settled and can't live today, and could with the gene.
- `GeneGrid`'s row gap and `GeneNodeFrame`'s badge offset become parameters: the notebook shares the grid and the frame and keeps its own.
- The mark's shrinking is `_Status`'s (`FittedBox`), with a step before it: measure with `textWidth`, and take the short text if the long one would end up under nine tenths.
- With four tiers, nodes narrow down to `AppSize.geneNodeMinWidth`; below that the tree scrolls sideways.
- `GenePane` pins its action. Over 130% text only the button or bar stays pinned, and its notes move to the top of the text.
- `FitPreview` shows today's counts and, from `GenePreview.during`, those of the event that is coming.
- What a gene does for the society comes from `GeneView.society`: `GeneTexts.societyFacts` chooses and words it, once, for the pane, the drop question, the offer card and the node's label. The node's «Next stage» mark is `requirement != null`; it no longer has a disc on the corner, which now means a good pick.
- Whether a modifier is good news is `GeneTexts._goodWhenMore`; the ▲ or ▼ before a text is `directionMark`, which a screen reader skips.
- The advice is `genesAgainst` and `spareGene` (`lib/app/decline_advice.dart`). Checked by playing 20 seeds of each origin on Gentle and Normal with and without following it (2026-12-24): three epochs later a competent player had more people in 37 eras and fewer in 16, five later in 39 and 3; one who otherwise buys nothing, in 150 and 5. Final scores barely move for the competent one. Check it again if genes or balance change.
- The pick rows are the rows of «What can help» (`_HelpRow` in `species_panel.dart`), made shared.
- `EffectList`, `FitPreview` and `SocietyLine` (`gene_bits.dart`) are shared with the free mutation card; `SpeciesDetails` with the Species panel; `SegmentTabs` with the World panel.
- What the badge has already counted is `RunStore.genesSeen`, saved with the run, so Continue doesn't count it again.
- «See genes» on a warning: `traitFor` reads the event's effects, `firstUsefulGene` picks the gene. No gene or event ids in the code.
- Effects and the Permanent line are built from `genes.json` and `traits.json`, never typed into ARB.
