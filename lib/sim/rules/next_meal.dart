// The food split of the next tick (T3 to T6) before it happens, for what is
// told of a land beforehand: the new lands and the first counts of PREVIEW-1.

import '../content/defs.dart';
import '../ids.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'ecology.dart';
import 'environment.dart';
import 'rivals.dart';

/// What everyone in a land will get of its [available] food: [here], their
/// [claims] and the split's `gathered` go in the same order.
typedef NextMeal = ({
  EffectiveDials dials,
  double available,
  List<({SpeciesState sp, double size, double prey})> here,
  List<Claimant> claims,
  Split split,
});

/// FOOD-3, PRED-2, DER-8 and COMP-2 in [r] with the populations there as they
/// are and their species' [genomes]; under the dials of [events], if given
/// ([eventsDuring]).
NextMeal nextMeal(RunState s, RegionState r, Map<SpeciesId, Genome> genomes, Balance b, {List<EventInstance>? events}) {
  final d = effectiveDials(s, r, b, events: events);
  final cap = capacity(b, d);
  final available = b.gatherShare * regrow(r.stock < cap ? r.stock : cap, d, b);
  final eaters = [
    for (final sp in s.species)
      if (sp.populationIn(r.id) case final p?)
        (sp: sp, size: p.size, genome: genomes[sp.id]!, unit: unitValues(genomes[sp.id]!, sp.origin, d, b)),
  ];
  final here = <({SpeciesState sp, double size, double prey})>[];
  final claims = <Claimant>[];
  for (final x in eaters) {
    final need = x.size * x.unit.upkeep;
    var prey = 0.0;
    if (x.sp.rival?.predator ?? false) {
      final others = [for (final o in eaters) if (o.sp != x.sp) o];
      prey = predation(x.size, need, [for (final o in others) o.size], [for (final o in others) o.genome], b).preyFood;
    }
    here.add((sp: x.sp, size: x.size, prey: prey));
    claims.add(Claimant(
      claim: gatherClaim(need, private: need * x.unit.privateShare, prey: prey, reach: x.unit.reach),
      weight: x.size * x.unit.weightPerUnit,
      speciesIndex: x.sp.index,
    ));
  }
  return (dials: d, available: available, here: here, claims: claims, split: waterFill(available, claims));
}
