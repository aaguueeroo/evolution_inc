import 'dart:math' show max, min, sqrt;

import '../ids.dart';
import '../run_types.dart' show Difficulty;
import 'content_catalog.dart';
import 'defs.dart';

enum IssueLevel { error, warning, info }

/// One finding of the validator, tagged with its rule (schemas/README.md).
final class ContentIssue {
  const ContentIssue(this.rule, this.level, this.message);

  final String rule;
  final IssueLevel level;
  final String message;

  @override
  String toString() => '${level.name.toUpperCase()} $rule: $message';
}

/// The cross-file content rules V-01..V-22 (docs/design/schemas/README.md).
/// Shapes and structural ranges are checked while parsing (ContentCatalog).
final class ContentValidator {
  ContentValidator(this.c);

  final ContentCatalog c;
  final _issues = <ContentIssue>[];

  /// Schema versions this loader reads (V-19).
  static const supportedSchemaVersions = {1};

  static List<ContentIssue> validate(ContentCatalog c) => (ContentValidator(c).._run())._issues;

  Balance get b => c.balance;

  void _error(String rule, String msg) => _issues.add(ContentIssue(rule, IssueLevel.error, msg));
  void _warn(String rule, String msg) => _issues.add(ContentIssue(rule, IssueLevel.warning, msg));
  void _info(String rule, String msg) => _issues.add(ContentIssue(rule, IssueLevel.info, msg));

  void _run() {
    _v01();
    _v02();
    _v03();
    _v04();
    _v05();
    _v06();
    _v07();
    _v08();
    _v09();
    _v10();
    _v11();
    _v12();
    _v13();
    _v14();
    _v15();
    _v16();
    _v17();
    _v18();
    _v19();
    _v20();
    _v21();
    _v22();
  }

  // ---- world ----------------------------------------------------------------

  void _v01() {
    if (c.regions.length != 7) _error('V-01', 'expected 7 regions, found ${c.regions.length}');
    _unique('V-01', 'region', c.regions.map((r) => r.id.value));
  }

  void _v02() {
    _unique('V-02', 'route', c.routes.map((r) => r.id.value));
    final pairs = <String>{};
    for (final r in c.routes) {
      if (!c.regionById.containsKey(r.a) || !c.regionById.containsKey(r.b)) {
        _error('V-02', 'route ${r.id.value} joins a region that does not exist');
      }
      if (r.a == r.b) _error('V-02', 'route ${r.id.value} joins a region to itself');
      final key = ([r.a.value, r.b.value]..sort()).join('|');
      if (!pairs.add(key)) _error('V-02', 'route ${r.id.value} repeats the pair ${r.a.value}–${r.b.value}');
    }
    if (c.routes.length < 8 || c.routes.length > 12) {
      _error('V-02', 'expected 8–12 routes, found ${c.routes.length}');
    }
  }

  void _v03() {
    final usable = <RouteId>{
      for (final r in c.routes)
        if (r.open) r.id,
      for (final s in c.routeSchedule)
        if (c.eventById[s.event]?.effects.whereType<RouteEffect>().any((e) => e.open) ?? false) s.route,
    };
    for (final o in c.origins) {
      for (final start in c.regions.where((r) => r.matches(o.startRule))) {
        final seen = {start.id};
        final queue = [start.id];
        while (queue.isNotEmpty) {
          final at = queue.removeLast();
          for (final r in c.routes) {
            if (!usable.contains(r.id)) continue;
            final next = r.other(at);
            if (next != null && seen.add(next)) queue.add(next);
          }
        }
        for (final r in c.regions) {
          if (!seen.contains(r.id)) {
            _error('V-03', '${r.id.value} cannot be reached from ${o.id.value}\'s start ${start.id.value}');
          }
        }
      }
    }
  }

