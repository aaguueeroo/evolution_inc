// Scripted players for the batch simulator (architecture §18; behaviour from
// docs/design/04-balance-report.md §2.3). They see what a player sees: the
// snapshot and the events of the last tick. Each has its own random stream,
// so a policy change never changes the world's randomness.

import 'package:evolution_inc/app/decline_advice.dart' show helpsMost;
import 'package:evolution_inc/app/decline_watch.dart';
import 'package:evolution_inc/app/gene_advice.dart';
import 'package:evolution_inc/sim/sim.dart';

/// A small seeded stream for policies (splitmix64 over 32-bit halves, so it
/// is the same on every platform and Dart version).
final class PolicyRandom {
  PolicyRandom(int seed) : _state = seed & 0xffffffff;

  int _state;

  /// Uniform in [0, 1).
  double next() {
    _state = (_state + 0x9e3779b9) & 0xffffffff;
    var z = _state;
    z = ((z ^ (z >>> 16)) * 0x85ebca6b) & 0xffffffff;
    z = ((z ^ (z >>> 13)) * 0xc2b2ae35) & 0xffffffff;
    z = z ^ (z >>> 16);
    return z / 0x100000000;
  }

  int below(int n) => (next() * n).floor().clamp(0, n - 1);
}

abstract interface class Policy {
  String get name;

  /// The commands to submit before the next tick.
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r);
}

/// How a scripted player collects pickups (spec PICK): each is decided once,
/// when first seen, with [probability], and collected [_delayTicks] later. A
/// [late] player collects at the last moment instead, as the accessibility
/// setting does, and leaves new-region pickups to pay themselves.
final class PickupCollector {
  PickupCollector({required this.probability, required this.late});

  /// Of each policy, unless the command line overrides it.
  static const byPolicy = {'random': 0.5, 'greedy': 0.8, 'competent': 0.9, 'reader': 0.8, 'guided': 0.8, 'advised': 0.8, 'idle': 0.0};
  static const _delayTicks = 5;

  final double probability;
  final bool late;

  /// Pickup id → the tick to collect it at; null for one left alone.
  final Map<int, int?> _plan = {};

  /// [r] is a stream of its own, so purchases keep their draws.
  List<Command> decide(Snapshot s, PolicyRandom r) {
    final out = <Command>[];
    for (final p in s.pickups) {
      if (late && p.kind == PickupKind.newRegion) continue;
      final at = _plan.putIfAbsent(p.id, () {
        if (r.next() >= probability) return null;
        final last = s.tick + p.ticksLeft - 1;
        return late || last < s.tick + _delayTicks ? last : s.tick + _delayTicks;
      });
      if (at != null && s.tick >= at) out.add(CollectPickup(p.id));
    }
    return out;
  }
}

/// The offer on the table, answered once.
mixin _OfferOnce {
  int? _answered;

  bool _fresh(OfferView o) {
    if (_answered == o.expiresAt) return false;
    _answered = o.expiresAt;
    return true;
  }
}

/// About every 12 s buys a random affordable gene; never drops; answers
/// offers by coin flip. A player tapping without reading.
final class RandomPolicy with _OfferOnce implements Policy {
  @override
  String get name => 'random';

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) {
    final out = <Command>[];
    if (s.offer case final o? when o.acceptable && _fresh(o)) out.add(AnswerOffer(accept: r.next() < 0.5));
    if (r.next() <= 0.08) {
      final options = s.genes.where((g) => g.affordable).toList();
      if (options.isNotEmpty) out.add(BuyGene(options[r.below(options.length)].id));
    }
    return out;
  }
}

/// As soon as it can, buys the affordable gene the fit preview says helps
/// the most of its population right now; when none helps, follows the stage
/// checklist. Never drops; accepts every offer. Reads numbers, not ahead.
final class GreedyPolicy with _OfferOnce implements Policy {
  static const checklist = ['spark_nodes', 'kin_bonds', 'signal_glow', 'echo_loops', 'thought_web', 'far_mind', 'chorus'];

  @override
  String get name => 'greedy';

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) {
    final out = <Command>[];
    if (s.offer case final o? when o.acceptable && _fresh(o)) out.add(const AnswerOffer(accept: true));
    if (s.tick % 5 != 0) return out;
    final sizes = {
      for (final region in s.regions)
        for (final p in region.populations)
          if (p.species == SpeciesId.player) region.id: p.size,
    };
    double weigh(List<RegionId> regions) => regions.fold(0.0, (a, id) => a + (sizes[id] ?? 0));
    GeneView? best;
    var top = 0.0;
    for (final g in s.genes.where((g) => g.affordable)) {
      final p = g.preview;
      if (p == null) continue;
      final gain = weigh(p.helpedRegions) - weigh(p.hurtRegions);
      if (gain > top + 1e-9 || (best != null && (gain - top).abs() <= 1e-9 && gain > 0 && g.cost! < best.cost!)) {
        top = gain;
        best = g;
      }
    }
    if (best != null) return out..add(BuyGene(best.id));
    for (final id in checklist) {
      final g = s.genes.firstWhere((g) => g.id.value == id);
      if (g.affordable) return out..add(BuyGene(g.id));
    }
    return out;
  }
}

