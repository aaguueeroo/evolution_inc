# Simulation rules, autonomy and time

**Knowledge status:** CONFIRMED boundaries; PROPOSED execution model  
**Consolidated:** 2026-12-05

## Confirmed boundaries

The simulation consists of environmental characteristics and organisms interacting with the environment and one another. Nature evolves autonomously. The game controls climate, geographic changes and other organisms; the player controls genetic interventions and introduces initial life. Environmental editing by the player is excluded for now.

Resources are consumed; competition and population growth change their availability. Organisms reproduce and die naturally. Some mutations can arise through the game rather than deliberate intervention. Society-level interactions also belong to the concept.

## Proposed update sequence

1. Apply scheduled environmental changes and update supplies.
2. Derive accessible conditions and resources for populations or organisms.
3. Resolve movement and resource competition using an explicit allocation rule.
4. Account for intake, expenditure and the chosen survival state.
5. Resolve reproduction, inherited development, variation and death.
6. Update lineage, species and social records under approved recognition rules.
7. Publish observable changes, milestones and explanations.

This order is a recommendation, not an approved equation set. Synchronous versus sequential resolution matters: processing an organism first must not silently give it a systematic advantage.

## Proposed granularity

Begin with a small, inspectable simulation. Profile before choosing full individual simulation or genetic cohorts. The earlier assistant proposed individual targets plus region-specific cohorts to handle geological scale. If cohorts are used, they must preserve ancestry, age or mortality behavior, genetic distinctions and the meaning of a player intervention.

Visual markers do not have to equal the number of simulated organisms. No population capacity or performance target has been agreed.

## Randomness and explanation

The user permits game-driven variation, but exact randomness ownership is open. Proposed engineering practice is a controlled random stream and a command/event log. A world seed alone does not guarantee identical runs: rules, initial state, random state, step order and player actions also matter.

The simulation should expose enough evidence to explain why an intervention spread or failed. Avoid silently substituting an unexplained random success percentage for interactions that are meant to be simulated.

## Source evidence

[U1](../references/source-conversation.md#u1), [U2](../references/source-conversation.md#u2), [U3](../references/source-conversation.md#u3), [U4](../references/source-conversation.md#u4), [A2](../references/source-conversation.md#a2).

## Related pages

- [Geological change and time scales](../02-world/geological-time.md)
- [Interactions between organisms](organism-interactions.md)
- [Flutter and Flame implementation plan](../07-development/implementation-plan.md)

[Wiki index](../README.md)
