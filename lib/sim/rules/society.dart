// SOC-1..5 and STAGE-1..3 guards as pure functions over run state.

import 'dart:math' show sqrt;

import '../content/defs.dart';
import '../ids.dart';
import '../limits.dart';
import '../math.dart';
import '../run_types.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'environment.dart';

/// SOC-1: the traits a society needs, and their levels.
List<(TraitId, int)> societyNeeds(Balance b) => [
      (Traits.intelligence, b.socInt),
      (Traits.cooperation, b.socCoop),
      (Traits.communication, b.socComm),
    ];

/// SOC-1: the society's prerequisites, on owned levels.
bool societyPrerequisites(Genome g, Balance b) => societyNeeds(b).every((n) => g.level(n.$1) >= n.$2);

/// SOC-5: the state a society has with these values (never `civilized`,
/// which only STAGE-3 sets).
SocietyStatus societyStatus({required bool prerequisites, required double cohesion, required Balance b}) {
  if (!prerequisites) return SocietyStatus.dormant;
  return cohesion >= b.cMin ? SocietyStatus.active : SocietyStatus.unstable;
}

/// GROW-4: `σref = min(1, σ*)`.
double fedReference(double sigmaStar) => sigmaStar < 1 ? sigmaStar : 1.0;

/// Settled player regions (SOC-2 spread, STAGE-1).
int settledRegions(RunState s) => s.playerSpecies.populations.where((p) => p.settled).length;

/// SOC-2's terms, each a signed contribution to the cohesion target.
final class CohesionTerms {
  const CohesionTerms({
    required this.base,
    required this.cooperation,
    required this.communication,
    required this.hunger,
    required this.spread,
    required this.settled,
  });

  final double base;
  final double cooperation;
  final double communication;

  /// `−K_COH_HUNGER · hunger` (≤ 0).
  final double hunger;

  /// `−K_COH_SPREAD · spread` (≤ 0).
  final double spread;

  /// Settled player regions behind [spread].
  final int settled;

  double get sum => sumAscending([base, cooperation, communication, hunger, spread]);

  /// `C*`.
  double get target => clampDouble(sum, 0, 1);
}

/// One player population as SOC-2 reads it: start-of-tick size, this tick's
/// fed ratio σ and its reference σref (GROW-4).
typedef SocietyInput = ({double size, double fed, double fedRef});

/// The player's populations as SOC-2 read them last tick, with today's
/// [genome]'s normal fed levels.
List<SocietyInput> societyInputs(RunState s, Genome genome, Balance b) => [
      for (final p in s.playerSpecies.populations)
        if (p.last case final last? when last.sizeLastTick > 0)
          (
            size: last.sizeLastTick,
            fed: last.fed,
            fedRef: fedReference(sigmaStar(genome, unitValues(genome, s.origin, effectiveDials(s, s.region(p.region.id), b), b), b)),
          ),
    ];

/// SOC-2: the cohesion terms for [pops].
CohesionTerms cohesionTerms(List<SocietyInput> pops, Genome g, int settled, Balance b) {
  final total = sumAscending(pops.map((p) => p.size));
  final hunger = total <= 0
      ? 0.0
      : sumAscending([for (final p in pops) p.size * (p.fedRef - p.fed).clamp(0, double.infinity) / p.fedRef]) / total;
  final m = g.mod(ModifierKey.cohesion);
  return CohesionTerms(
    base: b.cBase,
    cooperation: b.kCohCoop * g.level(Traits.cooperation) * m,
    communication: b.kCohComm * g.level(Traits.communication) * m,
    hunger: -b.kCohHunger * hunger,
    spread: -b.kCohSpread * (settled - b.spreadFree).clamp(0, 1 << 30),
    settled: settled,
  );
}

/// SOC-3: knowledge gained this tick while it can grow.
double knowledgeGain(double total, Genome g, Balance b) =>
    b.kKnow * sqrt(total) * g.level(Traits.intelligence) * (1 + g.level(Traits.communication)) * g.mod(ModifierKey.knowledge);

/// PREVIEW-1's facts for the society (CR-09): what owning [then] instead of
/// [now] would do to it, by SOC-1..3. [inputs] and the settled regions stay
/// as they are, so hunger and spread count the same on both sides: only what
/// the genes do for the society tells them apart. [dropped]: [then] is [now]
/// without a gene.
SocietyEffect societyEffect(
  RunState s, {
  required Genome now,
  required Genome then,
  required List<SocietyInput> inputs,
  required Balance b,
  required bool dropped,
}) {
  if (s.stage == Stage.cells || s.stage == Stage.civilization) return SocietyEffect.none;
  final society = s.society;
  final settled = settledRegions(s);
  double target(Genome g) => cohesionTerms(inputs, g, settled, b).target;
  final cohesion = society?.cohesion ?? b.cStart;
  final target0 = target(now), target1 = target(then);

  // Whether knowledge grows, or is about to by itself; and with [then]. A
  // society already on its way below C_MIN isn't stopped by the gene.
  final grows0 = society != null && societyPrerequisites(now, b) && (cohesion >= b.cMin || target0 >= b.cMin);
  final grows1 =
      societyPrerequisites(then, b) && (target1 >= b.cMin || (grows0 && target0 < b.cMin && cohesion >= b.cMin));
  final starts = grows1 && !grows0;
  // The last trait a society needs, of a species that wouldn't hold together.
  final lacksCohesion = !grows1 && societyPrerequisites(then, b) && !societyPrerequisites(now, b);
  // K_KNOW and the population cancel out.
  final knowledge = !grows0 ? 0.0 : (grows1 ? knowledgeGain(1, then, b) / knowledgeGain(1, now, b) - 1 : -1.0);

  final change = target1 - target0;
  final trend = society == null || change.abs() <= previewEps ? 0 : (change > 0 ? 1 : -1);

  // Nearer to the next stage, or for a dropped gene, further from it.
  final way = dropped ? -1 : 1;
  final trait = societyNeeds(b).where((n) {
    final (had, has) = (now.level(n.$1), then.level(n.$1));
    return dropped ? has < had && has < n.$2 : has > had && had < n.$2;
  }).firstOrNull?.$1;
  final StageCheckKind? requirement;
  if (trait != null) {
    requirement = StageCheckKind.trait;
  } else if (society != null && (starts || knowledge * way > 0)) {
    requirement = StageCheckKind.knowledge;
  } else if (trend * way > 0 && (cohesion < b.cMin || target0 < b.cMin)) {
    requirement = StageCheckKind.cohesion;
  } else {
    requirement = null;
  }
  return SocietyEffect(
    requirement: requirement,
    trait: trait,
    knowledge: knowledge,
    startsKnowledge: starts,
    lacksCohesion: lacksCohesion,
    cohesion: trend,
  );
}

/// Ticks until knowledge is full if it goes on growing by [perTick]; null
/// while it doesn't grow.
int? ticksToCivilization(double knowledge, double perTick, Balance b) =>
    perTick <= 0 ? null : ((b.kCiv - knowledge) / perTick).ceil();

/// SOC-4.
bool civilizationCondition(SocietyState society, Balance b) => society.knowledge >= b.kCiv && society.cohesion >= b.cMin;

/// STAGE-1.
bool complexLifeCondition(RunState s, Balance b) =>
    s.playerSpecies.total >= b.pComplex && settledRegions(s) >= b.complexRegions;
