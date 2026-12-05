# World and regional environment

**Knowledge status:** CONFIRMED core; PROPOSED representation  
**Consolidated:** 2026-12-05

## Confirmed design

The background represents the world's seed and pre-existing conditions. Colored containers in the environment diagram represent conditions that change much more slowly than temporary resources. These conditions can favor or disadvantage mutations.

The earlier user list names temperature, probability of natural disaster, sea level and resources. The latest simplification emphasizes temperature, ease of movement and resource abundance. Preserve all as design vocabulary, while using the latest list to organize the core model. It does not explicitly remove disasters or sea-level change.

| Characteristic | Confirmed role | Unresolved implementation |
|---|---|---|
| Temperature | Regional condition affecting adaptation | Scale, tolerances and damage model |
| Ease of movement | Environmental influence on mobility | Terrain costs, barriers and traversal rules |
| Resource abundance | Relatively stable regional characteristic | Generation capacity versus available stock |
| Disaster probability | Earlier environmental axis | Event types, probability model and visibility |
| Sea level | Earlier environmental axis | Representation of land, water and connectivity |

Organisms and societies can compete in favorable areas. Favorable conditions may support more organisms, after which demand can exceed available resources.

## Proposed data representation

A world contains regional condition records and separate resource stocks. A region can expose climate, movement conditions, resource-generation conditions and connections to neighboring regions. This is a proposed representation, not a requirement to use a tile grid or continents.

Earlier assistant groupings—resources, habitability and geography—remain useful indexing categories. They do not replace the user's latest axes with a mandatory three-stat simulation.

## Starting-world tension

The user described the same starting scenario for everyone, no initial biodiversity and life introduced by the player. A later seed-based description does not establish randomized starting worlds. Distinguish a seed as a world identifier from a decision to randomize its contents. Whether all runs share one seed, and how subsequent events vary, are open questions.

## Source evidence

[U1](../references/source-conversation.md#u1), [U2](../references/source-conversation.md#u2), [U3](../references/source-conversation.md#u3), [U4](../references/source-conversation.md#u4), [D1](../references/source-conversation.md#d1).

## Related pages

- [Resources and energy](resources.md)
- [Geological change and time scales](geological-time.md)
- [Original diagrams and interpretation guide](../references/diagrams.md)

[Wiki index](../README.md)
