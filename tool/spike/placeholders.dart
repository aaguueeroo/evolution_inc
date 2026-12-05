// THROWAWAY SPIKE (phase 1). Not production code; not balance.
//
// Every number in this file is a PLACEHOLDER chosen only to make the three
// dynamics visible in a short trace. None of them is a balance value. The
// production names, units and allowed ranges live in
// docs/design/01-systems-spec.md §3 (constants dictionary); phase 2 sets the
// first real values in assets/data/balance.json.

/// Placeholder constants, named as in the systems spec.
final class Placeholders {
  const Placeholders({
    this.kCap = 100,
    this.kRegrow = 4,
    this.regrowFloor = 0.05,
    this.gatherShare = 0.12,
    this.u0 = 0.1,
    this.kUp = 0.08,
    this.kEff = 0.25,
    this.kT = 0.35,
    this.fitMin = 0.05,
    this.tEffLimit = 3,
    this.kH = 0.25,
    this.kInt = 0.05,
    this.reachMin = 0.25,
    this.kStr = 0.25,
    this.kBirth = 0.05,
    this.kNatural = 0.01,
    this.kStress = 0.01,
    this.kStarve = 0.10,
    this.kMig = 0.3,
    this.kMob = 0.5,
    this.migMaxShare = 0.2,
    this.migMargin = 0.05,
    this.kTransit = 0.15,
    this.pMin = 1,
    this.pFound = 0.5,
    this.pColony = 10,
  });

  /// K_CAP: food capacity per Food level. PLACEHOLDER.
  final double kCap;

  /// K_REGROW: peak regrowth per Food level per tick. PLACEHOLDER.
  final double kRegrow;

  /// REGROW_FLOOR: share of peak regrowth at an empty or full stock. PLACEHOLDER.
  final double regrowFloor;

  /// GATHER_SHARE: most of the standing stock all populations of a region
  /// can gather in one tick. PLACEHOLDER. Must stay below 4 × K_REGROW / K_CAP
  /// or the only equilibrium left sits near an empty stock (spike finding).
  final double gatherShare;

  /// U0: base food need per population unit per tick. PLACEHOLDER.
  final double u0;

  /// K_UP: upkeep added per gene level (same for every trait here). PLACEHOLDER.
  final double kUp;

  /// K_EFF: need reduction per Efficiency level. PLACEHOLDER.
  final double kEff;

  /// K_T: fit lost per level of thermal stress. PLACEHOLDER.
  final double kT;

  /// FIT_MIN: lowest fit. PLACEHOLDER.
  final double fitMin;

  /// T_EFF_LIMIT: |T + G| is clamped to this. PLACEHOLDER.
  final int tEffLimit;

  /// K_H: reach lost per terrain level above Mobility. PLACEHOLDER.
  final double kH;

  /// K_INT: reach gained per Intelligence level. PLACEHOLDER.
  final double kInt;

  /// REACH_MIN: lowest reach. PLACEHOLDER.
  final double reachMin;

  /// K_STR: weight gained per Strength level. PLACEHOLDER.
  final double kStr;

  /// K_BIRTH: births per unit per tick when fed and fit. PLACEHOLDER.
  final double kBirth;

  /// K_NATURAL: natural deaths per unit per tick. PLACEHOLDER.
  final double kNatural;

  /// K_STRESS: deaths per unit per tick per level of thermal stress. PLACEHOLDER.
  final double kStress;

  /// K_STARVE: deaths per unit per tick at zero food. PLACEHOLDER.
  final double kStarve;

  /// K_MIG: share of a population that leaves per tick, per unit of push and
  /// per unit of attractiveness gap. PLACEHOLDER.
  final double kMig;

  /// K_MOB: outflow gained per Mobility level. PLACEHOLDER.
  final double kMob;

  /// MIG_MAX_SHARE: most of a population that can leave in one tick. PLACEHOLDER.
  final double migMaxShare;

  /// MIG_MARGIN: how much better a neighbour must look. PLACEHOLDER.
  final double migMargin;

  /// K_TRANSIT: transit loss per unit of effective route cost. PLACEHOLDER.
  final double kTransit;

  /// P_MIN: a population below this is removed. PLACEHOLDER.
  final double pMin;

  /// P_FOUND: smallest flow that may found a population where the species
  /// is absent. PLACEHOLDER.
  final double pFound;

  /// P_COLONY: a population at or above this counts as settled. PLACEHOLDER.
  final double pColony;
}
