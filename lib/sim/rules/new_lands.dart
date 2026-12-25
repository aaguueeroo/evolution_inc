// PREVIEW-1's new lands (CR-30): the empty lands a gene would open to the
// player's species.
//
// It asks what T8 asks before it founds a population, with T8's functions:
// - reach: `destinations` (MIG-3) from every land the species lives in, over
//   the routes open now;
// - life: `newcomerRate` (MIG-2) on the food split of the next tick (T3 to
//   T6). The land is closed while a newcomer wouldn't grow there (MIG-4), and
//   opened if with the gene it would.
// What depends on the home isn't asked, because it passes. A home still small
// sends enough to found (P_FOUND) later. And a land has to beat home by
// MIG_MARGIN (MIG-3), but a full home falls under its rest when the gene's
// upkeep arrives, so even a land just over zero gets life.

import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'ecology.dart';
import 'environment.dart';
import 'rivals.dart';

/// The lands within reach where the species doesn't live and couldn't with the
/// genome [today], under one climate: today's, or the one of [events]
/// ([eventsDuring]) at [epoch]. Built once per climate and shared by every gene.
final class NewLands {
  NewLands(RunState s, this._c, Genome today, {required int epoch, List<EventInstance>? events}) : _origin = s.playerSpecies.origin {
    final player = s.playerSpecies;
    final spores = _origin?.ability is SporesAbility;
    final within = {
      for (final p in player.populations)
        for (final path in destinations(s, p.region.id, spores: spores)) path.region,
    };
    final genomes = {
      for (final sp in s.species)
        if (!sp.isPlayer && sp.populations.isNotEmpty) sp.id: Genome.of(sp, _c, epoch),
    };
    for (final r in s.regions) {
      if (!within.contains(r.id) || player.populationIn(r.id) != null) continue;
      final there = _newcomerAt(s, r, genomes, events);
      if (_growth(there, today) <= 0) _closed.add((region: r.id, there: there));
    }
  }

  final ContentCatalog _c;
  final OriginDef? _origin;

  /// In content order.
  final List<({RegionId region, Destination there})> _closed = [];

  /// The lands [genome] would open.
  List<RegionId> openedBy(Genome genome) => [
        for (final land in _closed)
          if (_growth(land.there, genome) > 0) land.region,
      ];

  /// MIG-2: how fast a newcomer with genome [g] would grow.
  double _growth(Destination there, Genome g) =>
      newcomerRate(g, unitValues(g, _origin, there.dials, _c.balance), there, _c.balance);

  /// What a newcomer would find in [r] next tick, with the rivals there as
  /// they are and their [genomes].
  Destination _newcomerAt(RunState s, RegionState r, Map<SpeciesId, Genome> genomes, List<EventInstance>? events) {
    final b = _c.balance;
    final d = effectiveDials(s, r, b, events: events);
    final cap = capacity(b, d);
    final available = b.gatherShare * regrow(r.stock < cap ? r.stock : cap, d, b);
    final here = [
      for (final sp in s.species)
        if (sp.populationIn(r.id) case final p?)
          (sp: sp, size: p.size, genome: genomes[sp.id]!, unit: unitValues(genomes[sp.id]!, sp.origin, d, b)),
    ];
    final predators = <({double size, double exposures})>[];
    final claims = <Claimant>[];
    for (final x in here) {
      final need = x.size * x.unit.upkeep;
      var preyFood = 0.0;
      if (x.sp.rival?.predator ?? false) {
        final prey = [for (final o in here) if (o.sp != x.sp) o];
        preyFood = predation(x.size, need, [for (final o in prey) o.size], [for (final o in prey) o.genome], b).preyFood;
        predators.add((size: x.size, exposures: sumAscending([for (final o in prey) exposure(o.size, o.genome, b)])));
      }
      claims.add(Claimant(
        claim: gatherClaim(need, private: need * x.unit.privateShare, prey: preyFood, reach: x.unit.reach),
        weight: x.size * x.unit.weightPerUnit,
        speciesIndex: x.sp.index,
      ));
    }
    final split = waterFill(available, claims);
    return Destination(
      dials: d,
      level: split.level,
      spare: split.spare,
      crowding: crowdingRatio(sumAscending(claims.map((c) => c.claim)), available, b),
      losses: perTickLosses(s, r.id, events: events),
      predation: (e1) => predators.fold(0.0, (a, q) => a + newcomerKills(q.size, e1, q.exposures, b)),
    );
  }
}
