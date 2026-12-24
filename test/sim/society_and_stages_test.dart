import 'dart:math' show min, sqrt;

import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

void main() {
  final content = shippedContent();
  final quiet = quietContent();
  final b = content.balance;

  Simulation placed({ContentCatalog? c}) =>
      newRun(c ?? quiet)..submit(const PlaceLife(RegionId('brimming_basin')));

  void own(Simulation sim, List<String> ids) {
    for (final id in ids) {
      sim.state.playerSpecies.owned.add(GeneId(id));
      sim.state.player.revealed.add(GeneId(id));
    }
  }

  const thinkers = ['spark_nodes', 'echo_loops', 'thought_web', 'kin_bonds', 'signal_glow'];

  /// A species in Complex life with Intelligence 3, Cooperation 1 and
  /// Communication 1, its society formed by one tick.
  Simulation society() {
    final sim = placed();
    own(sim, thinkers);
    sim.state.stage = Stage.complexLife;
    sim.step();
    return sim;
  }

  test('meeting the prerequisites forms a society the same tick; without Communication it does not', () {
    final sim = placed();
    own(sim, thinkers);
    sim.state.stage = Stage.complexLife;
    final r = sim.step();
    expect(r.events.whereType<StageReached>().single.stage, Stage.society);
    final changed = r.events.whereType<SocietyStateChanged>().single;
    expect((changed.from, changed.to), (null, SocietyStatus.active));
    final bonus = r.events.whereType<EpBonus>().where((e) => e.reason == EpBonusReason.stage).single;
    expect((bonus.amount, bonus.ref), (b.epStage[Stage.society], 'society'));
    expect(sim.snapshot.society!.cohesion, b.cStart);
    expect(sim.snapshot.society!.knowledge, 0);

    final mute = placed();
    own(mute, thinkers.where((g) => g != 'signal_glow').toList());
    mute.state.stage = Stage.complexLife;
    expect(mute.step().events.whereType<StageReached>(), isEmpty);
    expect(mute.snapshot.society, isNull);
    final comm = mute.snapshot.stageProgress.checks.firstWhere((c) => c.trait == Traits.communication);
    expect((comm.required, comm.current, comm.met), (1.0, 0.0, false));
  });

  test('the cohesion terms add up to the target, and cohesion moves toward it at K_COH_RATE', () {
    final sim = society();
    for (var i = 0; i < 30; i++) {
      final before = sim.snapshot.society!.cohesion;
      sim.step();
      final view = sim.snapshot.society!;
      final sum = view.cohesionTerms.fold(0.0, (a, t) => a + t.value);
      expect(view.cohesionTarget, closeTo(sum.clamp(0, 1), 1e-12));
      expect(view.cohesion, closeTo(before + b.kCohRate * (view.cohesionTarget - before), 1e-12));
      expect(view.cohesionTerms.map((t) => t.kind), CohesionTermKind.values);
    }
    final terms = {for (final t in sim.snapshot.society!.cohesionTerms) t.kind: t.value};
    expect(terms[CohesionTermKind.base], b.cBase);
    expect(terms[CohesionTermKind.cooperation], closeTo(b.kCohCoop, 1e-12));
    expect(terms[CohesionTermKind.communication], closeTo(b.kCohComm, 1e-12));
    expect(terms[CohesionTermKind.hunger], lessThanOrEqualTo(0));
  });

  test('knowledge grows while cohesion holds, and below C_MIN stops and decays at K_DECAY', () {
    final sim = society();
    final s = sim.state.society!;
    s
      ..cohesion = 0.9
      ..knowledge = 500;
    final total = sim.snapshot.playerTotal;
    sim.step();
    expect(s.knowledge, closeTo(500 + b.kKnow * sqrt(total) * 3 * (1 + 1), 1e-9));

    s
      ..cohesion = 0
      ..knowledge = 500;
    final r = sim.step();
    expect(s.cohesion, lessThan(b.cMin));
    expect(s.knowledge, closeTo(500 * (1 - b.kDecay), 1e-9));
    expect(sim.snapshot.society!.knowledgePerTick, closeTo(-s.knowledge * b.kDecay, 1e-12));
    final changed = r.events.whereType<SocietyStateChanged>().single;
    expect((changed.from, changed.to), (SocietyStatus.active, SocietyStatus.unstable));
  });

  test('civilization is recorded, the run goes on, and an extinction afterwards keeps the Civilization tier', () {
    final sim = society();
    sim.state.society!
      ..knowledge = b.kCiv
      ..cohesion = 0.9;
    final r = sim.step();
    expect(r.events.whereType<StageReached>().single.stage, Stage.civilization);
    expect(r.events.whereType<CivilizationReached>(), hasLength(1));
    expect(r.events.whereType<SocietyStateChanged>().single.to, SocietyStatus.civilized);
    expect(sim.snapshot.status, RunStatus.running);
    expect(sim.snapshot.stageProgress.next, isNull);
    expect(sim.snapshot.stageProgress.checks, isEmpty);

    sim.run(5);
    expect(sim.state.society!.knowledge, b.kCiv);
    sim.state.playerSpecies.populations.clear();
    final end = sim.step().events.whereType<RunEnded>().single;
    expect((end.outcome, end.tier), (RunOutcome.extinct, Tier.civilization));
    final out = sim.snapshot.outcome!;
    expect((out.maxStage, out.civilizationReached, out.tier), (Stage.civilization, true, Tier.civilization));
  });

  test('stages step one at a time, never back, each with its EP bonus once', () {
    final sim = placed()..closeAllRoutes();
    own(sim, thinkers);
    sim
      ..put(0, 'folded_ridges', 260)
      ..put(0, 'chill_drift', 260);
    final reached = <Stage>[];
    final bonuses = <String>[];
    sim.run(3, (r) {
      reached.addAll(r.events.whereType<StageReached>().map((e) => e.stage));
      bonuses.addAll(r.events.whereType<EpBonus>().where((e) => e.reason == EpBonusReason.stage).map((e) => e.ref));
    });
    expect(reached, [Stage.complexLife, Stage.society]);
    expect(bonuses, ['complex_life', 'society']);
  });

  test('stageProgress lists what the next stage needs at each stage', () {
    final sim = placed();
    var checks = sim.snapshot.stageProgress.checks;
    expect([for (final c in checks) (c.kind, c.required)], [
      (StageCheckKind.population, b.pComplex),
      (StageCheckKind.settledRegions, b.complexRegions.toDouble()),
    ]);
    expect(checks.first.current, sim.snapshot.playerTotal);
    // And what the stages after it will ask for.
    final later = sim.snapshot.stageProgress.later;
    expect([for (final l in later) l.stage], [Stage.society, Stage.civilization]);
    expect([for (final c in later.first.checks) (c.trait, c.required)], [
      (Traits.intelligence, b.socInt),
      (Traits.cooperation, b.socCoop),
      (Traits.communication, b.socComm),
    ]);
    expect(later.last.checks.first.kind, StageCheckKind.knowledge);

    final mid = placed();
    own(mid, ['spark_nodes']);
    mid
      ..state.stage = Stage.complexLife
      ..step(); // no society without Cooperation and Communication
    checks = mid.snapshot.stageProgress.checks;
    expect([for (final c in checks) (c.trait, c.required, c.current)], [
      (Traits.intelligence, b.socInt.toDouble(), 1.0),
      (Traits.cooperation, b.socCoop.toDouble(), 0.0),
      (Traits.communication, b.socComm.toDouble(), 0.0),
    ]);

    expect([for (final l in mid.snapshot.stageProgress.later) l.stage], [Stage.civilization]);

    final civ = society();
    expect(civ.snapshot.stageProgress.later, isEmpty);
    checks = civ.snapshot.stageProgress.checks;
    expect([for (final c in checks) (c.kind, c.required, c.current)], [
      (StageCheckKind.knowledge, b.kCiv, civ.state.society!.knowledge),
      (StageCheckKind.cohesion, b.cMin, civ.state.society!.cohesion),
    ]);
  });

  test('a higher stage always outranks a lower one, whatever the epochs and peak', () {
    final effMax = content.traitById[Traits.efficiency]!.maxLevel;
    final effUp = content.traitById[Traits.efficiency]!.upkeepPerLevel;
    var uMin = double.infinity;
    for (var e = 0; e <= effMax; e++) {
      uMin = min(uMin, b.u0 * (1 + e * effUp) / (1 + b.kEff * e));
    }
    final peak = content.regions.length * 5 * b.kCap / uMin;
    int scoreOf(Stage stage, int epochs, double peakPopulation) {
      final sim = newRun(content);
      sim.state
        ..stage = stage
        ..score.epochsSurvived = epochs
        ..score.peakPopulation = peakPopulation;
      sim.submit(const EndRun());
      return sim.snapshot.outcome!.score;
    }

    for (var i = 1; i < Stage.values.length; i++) {
      expect(scoreOf(Stage.values[i], 0, 0), greaterThan(scoreOf(Stage.values[i - 1], b.epochsPerEra, peak)));
    }
  });

  test('each tier comes out of its kind of run, and the outcome carries the run', () {
    Tier tierOf(void Function(Simulation sim) play) {
      final sim = placed();
      play(sim);
      final out = sim.snapshot.outcome!;
      expect((out.seed, out.origin), (7, const OriginId('water')));
      expect(out.score, greaterThanOrEqualTo(0));
      return out.tier;
    }

    expect(tierOf((sim) {
      sim.run(10);
      sim.state.playerSpecies.populations.clear();
      sim.step();
    }), Tier.extinct);
    expect(tierOf((sim) => sim..run(10)..submit(const EndRun())), Tier.survivor);
    expect(tierOf((sim) {
      own(sim, thinkers);
      sim
        ..state.stage = Stage.complexLife
        ..run(2)
        ..submit(const EndRun());
    }), Tier.society);
  });

  test('the era ends with ≥: a clock already past the era still ends the run', () {
    final sim = placed();
    sim.state.tick = b.eraTicks + 5;
    final end = sim.step().events.whereType<RunEnded>().single;
    expect(end.outcome, RunOutcome.eraEnd);
  });
}
