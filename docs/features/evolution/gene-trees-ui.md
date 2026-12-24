---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]", "[[genes-and-trees]]"]
updated: 2026-12-06
---

# Genes, gene sheet and species sheet

## Behavior

Choosing genes.

- **Genes** (`docs/design/05-ux-ui-spec.md` §5.6): full-height sheet with EP, development slots and «Your species»; Survival, Body and Mind tabs; each tree a three-column grid of 108 × 88 nodes in every display state, with connectors and cross-tree chips; legend.
- **Gene sheet** (`docs/design/05-ux-ui-spec.md` §5.7): tree and tier, name, flavor, effects generated from data (OI-31), fit preview (CR-04), the event line when an event is warned, good when / bad when, the Permanent line for combination genes (OI-32), development time in epochs; Develop (`BuyGene`) or a disabled button whose label is the reason; Drop (`DropGene`) with confirmation.
- **Species sheet** (`docs/design/05-ux-ui-spec.md` §5.8): origin and ability, trait levels, upkeep, EP income breakdown, genes developing.
- Genes badge on the dock: new affordable genes since last opened.

## Copy

`docs/design/07-ui-copy.md` §8 (genes, gene sheet, blocked reasons, effects, drop dialog), §9 (species sheet).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.6, §6.7; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.6–§5.8; components `GeneNode`, `TreeConnector`, `EffectList`, `FitPreview`, `AppSheet` (`docs/design/06-design-system.md` §8).

## Screens

iOS, Spanish phone, a Water run at epoch 16 with no genes yet. The gene sheet shot predates the fix that limits the event line to world-wide warnings.

| Genes, Mind tree | Gene sheet |
|---|---|
| ![](gene-trees-ui-screens/genes-mind-es.png) | ![](gene-trees-ui-screens/gene-sheet-es.png) |

## How to test

1. Every node display state of `docs/design/05-ux-ui-spec.md` §5.6 appears with its look and status (debug seed with offers).
2. Develop works while paused and starts the ring at once; Drop asks first; a pinned gene shows no Drop.
3. Disabled Develop labels match the snapshot's `blockedBy`.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Effects and the Permanent line are built from `genes.json` and `traits.json`, never typed into ARB.