/// A plan a competent player could follow (balance report §2.3): thermal
/// levels for the climate now or warned, dropped when no longer needed;
/// Mobility when reach is short; Stone Sinew against rivals; the society path
/// once the population nears Complex life; a build; cohesion and knowledge
/// genes in Society. Accepts offers for genes it wants.
final class CompetentPolicy with _OfferOnce implements Policy {
  CompetentPolicy(this.content, this.origin, this.build);

  final ContentCatalog content;
  final OriginId origin;

  /// tall, wide, strong, or auto: the build that suits the origin best on
  /// Normal (docs/design/04d-pacing-audit.md §10).
  final String build;

  @override
  String get name => 'competent';

  /// Sticky: once a society runs short of cohesion, stay compact.
  bool _compact = false;
  bool _predatorWarned = false;

  static const builds = {
    'tall': ['slow_burn', 'thrift_cells', 'common_larder', 'quiet_metabolism'],
    'wide': ['rowing_cilia', 'stride_frame', 'trail_song', 'cliff_grip'],
    'strong': ['stone_sinew', 'basalt_bulk', 'crag_plates', 'tempered_hide'],
  };
  static const strengthGenes = {'stone_sinew', 'basalt_bulk', 'crag_plates'};
  static const societyPath = ['spark_nodes', 'kin_bonds', 'signal_glow', 'echo_loops', 'thought_web'];
  static const heatChain = ['ember_skin', 'heat_vents', 'furnace_core'];
  static const coldChain = ['frost_lattice', 'ice_mantle', 'glacier_core'];

  Balance get _b => content.balance;

  String get resolvedBuild {
    if (build != 'auto') return build;
    return switch (origin.value) {
      'water' => 'wide',
      _ => 'strong',
    };
  }

  Iterable<(RegionView, PopulationView)> _mine(Snapshot s) sync* {
    for (final r in s.regions) {
      for (final p in r.populations) {
        if (p.species == SpeciesId.player) yield (r, p);
      }
    }
  }

  int _level(Snapshot s, TraitId t) => s.species.first.levels[t] ?? 0;

  int _developing(Snapshot s, TraitId t) => s.species.first.developing
      .where((d) => !d.drop && content.geneById[GeneId(d.target)]?.trait == t)
      .length;

  GeneView _gene(Snapshot s, String id) => s.genes.firstWhere((g) => g.id.value == id);

  bool _has(Snapshot s, String id) => switch (_gene(s, id).display) {
        GeneDisplay.owned || GeneDisplay.developing || GeneDisplay.dropping => true,
        _ => false,
      };

  /// Share of the player's population living alongside a rival (at least
  /// 0.3 once the predator is here or warned).
  double _contested(Snapshot s) {
    final total = s.playerTotal;
    if (total <= 0) return 0;
    var shared = 0.0;
    for (final (r, p) in _mine(s)) {
      if (r.populations.any((q) => q.species != SpeciesId.player)) shared += p.size;
    }
    final predator = content.rivals.firstWhere((x) => x.predator).id.value;
    final here = s.species.any((x) => x.id.value == predator && x.present);
    final share = shared / total;
    return here || _predatorWarned ? (share > 0.3 ? share : 0.3) : share;
  }

  /// Smallest resistance levels that leave at most 15% of the population
  /// stressed, now or under the warned global climate.
  (int heat, int cold) _requiredThermal(Snapshot s) {
    final society = s.society;
    if (s.stage == Stage.society && society != null && society.cohesionTarget < _b.cMin + 0.03) _compact = true;
    if (s.stage == Stage.civilization) _compact = false;
    final tolerate = _compact ? 0.35 : 0.15;
    var warned = 0;
    for (final e in s.events.where((e) => e.phase == EventPhase.warned)) {
      for (final x in content.eventById[e.event]!.effects) {
        if (x is GlobalClimateEffect) warned += x.delta;
      }
    }
    final heatNeed = <int, double>{}, coldNeed = <int, double>{};
    for (final (r, p) in _mine(s)) {
      if (p.size < 3) continue;
      final now = r.dials.temperature;
      final next = (now + warned).clamp(-_b.tEffLimit, _b.tEffLimit);
      final hot = [0, now, next].reduce((a, b) => a > b ? a : b);
      final cold = [0, -now, -next].reduce((a, b) => a > b ? a : b);
      heatNeed[hot] = (heatNeed[hot] ?? 0) + p.size;
      coldNeed[cold] = (coldNeed[cold] ?? 0) + p.size;
    }
    int level(Map<int, double> need) {
      for (var l = 0; l <= 3; l++) {
        var above = 0.0;
        need.forEach((k, v) {
          if (k > l) above += v;
        });
        if (above <= tolerate * s.playerTotal) return l;
      }
      return 3;
    }

    return (level(heatNeed), level(coldNeed));
  }

