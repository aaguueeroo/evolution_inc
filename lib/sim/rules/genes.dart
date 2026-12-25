// GENE-3..7 and PREVIEW-1 as pure functions over run state.

import '../commands.dart';
import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../limits.dart';
import '../math.dart';
import '../run_types.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'environment.dart';
import 'new_lands.dart';
import 'next_meal.dart';
import 'society.dart';

/// The `percent` of the origin's dev_speed ability for [gene], else 100.
int speedPercent(GeneDef gene, OriginDef? origin) {
  final a = origin?.ability;
  final t = gene.trait;
  return a is DevSpeedAbility && t != null && a.traits.contains(t) ? a.percent : 100;
}

/// GENE-5: development time in ticks (integer arithmetic, D10).
int devTicksFor(GeneDef gene, OriginDef? origin) {
  final t = ceilDiv(gene.devTicks * speedPercent(gene, origin), 100);
  return t < 1 ? 1 : t;
}

/// GENE-7: drop time in ticks.
int dropTicksFor(GeneDef gene, OriginDef? origin, Balance b) {
  final t = ceilDiv(gene.devTicks * b.dropPercent * speedPercent(gene, origin), 10000);
  return t < 1 ? 1 : t;
}

bool _dropping(SpeciesState sp, GeneId gene) => sp.progress.any((p) => p.gene == gene && p.drop);

/// GENE-6 `committed`: genes owned (including dropping) plus developing.
int committed(SpeciesState sp) => sp.owned.length + sp.progress.where((p) => p.gene != null && !p.drop).length;

/// GENE-6: the price of [gene] now.
double geneCost(GeneDef gene, SpeciesState sp, Balance b) =>
    b.tierCost[gene.tier - 1] * gene.costFactor * (1 + b.kComplex * committed(sp));

/// GENE-4: the first failing condition among [first]..[last] (1-based), or
/// null when they all hold.
RejectionReason? eligibility(
  GeneDef gene,
  RunState s,
  ContentCatalog c, {
  int first = 1,
  int last = 7,
}) {
  final sp = s.playerSpecies;
  final b = c.balance;
  bool check(int n) => n >= first && n <= last;
  if (check(1) && !s.player.revealed.contains(gene.id)) return RejectionReason.notRevealed;
  if (check(2) && sp.hasOrDevelops(gene.id)) return RejectionReason.alreadyHas;
  if (check(3) && gene.requires.any((p) => !sp.owned.contains(p) || _dropping(sp, p))) return RejectionReason.needsParent;
  if (check(4) && s.stage < gene.stage) return RejectionReason.stageLocked;
  final t = gene.trait;
  if (check(5) && t != null) {
    final level = Genome.of(sp, c, s.tick ~/ b.ticksPerEpoch).level(t);
    final developingSame = sp.progress.where((p) => !p.drop && p.gene != null && c.geneById[p.gene]!.trait == t).length;
    if (level + developingSame >= c.traitById[t]!.maxLevel) return RejectionReason.traitMaxed;
  }
  if (check(6)) {
    final slots = sp.progress.where((p) => !p.drop && p.gene != null && p.source == ProgressSource.bought).length;
    if (slots >= b.devSlots) return RejectionReason.noFreeSlot;
  }
  if (check(7) && s.player.ep < geneCost(gene, sp, b)) return RejectionReason.notEnoughEp;
  return null;
}

/// The first gene the player has, or is developing, that needs [gene].
GeneId? holderOf(GeneId gene, SpeciesState sp, ContentCatalog c) {
  for (final g in c.genes) {
    if (g.requires.contains(gene) && sp.hasOrDevelops(g.id)) return g.id;
  }
  return null;
}