  void _v04() {
    final era = b.epochsPerEra;
    final referenced = <EventId>{};
    for (final s in c.climateSchedule) {
      referenced.add(s.event);
      final e = c.eventById[s.event];
      if (e == null || !e.scheduled || e.target.kind != TargetKind.world || !e.effects.any((x) => x is GlobalClimateEffect)) {
        _error('V-04', 'climate schedule entry ${s.event.value} must be a scheduled world event with a global_climate effect');
      }
      _scheduleWindow(s.event, s.epoch, s.jitterEpochs, era);
    }
    var opens = 0, closes = 0;
    final windows = <RouteId, List<(int, int)>>{};
    for (final s in c.routeSchedule) {
      referenced.add(s.event);
      final e = c.eventById[s.event];
      final effect = e?.effects.whereType<RouteEffect>().firstOrNull;
      if (e == null || !e.scheduled || e.target.kind != TargetKind.route || effect == null) {
        _error('V-04', 'route schedule entry ${s.event.value} must be a scheduled route event with a route effect');
      } else {
        effect.open ? opens++ : closes++;
        final w = (s.epoch - s.jitterEpochs, s.epoch + s.jitterEpochs + e.durationEpochs);
        for (final other in windows[s.route] ?? const <(int, int)>[]) {
          if (w.$1 <= other.$2 && other.$1 <= w.$2) {
            _error('V-04', 'route schedule windows overlap on ${s.route.value}');
          }
        }
        (windows[s.route] ??= []).add(w);
      }
      if (!c.routeById.containsKey(s.route)) _error('V-04', 'route schedule names unknown route ${s.route.value}');
      _scheduleWindow(s.event, s.epoch, s.jitterEpochs, era);
    }
    if (opens == 0 || closes == 0) _error('V-04', 'the route schedule needs at least one opening and one closing');
    if (c.routeSchedule.length != 2) _warn('V-04', 'expected 2 route schedule entries, found ${c.routeSchedule.length}');
    for (final e in c.events.where((e) => e.scheduled)) {
      if (!referenced.contains(e.id)) _warn('V-04', 'scheduled event ${e.id.value} is never scheduled');
    }
  }

  void _scheduleWindow(EventId event, int epoch, int jitter, int era) {
    if (epoch + jitter > era - 1 || epoch - jitter < 1) {
      _error('V-04', '${event.value} at epoch $epoch ± $jitter falls outside 1..${era - 1}');
    }
  }

  // ---- origins and traits --------------------------------------------------

  void _v05() {
    const ids = ['air', 'fire', 'earth', 'water'];
    final got = c.origins.map((o) => o.id.value).toList();
    if (got.length != 4 || !ids.every(got.contains)) _error('V-05', 'origins must be exactly ${ids.join(', ')}; found ${got.join(', ')}');
    final first = c.origins.where((o) => o.firstEra).map((o) => o.id.value).toList();
    if (first.length > 1) _error('V-05', 'only one origin can be the good one for a first era; found ${first.join(', ')}');
    final startSets = <String, OriginId>{};
    for (final o in c.origins) {
      if (!c.traitById.containsKey(o.traitBias)) _error('V-05', '${o.id.value} biases unknown trait ${o.traitBias.value}');
      final starts = c.regions.where((r) => r.matches(o.startRule)).map((r) => r.id.value).toList();
      if (starts.isEmpty) _error('V-05', '${o.id.value}\'s start rule matches no region on normal dials');
      final key = starts.join(',');
      final twin = startSets[key];
      if (twin != null) _warn('V-05', '${o.id.value} and ${twin.value} have the same start regions');
      startSets[key] = o.id;
      _info('V-05', 'origin ${o.id.value} starts in: $key');
      final a = o.ability;
      if (a is PrivateFoodAbility && !c.regions.any((r) => _dialOf(r, a.dial) >= a.min)) {
        _warn('V-05', '${o.id.value}\'s private food applies in no region');
      }
      if (a is DevSpeedAbility) {
        for (final t in a.traits) {
          if (!c.traitById.containsKey(t)) _error('V-05', '${o.id.value}\'s ability names unknown trait ${t.value}');
        }
      }
    }
  }

