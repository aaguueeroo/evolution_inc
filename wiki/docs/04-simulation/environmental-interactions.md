# Environment, adaptation and natural selection

**Knowledge status:** CONFIRMED causal loop; PROPOSED measurement  
**Consolidated:** 2026-12-05

## Confirmed causal loop

Regional conditions influence how useful a mutation is. A favorable mutation can improve resource acquisition. Acquired resources support survival and reproduction. Descendants can carry the mutation into a larger population, increasing competition. A later change in conditions or available resources can disadvantage that population.

```mermaid
flowchart TD
  E[Regional conditions] --> A[Access and suitability]
  G[Genetic capabilities] --> A
  R[Temporary resource stock] --> A
  A --> S[Survival and reproduction]
  S --> P[Descendant population]
  P --> C[Resource competition]
  C --> R
  P --> I[Interactions and grouping]
  I --> A
```

The diagram summarizes the user's causal model. It introduces no quantitative relationship.

## Proposed measurements

Observe births, deaths and their causes, population change, energy acquired and spent, resource depletion, migration, mutation prevalence and ancestry. Compare outcomes under different environments before describing a mutation as beneficial.

The assistant proposed retrospective reproductive success as a fitness indicator. This remains a candidate metric, not an approved scoring rule or fixed mutation property.

## Proposed qualitative experiments

- Reduce available resources and observe which descendants can persist.
- Change regional temperature and inspect the resulting compatibility effects.
- Change movement difficulty or a regional connection and inspect resource access.
- Increase population under otherwise stable conditions and inspect competition.

Exact directions and magnitudes must come from the approved interaction contract. Mobility, for example, is not guaranteed to be an improvement if its cost exceeds the extra resources it obtains.

## Open questions

Which effects directly change survival, which change access, and which change reproduction? How are tolerances represented? Can organisms change slow conditions, or only resource stocks? Does environment affect mutation generation itself as well as selection? No physical climate or tectonic solver is required by the confirmed design.

## Source evidence

[U1](../references/source-conversation.md#u1), [U2](../references/source-conversation.md#u2), [U3](../references/source-conversation.md#u3), [U4](../references/source-conversation.md#u4), [A1](../references/source-conversation.md#a1).

## Related pages

- [Mutation–environment contract worksheet](../07-development/mutation-environment-matrix.md)
- [World and regional environment](../02-world/environment.md)
- [Genetics, mutation pathways and selection](../03-organisms/genetics-and-mutations.md)

[Wiki index](../README.md)
