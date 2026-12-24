// GENE-1, GENE-9 and DER-1..9: what a species' genes mean in a region.
// Pure functions shared by the tick, the snapshot and gene previews.

import 'dart:math' show max;

import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../state/run_state.dart';
import 'environment.dart';

/// Levels and modifier products of one species at one moment.
final class Genome {
  Genome._(this.levels, this.modifiers, this.upkeepSum);

  /// GENE-1 levels, GENE-9 modifier products and DER-1's `U(x)` for [sp] at
  /// [epoch]. [extraGene] adds a gene as if owned and
  /// [without] leaves one out (previews, PREVIEW-1);
  /// [extraLevel] adds one level of a trait (the rival AI's look-ahead, RIV-3).
  factory Genome.of(SpeciesState sp, ContentCatalog c, int epoch, {GeneDef? extraGene, GeneId? without, TraitId? extraLevel}) {
    final owned = [
      for (final g in sp.owned)
        if (g != without) c.geneById[g]!,
      ?extraGene,
    ];
    final levels = <TraitId, int>{};
    for (final t in c.traits) {
      var l = (sp.baseLevels[t.id] ?? 0) + (t.id == extraLevel ? 1 : 0);
      for (final g in owned) {
        if (g.trait == t.id) l++;
      }
      levels[t.id] = clampInt(l, 0, t.maxLevel);
    }
    final mods = <ModifierKey, double>{};
    for (final g in owned) {
      for (final m in g.modifiers) {
        mods[m.key] = (mods[m.key] ?? 1) * m.factor;
      }
    }
    for (final m in sp.modifiers) {
      if (epoch < m.untilEpoch) mods[m.key] = (mods[m.key] ?? 1) * m.factor;
    }
    // DIFF-2: the level's factors on the player's species, never on a rival.
    if (sp.isPlayer) {
      for (final m in c.balance.playerModifiers.entries) {
        mods[m.key] = (mods[m.key] ?? 1) * m.value;
      }
    }
    // DER-1: U(x). Terms are summed in ascending order (§7.2 #3).
    final terms = <double>[
      for (final t in c.traits) t.upkeepPerLevel * levels[t.id]!,
      for (final g in owned)
        if (g.trait == null) g.upkeep ?? 0,
      for (final g in owned)
        if (sp.surcharges[g.id] case final f?) f * _baseUpkeep(g, c),
    ];
    return Genome._(levels, mods, sumAscending(terms));
  }

  final Map<TraitId, int> levels;
  final Map<ModifierKey, double> modifiers;
  final double upkeepSum;

  int level(TraitId t) => levels[t] ?? 0;

  double mod(ModifierKey k) => modifiers[k] ?? 1;
}

double _baseUpkeep(GeneDef g, ContentCatalog c) {
  final t = g.trait;
  return t == null ? (g.upkeep ?? 0) : c.traitById[t]!.upkeepPerLevel;
}

/// DER-1..7 and DER-9 for one unit of a species in a region.
final class UnitValues {
  const UnitValues({
    required this.sHeat,
    required this.sCold,
    required this.fit,
    required this.reach,
    required this.upkeep,
    required this.weightPerUnit,
    required this.privateShare,
    required this.harshness,
  });

  final int sHeat;
  final int sCold;
  final double fit;
  final double reach;

  /// `u`, food per pop per tick.
  final double upkeep;

  /// `φ · (1 + K_STR · L(strength))`: DER-5 for one unit.
  final double weightPerUnit;

  /// Share of need covered by private food here (DER-7), 0 if none.
  final double privateShare;
  final int harshness;

  int get stress => sHeat + sCold;

  /// Hard but survivable: what natural selection pays for (EP-1, PICK-2).
  bool moderatelyHarsh(Balance b) => harshness > 0 && harshness <= b.harshMax;
}

UnitValues unitValues(Genome g, OriginDef? origin, EffectiveDials d, Balance b) {
  final sHeat = max(0, d.temperature - g.level(Traits.heatResistance));
  final sCold = max(0, -d.temperature - g.level(Traits.coldResistance));
  final s = sHeat + sCold;
  final fit = clampDouble(1 - b.kT * s, b.fitMin, 1);
  final over = max(0, d.terrain - g.level(Traits.mobility));
  final reach = clampDouble(1 - b.kH * over + b.kInt * g.level(Traits.intelligence), b.reachMin, 1);
  final u = b.u0 * (1 + g.upkeepSum) * g.mod(ModifierKey.upkeep) / (1 + b.kEff * g.level(Traits.efficiency));
  final ability = origin?.ability;
  final priv = ability is PrivateFoodAbility && d.of(ability.dial) >= ability.min ? ability.shareOfNeed : 0.0;
  return UnitValues(
    sHeat: sHeat,
    sCold: sCold,
    fit: fit,
    reach: reach,
    upkeep: u,
    weightPerUnit: fit * (1 + b.kStr * g.level(Traits.strength)),
    privateShare: priv,
    harshness: s + over,
  );
}

/// GROW-4: the normal fed level σ* of a population with these values.
double sigmaStar(Genome g, UnitValues v, Balance b) {
  final starve = b.kStarve * (1 - b.kCoop * g.level(Traits.cooperation)) * g.mod(ModifierKey.starvation);
  return (b.kNatural + b.kStress * v.stress * g.mod(ModifierKey.stressDeaths) + starve) /
      (b.kBirth * v.fit * g.mod(ModifierKey.births) + starve);
}
