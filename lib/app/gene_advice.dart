// What each gene would do now, in one mark, and which genes are a good pick
// (spec gene-trees-ui, 08 §6.6). Decided here once, from the same preview the
// Genes screen shows: the cards, the list, the tabs and the pane only show it.

import 'dart:math' as math;

import '../sim/sim.dart';
import 'decline_advice.dart';
import 'decline_watch.dart';

/// The one thing a card says of its gene; the first that is true.
enum GeneMarkKind {
  /// It brings the next stage closer.
  stage,

  /// It helps some population now, and no fewer than it hurts.
  helps,

  /// It will help some population in the event that is coming, and no fewer
  /// than it hurts then.
  soon,

  /// It opens regions.
  opens,

  /// It hurts some population now.
  hurts,

  /// None of them.
  same,
}

final class GeneMark {
  const GeneMark(this.kind, {this.count = 0, this.alsoHurts = 0, this.alsoHelps = 0, this.regions = const [], this.event});

  final GeneMarkKind kind;

  /// How many populations, or [regions], it is about.
  final int count;

  /// The price, which is never hidden: how many populations it hurts besides,
  /// now or, for [GeneMarkKind.soon], in its event, so that both numbers are
  /// of the same moment. 0 for [GeneMarkKind.hurts], which says them itself.
  final int alsoHurts;

  /// For [GeneMarkKind.hurts].
  final int alsoHelps;

  /// For [GeneMarkKind.opens].
  final List<RegionId> regions;

  /// For [GeneMarkKind.soon].
  final EventId? event;
}

/// What [g] would do now; null for one the player couldn't get yet.
GeneMark? geneMark(GeneView g, Snapshot s) {
  final p = g.preview;
  if (p == null || !withinReach(g)) return null;
  if (_bringsStage(g, s)) return GeneMark(GeneMarkKind.stage, alsoHurts: p.hurt);
  if (helpsMost(p)) return GeneMark(GeneMarkKind.helps, count: p.helped, alsoHurts: p.hurt);
  if (p.during case (:final event, :final preview) when helpsMost(preview)) {
    return GeneMark(GeneMarkKind.soon, count: preview.helped, event: event, alsoHurts: preview.hurt);
  }
  if (p.opens.isNotEmpty) return GeneMark(GeneMarkKind.opens, count: p.opens.length, regions: p.opens, alsoHurts: p.hurt);
  return p.hurt > 0 ? GeneMark(GeneMarkKind.hurts, count: p.hurt, alsoHelps: p.helped) : const GeneMark(GeneMarkKind.same);
}

/// The next stage asks for it, and it would come before the stage does without
/// it, and before the era ends.
bool _bringsStage(GeneView g, Snapshot s) {
  final without = s.society?.knowledgeTicksLeft;
  return g.society.requirement != null && readyInEra(g, s) && (without == null || g.devTicks! < without);
}

/// The event that is coming raises the number of populations it helps, and it
/// helps no fewer than it hurts then: a gene that is worse than nothing in the
/// event it is for is no way to get ready for it.
bool _readies(GeneView g) => _ahead(g).helped > g.preview!.helped && helpsMost(_ahead(g));

/// For a gene that helps more populations in the event that is coming than
/// now: whether it would be ready [before] the event starts, counting the EP
/// and the free slot it still waits for. Null for the others.
({EventId event, bool before})? readyForEvent(GeneView g, Snapshot s) {
  final event = g.preview?.during?.event;
  if (event == null || !withinReach(g) || _ahead(g).helped <= g.preview!.helped) return null;
  final starts = [
    for (final e in s.events)
      if (e.event == event && e.phase == EventPhase.warned) e.startEpoch * s.ticksPerEpoch,
  ];
  if (starts.isEmpty) return null;
  return (event: event, before: s.tick + _ticksToStart(g, s) + g.devTicks! <= starts.reduce(math.min));
}

/// The gene that answers [event], which is coming: of those that help more
/// populations in it than now, the one that helps most once those it hurts are
/// taken away. Null when none does.
GeneView? geneForEvent(EventId event, Snapshot s) {
  final found = s.genes.where((g) => readyForEvent(g, s)?.event == event).toList()
    ..sort((a, b) => _compare(_within(_Reason.event, a, b, const [])));
  return found.firstOrNull;
}

/// The next gene of [trait], found and not developed; null when there is none.
GeneView? nextGeneOf(TraitId trait, Snapshot s, ContentCatalog content) =>
    s.genes.where((g) => g.display == GeneDisplay.revealed && content.geneById[g.id]!.trait == trait).firstOrNull;

/// In how many ticks there will be EP and a free slot for [g].
double _ticksToStart(GeneView g, Snapshot s) {
  final short = math.max(0.0, g.cost! - s.ep), income = s.epIncome.perTick;
  final slot = g.blockedBy != RejectionReason.noFreeSlot
      ? 0
      : [
          for (final d in s.species.first.developing)
            if (!d.drop && d.source == ProgressSource.bought) d.ticksLeft,
        ].reduce(math.min);
  return math.max(slot.toDouble(), short == 0 ? 0 : (income > 0 ? (short / income).ceilToDouble() : double.infinity));
}

/// What a good pick is good for, in the order of the list.
enum PickKind {
  /// It can be developed now, and pays now.
  now,

  /// It pays in the event that is coming, not before.
  event,

  /// It would pay now, and lacks EP.
  saving,
}

typedef GenePick = ({GeneView gene, PickKind kind});

extension GenePicks on List<GenePick> {
  /// [gene] as a pick; null when it isn't one.
  GenePick? of(GeneId gene) => where((p) => p.gene.id == gene).firstOrNull;
}