  void _v06() {
    const max = {
      'heat_resistance': 3, 'cold_resistance': 3, 'mobility': 3, 'efficiency': 3, //
      'strength': 3, 'intelligence': 4, 'cooperation': 2, 'communication': 2,
    };
    final got = c.traits.map((t) => t.id.value).toList();
    if (got.length != 8 || !max.keys.every(got.contains)) _error('V-06', 'traits must be exactly the 8 core traits');
    for (final t in c.traits) {
      final social = t.id == Traits.cooperation || t.id == Traits.communication;
      if (t.social != social) _error('V-06', '${t.id.value} has the wrong kind');
      final m = max[t.id.value];
      if (m != null && t.maxLevel != m) _error('V-06', '${t.id.value} maxLevel ${t.maxLevel} is not the core $m');
    }
  }

  // ---- genes ---------------------------------------------------------------

  void _v07() {
    _unique('V-07', 'gene', c.genes.map((g) => g.id.value));
    final others = {
      ...c.regions.map((r) => r.id.value), ...c.routes.map((r) => r.id.value),
      ...c.origins.map((o) => o.id.value), ...c.traits.map((t) => t.id.value),
      ...c.trees.map((t) => t.id.value), ...c.events.map((e) => e.id.value),
      ...c.rivals.map((r) => r.id.value),
    };
    for (final g in c.genes) {
      if (others.contains(g.id.value)) _error('V-07', 'gene id ${g.id.value} is also another content id');
      if (!c.treeById.containsKey(g.tree)) _error('V-07', '${g.id.value} is in unknown tree ${g.tree.value}');
      for (final p in g.requires) {
        final parent = c.geneById[p];
        if (parent == null) {
          _error('V-07', '${g.id.value} requires unknown gene ${p.value}');
          continue;
        }
        if (g.tier < parent.tier) _error('V-07', '${g.id.value} has a lower tier than its parent ${p.value}');
        if (g.stage < parent.stage) _error('V-07', '${g.id.value} opens before its parent ${p.value}');
      }
      if (g.combination && g.requires.length == 2 &&
          (_ancestors(g.requires[0]).contains(g.requires[1]) || _ancestors(g.requires[1]).contains(g.requires[0]))) {
        _error('V-07', 'combination ${g.id.value}: one parent is an ancestor of the other');
      }
    }
    for (final g in c.genes) {
      if (_ancestors(g.id).contains(g.id)) _error('V-07', '${g.id.value} is in a requires cycle');
    }
  }

