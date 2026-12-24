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

bool _developing(SpeciesState sp, GeneId gene) => sp.progress.any((p) => p.gene == gene && !p.drop);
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
  if (check(2) && (sp.owned.contains(gene.id) || _developing(sp, gene.id))) return RejectionReason.alreadyHas;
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
    if (g.requires.contains(gene) && (sp.owned.contains(g.id) || _developing(sp, g.id))) return g.id;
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

/// PREVIEW-1 for one gene: the player's populations it would help, leave the
/// same and hurt, and what it would do for the society (CR-09).
typedef GeneFit = ({
  int helped,
  int unchanged,
  int hurt,
  List<RegionId> helpedRegions,
  List<RegionId> hurtRegions,
  SocietyEffect society,
});

/// OFFER-1: whether a gene is worth offering now: it helps some population and
/// hurts no more than it helps, or the next stage needs it.
bool isApt(GeneFit f) => f.society.requirement != null || (f.helped > 0 && f.hurt <= f.helped);

/// PREVIEW-1's baseline: each player population's growth rate with the
/// genome as it is. Built once per snapshot and shared by every gene.
final class PreviewBase {
  PreviewBase(RunState s, ContentCatalog c)
      : _s = s,
        _c = c,
        _epoch = s.tick ~/ c.balance.ticksPerEpoch,
        _now = Genome.of(s.playerSpecies, c, s.tick ~/ c.balance.ticksPerEpoch) {
    _society = societyInputs(s, _now, c.balance);
    final b = c.balance;
    final sp = s.playerSpecies;
    final g0 = _now;
    for (final p in sp.populations) {
      final d = effectiveDials(s, s.region(p.region.id), b);
      _pops.add((p: p, dials: d, rate: _rate(g0, unitValues(g0, sp.origin, d, b), p, b)));
    }
  }

  final RunState _s;
  final ContentCatalog _c;
  final int _epoch;
  final Genome _now;
  late final List<SocietyInput> _society;
  final _pops = <({Population p, EffectiveDials dials, double rate})>[];

  /// What owning [gene] now would do to each player population's growth
  /// rate, with last tick's food held fixed.
  GeneFit of(GeneDef gene) {
    final b = _c.balance;
    final sp = _s.playerSpecies;
    final g1 = Genome.of(sp, _c, _epoch, extraGene: gene);
    var unchanged = 0;
    final helped = <RegionId>[], hurt = <RegionId>[];
    for (final x in _pops) {
      final r1 = _rate(g1, unitValues(g1, sp.origin, x.dials, b), x.p, b);
      if (r1 - x.rate > previewEps) {
        helped.add(x.p.region.id);
      } else if (x.rate - r1 > previewEps) {
        hurt.add(x.p.region.id);
      } else {
        unchanged++;
      }
    }
    return (
      helped: helped.length,
      unchanged: unchanged,
      hurt: hurt.length,
      helpedRegions: helped,
      hurtRegions: hurt,
      society: _effect(g1, dropped: false),
    );
  }

  /// What dropping [gene] would do to the society.
  SocietyEffect dropping(GeneDef gene) =>
      _effect(Genome.of(_s.playerSpecies, _c, _epoch, without: gene.id), dropped: true);

  SocietyEffect _effect(Genome then, {required bool dropped}) =>
      societyEffect(_s, now: _now, then: then, inputs: _society, b: _c.balance, dropped: dropped);
}

/// GROW-1..3 per unit for [p] with genome [g], holding last tick's gathered
/// and prey food fixed: a gene changes the need, reach and private food.
double _rate(Genome g, UnitValues v, Population p, Balance b) {
  final last = p.last;
  final need = p.size * v.upkeep;
  final fed = last == null || need <= 0
      ? 1.0
      : clampDouble((v.reach * last.gathered + need * v.privateShare + last.preyFood) / need, 0, 1);
  return b.kBirth * fed * v.fit * g.mod(ModifierKey.births) -
      b.kNatural -
      b.kStress * v.stress * g.mod(ModifierKey.stressDeaths) -
      b.kStarve * (1 - fed) * (1 - b.kCoop * g.level(Traits.cooperation)) * g.mod(ModifierKey.starvation);
}