/// Why a gene is a good pick, the most important first.
enum _Reason { collapse, stage, helps, opens, event }

typedef _Candidate = ({GeneView gene, _Reason reason, int place});

const _most = 3, _mostPerReason = 2;

/// The genes worth having most: three at most, so that they are read at a
/// glance, and two for the same reason, so that aiming for the next stage
/// never hides what keeps the species alive. Those that can be developed now
/// go first: a player who saves for the first of the list, however important,
/// lets the species shrink meanwhile. If none of them readies the species for
/// the event that is coming, the last place is for the gene that does it best:
/// it saves people, but whoever always puts it before the next stage reaches
/// Civilization less often. [decline]: while the species collapses.
List<GenePick> bestPicks(Snapshot s, ContentCatalog content, {Decline? decline}) {
  final against = decline == null ? const <GeneId>[] : [for (final g in genesAgainst(decline.cause, s, content)) g.id];
  final found = <_Candidate>[
    for (final (place, gene) in s.genes.indexed)
      if (_startable(gene) && readyInEra(gene, s))
        if (_reason(gene, s, against, collapses: decline != null) case final reason?) (gene: gene, reason: reason, place: place),
  ];
  int rank(_Candidate a, _Candidate b) => _compare([
        (a.reason.index, b.reason.index),
        ..._within(a.reason, a.gene, b.gene, against),
        (_wait(a.gene), _wait(b.gene)),
        (a.gene.cost!, b.gene.cost!),
        (a.place, b.place),
      ]);
  final best = <_Candidate>[], taken = <_Reason, int>{};
  for (final c in found..sort(rank)) {
    if (best.length == _most || (taken[c.reason] ?? 0) == _mostPerReason) continue;
    best.add(c);
    taken.update(c.reason, (n) => n + 1, ifAbsent: () => 1);
  }
  final readying = [
    for (final c in found)
      if (_readies(c.gene)) (gene: c.gene, reason: _Reason.event, place: c.place),
  ]..sort(rank);
  final ready = best.any((c) => _readies(c.gene)) ? null : readying.firstOrNull;
  if (ready != null && best.length == _most) best.removeLast();
  return [
    for (final kind in PickKind.values)
      for (final c in best)
        if (_kind(c) == kind) (gene: c.gene, kind: kind),
    if (ready != null) (gene: ready.gene, kind: PickKind.event),
  ];
}

PickKind _kind(_Candidate c) => !c.gene.affordable
    ? PickKind.saving
    : (c.reason == _Reason.helps && !helpsMost(c.gene.preview!) ? PickKind.event : PickKind.now);

/// Why there is no good pick; the first that is true.
enum NoPick {
  /// None would be ready before the era ends.
  eraEnds,

  /// The species collapses, and none helps with that.
  collapse,

  /// The species is a civilization, and none helps it today.
  civilization,

  /// Each would hurt more than it gives, and the next stage opens stronger
  /// ones.
  cells,

  /// Each would hurt more than it gives.
  costs,
}

/// Why [bestPicks] has none; null when the player couldn't start one anyway.
NoPick? noPick(Snapshot s, {Decline? decline}) {
  final found = s.genes.where(_startable);
  if (found.isEmpty) return null;
  if (!found.any((g) => readyInEra(g, s))) return NoPick.eraEnds;
  if (decline != null) return NoPick.collapse;
  return switch (s.stage) {
    Stage.civilization => NoPick.civilization,
    Stage.cells => NoPick.cells,
    _ => NoPick.costs,
  };
}

/// It waits for nothing, or only for EP.
bool _startable(GeneView g) => withinReach(g) && g.blockedBy != RejectionReason.noFreeSlot;

/// 0: it can be developed now. 1: it lacks EP.
int _wait(GeneView g) => g.affordable ? 0 : 1;

_Reason? _reason(GeneView g, Snapshot s, List<GeneId> against, {required bool collapses}) {
  if (against.contains(g.id)) return _Reason.collapse;
  if (!collapses && _bringsStage(g, s)) return _Reason.stage;
  final p = _ahead(g);
  if (helpsMost(p)) return _Reason.helps;
  // From a society on, spreading costs cohesion.
  final opens = _lasting(g).length;
  return s.stage.index < Stage.society.index && opens > 0 && opens >= p.hurt ? _Reason.opens : null;
}

/// Whom it helps and hurts, for a pick: in the event that is coming, if that
/// changes things.
GenePreview _ahead(GeneView g) => g.preview!.during?.preview ?? g.preview!;

/// The regions it opens now and the event that is coming won't close again.
Iterable<RegionId> _lasting(GeneView g) => g.preview!.opens.where(_ahead(g).opens.contains);

/// What tells two genes of the same [reason] apart, lowest first.
List<(num, num)> _within(_Reason reason, GeneView a, GeneView b, List<GeneId> against) {
  final p = _ahead(a), q = _ahead(b);
  int trait(GeneView g) => g.society.requirement == StageCheckKind.trait ? 0 : 1;
  return switch (reason) {
    _Reason.collapse => [(against.indexOf(a.id), against.indexOf(b.id))],
    _Reason.stage => [(trait(a), trait(b)), (a.preview!.hurt, b.preview!.hurt)],
    _Reason.helps || _Reason.event => [(p.hurt - p.helped, q.hurt - q.helped)],
    _Reason.opens => [(-_lasting(a).length, -_lasting(b).length), (p.hurt, q.hurt)],
  };
}

int _compare(List<(num, num)> keys) => keys.map((k) => k.$1.compareTo(k.$2)).firstWhere((c) => c != 0, orElse: () => 0);