/// GENE-7's target for [trait], or why there is none.
({GeneDef? gene, RejectionReason? reason, String? ref}) dropTarget(TraitId trait, RunState s, ContentCatalog c) {
  final sp = s.playerSpecies;
  GeneDef? target;
  for (final id in sp.owned.reversed) {
    final g = c.geneById[id]!;
    if (g.trait == trait) {
      target = g;
      break;
    }
  }
  if (target == null) return (gene: null, reason: RejectionReason.nothingToDrop, ref: null);
  if (holderOf(target.id, sp, c) case final holder?) {
    return (gene: null, reason: RejectionReason.requiredBy, ref: holder.value);
  }
  final busy = sp.progress.any((p) => p.drop && c.geneById[p.gene]!.trait == trait);
  if (busy) return (gene: null, reason: RejectionReason.alreadyDropping, ref: null);
  return (gene: target, reason: null, ref: null);
}

/// GENE-3: genes whose parents are all owned and that are not yet revealed,
/// in content order.
List<GeneDef> newlyRevealable(RunState s, ContentCatalog c) => [
      for (final g in c.genes)
        if (!s.player.revealed.contains(g.id) && g.requires.isNotEmpty && g.requires.every(s.playerSpecies.owned.contains)) g,
    ];

/// The player's populations a gene would help, leave the same and hurt, and
/// the new lands it would open (CR-30).
typedef GeneCounts = ({
  int helped,
  int unchanged,
  int hurt,
  List<RegionId> helpedRegions,
  List<RegionId> hurtRegions,
  List<RegionId> opens,
});

/// PREVIEW-1 for one gene: its counts and lands [now]; on the climate of the
/// event that is coming, when they differ (CR-13); and what it would do for
/// the society (CR-09).
typedef GeneFit = ({GeneCounts now, ({EventId event, GeneCounts counts})? during, SocietyEffect society});

/// OFFER-1: whether a gene is worth offering now: it helps some population and
/// hurts no more than it helps, or the next stage needs it.
bool isApt(GeneFit f) => f.society.requirement != null || (f.now.helped > 0 && f.now.hurt <= f.now.helped);

/// A population after a tick and the food it got in it, held as they are while
/// a gene changes its need and its reach.
typedef _Fed = ({RegionId region, double size, double gathered, double prey});

/// The player's populations under one set of dials, with their growth rates
/// as the genome is, and the lands closed to them.
typedef _Climate = ({List<({_Fed fed, EffectiveDials dials, double rate})> pops, NewLands lands});

/// PREVIEW-1's baseline with the genome as it is: each player population's
/// growth rate, and the lands closed to the species. Built once per snapshot
/// and shared by every gene.
final class PreviewBase {
  PreviewBase(RunState s, ContentCatalog c)
      : _s = s,
        _c = c,
        _epoch = s.tick ~/ c.balance.ticksPerEpoch,
        _genome = Genome.of(s.playerSpecies, c, s.tick ~/ c.balance.ticksPerEpoch) {
    _society = societyInputs(s, _genome, c.balance);
    _now = _climate(null);
    _coming = [
      for (final e in s.events)
        if (e.phase == EventPhase.warned && movesDials(e.def)) (event: e, climate: _climate(eventsDuring(s, e))),
    ]..sort((a, z) => a.event.startEpoch != z.event.startEpoch ? a.event.startEpoch - z.event.startEpoch : a.event.id - z.event.id);
  }

  final RunState _s;
  final ContentCatalog _c;
  final int _epoch;
  final Genome _genome;
  late final List<SocietyInput> _society;
  late final List<_Fed> _fed = [for (final p in _s.playerSpecies.populations) _afterTick(p)];
  late final _Climate _now;

  /// The warned events that move dials, the nearest first.
  late final List<({EventInstance event, _Climate climate})> _coming;

  _Climate _climate(List<EventInstance>? events) {
    final b = _c.balance;
    final origin = _s.playerSpecies.origin;
    return (
      pops: [
        for (final fed in _fed)
          () {
            final d = effectiveDials(_s, _s.region(fed.region), b, events: events);
            return (fed: fed, dials: d, rate: _rate(_genome, unitValues(_genome, origin, d, b), fed, b));
          }(),
      ],
      lands: NewLands(_s, _c, _genome, events: events),
    );
  }