  Set<GeneId> _ancestors(GeneId id) {
    final seen = <GeneId>{};
    final stack = [...?c.geneById[id]?.requires];
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      if (seen.add(p)) stack.addAll(c.geneById[p]?.requires ?? const []);
    }
    return seen;
  }

  void _v08() {
    for (final t in c.traits) {
      final raising = c.genes.where((g) => g.trait == t.id).toList();
      if (raising.length > t.maxLevel) _error('V-08', '${raising.length} genes raise ${t.id.value} but its max is ${t.maxLevel}');
      for (final o in c.origins.where((o) => o.traitBias == t.id)) {
        final buyable = t.maxLevel - 1;
        final chain = [...raising]..sort((x, y) => x.tier != y.tier ? x.tier.compareTo(y.tier) : x.index.compareTo(y.index));
        for (final g in chain.skip(buyable)) {
          _info('V-08', '${g.id.value} cannot be bought by origin ${o.id.value} (bias ${t.id.value})');
        }
      }
    }
    // Reachable: every parent exists and the graph is acyclic (V-07), so every
    // gene can be reached from a root; a parent gated later than its child
    // would make the child unbuyable (also V-07).
  }

  void _v09() {
    for (final g in c.genes) {
      for (final l in LocalizedText.languages) {
        if (g.goodWhen.inLanguage(l).trim().isEmpty || g.badWhen.inLanguage(l).trim().isEmpty) {
          _error('V-09', '${g.id.value} needs good when and bad when in "$l"');
        }
      }
    }
  }

  void _v10() {
    for (final g in c.genes) {
      final t = g.trait;
      if (t != null) {
        if ((c.traitById[t]?.upkeepPerLevel ?? 0) <= 0) _error('V-10', '${g.id.value} raises ${t.value}, which costs no upkeep');
        if (g.upkeep != null) _error('V-10', '${g.id.value} raises a trait and must not have its own upkeep');
      } else if ((g.upkeep ?? 0) <= 0) {
        _error('V-10', '${g.id.value} raises no trait and needs upkeep > 0');
      }
    }
  }

  void _v11() {
    var combos = 0;
    for (final g in c.genes) {
      final levels = g.effects.whereType<TraitLevelEffect>().length;
      if (levels > 1) _error('V-11', '${g.id.value} has more than one trait_level effect');
      if (g.combination) {
        combos++;
        if (levels > 0) _error('V-11', 'combination ${g.id.value} must not raise a trait');
        if (g.requires.length != 2) _error('V-11', 'combination ${g.id.value} needs exactly 2 parents');
      } else if (g.requires.length > 1) {
        _error('V-11', '${g.id.value} has ${g.requires.length} parents but is not a combination');
      }
      if (g.effects.isEmpty) _error('V-11', '${g.id.value} has no effect');
      final keys = <ModifierKey>{};
      for (final m in g.modifiers) {
        if (!keys.add(m.key)) _error('V-11', '${g.id.value} has two ${m.key.id} modifiers');
      }
      for (final e in g.effects.whereType<TraitLevelEffect>()) {
        if (!c.traitById.containsKey(e.trait)) _error('V-11', '${g.id.value} raises unknown trait ${e.trait.value}');
      }
    }
    if (combos < 2 || combos > 3) _warn('V-11', 'expected 2–3 combination genes, found $combos');
    for (final t in c.trees) {
      if (!c.genes.any((g) => g.tree == t.id && g.requires.isEmpty)) _error('V-11', 'tree ${t.id.value} has no root gene');
    }
    final n = c.genes.length;
    if (n < 20 || n > 32) {
      _error('V-11', 'expected 20–32 genes, found $n');
    } else if (n < 23 || n > 27) {
      _warn('V-11', 'plan asks for ~25 genes, found $n');
    }
  }

  void _v12() {
    for (final t in c.traits) {
      if (!c.genes.any((g) => g.trait == t.id)) _error('V-12', 'no gene raises ${t.id.value}');
    }
  }

  // ---- events --------------------------------------------------------------

  void _v13() {
    _unique('V-13', 'event', c.events.map((e) => e.id.value));
    final era = b.epochsPerEra;
    for (final e in c.events) {
      final kind = e.target.kind;
      for (final x in e.effects) {
        final fits = switch (x) {
          GlobalClimateEffect() => kind == TargetKind.world,
          RouteEffect() => kind == TargetKind.route,
          DialDeltaEffect() || StockFractionEffect() || PopulationLossEffect() =>
            kind == TargetKind.region || kind == TargetKind.allRegions,
        };
        if (!fits) _error('V-13', '${e.id.value}: a ${x.runtimeType} effect cannot target ${kind.id}');
        if (e.durationEpochs == 0 && !x.oneShot) _error('V-13', 'instant event ${e.id.value} carries an effect that lasts');
        if (x is PopulationLossEffect && x.crowdingScaled && !x.perTick) {
          _error('V-13', '${e.id.value}: crowdingScaled needs perTick');
        }
        final big = x is GlobalClimateEffect || x is RouteEffect || x is PopulationLossEffect ||
            (x is DialDeltaEffect && x.permanent);
        if (big && !e.warn) _error('V-13', '${e.id.value} has a big effect and must warn');
      }
      if (e.effects.isEmpty) _error('V-13', '${e.id.value} has no effect');
      if (e.warn && e.warningText == null) _error('V-13', '${e.id.value} warns but has no warning text');
      final d = e.deck;
      if (!e.scheduled && d == null) _error('V-13', 'deck event ${e.id.value} lacks its deck fields');
      if (d != null) {
        final last = e.warn ? era - 2 : era - 1;
        if (d.minEpoch > last) _error('V-13', '${e.id.value} minEpoch ${d.minEpoch} can never start before the era ends');
      }
    }
    final deck = c.events.where((e) => e.deck != null).toList();
    for (var band = 0; band < 3; band++) {
      final bandEnd = band == 2 ? era - 1 : (b.bandEdges[band] * era).ceil();
      final any = deck.any((e) => e.deck!.weight.base > 0 && e.deck!.weight.byBand[band] > 0 && e.deck!.minEpoch <= bandEnd);
      if (!any) _warn('V-13', 'no deck event can be drawn in era band $band');
    }
    if (c.events.length < 8 || c.events.length > 12) _warn('V-13', 'plan asks for ~10 events, found ${c.events.length}');
  }

  // ---- rivals --------------------------------------------------------------

  void _v14() {
    _unique('V-14', 'rival', c.rivals.map((r) => r.id.value));
    if (c.rivals.length != 2) _error('V-14', 'expected 2 rivals, found ${c.rivals.length}');
    if (c.rivals.where((r) => r.predator).length != 1) _error('V-14', 'exactly one rival must be a predator');
    for (final r in c.rivals) {
      if (r.arrivalMinEpoch > r.arrivalMaxEpoch || r.arrivalMaxEpoch > b.epochsPerEra - 1) {
        _error('V-14', '${r.id.value} arrival window ${r.arrivalMinEpoch}..${r.arrivalMaxEpoch} is not inside the era');
      }
      if (!c.regions.any((g) => g.matches(r.entry))) _error('V-14', '${r.id.value}\'s entry filter matches no region on normal dials');
      if (r.startPopulation < b.pMin) _error('V-14', '${r.id.value} starts below P_MIN and would die on arrival');
      for (final e in r.baseLevels.entries) {
        final t = c.traitById[e.key];
        if (t == null) {
          _error('V-14', '${r.id.value} has a level in unknown trait ${e.key.value}');
        } else if (e.value > t.maxLevel) {
          _error('V-14', '${r.id.value}\'s ${e.key.value} ${e.value} exceeds its max');
        }
      }
      if (r.aiTraits.isEmpty) _error('V-14', '${r.id.value} has no AI traits');
      for (final t in r.aiTraits) {
        if (!c.traitById.containsKey(t)) _error('V-14', '${r.id.value}\'s AI names unknown trait ${t.value}');
      }
    }
  }

  // ---- balance -------------------------------------------------------------

  void _v15() {
    if (!(b.pFound <= b.pMin && b.pMin < b.pColony && b.pColony < b.pComplex)) {
      _error('V-15', 'needs P_FOUND ≤ P_MIN < P_COLONY < P_COMPLEX');
    }
    if (b.pStart < b.pMin) _error('V-15', 'P_START is below P_MIN: the species would die on tick 0');
    for (var i = 1; i < b.tierCost.length; i++) {
      if (b.tierCost[i] < b.tierCost[i - 1]) _error('V-15', 'TIER_COST must not decrease');
    }
    if (!(b.bandEdges[0] < b.bandEdges[1] && b.bandEdges[1] < 1)) _error('V-15', 'BAND_EDGES must be increasing and below 1');
    final maxCoop = c.traitById[Traits.cooperation]?.maxLevel ?? 0;
    if (b.kCoop * maxCoop >= 1) _error('V-15', 'K_COOP · max Cooperation must stay below 1');

    // Stage first (OI-02).
    final maxEff = c.traitById[Traits.efficiency]?.maxLevel ?? 0;
    final effUpkeep = c.traitById[Traits.efficiency]?.upkeepPerLevel ?? 0;
    var uMin = double.infinity;
    for (var e = 0; e <= maxEff; e++) {
      uMin = min(uMin, b.u0 * (1 + e * effUpkeep) / (1 + b.kEff * e));
    }
    final peakBound = c.regions.length * 5 * b.kCap / uMin;
    final mostAdded = b.wEpoch * b.epochsPerEra + b.wPeak * sqrt(peakBound);
    for (var s = 1; s < Stage.values.length; s++) {
      final step = b.wStage[Stage.values[s]]! - b.wStage[Stage.values[s - 1]]!;
      if (step < 0) _error('V-15', 'W_STAGE must not decrease');
      if (step <= mostAdded) {
        _error('V-15', 'stage first: W_STAGE step to ${Stage.values[s].id} ($step) must exceed $mostAdded');
      }
    }
    _info('V-15', 'peak bound ${peakBound.toStringAsFixed(0)} pop; most one stage can add ${mostAdded.toStringAsFixed(0)}');

    // Private food is bounded (CR-03).
    final starvFactors = _modifierFactors(ModifierKey.starvation);
    final birthFactors = _modifierFactors(ModifierKey.births);
    final mStarvMin = starvFactors.where((f) => f < 1).fold(_always(ModifierKey.starvation), (a, f) => a * f);
    final mBirthsMax = birthFactors.where((f) => f > 1).fold(_always(ModifierKey.births), (a, f) => a * f);
    final kStarveMin = b.kStarve * (1 - b.kCoop * maxCoop) * mStarvMin;
    final sigmaStarMin = (b.kNatural + kStarveMin) / (b.kBirth * mBirthsMax + kStarveMin);
    for (final o in c.origins) {
      final a = o.ability;
      if (a is PrivateFoodAbility && a.shareOfNeed >= sigmaStarMin - 0.1) {
        _error('V-15', '${o.id.value}\'s shareOfNeed ${a.shareOfNeed} must stay below ${(sigmaStarMin - 0.1).toStringAsFixed(3)} (CR-03)');
      }
    }

    // Migration flow gain, worst case over stress (warning, MIG-3).
    final maxMob = c.traitById[Traits.mobility]?.maxLevel ?? 0;
    final mMigMax = _modifierFactors(ModifierKey.migration).where((f) => f > 1).fold(_always(ModifierKey.migration), (a, f) => a * f);
    final kStress = b.kStress * _always(ModifierKey.stressDeaths);
    final kStarve = b.kStarve * _always(ModifierKey.starvation);
    final sdProducts = _subsetProducts(_modifierFactors(ModifierKey.stressDeaths));
    var worst = 0.0;
    for (var s = 0; s <= b.tEffLimit; s++) {
      final fit = max(b.fitMin, 1 - b.kT * s);
      for (final msd in sdProducts) {
        final deaths = b.kNatural + kStress * s * msd + kStarve;
        final sigmaS = deaths / (b.kBirth * fit + kStarve);
        if (sigmaS >= 1) continue;
        final gain = 2 * b.kMig * (1 + b.kMob * maxMob) * mMigMax * (1 - sigmaS * fit) * deaths / b.kBirth;
        worst = max(worst, gain);
      }
    }
    if (worst >= 1) _warn('V-15', 'MIG_GAIN worst case ${worst.toStringAsFixed(3)} ≥ 1: flows can bounce');
    _info('V-15', 'MIG_GAIN worst case ${worst.toStringAsFixed(3)} (aim ≤ 0.6)');

    final xs = equilibriumStockShare(b);
    if (xs < 0.15) _warn('V-15', 'equilibrium stock share x* ${xs.toStringAsFixed(3)} is below 0.15');
    final minutes = b.eraTicks * b.tickSeconds / 60;
    if (minutes < 20 || minutes > 30) _warn('V-15', 'an era lasts ${minutes.toStringAsFixed(1)} min at 1×, outside 20–30 (E2)');
    if ((b.kNatural + b.kStarve) / (b.kBirth + b.kStarve) >= 1) _warn('V-15', 'σ* ≥ 1: populations never grow');
  }

  /// The level's always-on factor of [key] (DIFF-2), 1 when none.
  double _always(ModifierKey key) => b.playerModifiers[key] ?? 1;

  /// Every factor of [key] a species could hold: genes and timed drawbacks.
  List<double> _modifierFactors(ModifierKey key) => [
        for (final g in c.genes)
          for (final m in g.modifiers)
            if (m.key == key) m.factor,
        for (final d in b.offerDrawbacks)
          if (d is TimedModifierDrawback && d.key == key) d.factor,
      ];

  /// Products of every subset of [factors] (1 for the empty one).
  static List<double> _subsetProducts(List<double> factors) {
    var products = [1.0];
    for (final f in factors) {
      products = [...products, for (final p in products) p * f];
    }
    return products;
  }

  // ---- all files -----------------------------------------------------------

  void _v16() {
    void check(String where, LocalizedText? t) {
      if (t == null) return;
      for (final l in LocalizedText.languages) {
        if (t.inLanguage(l).trim().isEmpty) _error('V-16', '$where has no "$l" text');
      }
    }

    for (final r in c.regions) {
      check('region ${r.id.value} name', r.name);
      check('region ${r.id.value} description', r.description);
    }
    for (final o in c.origins) {
      check('origin ${o.id.value} name', o.name);
      check('origin ${o.id.value} flavor', o.flavor);
      check('ability ${o.ability.id} name', o.ability.name);
      check('ability ${o.ability.id} description', o.ability.description);
    }
    for (final t in c.traits) {
      check('trait ${t.id.value} name', t.name);
      check('trait ${t.id.value} description', t.description);
    }
    for (final t in c.trees) {
      check('tree ${t.id.value} name', t.name);
      check('tree ${t.id.value} description', t.description);
    }
    for (final g in c.genes) {
      check('gene ${g.id.value} name', g.name);
      check('gene ${g.id.value} flavor', g.flavor);
    }
    for (final e in c.events) {
      check('event ${e.id.value} name', e.name);
      check('event ${e.id.value} name in a sentence', e.nameInSentence);
      check('event ${e.id.value} description', e.description);
      check('event ${e.id.value} warning', e.warningText);
    }
    for (final r in c.rivals) {
      check('rival ${r.id.value} name', r.name);
      check('rival ${r.id.value} description', r.description);
    }
    for (final d in b.offerDrawbacks) {
      check('drawback ${d.id.value} name', d.name);
      check('drawback ${d.id.value} description', d.description);
    }
  }

  static final _idPattern = RegExp(r'^[a-z][a-z0-9_]{1,47}$');

  void _v17() {
    final all = <(String, String)>[
      for (final r in c.regions) ('region', r.id.value),
      for (final r in c.routes) ('route', r.id.value),
      for (final o in c.origins) ('origin', o.id.value),
      for (final t in c.traits) ('trait', t.id.value),
      for (final t in c.trees) ('tree', t.id.value),
      for (final g in c.genes) ('gene', g.id.value),
      for (final e in c.events) ('event', e.id.value),
      for (final r in c.rivals) ('rival', r.id.value),
      for (final d in b.offerDrawbacks) ('drawback', d.id.value),
    ];
    for (final (kind, id) in all) {
      if (!_idPattern.hasMatch(id)) _error('V-17', '$kind id "$id" is not lowercase snake_case');
    }
    for (final r in c.rivals) {
      if (r.id.value == SpeciesId.player.value) _error('V-17', 'the species id "player" is reserved');
    }
    _unique('V-17', 'tree', c.trees.map((t) => t.id.value));
    _unique('V-17', 'origin', c.origins.map((o) => o.id.value));
    _unique('V-17', 'trait', c.traits.map((t) => t.id.value));
    _unique('V-17', 'drawback', b.offerDrawbacks.map((d) => d.id.value));
  }

  void _v18() {
    if (b.socInt != 3 || b.socCoop != 1 || b.socComm != 1 || b.complexRegions != 2) {
      _error('V-18', 'core values socInt 3, socCoop 1, socComm 1, complexRegions 2 changed without a CR');
    }
  }

  static final _semver = RegExp(r'^\d+\.\d+\.\d+$');

  void _v19() {
    for (final e in c.schemaVersions.entries) {
      if (!supportedSchemaVersions.contains(e.value)) _error('V-19', '${e.key} has unsupported schemaVersion ${e.value}');
    }
    if (!_semver.hasMatch(c.contentVersion)) _error('V-19', 'contentVersion "${c.contentVersion}" is not a semantic version');
  }

  /// The fastest clock speed the app offers: a pickup must be catchable at it.
  static const _fastestSpeed = 4;

  /// Pickups (CR-07). `PICKUP_MIN_EP` is read as an integer already.
  void _v20() {
    if (b.pickupTtlTicks > b.pickupEveryTicks) {
      _error('V-20', 'PICKUP_TTL_TICKS ${b.pickupTtlTicks} exceeds PICKUP_EVERY_TICKS ${b.pickupEveryTicks}: a pickup left late would block the next');
    }
    if (b.epColony != b.epColony.floorToDouble()) _error('V-20', 'EP_COLONY ${b.epColony} must be a whole number: the map prints it');
    final share = b.pickupChance * b.pickupIncomeTicks / b.pickupEveryTicks;
    if (share > 0.25) _warn('V-20', 'pickups are worth ${share.toStringAsFixed(2)} of passive income, above a quarter');
    final seconds = b.pickupTtlTicks * b.tickSeconds / _fastestSpeed;
    if (seconds < 8) _warn('V-20', 'a pickup lasts ${seconds.toStringAsFixed(1)} s at $_fastestSpeed×, too short to catch');
  }

  /// Difficulty (CR-08). That every level states every lever is checked while
  /// parsing; here, that each level's effective content still holds together.
  void _v21() {
    final levels = b.difficulty;
    if (!levels[Difficulty.gentle]!.isNeutral) _error('V-21', 'gentle must be neutral: factors 1, offsets 0, no playerModifiers');
    if (levels[Difficulty.normal]!.sameAs(levels[Difficulty.harsh]!)) _warn('V-21', 'normal and harsh are the same');
    for (final d in Difficulty.values) {
      final v = ContentValidator(c.effective(d)).._vLevel();
      if (!levels[d]!.isNeutral) {
        v
          .._v14()
          .._v15();
      }
      for (final i in v._issues.where((i) => i.level != IssueLevel.info)) {
        _issues.add(ContentIssue('V-21', i.level, '${d.id}: ${i.message}'));
      }
    }
  }

  /// V-21 on one level's effective catalog.
  void _vLevel() {
    if (b.deckChance > 1) _error('V-21', 'DECK_CHANCE ${b.deckChance} is above 1');
    for (final r in c.rivals) {
      if (r.arrivalMinEpoch < 1) _error('V-21', '${r.id.value} could arrive at epoch ${r.arrivalMinEpoch}, before 1');
    }
    final births = b.kBirth * (1 - b.kT) * _always(ModifierKey.births);
    final deaths = b.kNatural + b.kStress * _always(ModifierKey.stressDeaths);
    if (births <= deaths) _warn('V-21', 'a fully fed population at stress 1 cannot grow: no hard but survivable places (I-11)');
  }

  // ---- texts ----------------------------------------------------------------

  static const _articles = {
    'en': ['the'],
    'es': ['el', 'la', 'los', 'las'],
  };

  void _v22() {
    for (final e in c.events) {
      for (final MapEntry(key: language, value: articles) in _articles.entries) {
        final name = e.name.inLanguage(language), inSentence = e.nameInSentence.inLanguage(language);
        if (!articles.any((a) => inSentence == '$a $name')) {
          _error('V-22', '${e.id.value}: "$inSentence" is not its "$language" name after an article');
        }
      }
    }
  }

  // ---- helpers -------------------------------------------------------------

  void _unique(String rule, String kind, Iterable<String> ids) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) _error(rule, 'duplicate $kind id "$id"');
    }
  }

  static int _dialOf(RegionDef r, Dial d) => switch (d) {
        Dial.temperature => r.temperature,
        Dial.terrain => r.terrain,
        Dial.food => r.food,
      };
}

/// Equilibrium stock share x* of a food-limited region (spec FOOD, informative).
double equilibriumStockShare(Balance b) {
  final f = b.regrowFloor;
  final q = b.gatherShare;
  final cc = q / (1 - q) * b.kCap / b.kRegrow;
  final a = 4 * (1 - f) - cc;
  return (a + sqrt(a * a + 16 * f * (1 - f))) / (8 * (1 - f));
}
