---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M1
depends: ["[[regions-and-food]]"]
updated: 2026-12-05
---

# Growth, competition and migration

## Behavior

How every population fares each tick: how well it fits, how much food it gets, whether it grows, and where it moves.

- **Derived values** (DER, docs/design/01-systems-spec.md §5.3): upkeep and need from the gene set, thermal stress, fit, reach, competitive weight, private food (Fire and Earth abilities, bounded by CR-03), harshness for EP.
- **Competition** (COMP, §5.5): shared food split simultaneously by weight and need with the gather share, sorted with total comparators (§7.2); `spare` food for newcomers. Food is never handed out twice.
- **Growth** (GROW, §5.6): births and deaths by cause (natural, heat, cold, hunger, predation, events), scaled so a population never loses more than it has; GROW-4's normal fed level σ* and the fed bands *thriving*, *at capacity*, *starving* (OI-11).
- **Migration** (MIG, §5.7): **hungry or stressed** populations leave (push `1 − fed × fit`, C35); flows go toward the growth a migrant would actually get, fade at rest while `MIG_GAIN` < 1, pay transit losses by route cost, found colonies only where estimated growth is positive and only as many founders as the unclaimed food can feed; Air's Windseed crosses closed routes and two hops.
- **Settling and losing regions** (MIG-7): `RegionSettled` (with `firstTimeForPlayer`) and `RegionLost` with causes.
- **Every change is explained:** `PopulationChanged` with causes that add up (CAUSE-1, pillar P2).

## How to test

1. A region held by one food-limited species settles its stock at the equilibrium share x* of the FOOD rule (0.177 with today's content).
1. «Relabel», «Conservation», «No NaN» and «Explainability (E8)» tests of docs/design/02-architecture.md §15 pass.
2. Scenario tests on fixture content reproduce the spike's three dynamics: growth → competition → crash and recovery; a climate shift reverses which species holds a region; mobility pays off on rugged ground but not on open ground.
3. At rest (static world, `MIG_GAIN` < 1) no migrant moves after settling; with a gain above the bound the stability scenario oscillates (documents the V-15 warning).
4. A fully fed population under cold stress that shrinks moves to a milder neighbor (C35).
5. Two flows founding the same empty region in one tick: founders are fully fed the next tick (OI-30; split the cap per destination only if this fails).

---

## Context for agents

- This is the rule set phase 2 balanced; any change to a formula is a change request to the Game Systems Designer, never a quiet edit.
- The throwaway `tool/balance/model.dart` implements the same rules with plain doubles; when results differ, the spec and this engine win.