  /// [p] after its last tick; before its first one, as that one will leave it.
  _Fed _afterTick(Population p) {
    final id = p.region.id;
    if (p.lastLived case final last?) return (region: id, size: p.size, gathered: last.gathered, prey: last.preyFood);
    final genomes = {
      _s.playerSpecies.id: _genome,
      for (final sp in _s.species)
        if (!sp.isPlayer && sp.populationIn(id) != null) sp.id: Genome.of(sp, _c, _epoch),
    };
    final b = _c.balance;
    final meal = nextMeal(_s, _s.region(id), genomes, b);
    final gathered = meal.split.gathered[meal.here.indexWhere((x) => x.sp.isPlayer)];
    final now = (region: id, size: p.size, gathered: gathered, prey: 0.0);
    final rate = _rate(_genome, unitValues(_genome, _s.playerSpecies.origin, meal.dials, b), now, b);
    return (region: id, size: p.size * (1 + rate), gathered: gathered, prey: 0);
  }

  /// What owning [gene] now would do.
  GeneFit of(GeneDef gene) {
    final g1 = Genome.of(_s.playerSpecies, _c, _epoch, extraGene: gene);
    final now = _counts(g1, _now);
    final ready = _s.tick + devTicksFor(gene, _s.origin);
    ({EventId event, GeneCounts counts})? during;
    for (final (:event, :climate) in _coming) {
      // One that changes a dial for good doesn't end.
      final lasts = event.def.durationEpochs == 0 || ready < event.endEpoch * _c.balance.ticksPerEpoch;
      final then = lasts ? _counts(g1, climate) : now;
      if (_differ(then, now)) {
        during = (event: event.def.id, counts: then);
        break;
      }
    }
    return (now: now, during: during, society: _effect(g1, dropped: false));
  }

  static bool _differ(GeneCounts a, GeneCounts z) =>
      (a.helped, a.unchanged, a.hurt, a.opens.length) != (z.helped, z.unchanged, z.hurt, z.opens.length) ||
      !a.opens.every(z.opens.contains);

  /// Each population's growth rate with [g1] against today's genome, on the
  /// food of its last tick; and the lands [g1] opens.
  GeneCounts _counts(Genome g1, _Climate climate) {
    final pops = climate.pops;
    final b = _c.balance;
    final helped = <RegionId>[], hurt = <RegionId>[];
    for (final x in pops) {
      final change = _rate(g1, unitValues(g1, _s.playerSpecies.origin, x.dials, b), x.fed, b) - x.rate;
      if (change > previewEps) helped.add(x.fed.region);
      if (change < -previewEps) hurt.add(x.fed.region);
    }
    return (
      helped: helped.length,
      unchanged: pops.length - helped.length - hurt.length,
      hurt: hurt.length,
      helpedRegions: helped,
      hurtRegions: hurt,
      opens: climate.lands.openedBy(g1),
    );
  }

  /// What dropping [gene] would do to the society.
  SocietyEffect dropping(GeneDef gene) =>
      _effect(Genome.of(_s.playerSpecies, _c, _epoch, without: gene.id), dropped: true);

  SocietyEffect _effect(Genome then, {required bool dropped}) =>
      societyEffect(_s, now: _genome, then: then, inputs: _society, b: _c.balance, dropped: dropped);
}

/// GROW-1..3 per unit for a population with genome [g], holding the size and
/// the gathered and prey food of [p] fixed: a gene changes the need, reach and
/// private food.
double _rate(Genome g, UnitValues v, _Fed p, Balance b) {
  final need = p.size * v.upkeep;
  final fed = need <= 0 ? 1.0 : clampDouble((v.reach * p.gathered + need * v.privateShare + p.prey) / need, 0, 1);
  return b.kBirth * fed * v.fit * g.mod(ModifierKey.births) -
      b.kNatural -
      b.kStress * v.stress * g.mod(ModifierKey.stressDeaths) -
      b.kStarve * (1 - fed) * (1 - b.kCoop * g.level(Traits.cooperation)) * g.mod(ModifierKey.starvation);
}
