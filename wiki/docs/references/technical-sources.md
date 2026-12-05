# Technical documentation and historical inspirations

**Knowledge status:** Technical references; not game-design approval  
**Consolidated:** 2026-12-05

## Official documentation checked for the implementation plan

Checked on 2026-12-05:

- [Flutter: Guide to app architecture](https://docs.flutter.dev/app-architecture/guide). Supports separating responsibilities and keeping application logic out of views. The independent game simulation proposed in this wiki is an adaptation for this project.
- [Flame: FlameGame](https://docs.flame-engine.org/latest/flame/game.html). Documents the game loop and component model used by the proposed presentation adapter.
- [Flame: GameWidget](https://docs.flame-engine.org/latest/flame/game_widget.html). Documents embedding a game in Flutter and using Flutter overlays.

The Flame routes displayed an older-version banner when read, and their latest-release link led to the documentation root. Verify the API against the actual pinned package version when development starts. No package version or release compatibility is asserted in this wiki.

## Historical inspirations mentioned in A1

The prior assistant discussed Primer, Sebastian Lague's ecosystem simulation, The Bibites, Polyworld, Sugarscape, Avida and Axelrod-style cultural dissemination. This wiki preserves those as a research trail, not independently verified evidence for Evolution Inc.'s rules.

Recovered direct links from the conversation include [Primer's natural-selection video](https://www.youtube.com/watch?v=0ZGbIKd0XrM), [The Bibites](https://www.thebibites.com/), [Sugarscape in NetLogo](https://ccl.netlogo.org/netlogo/models/Sugarscape3WealthDistribution), [NetLogo Cooperation](https://ccl.northwestern.edu/netlogo/models/Cooperation), [digital evolution ecology article](https://www.frontiersin.org/journals/ecology-and-evolution/articles/10.3389/fevo.2021.750779/full) and [cultural dissemination article](https://jasss.soc.surrey.ac.uk/24/4/5.html).

Their availability and the prior assistant's detailed summaries were not re-audited here. Review original material before using it as scientific or implementation evidence. None supplies approved balance values for this game.

## Related pages

- [Flutter and Flame implementation plan](../07-development/implementation-plan.md)
- [Conversation provenance and source map](source-conversation.md)

[Wiki index](../README.md)
