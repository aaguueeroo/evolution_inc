# Balance v1 tools (phase 2, throwaway)

Evidence for `docs/design/04-balance-report.md`. Not the engine: phase 5 builds `lib/sim/` from the spec, the production `ContentValidator` and `tool/simulate.dart`. Delete this folder once those exist and phase 7 no longer needs it.

| File | What |
|---|---|
| `check_content.dart` | Validates `assets/data/*.json` against `docs/design/schemas/` (a small JSON Schema 2020-12 interpreter for the keywords those schemas use) and applies V-01..V-19. `dart run tool/balance/check_content.dart [root]` |
| `content.dart` | Typed view of the seven content files |
| `model.dart` | Headless model of the spec's rules, grown out of `tool/spike/ecology.dart`. Core: ENV, FOOD, DER, COMP, GROW, MIG (with spores), GENE, EP, SOC, STAGE. Behind flags: rivals and predation (`--rivals`), free-mutation offers (`--offers`), deck events (`--events`); `--all` for the three |
| `policies.dart` | Random, greedy, competent (builds `tall`, `wide`, `strong`) and idle |
| `scenarios.dart` | Closed-form equilibria, gene effects, competition indices, migration at rest, predation |
| `main.dart` | `batch`, `builds`, `diag`, `risk`, `trace`, `scenarios`; `--seeds N`, `--origin`, `--policy`, `--build`, `--start <region>`, `--set name=value` |

```
dart run tool/balance/main.dart batch --seeds 200 --all --build tall
dart run tool/balance/main.dart builds --seeds 200 --all
dart run tool/balance/main.dart trace --origin air --policy competent --all
```

Known differences from the spec:

- **Policy timing.** In the spec, commands are applied between ticks, so a player acts *before* the next tick's epoch-boundary steps (B1–B9). Here `Policy.decide` runs inside `step()` *after* the boundary steps of the same tick. On a boundary tick the policy therefore already sees that boundary's new warnings and offers and can answer them one tick earlier than a player could: a one-tick head start on warnings and offers (1 tick = 1 s at 1×; negligible against a 60-tick warning, but it flatters reaction speed).
- Offers are answered at once (no time-to-live wait).
- Policies see only warned events (`Model.warned`).
- Plain `double` arithmetic and iteration in storage order: no relabel fairness or bit-exact determinism.
- The start region is chosen by a heuristic (`--start` overrides it).

See the balance report §2.
