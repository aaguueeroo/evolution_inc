import 'dart:math' as math;

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

/// PREVIEW-1's facts for the society (CR-09), held against what the engine
/// really does once the gene is there.
void main() {
  final content = shippedContent();
  final quiet = quietContent();
  final b = content.balance;
  const thinkers = ['spark_nodes', 'echo_loops', 'thought_web', 'kin_bonds', 'signal_glow'];

  void refresh(Simulation sim) => sim.submit(const DropGene(Traits.mobility)); // rejected: it republishes

  /// Four settled regions at rest with [owned], everything found.
  Simulation at(Stage stage, List<String> owned, {double cohesion = 0.6}) {
    final sim = newRun(quiet)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim.closeAllRoutes();
    sim
      ..put(0, 'chill_drift', 120)
      ..put(0, 'glare_flats', 120)
      ..put(0, 'cinder_terraces', 120);
    for (final p in sim.state.playerSpecies.populations) {
      p.settled = true;
    }
    sim.state.playerSpecies.owned.addAll(owned.map(GeneId.new));
    sim.state.player.revealed.addAll(content.genes.map((g) => g.id));
    sim.state.stage = stage;
    if (stage == Stage.society) {
      sim.state.society = SocietyState(status: SocietyStatus.active, cohesion: cohesion, knowledge: 0);
    }
    for (var i = 0; i < 5; i++) {
      sim.run(100);
      sim.state.society?.knowledge = 100;
    }
    refresh(sim);
    return sim;
  }

  GeneView gene(Simulation sim, String id) => sim.snapshot.genes.firstWhere((g) => g.id.value == id);

  Simulation twin(Simulation sim, void Function(List<GeneId> owned) edit) {
    final t = Simulation.fromSave(quiet, sim.toSave());
    edit(t.state.playerSpecies.owned);
    return t;
  }

  test('developing or dropping a gene does to knowledge and cohesion what its preview says', () {
    final sim = at(Stage.society, [...thinkers, 'chorus', 'slow_burn']);
    expect(sim.state.society!.status, SocietyStatus.active);
    final seen = <String, SocietyEffect>{};
    for (final g in content.genes) {
      final v = gene(sim, g.id.value);
      final owned = v.display == GeneDisplay.owned;
      if (owned && !v.canDrop) continue;
      final e = seen[g.id.value] = v.society;
      final with_ = twin(sim, (o) => owned ? o.remove(g.id) : o.add(g.id));
      final without = twin(sim, (_) {});
      double gained(Simulation s) {
        s.step();
        return math.max(0, s.state.society!.knowledge - 100);
      }

      // The first tick has the same populations on both sides.
      expect(gained(with_) / gained(without) - 1, closeTo(e.knowledge, 1e-9), reason: g.id.value);
      with_.run(600);
      without.run(600);
      final moved = with_.state.society!.cohesion - without.state.society!.cohesion;
      expect(moved.abs() < 0.01 ? 0 : moved.sign.round(), e.cohesion, reason: '${g.id.value}: $moved');
    }
    // Both ways, and genes that do nothing for it.
    expect(seen['far_mind']!.knowledge, closeTo(4 / 3 * 1.2 - 1, 1e-9));
    expect((seen['far_mind']!.cohesion, seen['far_mind']!.requirement), (0, StageCheckKind.knowledge));
    expect((seen['rooted_kin']!.knowledge, seen['rooted_kin']!.cohesion), (0, 1));
    expect((seen['chorus']!.knowledge < 0, seen['chorus']!.cohesion), (true, -1));
    expect(seen['ice_mantle']!.requirement, isNull);
  });

  test('in Complex life it names the trait a society still needs, and the last one starts knowledge', () {
    final sim = at(Stage.complexLife, thinkers.take(3).toList());
    expect((gene(sim, 'kin_bonds').society.requirement, gene(sim, 'kin_bonds').society.trait), (StageCheckKind.trait, Traits.cooperation));
    expect(gene(sim, 'signal_glow').society.trait, Traits.communication);
    expect(gene(sim, 'signal_glow').society.startsKnowledge, isFalse);
    // Intelligence is enough already, and dropping it takes it away.
    expect(gene(sim, 'far_mind').society.requirement, isNull);
    expect(gene(sim, 'thought_web').society.trait, Traits.intelligence);

    sim.state.playerSpecies.owned.add(const GeneId('kin_bonds'));
    refresh(sim);
    final glow = gene(sim, 'signal_glow').society;
    expect((glow.startsKnowledge, glow.lacksCohesion), (true, false));
    sim.state.playerSpecies.owned.add(const GeneId('signal_glow'));
    sim.run(2);
    expect(sim.snapshot.society!.knowledgePerTick, greaterThan(0));
  });

  test('the last trait does not start the knowledge of a species too spread out to hold together', () {
    final sim = at(Stage.complexLife, thinkers.take(4).toList())..put(0, 'folded_ridges', 60);
    for (final p in sim.state.playerSpecies.populations) {
      p.settled = true;
    }
    refresh(sim);
    final glow = gene(sim, 'signal_glow').society;
    expect((glow.trait, glow.startsKnowledge, glow.lacksCohesion), (Traits.communication, false, true));
    final civil = twin(sim, (o) => o.add(const GeneId('signal_glow')))..run(150);
    // Later it loses the fifth region, and holds together again.
    expect(civil.state.playerSpecies.populations.where((p) => p.settled), hasLength(5));
    final (status, before) = (civil.state.society!.status, civil.state.society!.knowledge);
    expect(status, SocietyStatus.unstable);
    civil.run(20);
    expect(civil.state.society!.knowledge, lessThan(before));
  });

  test('a gene that lifts cohesion over what it needs starts knowledge; one a society rests on stops it', () {
    // A fifth region pulls the society apart.
    final sim = at(Stage.society, thinkers);
    sim.put(0, 'folded_ridges', 60);
    sim.run(200);
    final v = sim.snapshot.society!;
    expect((v.status, v.knowledgeTicksLeft), (SocietyStatus.unstable, null));
    expect(v.cohesionTarget, inExclusiveRange(b.cMin - b.kCohCoop, b.cMin));
    final kin = gene(sim, 'rooted_kin').society;
    expect((kin.startsKnowledge, kin.cohesion, kin.requirement), (true, 1, StageCheckKind.knowledge));
    final lifted = twin(sim, (o) => o.add(const GeneId('rooted_kin')))..run(400);
    expect(lifted.state.society!.status, SocietyStatus.active);

    final web = gene(at(Stage.society, thinkers), 'thought_web').society;
    expect((web.trait, web.knowledge), (Traits.intelligence, -1));
  });

  test('before Complex life and once civilized there is nothing to say', () {
    for (final stage in [Stage.cells, Stage.civilization]) {
      final sim = at(stage, thinkers.take(3).toList());
      sim.state.stage = stage;
      refresh(sim);
      for (final g in sim.snapshot.genes) {
        expect((g.society.requirement, g.society.knowledge, g.society.startsKnowledge, g.society.cohesion), (null, 0, false, 0));
      }
    }
  });

  test('the time until knowledge is full is the time it takes, and says when the era is too short', () {
    final sim = at(Stage.society, [...thinkers, 'rooted_kin']);
    sim.state.society!.knowledge = b.kCiv - 40;
    refresh(sim);
    final v = sim.snapshot.society!;
    expect(v.knowledgeInTime, isTrue);
    var ticks = 0;
    while (sim.snapshot.stage != Stage.civilization) {
      sim.step();
      ticks++;
    }
    expect(ticks, closeTo(v.knowledgeTicksLeft!, 2));

    final late_ = at(Stage.society, [...thinkers, 'rooted_kin'])..state.tick = b.eraTicks - 30;
    refresh(late_);
    expect((late_.snapshot.society!.knowledgeTicksLeft! > 30, late_.snapshot.society!.knowledgeInTime), (true, false));
  });
}
