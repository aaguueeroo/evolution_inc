// T10 society (SOC-2, SOC-3, SOC-5) and T11 stage checks (STAGE, SOC-0,
// SOC-4, EP-2).

import '../ids.dart';
import '../rules/derive.dart';
import '../rules/society.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'system.dart';

/// T10: cohesion moves toward its target, knowledge grows or decays, and the
/// society's state follows (over the populations frozen at T4).
final class SocietySystem implements TickSystem {
  @override
  String get step => 'T10';

  @override
  void run(TickContext ctx) {
    final s = ctx.state;
    final society = s.society;
    if (society == null) return;
    final b = ctx.b;
    final pops = [
      for (final t in ctx.pops.values)
        if (t.species.isPlayer && t.sizeAtFreeze > 0) t,
    ];
    if (pops.isEmpty) return; // P_total = 0: nothing changes; the run ends at T13
    final genome = ctx.genomeOf(s.playerSpecies);
    final inputs = [
      for (final t in pops) (size: t.sizeAtFreeze, fed: t.fed, fedRef: fedReference(sigmaStar(t.genome, t.unit, b))),
    ];
    final terms = cohesionTerms(inputs, genome, settledRegions(s), b);
    society.cohesion += b.kCohRate * (terms.target - society.cohesion);
    final prerequisites = societyPrerequisites(genome, b);
    if (society.status == SocietyStatus.civilized) {
      society.knowledge = b.kCiv; // SOC-4: from then K stays at K_CIV
      return;
    }
    if (prerequisites && society.cohesion >= b.cMin) {
      final total = inputs.fold(0.0, (a, p) => a + p.size);
      final next = society.knowledge + knowledgeGain(total, genome, b);
      society.knowledge = next < b.kCiv ? next : b.kCiv;
    } else {
      society.knowledge *= 1 - b.kDecay;
    }
    final status = societyStatus(prerequisites: prerequisites, cohesion: society.cohesion, b: b);
    if (status != society.status) {
      ctx.emit(SocietyStateChanged(society.status, status));
      society.status = status;
    }
  }
}

/// T11: at most one stage step per tick, never back (STAGE-1..3), with the
/// stage's EP bonus (EP-2).
final class StageSystem implements TickSystem {
  @override
  String get step => 'T11';

  @override
  void run(TickContext ctx) {
    final s = ctx.state;
    final b = ctx.b;
    // A species with no population left takes no step: the run ends at T13.
    if (s.playerSpecies.populations.isEmpty) return;
    switch (s.stage) {
      case Stage.cells:
        if (complexLifeCondition(s, b)) _reach(ctx, Stage.complexLife);
      case Stage.complexLife:
        if (societyPrerequisites(ctx.genomeOf(s.playerSpecies), b)) {
          _reach(ctx, Stage.society);
          // SOC-0: the society forms with C_START and no knowledge.
          final status = societyStatus(prerequisites: true, cohesion: b.cStart, b: b);
          s.society = SocietyState(status: status, cohesion: b.cStart, knowledge: 0);
          ctx.emit(SocietyStateChanged(null, status));
        }
      case Stage.society:
        final society = s.society;
        if (society != null && civilizationCondition(society, b)) {
          s.score.civilizationReached = true;
          ctx.emit(SocietyStateChanged(society.status, SocietyStatus.civilized));
          society.status = SocietyStatus.civilized;
          _reach(ctx, Stage.civilization);
          ctx.emit(CivilizationReached(s.tick));
        }
      case Stage.civilization:
        break;
    }
  }

  static void _reach(TickContext ctx, Stage stage) {
    final s = ctx.state;
    s.stage = stage;
    ctx.emit(StageReached(stage));
    final bonus = ctx.b.epStage[stage] ?? 0;
    if (bonus > 0) {
      s.player.ep += bonus;
      ctx.emit(EpBonus(bonus, EpBonusReason.stage, stage.id));
    }
  }
}
