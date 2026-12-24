---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: []
updated: 2026-12-05
---

# Content catalog

## Behavior

The game reads its whole world from `assets/data/*.json` (world, origins, traits, genes, events, rivals, balance) into immutable definitions, and refuses content that breaks a rule.

- **Loading:** `ContentCatalog.load()` parses the seven files into the definition classes of docs/design/02-architecture.md §3.1 (`*Def`), with hand-written `fromJson` (no code generation, docs/design/02-architecture.md §17). Every player-facing text is a `LocalizedText {en, es}` (OI-12).
- **Validation:** `ContentValidator` applies the JSON Schemas' structural rules and the cross-file rules V-01 to V-19 of `docs/design/schemas/README.md`, including the CR-03 private-food bound and the `MIG_GAIN` worst case. It returns a list of errors and warnings with the file, id and rule.
- **Identity:** the catalog exposes `contentVersion` (from `balance.json`) and `contentHash` (FNV-1a 64 of the seven files in fixed order, docs/design/02-architecture.md D9).
- **Invalid content:** the catalog throws `ContentFormatException` (with the JSON path) for a broken shape and the validator lists rule violations; release builds ship only content the content test has passed. Showing the errors in debug builds is the app's job ([[app-shell]]).
- **Replaces** the throwaway checker `tool/balance/check_content.dart` as the real gate (the throwaway stays until phase 7, then is deleted with `tool/balance/` and `tool/spike/`).

## How to test

1. The content test loads `assets/data/` and reports 0 errors and 0 warnings.
2. Each rule V-01..V-19 has a failing fixture in `test/sim/fixtures/content/` that the validator rejects with that rule's id (docs/design/02-architecture.md §15 «Content»).
3. Loading the same files twice gives the same `contentHash`; changing one byte changes it.
4. Every `LocalizedText` has both languages; a missing Spanish text fails V-rules.

---

## Context for agents

- **No balance number lives in code.** Every constant comes from `balance.json` through the catalog; a number in Dart that tunes the game is a bug.
- **Difficulty levers** live in `balance.json` `difficulty` and apply in `Balance.withLevers` and `RivalDef.withLevers`; a new lever is a field of `DifficultyDef`, its line there, and a case in `test/sim/difficulty_test.dart`. V-21 re-runs V-14 and V-15 on each level's effective catalog.
- The validator mirrors `docs/design/schemas/README.md`; when the Game Systems Designer adds or changes a V-rule (a change request), this validator and its fixture change in the same branch.
- Content texts may contain numbers that tuning can change; the list to re-check is in `docs/design/04-balance-report.md` §9 (OI-37).
