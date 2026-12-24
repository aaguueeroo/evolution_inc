// Applies player commands between ticks (spec CMD, architecture §6.2).

import 'commands.dart';
import 'content/content_catalog.dart';
import 'content/defs.dart';
import 'ids.dart';
import 'rules/genes.dart' as genes;
import 'run_types.dart';
import 'sim_events.dart';
import 'state/run_state.dart';
import 'systems/gene_systems.dart' show applyDrawback;
import 'systems/run_end.dart' as run_end;

/// Everything a command may touch: the player's own species and state, and
/// the run status. No dial, stock, route, event or rival is reachable from
/// here (A4); a test also compares the world before and after each command.
final class PlayerSide {
  PlayerSide(this._s, this._c);

  final RunState _s;
  final ContentCatalog _c;

  Balance get _b => _c.balance;

  RunStatus get status => _s.status;
  OriginDef get origin => _s.origin;
  SpeciesState get species => _s.playerSpecies;
  PlayerState get player => _s.player;
  int get epoch => _s.tick ~/ _b.ticksPerEpoch;

  /// RUN-2: the first population, and the run starts.
  List<SimEvent> placeLife(RegionDef region) {
    final p = species.addPopulation(region, _b.pStart)
      ..reportedSize = _b.pStart
      ..last = TickResult.placed(_b.pStart);
    _s.status = RunStatus.running;
    return [LifePlaced(region.id, p.size)];
  }

  /// GENE-4 conditions [first]..[last] for [gene].
  RejectionReason? eligibility(GeneDef gene, {int first = 1, int last = 7}) =>
      genes.eligibility(gene, _s, _c, first: first, last: last);

  ({GeneDef? gene, RejectionReason? reason, String? ref}) dropTarget(TraitId trait) => genes.dropTarget(trait, _s, _c);

  /// GENE-5: pays and starts a bought gene. An offer never stands for a gene
  /// the species has or is developing (OFFER-2).
  List<SimEvent> buy(GeneDef gene) {
    final cost = genes.geneCost(gene, species, _b);
    final ticks = genes.devTicksFor(gene, origin);
    player.ep -= cost;
    species.progress.add(GeneProgress.develop(gene.id, ticks, ProgressSource.bought));
    return [
      GeneDevelopmentStarted(gene.id, cost, ticks, ProgressSource.bought),
      if (player.offer?.gene == gene.id) ...endOffer(OfferResult.bought),
    ];
  }

  /// GENE-7: starts dropping [gene].
  List<SimEvent> drop(GeneDef gene) {
    final ticks = genes.dropTicksFor(gene, origin, _b);
    species.progress.add(GeneProgress.drop(gene.id, ticks));
    return [GeneDropStarted(gene.id, ticks)];
  }

  /// OFFER-2: resolves the pending offer. On accept the gene develops free,
  /// without a slot, and the drawback applies.
  List<SimEvent> resolveOffer({required bool accept}) {
    final offer = player.offer!;
    if (!accept) {
      player.declined[offer.gene] = epoch;
      return endOffer(OfferResult.rejected);
    }
    player.offer = null;
    final gene = _c.geneById[offer.gene]!;
    final ticks = genes.devTicksFor(gene, origin);
    species.progress.add(GeneProgress.develop(gene.id, ticks, ProgressSource.offer));
    final drawback = _b.offerDrawbacks.firstWhere((d) => d.id == offer.drawback);
    applyDrawback(drawback, gene.id, species, epoch);
    return [
      OfferResolved(gene.id, OfferResult.accepted),
      GeneDevelopmentStarted(gene.id, 0, ticks, ProgressSource.offer),
    ];
  }

  /// OFFER-2: the offer ends without its gene.
  List<SimEvent> endOffer(OfferResult result) {
    final offer = player.offer!;
    player.offer = null;
    return [OfferResolved(offer.gene, result)];
  }

  /// PICK-3: takes [pickup] off the map and its EP.
  List<SimEvent> collectPickup(Pickup pickup) => [player.collect(pickup, auto: false)];

  List<SimEvent> endRun() => run_end.endRun(_s, _b, RunOutcome.endedByPlayer);
}

/// One handler per command kind. Returns the command's events, including a
/// [CommandRejected] when it changes nothing (spec CMD).
abstract final class CommandSystem {
  static List<SimEvent> apply(Command command, PlayerSide side, ContentCatalog c) {
    if (command is EndRun) {
      return side.status == RunStatus.ended ? _reject(command, RejectionReason.alreadyEnded) : side.endRun();
    }
    if (command case PlaceLife(:final region)) return _placeLife(command, side, c, region);
    if (side.status != RunStatus.running) return _reject(command, RejectionReason.notRunning);
    return switch (command) {
      BuyGene(:final gene) => _buy(command, side, c, gene),
      DropGene(:final trait) => _drop(command, side, trait),
      AnswerOffer(:final accept) => _answer(command, side, c, accept: accept),
      CollectPickup(:final id) => _collect(command, side, id),
      PlaceLife() || EndRun() => throw StateError('handled above'),
    };
  }

  static List<SimEvent> _placeLife(Command command, PlayerSide side, ContentCatalog c, RegionId region) {
    if (side.status != RunStatus.awaitingPlacement) return _reject(command, RejectionReason.notAwaitingPlacement);
    final def = c.regionById[region];
    if (def == null || !def.matches(side.origin.startRule)) {
      return _reject(command, RejectionReason.invalidStartRegion, region.value);
    }
    return side.placeLife(def);
  }

  static List<SimEvent> _buy(Command command, PlayerSide side, ContentCatalog c, GeneId id) {
    final gene = c.geneById[id];
    if (gene == null) return _reject(command, RejectionReason.notRevealed, id.value);
    final reason = side.eligibility(gene);
    return reason != null ? _reject(command, reason, id.value) : side.buy(gene);
  }

  static List<SimEvent> _drop(Command command, PlayerSide side, TraitId trait) {
    final t = side.dropTarget(trait);
    return t.gene == null ? _reject(command, t.reason!, t.ref) : side.drop(t.gene!);
  }

  static List<SimEvent> _answer(Command command, PlayerSide side, ContentCatalog c, {required bool accept}) {
    final offer = side.player.offer;
    if (offer == null) return _reject(command, RejectionReason.noOffer);
    final reason = side.eligibility(c.geneById[offer.gene]!, first: 2, last: 5);
    if (reason != null) {
      // Closing what can't be taken is no «no»: the gene may come again. And
      // no news: the player did it, knowing why.
      return accept
          ? [..._reject(command, reason, offer.gene.value), ...side.endOffer(OfferResult.withdrawn)]
          : side.endOffer(OfferResult.rejected);
    }
    return side.resolveOffer(accept: accept);
  }

  static List<SimEvent> _collect(Command command, PlayerSide side, int id) {
    final pickup = side.player.pickups.where((p) => p.id == id).firstOrNull;
    return pickup == null ? _reject(command, RejectionReason.noPickup) : side.collectPickup(pickup);
  }

  static List<SimEvent> _reject(Command command, RejectionReason reason, [String? ref]) =>
      [CommandRejected(command, reason, ref)];
}
