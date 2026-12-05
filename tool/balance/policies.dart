// PHASE 2 BALANCE MODEL (throwaway): the three scripted policies of
// GAME_PLAN §8 phase 2 (random, greedy, competent). Phase 5 re-implements
// them against the real Snapshot in tool/simulate.dart (architecture §18).

import 'dart:math' as math;

import 'content.dart';
import 'model.dart';

/// Buys a random affordable gene from time to time; never drops; answers
/// offers by coin flip. A player who taps without reading.
final class RandomPolicy implements Policy {
  @override
  String get name => 'random';

  @override
  void decide(Model m) {
    if (m.policyRng.next() > 0.08) return; // looks about every 12 s
    final options = m.c.genes.where((g) => m.whyNot(g) == null).toList();
    if (options.isEmpty) return;
    m.buy(options[m.policyRng.intIn(0, options.length - 1)].id);
  }

  @override
  bool answerOffer(Model m, String gene, J drawback) => m.policyRng.next() < 0.5;
}

/// Myopic: buys whatever raises its populations' strength per need right
/// now (the rival AI's measure, RIV-3), as soon as it can afford it; when
/// nothing does, follows the stage checklist (the UI shows it). Never
/// drops; accepts every offer. A player who reads the numbers, not ahead.
final class GreedyPolicy implements Policy {
  @override
  String get name => 'greedy';

  static const checklist = [
    'spark_nodes',
    'kin_bonds',
    'signal_glow',
    'echo_lattice',
    'thought_web',
    'far_mind',
    'chorus',
  ];

  @override
  void decide(Model m) {
    if (m.tick % 5 != 0) return;
    final options = m.c.genes.where((g) => m.whyNot(g) == null).toList();
    if (options.isEmpty) return;
    final p = m.player;
    final v0 = _v(m);
    GeneDef? best;
    var bestGain = 0.0;
    for (final g in options) {
      p.owned.add(g.id);
      m.refresh(p);
      final gain = _v(m) - v0;
      p.owned.removeLast();
      m.refresh(p);
      if (gain > bestGain + 1e-9) {
        bestGain = gain;
        best = g;
      }
    }
    if (best != null) {
      m.buy(best.id);
      return;
    }
    for (final id in checklist) {
      if (m.stage < 1 && id == 'thought_web') continue;
      if (m.buy(id)) return;
    }
  }

  double _v(Model m) {
    var v = 0.0;
    for (final pop in m.pops.where((p) => p.s.isPlayer)) {
      final probe = Pop(m.player, pop.region, 1);
      m.derive(probe);
      v += pop.size *
          probe.fit *
          probe.reach *
          (1 + m.c.k('kStr') * m.lvl(m.player, 'strength')) /
          probe.u;
    }
    return v;
  }

  @override
  bool answerOffer(Model m, String gene, J drawback) => true;
}

/// A scripted plan a competent player could follow:
///  1. thermal resistance for the climate its populations face now or are
///     warned about, dropped again when no longer needed;
///  2. the society genes once the first regions fill;
///  3. a build (tall, wide or strong) for the rest;
///  4. after Society: cohesion genes while cohesion is short, then knowledge.
/// Accepts offers for genes it wants.
final class CompetentPolicy implements Policy {
  CompetentPolicy(this.build);

  /// tall: efficiency; wide: mobility and Trail Song; strong: strength and
  /// Tempered Hide; auto: by origin.
  final String build;

  @override
  String get name => 'competent';

  /// Sticky: once a society runs short of cohesion, stay compact.
  bool compact = false;

  static const builds = {
    'tall': ['slow_burn', 'thrift_cells', 'common_larder', 'quiet_metabolism'],
    'wide': ['drift_cilia', 'stride_frame', 'trail_song', 'cliff_grip'],
    'strong': ['stone_sinew', 'basalt_bulk', 'crag_plates', 'tempered_hide'],
  };

  static const strengthGenes = {'stone_sinew', 'basalt_bulk', 'crag_plates'};

  /// Share of the player's population living alongside a rival.
  double contested(Model m) {
    final total = m.pTotal;
    if (total <= 0) return 0;
    var shared = 0.0;
    for (final p in m.pops.where((p) => p.s.isPlayer)) {
      if (m.pops.any((q) => !q.s.isPlayer && q.region == p.region)) {
        shared += p.size;
      }
    }
    final predatorComing = m.species.any((s) => s.predator && (s.present || s.scheduled));
    return predatorComing ? math.max(shared / total, 0.3) : shared / total;
  }

  static const societyPath = [
    'spark_nodes',
    'kin_bonds',
    'signal_glow',
    'echo_lattice',
    'thought_web',
  ];

  static const heatChain = ['ember_skin', 'heat_vents', 'furnace_core'];
  static const coldChain = ['frost_lattice', 'ice_mantle', 'still_heart'];

  String resolvedBuild(Model m) {
    if (build != 'auto') return build;
    return switch (m.player.origin!.id) {
      'air' => 'wide',
      'earth' => 'strong',
      'fire' => 'strong',
      _ => 'tall',
    };
  }

