// SOC-1..5 and STAGE-1..3 guards as pure functions over run state.

import 'dart:math' show sqrt;

import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../run_types.dart';
import '../state/run_state.dart';
import 'derive.dart';

/// SOC-1: the society's prerequisites, on owned levels.
bool societyPrerequisites(Genome g, Balance b) =>
    g.level(Traits.intelligence) >= b.socInt &&
    g.level(Traits.cooperation) >= b.socCoop &&
    g.level(Traits.communication) >= b.socComm;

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

/// SOC-4.
bool civilizationCondition(SocietyState society, Balance b) => society.knowledge >= b.kCiv && society.cohesion >= b.cMin;

/// STAGE-1.
bool complexLifeCondition(RunState s, Balance b) =>
    s.playerSpecies.total >= b.pComplex && settledRegions(s) >= b.complexRegions;
