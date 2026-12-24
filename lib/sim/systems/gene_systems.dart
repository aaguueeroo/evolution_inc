// T1 development and drops, T9 EP income, B7 free-mutation offers and T12
// offer expiry (spec GENE, EP, OFFER).

import 'dart:math' show sqrt;

import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../rules/genes.dart';
import '../rules/rivals.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'system.dart';

/// T1 (GENE-5, GENE-7, GENE-3): progress counts down; a finished gene is
/// owned (and acts from T4 of this tick), a finished drop removes it.
final class GeneSystem implements TickSystem {
  @override
  String get step => 'T1';

  @override
  void run(TickContext ctx) {
    final s = ctx.state;
    var changed = false;
    for (final sp in s.species) {
      for (final p in sp.progress.toList()) {
        p.ticksLeft--;
        if (p.ticksLeft > 0) continue;
        sp.progress.remove(p);
        changed = true;
        final gene = p.gene;
        final trait = p.trait;
        if (gene != null && p.drop) {
          sp.owned.remove(gene);
          sp.surcharges.remove(gene);
          ctx.emit(GeneDropped(gene));
        } else if (gene != null) {
          sp.owned.add(gene);
          ctx.emit(GeneDeveloped(sp.id, gene.value, p.source));
          for (final g in newlyRevealable(s, ctx.content)) {
            s.player.revealed.add(g.id);
            ctx.emit(GeneRevealed(g.id));
          }
        } else if (trait != null) {
          final level = (sp.baseLevels[trait] ?? 0) + 1;
          sp.baseLevels[trait] = level;
          ctx.emit(RivalEvolved(RivalId(sp.id.value), trait, level, p.source));
        }
      }
    }
    if (changed) ctx.invalidateGenomes();
  }
}

/// T9 (EP-1): EP from the player's population and from living in harsh but
/// survivable places, over the populations frozen at T4.
final class EpSystem implements TickSystem {
  @override
  String get step => 'T9';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    final frozen = [
      for (final t in ctx.pops.values)
        if (t.species.isPlayer && t.sizeAtFreeze > 0) t,
    ];
    final total = sumAscending(frozen.map((t) => t.sizeAtFreeze));
    final s = ctx.state;
    if (total <= 0) {
      s
        ..lastEpFromPopulation = 0
        ..lastEpFromHarsh = 0;
      return;
    }
    final harsh = sumAscending([
      for (final t in frozen)
        if (t.unit.moderatelyHarsh(b)) t.sizeAtFreeze,
    ]);
    s
      ..lastEpFromPopulation = b.kEp * sqrt(total)
      ..lastEpFromHarsh = b.kHarsh * harsh / total;
    s.player.ep += s.lastEpFromPopulation + s.lastEpFromHarsh;
  }
}

/// B7 (OFFER-1, OFFER-4): at each boundary e ≥ 1, a chance of a free gene
/// with a drawback for the player (`offers` stream), and a chance of a free
/// level for each present rival (its own stream).
final class OfferSystem implements TickSystem {
  @override
  String get step => 'B7';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary || ctx.epoch < 1) return;
    _playerOffer(ctx);
    _rivalMutations(ctx);
  }

  void _playerOffer(TickContext ctx) {
    final s = ctx.state;
    if (s.player.offer != null) return;
    final rng = s.rng.offers;
    if (!rng.chance(ctx.b.kFree)) return;
    final candidates = [
      for (final g in ctx.content.genes)
        if (!_declinedLately(ctx, g.id) && eligibility(g, s, ctx.content, first: 2, last: 5) == null) g,
    ];
    if (candidates.isEmpty) return;
    // The draw is made even when it can't change anything, so the stream
    // doesn't depend on what is apt.
    final prefersApt = rng.chance(ctx.b.offerAptChance);
    final previews = PreviewBase(s, ctx.content);
    final apt = [
      if (prefersApt)
        for (final g in candidates)
          if (isApt(previews.of(g))) g,
    ];
    final pool = apt.isEmpty ? candidates : apt;
    final gene = pool[rng.uniformInt(pool.length)];
    final drawbacks = ctx.b.offerDrawbacks;
    final drawback = drawbacks[rng.weightedPick([for (final d in drawbacks) d.weight])];
    final offer = PendingOffer(gene.id, drawback.id, ctx.tick + ctx.b.offerTtlTicks);
    s.player.offer = offer;
    if (s.player.revealed.add(gene.id)) ctx.emit(GeneRevealed(gene.id));
    ctx.emit(OfferMade(gene.id, drawback.id, offer.expiresAt));
  }

  static bool _declinedLately(TickContext ctx, GeneId gene) {
    final at = ctx.state.player.declined[gene];
    return at != null && ctx.epoch < at + ctx.b.offerRepeatEpochs;
  }

  /// OFFER-4: no drawback; completion emits RivalEvolved(free_mutation).
  void _rivalMutations(TickContext ctx) {
    final s = ctx.state;
    for (final slot in s.rivals) {
      if (slot.status != RivalStatus.present) continue;
      final rng = s.rng.rivals[slot.def.id]!;
      if (!rng.chance(ctx.b.kFree)) continue;
      final sp = s.species[slot.def.index + 1];
      final traits = freeMutationTraits(sp, ctx.genomeOf(sp), ctx.content);
      if (traits.isEmpty) continue;
      final trait = traits[rng.uniformInt(traits.length)];
      sp.progress.add(GeneProgress.rivalTrait(trait, ctx.b.rivalDevTicks, ProgressSource.freeMutation));
    }
  }
}

/// T12 (OFFER-2): an unanswered offer expires.
final class OfferExpirySystem implements TickSystem {
  @override
  String get step => 'T12';

  @override
  void run(TickContext ctx) {
    final offer = ctx.state.player.offer;
    if (offer == null || ctx.tick < offer.expiresAt) return;
    ctx.state.player.offer = null;
    ctx.emit(OfferResolved(offer.gene, OfferResult.expired));
  }
}

/// OFFER-3: applies an accepted offer's drawback to the player's species.
/// A population loss is booked with cause `mutation`.
void applyDrawback(DrawbackDef d, GeneId gene, SpeciesState player, int epoch) {
  switch (d) {
    case UpkeepSurchargeDrawback(:final factor):
      player.surcharges[gene] = factor;
    case TimedModifierDrawback(:final key, :final factor, :final epochs):
      player.modifiers.add(TimedModifier(key, factor, epoch + epochs));
    case PopulationLossDrawback(:final fraction):
      for (final p in player.populations) {
        final loss = p.size * fraction;
        p.size -= loss;
        p.addCause(CauseKind.mutation, -loss);
      }
  }
}