  /// A build gene whose preview hurts more of the player's populations than
  /// it helps: an attentive player reads the gene sheet and waits (Mobility
  /// pays only on rough ground, Strength only against rivals).
  bool _previewHurts(Snapshot s, String id) {
    final p = _gene(s, id).preview;
    return p != null && p.hurt > p.helped;
  }

  List<String> wishList(Snapshot s) {
    final wish = <String>[];
    final (heat, cold) = _requiredThermal(s);
    void chain(List<String> ids, TraitId trait, int want) {
      var have = _level(s, trait) + _developing(s, trait);
      for (final id in ids) {
        if (have >= want) break;
        if (_has(s, id)) continue;
        wish.add(id);
        have++;
      }
    }

    chain(heatChain, Traits.heatResistance, heat);
    chain(coldChain, Traits.coldResistance, cold);
    final b = resolvedBuild;
    final total = s.playerTotal;
    if (total > 0) {
      final reach = _mine(s).fold(0.0, (a, x) => a + x.$2.size * x.$2.reach) / total;
      if (reach < 0.8 && _level(s, Traits.mobility) < 2) wish.addAll(['rowing_cilia', 'stride_frame']);
    }
    final fight = _contested(s) >= 0.2;
    if (fight) wish.add('stone_sinew');
    if (total >= 0.6 * _b.pComplex || s.stage >= Stage.complexLife) wish.addAll(societyPath);
    final settled = _mine(s).where((x) => x.$2.settled).length;
    if (s.stage == Stage.complexLife && _level(s, Traits.intelligence) >= 2 && settled > 4) wish.add('rooted_kin');
    for (final id in builds[b]!.take(2)) {
      if (strengthGenes.contains(id) && !fight && b != 'strong') continue;
      if (_previewHurts(s, id)) continue;
      wish.add(id);
    }
    final society = s.society;
    if (s.stage >= Stage.society) {
      if (society != null && (society.cohesionTarget < _b.cMin + 0.08 || society.cohesion < _b.cMin)) {
        wish.addAll(['rooted_kin', 'chorus', 'slow_burn', 'thrift_cells', 'common_larder']);
      }
      wish.add('far_mind');
    }
    for (final id in builds[b]!) {
      if (strengthGenes.contains(id) && !fight && b != 'strong') continue;
      if (_previewHurts(s, id)) continue;
      wish.add(id);
    }
    if (fight) wish.addAll(['stone_sinew', 'basalt_bulk']);
    if (b == 'strong' && !fight) wish.addAll(['slow_burn', 'thrift_cells']);
    if (s.stage >= Stage.society) wish.addAll(['chorus', 'rooted_kin']);
    return wish;
  }

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) {
    final predator = content.rivals.firstWhere((x) => x.predator).id;
    if (events.any((e) => e is RivalWarned && e.rival == predator)) _predatorWarned = true;
    final out = <Command>[];
    if (s.offer case final o? when o.acceptable && _fresh(o)) {
      final drawback = _b.offerDrawbacks.firstWhere((d) => d.id == o.drawback);
      final wanted = wishList(s).contains(o.gene.value);
      out.add(AnswerOffer(accept: wanted && !(drawback is PopulationLossDrawback && s.playerTotal < 150)));
    }
    if (s.tick % s.ticksPerEpoch == 1) out.addAll(_drops(s));
    if (s.tick % 3 != 0) return out;
    for (final id in wishList(s)) {
      final g = _gene(s, id);
      if (g.affordable) return out..add(BuyGene(g.id));
      // Wait for the top eligible wish rather than spend on a lower one.
      if (g.blockedBy == RejectionReason.notEnoughEp || g.blockedBy == RejectionReason.noFreeSlot) return out;
    }
    return out;
  }

  List<Command> _drops(Snapshot s) {
    final (heat, cold) = _requiredThermal(s);
    final bias = content.originById[origin]!.traitBias;
    return [
      for (final (trait, want) in [(Traits.heatResistance, heat), (Traits.coldResistance, cold)])
        if (_level(s, trait) > (want > (bias == trait ? 1 : 0) ? want : (bias == trait ? 1 : 0))) DropGene(trait),
    ];
  }
}

