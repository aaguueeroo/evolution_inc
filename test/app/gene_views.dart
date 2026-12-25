// Genes as a snapshot shows them, with the previews a test asks for.

import 'package:evolution_inc/sim/sim.dart';

import '../ui/test_app.dart';

/// What a gene would do: how many populations it helps, leaves the same and
/// hurts, and how many regions it opens.
typedef Counts = ({int helps, int same, int hurts, int opens});

Counts counts({int helps = 0, int same = 0, int hurts = 0, int opens = 0}) =>
    (helps: helps, same: same, hurts: hurts, opens: opens);

const longWinter = EventId('long_winter');

/// How long [geneView]'s genes take, in ticks.
const viewDevTicks = 40;

/// A found gene that can be developed now. [soon]: its preview during the
/// Long Winter that is coming.
GeneView geneView(
  String id, {
  Counts now = (helps: 0, same: 1, hurts: 0, opens: 0),
  Counts? soon,
  StageCheckKind? needs,
  GeneDisplay display = GeneDisplay.revealed,
  RejectionReason? blockedBy,
  double cost = 50,
}) {
  List<RegionId> regions(int from, int n) => [for (final r in testContent.regions.skip(from).take(n)) r.id];
  GenePreview preview(Counts c, [({EventId event, GenePreview preview})? during]) => GenePreview(
    helped: c.helps,
    unchanged: c.same,
    hurt: c.hurts,
    helpedRegions: regions(0, c.helps),
    hurtRegions: regions(c.helps, c.hurts),
    opens: regions(testContent.regions.length - c.opens, c.opens),
    during: during,
  );
  final revealed = display == GeneDisplay.revealed;
  return GeneView(
    id: GeneId(id),
    display: display,
    eligible: revealed && (blockedBy == null || blockedBy == RejectionReason.notEnoughEp),
    affordable: revealed && blockedBy == null,
    blockedBy: blockedBy,
    cost: revealed ? cost : null,
    progress: display == GeneDisplay.developing ? 0.5 : 0,
    ticksLeft: display == GeneDisplay.developing ? 20 : null,
    devTicks: revealed ? viewDevTicks : null,
    preview: revealed ? preview(now, soon == null ? null : (event: longWinter, preview: preview(soon))) : null,
    society: needs == null ? SocietyEffect.none : SocietyEffect(requirement: needs),
  );
}

extension WithGenes on Snapshot {
  /// The same moment with these [genes] found; the rest of the trees are «?».
  Snapshot withGenes(List<GeneView> genes, {Stage? stage, double? ep, double? income, List<EventView>? events, int? tick, SocietyView? society}) {
    final given = {for (final g in genes) g.id: g};
    return Snapshot(
      tick: tick ?? this.tick,
      epoch: epoch,
      ticksPerEpoch: ticksPerEpoch,
      epochsPerEra: epochsPerEra,
      status: status,
      stage: stage ?? this.stage,
      difficulty: difficulty,
      outcome: outcome,
      ep: ep ?? this.ep,
      epIncome: income == null ? epIncome : EpIncomeView(fromPopulation: income, fromHarsh: 0),
      globalClimate: globalClimate,
      regions: regions,
      routes: routes,
      species: species,
      genes: [for (final g in this.genes) given[g.id] ?? geneView(g.id.value, display: GeneDisplay.unknown)],
      offer: offer,
      pickups: pickups,
      society: society ?? this.society,
      stageProgress: stageProgress,
      events: events ?? this.events,
      startRegions: startRegions,
      log: log,
      contentVersion: contentVersion,
      seed: seed,
    );
  }
}