  /// Smallest resistance level that leaves at most 15% of the population
  /// stressed, for the climate now or the one warned for next epoch.
  (int heat, int cold) requiredThermal(Model m) {
    // A society short of cohesion tolerates stressed fringe populations
    // (and so drops the genes that hold them) to stay compact.
    if (m.stage == 2 && m.cohesionTarget < m.c.k('cMin') + 0.03) {
      compact = true;
    }
    if (m.stage >= 3) compact = false;
    final tolerate = compact ? 0.35 : 0.15;
    var warnedDelta = 0;
    for (final ins in m.warned) {
      for (final fx in ins.def.effects) {
        if (fx['kind'] == 'global_climate') warnedDelta += fx['delta'] as int;
      }
    }
    final total = m.pTotal;
    final heatNeed = <int, double>{}, coldNeed = <int, double>{};
    for (final p in m.pops.where((p) => p.s.isPlayer && p.size >= 3)) {
      final r = m.regions[p.region];
      final lim = m.c.ki('tEffLimit');
      final now = m.tEff(r);
      final next = (now + warnedDelta).clamp(-lim, lim);
      final hot = math.max(math.max(0, now), math.max(0, next));
      final cold = math.max(math.max(0, -now), math.max(0, -next));
      heatNeed[hot] = (heatNeed[hot] ?? 0) + p.size;
      coldNeed[cold] = (coldNeed[cold] ?? 0) + p.size;
    }
    int level(Map<int, double> need) {
      for (var l = 0; l <= 3; l++) {
        var above = 0.0;
        need.forEach((k, v) {
          if (k > l) above += v;
        });
        if (above <= tolerate * total) return l;
      }
      return 3;
    }

    return (level(heatNeed), level(coldNeed));
  }

  List<String> wishList(Model m) {
    final wish = <String>[];
    final (heat, cold) = requiredThermal(m);
    final p = m.player;
    void chain(List<String> ids, String trait, int want) {
      var have = m.lvl(p, trait) + m.developingOf(p, trait);
      for (final id in ids) {
        if (have >= want) break;
        if (p.owned.contains(id) || p.progress.any((x) => x.id == id)) continue;
        wish.add(id);
        have++;
      }
    }

    chain(heatChain, 'heat_resistance', heat);
    chain(coldChain, 'cold_resistance', cold);
    final b = resolvedBuild(m);
    // Reach: rough home terrain makes mobility worth it for any build.
    final pops = m.pops.where((x) => x.s.isPlayer).toList();
    final total = m.pTotal;
    if (total > 0) {
      var reach = 0.0;
      for (final x in pops) {
        reach += x.size * x.reach;
      }
      reach /= total;
      if (reach < 0.8 && m.lvl(p, 'mobility') < 2) {
        wish.addAll(['drift_cilia', 'stride_frame']);
      }
    }
    final fight = contested(m) >= 0.2;
    if (fight) wish.add('stone_sinew');
    final start = total >= 0.6 * m.c.k('pComplex') || m.stage >= 1;
    if (start) wish.addAll(societyPath);
    // Prepare cohesion before the society forms when spread wide.
    final settled = m.pops.where((x) => x.s.isPlayer && x.settled).length;
    if (m.stage == 1 && m.lvl(p, 'intelligence') >= 2 && settled > 4) {
      wish.add('rooted_kin');
    }
    // The build's first two genes come right after the society path.
    for (final id in builds[b]!.take(2)) {
      if (strengthGenes.contains(id) && !fight && b != 'strong') continue;
      wish.add(id);
    }
    if (m.stage >= 2) {
      if (m.cohesionTarget < m.c.k('cMin') + 0.08 || m.cohesion < m.c.k('cMin')) {
        wish.addAll(['rooted_kin', 'chorus', 'slow_burn', 'thrift_cells',
            'common_larder']);
      }
      wish.add('far_mind');
    }
    for (final id in builds[b]!) {
      if (strengthGenes.contains(id) && !fight && b != 'strong') continue;
      wish.add(id);
    }
    if (fight) wish.addAll(['stone_sinew', 'basalt_bulk']);
    if (b == 'strong' && !fight) wish.addAll(['slow_burn', 'thrift_cells']);
    if (m.stage >= 2) wish.addAll(['chorus', 'rooted_kin']);
    return wish;
  }

  @override
  void decide(Model m) {
    if (m.tick % m.tpe == 1) _drops(m);
    if (m.tick % 3 != 0) return;
    for (final id in wishList(m)) {
      final g = m.c.geneById[id]!;
      final why = m.whyNot(g);
      if (why == null) {
        m.buy(id);
        return;
      }
      // Wait for the top eligible wish rather than spend on a lower one.
      if (why == 'not_enough_ep' || why == 'no_free_slot') return;
    }
  }

  void _drops(Model m) {
    final (heat, cold) = requiredThermal(m);
    final p = m.player;
    final bias = p.origin!.bias;
    for (final (trait, want) in [('heat_resistance', heat), ('cold_resistance', cold)]) {
      final minimum = bias == trait ? 1 : 0;
      if (m.lvl(p, trait) > math.max(want, minimum)) {
        // keep combination parents
        final top = p.owned.reversed
            .where((g) => m.c.geneById[g]!.trait == trait)
            .firstOrNull;
        if (top == null) continue;
        if (p.owned.any((g) => m.c.geneById[g]!.requires.contains(top))) {
          continue;
        }
        m.drop(trait);
      }
    }
  }

  @override
  bool answerOffer(Model m, String gene, J drawback) {
    if (!wishList(m).contains(gene)) return false;
    if (drawback['kind'] == 'population_loss' && m.pTotal < 150) return false;
    return true;
  }
}

/// Buys nothing, rejects every offer: how gentle is the world on its own?
final class IdlePolicy implements Policy {
  @override
  String get name => 'idle';
  @override
  void decide(Model m) {}
  @override
  bool answerOffer(Model m, String gene, J drawback) => false;
}