/// Whether the preview says a gene is good for the society (CR-09).
bool servesSociety(SocietyEffect e) => e.requirement != null || e.startsKnowledge || e.knowledge > 0 || e.cohesion > 0;

/// Whether the stage checklist still asks for the trait of [gene].
bool nextStageAsks(GeneId gene, Snapshot s, ContentCatalog content) =>
    s.stageProgress.checks.any((k) => k.kind == StageCheckKind.trait && !k.met && k.trait == content.geneById[gene]!.trait);

/// Whether an offer's card looks good to a first-time player: it helps at
/// least as many populations as it hurts, or the next stage asks for it.
bool cardTempts(OfferView o, Snapshot s, ContentCatalog content) =>
    (o.preview != null && helpsMost(o.preview!)) || nextStageAsks(o.gene, s, content);

/// A first-time player who trusts the gene sheet: buys the affordable gene
/// whose preview helps the most populations net, else one the next stage's
/// checklist asks for; otherwise waits. Never drops; takes an offer only when
/// its card helps at least as many populations as it hurts. This is how the
/// first full playtest went (docs/design/04d-pacing-audit.md §2).
final class ReaderPolicy with _OfferOnce implements Policy {
  ReaderPolicy(this.content, {this.guided = false});

  final ContentCatalog content;

  /// Also reads what the preview says a gene does for the society (CR-09).
  final bool guided;

  @override
  String get name => guided ? 'guided' : 'reader';

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) {
    final out = <Command>[];
    if (s.offer case final o? when o.acceptable && _fresh(o)) {
      out.add(AnswerOffer(accept: cardTempts(o, s, content) || (guided && servesSociety(o.society))));
    }
    // Looks at the Genes screen every 10 s or so.
    if (s.tick % 10 != 0) return out;
    // Told that cohesion is too low, looks for a gene that raises it first,
    // and saves for it when it can't pay yet.
    if (guided && _shortOfCohesion(s)) {
      final cures = [
        for (final g in s.genes)
          if (g.society.cohesion > 0 && !g.society.lacksCohesion && (g.affordable || g.blockedBy == RejectionReason.notEnoughEp)) g,
      ];
      if (cures.isNotEmpty) {
        final cure = cures.where((g) => g.affordable).firstOrNull;
        if (cure != null) out.add(BuyGene(cure.id));
        return out;
      }
    }
    GeneView? best;
    var top = 0;
    for (final g in s.genes.where((g) => g.affordable)) {
      final p = g.preview;
      if (p != null && p.helped - p.hurt > top) {
        top = p.helped - p.hurt;
        best = g;
      }
    }
    best ??= s.genes
        .where((g) => g.affordable && (nextStageAsks(g.id, s, content) || (guided && servesSociety(g.society))))
        .firstOrNull;
    if (best != null) out.add(BuyGene(best.id));
    return out;
  }

  /// The Stage tab or a gene's card says so.
  static bool _shortOfCohesion(Snapshot s) => switch (s.society) {
        final society? => society.status != SocietyStatus.civilized && society.cohesionTarget < society.cohesionNeeded,
        null => s.genes.any((g) => g.society.lacksCohesion),
      };
}

/// The same first-time player, who takes the game's advice instead of reading
/// the gene sheets: develops the first of the good picks of the Genes screen,
/// and saves for it while it can't be paid for. This is how the advice is
/// proven (spec gene-trees-ui): it must do better than [ReaderPolicy].
final class AdvisedPolicy with _OfferOnce implements Policy {
  AdvisedPolicy(this.content);

  final ContentCatalog content;
  final DeclineWatch _watch = DeclineWatch();

  @override
  String get name => 'advised';

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) {
    _watch.observe(StepResult(s, events));
    final out = <Command>[];
    if (s.offer case final o? when o.acceptable && _fresh(o)) out.add(AnswerOffer(accept: cardTempts(o, s, content)));
    if (s.tick % 10 != 0) return out;
    final first = bestPicks(s, content, decline: _watch.current).firstOrNull?.gene;
    if (first != null && first.affordable) out.add(BuyGene(first.id));
    return out;
  }
}

/// Buys nothing and lets offers expire: how gentle is the world on its own?
final class IdlePolicy implements Policy {
  @override
  String get name => 'idle';

  @override
  List<Command> decide(Snapshot s, List<SimEvent> events, PolicyRandom r) => const [];
}
