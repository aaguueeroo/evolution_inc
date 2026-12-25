---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[growth-and-migration]]"]
updated: 2026-12-25
---

# Genes, trees, EP and free mutations

## Behavior

How the player's species evolves.

- **Trees and reveal** (GENE, docs/design/01-systems-spec.md §5.8): 26 genes in Survival, Body and Mind; a gene is revealed when its parent is owned (combination genes when both parents are); display states hidden, unknown, revealed, developing, owned, dropping (docs/design/01-systems-spec.md §8.3).
- **Buying** (`BuyGene`): checks the seven GENE-4 conditions in order (revealed, not owned, parents, stage gate, trait not maxed, a free development slot of `DEV_SLOTS`, enough EP) and rejects with the first failing reason; cost `TIER_COST × costFactor × (1 + K_COMPLEX × genes owned or developing)`.
- **Development:** the gene's level and modifiers apply when development ends; Water's Fluid Shape halves thermal genes' time (integer math). Development continues while paused only in game time (it doesn't advance without ticks).
- **Dropping** (`DropGene`, GENE-7): removes the trait's top level after `DROP_PERCENT` of its development time; no EP back; impossible while another owned gene requires it; combination genes and, through them, their parents' chains are pinned.
- **EP** (docs/design/01-systems-spec.md §5.10): income from population (`sqrt`) and harsh places each tick; a bonus for reaching a stage (`EpBonus`); and the pickups a player collects on the map (CR-07, spec PICK): one for the first population in each region, which pays itself if left, and small natural-selection ones, which fade.
- **Free mutations** (OFFER, §5.9): each epoch a chance `K_FREE` of an offer of an eligible gene, usually one that does good now (`OFFER_APT_CHANCE`), with a drawback (six kinds in `balance.json`), open for `OFFER_TTL_TICKS`; `AnswerOffer(accept)` re-checks GENE-4 conditions 2–5 and withdraws the offer if one fails; buying the offered gene ends the offer; accepted genes develop without a slot. Rivals get offers too, without drawbacks (OFFER-4).
- **Fit preview** (CR-04, PREVIEW-1 in docs/design/02-architecture.md §9): for every revealed gene not owned, and the offered gene, how many player populations it would help, leave unchanged or hurt now; which empty lands it would open (CR-30): those the species can reach now, can't live in now, and could live in with the gene (an offer's, with its drawback too); before a population's first tick, as that tick will leave it (CR-33); the same on the climate of a warned event, if it differs (CR-13); and from Complex life on, what it does for the society (CR-09).

## How to test

1. Each GENE-4 rejection reason is produced in order; the snapshot's `blockedBy` names the first failing condition.
2. Development and drop take the right ticks (Water's thermal genes at half, with integer rounding up).
3. A parent of an owned combination gene can't be dropped (`requiredBy`); the combination gene itself never offers a drop.
4. Buying the gene on offer ends the offer at once (`OfferResult.bought`, with no news); an offer whose parent was dropped is withdrawn on accept with `needsParent`.
5. EP income matches EP-1 for a fixture population; each stage bonus and each region's new-region pickup appears once.
6. The preview of Ice Mantle in a Long Winter fixture counts cold-stressed populations as helped.
7. Frost Lattice opens the Pale Crown to a species in the Brimming Basin while the route between them is open; life comes with the gene and not without it. Over real eras, most of the lands listed get life within three epochs of the gene.

---

## Context for agents

- The good when / bad when texts carry no numbers; the gene pane shows effects from data (OI-31), and the combination genes' «Permanent» line is built from data (OI-32).
- Settling a region pays nothing at once (CR-07): it leaves a new-region pickup that pays itself when its time is up. `EpBonusReason.colony` exists only so the logs of older saves still read; never emit it.
- `K_EP` and `K_HARSH` were cut 8% to make room for pickups: tuning one side of the EP economy means measuring both (the batch report's «EP by source»).
- A species' modifiers are its genes', its offers' and, for the player, the difficulty level's (`Balance.playerModifiers`, CR-08): `Genome.of` multiplies the three.
- Saves from before engine 1.3 can hold an offer for a gene the species has or is developing: `decodeRun` drops it.
- The lands a gene opens are what holds now, not a forecast. Over 96 scripted eras (4 origins, 3 levels, 8 seeds), 82% of the lands listed got life within three epochs of the gene, against 25% without it. With no rival in the land it was 97%; with one, 65%: a rival that has just arrived leaves food to spare until it eats the stock down, and then the land closes. The list held 46% of the lands a gene brought life to. Of the rest, 39% were beyond a land not settled yet, and 55% were too hard until the climate, an event or a rival changed; the others could be lived in already or needed a gene still in development. So an empty list doesn't mean that a gene opens nothing.
- Rivals don't use trees: they raise trait levels directly (OI-09).
