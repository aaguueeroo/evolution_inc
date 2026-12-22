// T12 pickups whose time is up and T12b natural-selection pickups (spec
// PICK). A pickup changes only the player's EP: nothing in the ecology reads
// them. New-region pickups are placed where a region is settled (MIG-7).

import 'dart:math' show max;

import '../run_types.dart';
import '../sim_events.dart';
import '../tick_context.dart';
import 'system.dart';

/// T12 (PICK-4): a new-region pickup left alone pays itself, a
/// natural-selection one fades.
final class PickupExpirySystem implements TickSystem {
  @override
  String get step => 'T12';

  @override
  void run(TickContext ctx) {
    final player = ctx.state.player;
    for (final p in player.pickups.toList()) {
      if (ctx.tick + 1 < p.expiresAt) continue;
      switch (p.kind) {
        case PickupKind.newRegion:
          ctx.emit(player.collect(p, auto: true));
        case PickupKind.naturalSelection:
          player.pickups.remove(p);
          ctx.emit(PickupExpired(p.id, p.region, p.kind, p.value));
      }
    }
  }
}

/// T12b (PICK-2): every `PICKUP_EVERY_TICKS`, maybe a pickup on a settled
/// region, likelier where life is under moderate stress. The one system that
/// draws inside an epoch, from its own stream (spec §7.2 #4).
final class PickupSystem implements TickSystem {
  @override
  String get step => 'T12b';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    final s = ctx.state;
    if (ctx.tick == 0 || ctx.tick % b.pickupEveryTicks != 0) return;
    final rng = s.rng.pickups;
    if (!rng.chance(b.pickupChance)) return;
    if (s.player.pickups.length >= b.pickupMaxAlive) return;
    final taken = {for (final p in s.player.pickups) p.region};
    final candidates = [
      for (final p in s.playerSpecies.populations)
        if (p.settled && !taken.contains(p.region.id)) p,
    ];
    if (candidates.isEmpty) return;
    final region = candidates[rng.weightedPick([
      for (final p in candidates) (ctx.pops[p]?.unit.moderatelyHarsh(b) ?? false) ? b.pickupHarshWeight : 1,
    ])].region.id;
    // EP-1's income of this tick, as T9 left it.
    final income = s.lastEpFromPopulation + s.lastEpFromHarsh;
    final value = max(b.pickupMinEp, (b.pickupIncomeTicks * income).floor()).toDouble();
    ctx.emit(s.player.addPickup(PickupKind.naturalSelection, region, value, tick: ctx.tick, ttlTicks: b.pickupTtlTicks));
  }
}
