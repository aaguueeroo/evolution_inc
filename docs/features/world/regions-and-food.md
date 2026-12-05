---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[sim-core]]"]
updated: 2026-12-05
---

# Regions, climate and food

## Behavior

The world's seven regions, their three dials, the climate that moves them, and the food that grows back.

- **Dials** (ENV, docs/design/01-systems-spec.md §5.1): Temperature −2..+2, Terrain 0..3, Food 1..5 per region, from `world.json`. Effective temperature adds the global climate `G` and clamps to ±`T_EFF_LIMIT` (3), so the Long Winter reaches Glacial (−3) and the Warm Pulse Infernal (+3).
- **Local climate shift** (ENV-2): every `SHIFT_EVERY_EPOCHS`, one region's Temperature or Food moves one step (at most one from normal, pulled back with `SHIFT_RETURN`), drawn from the `climate` stream.
- **Food** (FOOD, docs/design/01-systems-spec.md §5.2): capacity `K_CAP × Food`, logistic regrowth with `REGROW_FLOOR`, consumption by the competition step; the books balance every tick.
- **Outputs:** `ConditionsChanged` events with the cause (shift, global climate, event); `RegionView.dials` with base and effective values and the causes of any offset; stock, capacity and regrowth in the snapshot.
- Living things change only the food stock, never the dials (plan §3.4).

## How to test

1. «Conservation»: food books per region balance every tick.
2. Regrowth follows FOOD-3, and a region whose Food dial drops spoils its extra stock. (The equilibrium share x* only appears where populations are food-limited, so its test belongs to [[growth-and-migration]].)
3. Global climate −1 and +1 move every region's effective temperature, clamped at ±3; Pale Crown reaches −3 in the Long Winter.
4. Local shifts are deterministic for a seed and never move a dial more than one step from normal.

---

## Context for agents

- Map positions (`layout`) are display only (CR-05); no rule may read them.
- The dial names shown to players (Glacial…Infernal, Open…Extreme) are UI copy, not content (`docs/design/07-ui-copy.md` §6).
