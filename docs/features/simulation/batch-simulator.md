---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[save-format]]"]
updated: 2026-12-25
---

# Batch simulator

## Behavior

A command-line tool that plays thousands of runs headless with scripted players, to measure balance on the real engine.

- `dart run tool/simulate.dart --seeds N [--origin o] [--policy p] [--build b]` (docs/design/02-architecture.md §18): seeds × origins × policies, in parallel isolates, using `lib/sim/sim.dart`, and the app's gene advice for the player who follows it.
- **Policies:** random, greedy and competent (tall, strong, wide builds), as described in `docs/design/04-balance-report.md` §2.3; each with its own random stream, separate from the world's.
- **Pacing report:** `dart run tool/pacing.dart` with the same options, `--data dir` (another content folder), `--set file.path.to.key=json` (try a value without editing the file; repeatable) and `--timeline no`. Per epoch and policy: EP in and unspent, genes affordable and with a reason, buys and drops, population, deaths by cause, offers and how many tempt, events, stage arrivals. Adds three first-time players: `reader` trusts the previews and the stage checklist; `guided` is also told what each gene does for the society (`docs/design/04d-pacing-audit.md`); `advised` develops the first of the good picks of the Genes screen ([[gene-trees-ui]]).
- **Report** (markdown and CSV): stage reached and tier rates, epochs survived, peak, EP income against gene costs over the era (E3), Civilization rate per policy and origin (E5, E6), distinct winning builds (E7), the explainability check (E8), extinction risk.
- **Replaces** the throwaway `tool/balance/` model for phase 7, which compares both once and then deletes `tool/balance/` and `tool/spike/`.

## How to test

1. The same command line twice prints the same report.
2. The report covers E3, E5, E6, E7 and E8.
3. A 200-seed full batch finishes in reasonable time on a laptop (benchmark: a headless era < 1 s).

---

## Context for agents

- Pickups are collected from a random stream of their own (`#pickups`), so `--collect` and `--collect-late` never change what a policy buys at random. An option that doesn't change the player must stay out of `Job.key`, which seeds the streams.
- `--collect-late` plays like the accessibility setting: same EP, a few seconds later.
- `--difficulty` adds the level to the report's header, the CSV and `Job.key` only when it isn't Gentle, so Gentle's reports stay comparable with older ones. Changing a base constant instead of a lever moves Gentle too.
- `advised` calls `bestPicks` (`lib/app/gene_advice.dart`) itself: a copy of the rule would prove nothing. What `tool/batch/` imports from `lib/app/` must stay free of Flutter, or `dart run` fails.
- Phase 7 tunes data only with this tool; a rule change it suggests is a change request.
