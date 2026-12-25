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
- **At the top:** how many of the two slots are busy (a gene of a free mutation takes none, and its pane says so), the three trees (Survival, Body, Mind), help with what the marks mean, and the EP.
- **The tree** at the left: tiers from left to right. Each gene shows its name, its trait and level, and its price or state. A gene not found yet is a «?»; tapped, it names the genes that lead to it.
- **What each gene would do now is on its card,** without opening it, for every gene the player could get (found, and waiting for nothing or only for EP or a free slot). One mark, the most relevant: brings the next stage closer (unless the stage would come first without it, or the era would end first) · helps, and how many populations · will help in the event that is coming, and how many, if it helps no fewer than it hurts in it · opens regions, and how many · hurts, and how many · no change. If it also hurts someone, how many follows the mark, always, and of the same moment: a mark for the event that is coming counts both in the event. where both don't fit, the mark's text gets shorter.
- **The best picks** (at most three over the three trees) stand out on their card, and each tab shows whether its tree has one. On opening Genes, the pane lists them under when they pay (good picks now, good for the event that is coming, worth saving for), each with its mark and price; one that opens a single region names it. A tap opens the gene in its tree, scrolled until its card is whole in view, and the gene's pane has a way back to the list.
- **Under a pick's name, its pane says the same as the list:** good pick now, good for that event, or worth saving for while it can't be paid for.
- **When nothing is a good pick,** the pane says so and why, in one line: the era ends before a gene would be ready; the species shrinks and no gene helps with that; it is a civilization already and has what it needs; or every gene would cost more than it gives today, so keeping the EP is the move, until Complex life opens stronger ones while the species is cells.
- **It is advice, never an order.** It comes from the same preview the gene's pane shows, says under the list that every gene costs food everywhere, and never develops, hides or blocks anything.
- **The gene** at the right, one tap away. First why it is worth it: when it pays, which regions it would open, what it does for the next stage, and whether it can't be undone. Then its effects, with its upkeep as the cost it is; whether it helps or hurts the player's populations now, and where; good when and bad when. If it helps more populations in the event that is coming, whether it would be ready before the event starts, counting the EP and the slot it still waits for. Its action is always in reach: develop, with price and time; the reason it can't be developed; the progress; or drop, which asks first and says how many populations the heat or the cold would hurt without it, now or in the event that is coming.
- **Prices are whole EP, and the EP shown are never more than there are:** a gene whose price is reached can always be developed.
- **Your species** shows there when no gene is chosen, under the picks: origin and ability, traits, upkeep, where EP come from. The strip's population and EP open the same in a panel beside the map, without the picks.
- **While the species collapses** ([[hud-and-speed]]), that panel starts with what hurts it and what can help: at most two genes of the trait that answers the cause (heat, cold, hunger: Efficiency, a hunter: Strength). First one already on its way, then those that can be developed now or once there is EP or a free slot, by how many populations their preview helps, never one that hurts more than it helps. With hunger and no such gene, a resistance no land it lives in needs, now or in the climate that is coming, to drop. Else, to hold on.
- A warning's «See genes» opens the gene that answers it ([[event-cards-and-offers]]).
- The button's badge counts the good picks that can be developed now and weren't there when Genes was last closed. With nothing good to develop, or no free slot, there is none.

### The best picks

**Who can be one:** a found gene that can be developed now or only lacks EP, and would be ready before the era ends. While both slots are busy there are none.

**Its reason** is the first of these that is true; with none, it isn't a pick:

1. **It answers a collapse.** While the species collapses, it is one of the genes «What can help» offers to develop.
2. **It brings the next stage closer.** Not while the species collapses, nor when the stage would come without it before it is ready.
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

**One for the event that is coming.** If none of the chosen helps more populations in it than now, the last place is for the gene that does, if it helps no fewer than it hurts in the event: a gene that is worse than nothing in the event it is for is no way to get ready for it. Of several, the most helped once the hurt are taken away. It saves people, today it may cost them, and whoever always puts it before the next stage reaches Civilization less often. So it is never first unless it is alone: the player chooses between the two.

**On the list,** those that can be developed now go first, and among them, those that pay now before those that only pay in the event: whoever follows the first one never waits for EP while another would already help. Then those worth saving for, and last the one for the event.

## Copy

`docs/design/07-ui-copy.md` §17.7, §8 (blocked reasons, effects, drop dialog), §9 (species).

## Design

`docs/design/08-landscape-ux.md` §6.6 (the marks, the picks, the pane) and §6.7, §8; decisions LX-01, LX-30, LX-35 to LX-37, LX-40 to LX-42. Mockups in `docs/design/ux/landscape/`: 06, 52, 55 and 56 (on opening), 07 and 53 (a gene), 54 (no good pick), 57 and 58 (text at 130%), 25 (the game).

## Screens

| The first gene of a first era | A gene that opens a region (Spanish) |
|---|---|
| ![](gene-trees-ui-screens/first-gene-667-en.png) | ![](gene-trees-ui-screens/gene-opens-667-es.png) |

