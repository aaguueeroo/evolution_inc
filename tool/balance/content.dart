// PHASE 2 BALANCE MODEL (throwaway): typed view of assets/data/*.json.
// Phase 5 writes the real ContentCatalog in lib/sim/content/.

import 'dart:convert';
import 'dart:io';

typedef J = Map<String, dynamic>;

const traitIds = [
  'heat_resistance',
  'cold_resistance',
  'mobility',
  'efficiency',
  'strength',
  'intelligence',
  'cooperation',
  'communication',
];

const stageIds = ['cells', 'complex_life', 'society', 'civilization'];

final class RegionDef {
  RegionDef(J j)
    : id = j['id'] as String,
      t = j['temperature'] as int,
      h = j['terrain'] as int,
      f = j['food'] as int;
  final String id;
  final int t, h, f;
}

final class RouteDef {
  RouteDef(J j, List<String> regionIds)
    : id = j['id'] as String,
      a = regionIds.indexOf(j['a'] as String),
      b = regionIds.indexOf(j['b'] as String),
      cost = j['cost'] as int,
      open = j['open'] as bool;
  final String id;
  final int a, b, cost;
  final bool open;
  int? other(int r) => r == a ? b : (r == b ? a : null);
}

final class Filter {
  Filter(J? j)
    : tMin = (j?['temperature'] as J?)?['min'] as int?,
      tMax = (j?['temperature'] as J?)?['max'] as int?,
      hMin = (j?['terrain'] as J?)?['min'] as int?,
      hMax = (j?['terrain'] as J?)?['max'] as int?,
      fMin = (j?['food'] as J?)?['min'] as int?,
      fMax = (j?['food'] as J?)?['max'] as int?,
      occupied = j?['occupied'] as bool?,
      occupiedByPlayer = j?['occupiedByPlayer'] as bool?;
  final int? tMin, tMax, hMin, hMax, fMin, fMax;
  final bool? occupied, occupiedByPlayer;

  bool dials(int t, int h, int f) =>
      (tMin == null || t >= tMin!) &&
      (tMax == null || t <= tMax!) &&
      (hMin == null || h >= hMin!) &&
      (hMax == null || h <= hMax!) &&
      (fMin == null || f >= fMin!) &&
      (fMax == null || f <= fMax!);
}

final class Effect {
  Effect(J j)
    : kind = j['kind'] as String,
      trait = j['trait'] as String?,
      key = j['key'] as String?,
      factor = (j['factor'] as num?)?.toDouble();
  final String kind;
  final String? trait, key;
  final double? factor;
}

final class GeneDef {
  GeneDef(J j)
    : id = j['id'] as String,
      tree = j['tree'] as String,
      tier = j['tier'] as int,
      requires = (j['requires'] as List).cast<String>(),
      combination = j['combination'] as bool,
      stage = stageIds.indexOf(j['stage'] as String),
      costFactor = (j['costFactor'] as num).toDouble(),
      devTicks = j['devTicks'] as int,
      upkeep = (j['upkeep'] as num?)?.toDouble() ?? 0,
      effects = [for (final e in j['effects'] as List) Effect(e as J)];
  final String id, tree;
  final int tier, stage, devTicks;
  final List<String> requires;
  final bool combination;
  final double costFactor, upkeep;
  final List<Effect> effects;

  String? get trait =>
      effects.where((e) => e.kind == 'trait_level').firstOrNull?.trait;
  Iterable<Effect> get modifiers => effects.where((e) => e.kind == 'modifier');
}

final class OriginDef {
  OriginDef(J j)
    : id = j['id'] as String,
      start = Filter(j['startRule'] as J),
      bias = j['traitBias'] as String,
      ability = j['ability'] as J;
  final String id, bias;
  final Filter start;
  final J ability;
  String get abilityKind => ability['kind'] as String;
}

