// What each gene would do now, in one mark, and which genes are a good pick
// (spec gene-trees-ui, 08 §6.6). Decided here once, from the same preview the
// Genes screen shows: the cards, the list, the tabs and the pane only show it.

import '../sim/sim.dart';
import 'decline_advice.dart';
import 'decline_watch.dart';

/// The one thing a card says of its gene; the first that is true.
enum GeneMarkKind {
  /// It brings the next stage closer.
  stage,

  /// It helps some population now, and no fewer than it hurts.
  helps,

  /// It opens regions.
  opens,

  /// The same as [helps], in the event that is coming.
  soon,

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

  /// The price, which is never hidden: how many populations it hurts now
  /// besides. 0 for [GeneMarkKind.hurts], which says them itself.
  final int alsoHurts;

  /// For [GeneMarkKind.hurts].
  final int alsoHelps;

  /// For [GeneMarkKind.opens].
  final List<RegionId> regions;

  /// For [GeneMarkKind.soon].
  final EventId? event;
}

/// What [g] would do now; null for one the player couldn't get yet.
GeneMark? geneMark(GeneView g) {
  final p = g.preview;
  if (p == null || !withinReach(g)) return null;
  final during = p.during;
  return switch (g.society.requirement) {
    _? => GeneMark(GeneMarkKind.stage, alsoHurts: p.hurt),
    null when _helps(p) => GeneMark(GeneMarkKind.helps, count: p.helped, alsoHurts: p.hurt),
    null when p.opens.isNotEmpty => GeneMark(GeneMarkKind.opens, count: p.opens.length, regions: p.opens, alsoHurts: p.hurt),
    null when during != null && _helps(during.preview) =>
      GeneMark(GeneMarkKind.soon, count: during.preview.helped, event: during.event, alsoHurts: p.hurt),
    null when p.hurt > 0 => GeneMark(GeneMarkKind.hurts, count: p.hurt, alsoHelps: p.helped),
    null => const GeneMark(GeneMarkKind.same),
  };
}

bool _helps(GenePreview p) => p.helped > 0 && p.helped >= p.hurt;

/// Why a gene is a good pick, the most important first.
enum _Reason { collapse, stage, helps, opens }

typedef _Pick = ({GeneView gene, _Reason reason, int place});

const _most = 3, _mostPerReason = 2;

/// The genes worth having most: three at most, so that they are read at a
/// glance, and two for the same reason, so that aiming for the next stage
/// never hides what keeps the species alive. Those that can be developed now
/// go first: a player who saves for the first of the list, however important,
/// lets the species shrink meanwhile. [decline]: while the species collapses.
List<GeneId> bestPicks(Snapshot s, ContentCatalog content, {Decline? decline}) {
  final against = decline == null ? const <GeneId>[] : [for (final g in genesAgainst(decline.cause, s, content)) g.id];
  final candidates = <_Pick>[
    for (final (i, g) in s.genes.indexed)
      if (withinReach(g) && g.blockedBy != RejectionReason.noFreeSlot)
        if (_reason(g, s, against, collapses: decline != null) case final reason?) (gene: g, reason: reason, place: i),
  ]..sort((a, b) => _compare([
        (a.reason.index, b.reason.index),
        ..._within(a.reason, a.gene, b.gene, against),
        (_wait(a), _wait(b)),
        (a.gene.cost!, b.gene.cost!),
        (a.place, b.place),
      ]));
  final picks = <_Pick>[];
  for (final c in candidates) {
    if (picks.length < _most && picks.where((p) => p.reason == c.reason).length < _mostPerReason) picks.add(c);
  }
  return [
    for (final wait in const [0, 1])
      for (final p in picks)
        if (_wait(p) == wait) p.gene.id,
  ];
}

/// 0: it can be developed now. 1: it lacks EP.
int _wait(_Pick p) => p.gene.affordable ? 0 : 1;

_Reason? _reason(GeneView g, Snapshot s, List<GeneId> against, {required bool collapses}) {
  if (against.contains(g.id)) return _Reason.collapse;
  if (!collapses && g.society.requirement != null) return _Reason.stage;
  final p = _ahead(g);
  if (_helps(p)) return _Reason.helps;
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
    _Reason.helps => [(p.hurt - p.helped, q.hurt - q.helped)],
    _Reason.opens => [(-_lasting(a).length, -_lasting(b).length), (p.hurt, q.hurt)],
  };
}

int _compare(List<(num, num)> keys) => keys.map((k) => k.$1.compareTo(k.$2)).firstWhere((c) => c != 0, orElse: () => 0);