| Picks that can't be paid for yet (Spanish) | No good pick |
|---|---|
| ![](gene-trees-ui-screens/worth-saving-667-es.png) | ![](gene-trees-ui-screens/nothing-helps-667-en.png) |

| Before the Long Winter, 932×430 | A pick of the third row, text at 130% (Spanish) |
|---|---|
| ![](gene-trees-ui-screens/before-winter-932-en.png) | ![](gene-trees-ui-screens/large-text-667-es.png) |

## How to test

1. Every state of a gene: affordable, too dear, locked, not found, developing, developed, being dropped, pinned; with and without the state of a good pick.
2. Open Genes from a running and from a paused game: time stops, and closing gives back the state and speed.
3. Develop, stay on the screen, develop another; the third says why it can't, and its node «Slots busy».
4. Drop asks first; a pinned gene shows no Drop.
5. Each reason a gene can't be developed matches `blockedBy`.
6. «See genes» from the Long Winter, the Warm Pulse and the hunter's warning opens a gene that answers it; with all of them developed, and on a land bridge or hail, there is no button.
7. The effect counts match the populations on the map, and tapping them names the regions.
8. Mind at 667 and 844 wide: it scrolls and nothing is cut.
9. **Marks:** each of the six, with and without «▼ n», in the narrowest node (740 wide, and 667) in Spanish: «Próx. etapa ▼ 2» and «Abre 3 ▼ 1» read whole, never under 10 pt; the card, its pane and the map agree. None on locked, unknown, developing or developed genes.
10. **First gene of a first era** (Earth, Folded Ridges): without opening any card, it's clear which genes help and which open a region; the list and the pane name that region, and it is one the species can then live in. The advice is the same a second after time runs.
11. **Picks:** never more than three, nor more than two of the same reason; each tab with a bookmark has one; the list and the cards agree. They are worked out again after developing or dropping, and disappear with both slots busy.
12. No good pick, with each of its five reasons; picks that are all too dear, in the list and in their pane; no gene left to get; a warned Long Winter (a heat gene falls, and a cold gene that would save people has its place even if it hurts today, but not one that hurts more than it helps in the Winter itself); a collapse (the picks start with the genes of «What can help»); the last epoch (nothing that couldn't be ready).
13. In Complex life, a gene the society needs that hurts today says «Next stage» and how many it hurts.
15. EP one short of a price, and equal to it: the button says «Needs 1 more EP», then develops.
16. Drop a cold gene with the Long Winter warned or on: the question says whom it would hurt.
14. Design checks: 667×375, 844×390 and 932×430, both landscape directions; four rows without scrolling at 100% text; Spanish names of two lines with a mark; no name under a pick's disc («Mente Perenne», «Clan Arraigado», «Cilios Remeros»), nor the disc cut by the strip in the first row; text at 130% (strip, tree and map) and 200% (panels and cards), scrolling the tree to its fourth row, also by tapping a pick of that row; a chip («+ Signal Glow») clear of the card above, which takes its own taps to its edge; the tabs' bookmarks don't push anything out of the strip at 130% in Spanish; reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- `Routes.genes` opens `GenesScreen`; only `GameScreen._openGenes` calls it, because it pauses the game and puts it back as it was (LX-01).
- `GeneTree` places a gene by its tier (column) and `_rows` (row). A gene missing from `_rows` takes the next free row: add new genes there.
- **The marks and the picks are decided in one place,** `geneMark`, `bestPicks` and `noPick` (`lib/app/gene_advice.dart`, no widgets). `GenesScreen` works the picks out once and hands them to the tabs, the tree and the pane, which only show them. «Helps, and no fewer than it hurts» (`helpsMost`), «within reach» and «ready before the era ends» are one function each, in `decline_advice.dart`, which «What can help» uses too. A gene of a collapse comes from `genesAgainst`: never repeat its rule.
- A pick is judged by the coming event's counts and its card's mark says today's first, so a card can say «Helps 3» and not be a pick. The other way round, a pick's mark is never «Hurts» nor «No change»: that is why a region the event would close, or only the event would open, is no reason. A mark never mixes two moments: `alsoHurts` is of the event when the mark is.
- `readyForEvent` says whether a gene would be ready before its event; `geneForEvent`, which one answers a warning. The pane, the climate tip and the cards ask them; none has a rule of its own.
- **No thresholds:** the rule only compares counts the snapshot has. If a tuning number seems needed, it belongs in the engine's preview.
- **Any change to the rule is checked by playing it:** `dart run tool/pacing.dart --policy advised --seeds 40 --difficulty normal`, against `reader` (reads the sheets, no advice) and `idle` (buys nothing), with the same seeds, on Gentle and Normal. A pick that makes a first-time player do worse is a bug. `advised` develops the first of the list, or saves for it. With 60 seeds of each origin (2026-12-25, engine 1.5.1):

  | | Civilization, Gentle · Normal | Extinct | People at the end (median) | Better · worse score than `reader` |
  |---|---|---|---|---|
  | `idle` | 0% · 0% | 21% · 53% | 60 · 0 | 0 · 240, 0 · 240 |
  | `reader` | 57% · 12% | 5% · 12% | 214 · 131 | |
  | `advised` | 97% · 63% | 0% · 0% | 315 · 284 | 177 · 21, 189 · 18 |

- **The place for the event's gene** (240 eras each, against the same rule without it): on Gentle 58 eras end with more people and 17 with fewer, on Normal 34 and 12; Civilization goes from 95% to 94%, and from 45% to 43%. Whoever always develops it before saving for the next stage ends with more people still (116 and 42, 113 and 48) but reaches Civilization in 82% and 36%. That is why it is last, and why it is a choice of its own: until then, whichever pick was tapped gave the same result.
- **Never a gene that hurts more than it helps in its event** (240 eras each, against the same rule with it): people at the end go from 334 to 315 on Gentle and from 292 to 284 on Normal, Civilization from 96% to 97% and from 62% to 63%. Counting people instead of populations gave the same. It is worth it: a card that says «Good for the Long Winter» and hurts six for each one it helps is not believed again.
- **What each part of the rule is worth** (40 seeds): whoever saved for the first gene by reason, instead of developing the first it could pay for, ended with half the people and died out in 9% of the Normal eras instead of 1%; that is why what can be developed now goes first. Without «next stage» almost nobody reaches a civilization (1% on Normal), though those genes cost people; without «opens regions», 51% instead of 62%; with today's counts instead of the coming event's, 55%.
- `opens` (`GenePreview.opens`, CR-30; also in `during`): regions within reach where the species isn't settled and can't live today, and could with the gene.
- A population that hasn't lived a tick yet is previewed as its first tick will leave it (CR-33), so the first list of an era is the one the player will still see once time runs. One exception: where some leave in that tick (Furnace Spires), those left eat better than anybody could tell before.
- `GeneGrid.gapY` and `GeneNodeFrame.paddingY` are parameters because the notebook shares the grid and the frame and keeps its own.
- `GeneMarkView` (`gene_mark.dart`) shows a mark: whole in the pick rows, `fitted` on a card. «Próx. etapa ▼ 2» has two points to spare at 667 wide with the iPhone's font: measure it again if its style, the padding or the columns change. A sign and its number are joined by a no-break space.
- The first row has over it the gap between two rows: the tree is cut at the strip, and a pick's disc with its ring goes 6 past its node.
- A chip stays inside the gap over its node and the node itself, and so does its touch area; the name starts that much lower. `GeneName` shrinks until it is whole in its lines, to 0.7 at most.
- `_InView` scrolls the tree both ways to the gene that becomes the selected one, with the row gap around it.
- With four tiers, nodes narrow down to `AppSize.geneNodeMinWidth`; below that the tree scrolls sideways.
- `GenePane` pins its action. Over 130% text only the button or bar stays pinned, and its notes move to the top of the text.
- `FitPreview` shows today's counts and, from `GenePreview.during`, those of the event that is coming. `during` also exists when only the lands a gene opens would change: then there is nothing to count again.
- What a gene does for the society comes from `GeneView.society`: `GeneTexts.societyFacts` chooses and words it, once, for the pane, the drop question and the offer card. A node's label says its mark instead, in whole words (`GeneTexts.markSpoken`): «Next stage» is `requirement != null`. The disc on the corner means a good pick, nothing else.
- Whether a modifier is good news is `GeneTexts._goodWhenMore`; the ▲ or ▼ before a text is `directionMark`, which a screen reader skips.
- The advice is `genesAgainst` and `spareGene` (`lib/app/decline_advice.dart`). Checked by playing 20 seeds of each origin on Gentle and Normal with and without following it (2026-12-24): three epochs later a competent player had more people in 37 eras and fewer in 16, five later in 39 and 3; one who otherwise buys nothing, in 150 and 5. Final scores barely move for the competent one. Check it again if genes or balance change.
- The pick rows and those of «What can help» are the same `HelpRow`.
- The tutorial's Genes beat ([[tutorial]]) asks `bestPicks` too: it only comes when one can be paid for.
- `EffectList`, `FitPreview` and `SocietyLine` (`gene_bits.dart`) are shared with the free mutation card; `SpeciesDetails` with the Species panel; `SegmentTabs` with the World panel.
- The badge is `GameScreen._readyPicks` less `RunStore.genesSeen`, the ones there when Genes was last closed, saved with the run, so Continue doesn't count them again.
- `dropCost` (`decline_advice.dart`) says whom dropping a resistance would leave to the heat or the cold.
- `Formats.ep` rounds the player's EP down, and `geneCost` is whole (GENE-6): show EP only through it.
- Effects and the Permanent line are built from `genes.json` and `traits.json`, never typed into ARB.