final class EventDef {
  EventDef(J j)
    : id = j['id'] as String,
      source = j['source'] as String,
      warn = j['warn'] as bool,
      duration = j['durationEpochs'] as int,
      targetKind = (j['target'] as J)['kind'] as String,
      filter = Filter((j['target'] as J)['filter'] as J?),
      routeOpenFilter = (j['target'] as J)['open'] as bool?,
      effects = (j['effects'] as List).cast<J>(),
      weight = j['weight'] as J?,
      minEpoch = j['minEpoch'] as int? ?? 0,
      maxCount = j['maxCount'] as int? ?? 0,
      cooldown = j['cooldownEpochs'] as int? ?? 0;
  final String id, source, targetKind;
  final bool warn;
  final int duration, minEpoch, maxCount, cooldown;
  final Filter filter;
  final bool? routeOpenFilter;
  final List<J> effects;
  final J? weight;
}

final class RivalDef {
  RivalDef(J j)
    : id = j['id'] as String,
      predator = j['predator'] as bool,
      minEpoch = (j['arrival'] as J)['minEpoch'] as int,
      minStage = stageIds.indexOf((j['arrival'] as J)['minStage'] as String),
      maxEpoch = (j['arrival'] as J)['maxEpoch'] as int,
      entry = Filter(j['entry'] as J),
      startPopulation = (j['startPopulation'] as num).toDouble(),
      baseLevels = (j['baseLevels'] as J).cast<String, int>(),
      thinkEvery = (j['ai'] as J)['thinkEveryEpochs'] as int,
      noise = ((j['ai'] as J)['noise'] as num).toDouble(),
      aiTraits = ((j['ai'] as J)['traits'] as List).cast<String>();
  final String id;
  final bool predator;
  final int minEpoch, minStage, maxEpoch, thinkEvery;
  final Filter entry;
  final double startPopulation, noise;
  final Map<String, int> baseLevels;
  final List<String> aiTraits;
}

final class Content {
  Content.load(String dir, {Map<String, num> overrides = const {}}) {
    J read(String f) =>
        jsonDecode(File('$dir/$f.json').readAsStringSync()) as J;
    final world = read('world');
    regions = [for (final r in world['regions'] as List) RegionDef(r as J)];
    final ids = regions.map((r) => r.id).toList();
    routes = [for (final r in world['routes'] as List) RouteDef(r as J, ids)];
    climateSchedule = (world['climateSchedule'] as List).cast<J>();
    routeSchedule = (world['routeSchedule'] as List).cast<J>();
    origins = [for (final o in read('origins')['origins'] as List) OriginDef(o as J)];
    final traits = (read('traits')['traits'] as List).cast<J>();
    for (final t in traits) {
      maxLevel[t['id'] as String] = t['maxLevel'] as int;
      upkeepPerLevel[t['id'] as String] =
          (t['upkeepPerLevel'] as num).toDouble();
    }
    genes = [for (final g in read('genes')['genes'] as List) GeneDef(g as J)];
    geneById = {for (final g in genes) g.id: g};
    events = [for (final e in read('events')['events'] as List) EventDef(e as J)];
    eventById = {for (final e in events) e.id: e};
    rivals = [for (final r in read('rivals')['rivals'] as List) RivalDef(r as J)];
    balance = read('balance');
    for (final e in overrides.entries) {
      balance[e.key] = e.value;
    }
    for (final e in overrideTraitUpkeep.entries) {
      upkeepPerLevel[e.key] = e.value;
    }
  }

  late final List<RegionDef> regions;
  late final List<RouteDef> routes;
  late final List<J> climateSchedule, routeSchedule;
  late final List<OriginDef> origins;
  final Map<String, int> maxLevel = {};
  final Map<String, double> upkeepPerLevel = {};
  static Map<String, double> overrideTraitUpkeep = {};
  late final List<GeneDef> genes;
  late final Map<String, GeneDef> geneById;
  late final List<EventDef> events;
  late final Map<String, EventDef> eventById;
  late final List<RivalDef> rivals;
  late final J balance;

  double k(String name) => (balance[name] as num).toDouble();
  int ki(String name) => (balance[name] as num).toInt();
  OriginDef origin(String id) => origins.firstWhere((o) => o.id == id);
}
