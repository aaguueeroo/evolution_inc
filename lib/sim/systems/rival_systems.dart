// B4 rival arrivals and warnings, B8 rival AI (spec RIV).

import '../rules/rivals.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'ecology_systems.dart' show founded;
import 'system.dart';

/// B4 (RIV-2, then RIV-1): rivals warned for this boundary arrive, then
/// rivals whose window opens next epoch are warned.
final class RivalArrivalSystem implements TickSystem {
  @override
  String get step => 'B4';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    final s = ctx.state;
    final b = ctx.b;
    final e = ctx.epoch;
    // Every arriving rival chooses before any is placed, so rivals arriving
    // together don't see each other (RIV-2).
    final arriving = [
      for (final slot in s.rivals)
        if (slot.status == RivalStatus.warned && slot.arrivesAt == e)
          (slot, arrivalRegion(s.species[slot.def.index + 1], s, ctx.content, s.rng.rivals[slot.def.id]!)),
    ];
    for (final (slot, region) in arriving) {
      final sp = s.species[slot.def.index + 1];
      final existing = sp.populationIn(region.id);
      final p = existing ?? sp.addPopulation(region.def, 0);
      ctx.change(p, CauseKind.placement, slot.def.startPopulation);
      if (existing == null) founded(p);
      slot
        ..status = RivalStatus.present
        ..nextThinkEpoch = e + slot.def.thinkEveryEpochs;
      ctx.emit(RivalArrived(slot.def.id, region.id));
    }
    for (final slot in s.rivals) {
      if (slot.status != RivalStatus.notScheduled) continue;
      final next = e + 1;
      final r = slot.def;
      final open = (next >= r.arrivalMinEpoch && s.stage >= r.arrivalMinStage) || next >= r.arrivalMaxEpoch;
      // V-14 keeps every window inside the era; never warn past its end.
      if (!open || next > b.epochsPerEra - 1) continue;
      slot
        ..status = RivalStatus.warned
        ..arrivesAt = next;
      ctx.emit(RivalWarned(r.id, next));
    }
  }
}

/// B8 (RIV-3): every `ai.thinkEveryEpochs` epochs after arrival, a rival with
/// nothing developing raises the trait that most improves its strength per
/// need, with noise from its own stream.
final class RivalAiSystem implements TickSystem {
  @override
  String get step => 'B8';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    final s = ctx.state;
    for (final slot in s.rivals) {
      final next = slot.nextThinkEpoch;
      if (slot.status != RivalStatus.present || next == null || ctx.epoch < next) continue;
      slot.nextThinkEpoch = ctx.epoch + slot.def.thinkEveryEpochs;
      final sp = s.species[slot.def.index + 1];
      if (sp.progress.isNotEmpty || sp.populations.isEmpty) continue;
      final trait = rivalChoice(sp, s, ctx.content, s.rng.rivals[slot.def.id]!);
      if (trait != null) sp.progress.add(GeneProgress.rivalTrait(trait, ctx.b.rivalDevTicks, ProgressSource.adaptation));
    }
  }
}
