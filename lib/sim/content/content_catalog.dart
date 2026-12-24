import 'dart:convert';

import '../ids.dart';
import '../run_types.dart' show Difficulty;
import 'defs.dart';
import 'json_reader.dart';

/// The whole game's content, parsed once from the seven files and never
/// mutated (architecture §3.1, A3). Lookups by id use maps built once;
/// iteration always goes through the ordered lists (content order, spec §1).
final class ContentCatalog {
  ContentCatalog._({
    required this.schemaVersions,
    required this.regions,
    required this.routes,
    required this.climateSchedule,
    required this.routeSchedule,
    required this.origins,
    required this.traits,
    required this.trees,
    required this.genes,
    required this.events,
    required this.rivals,
    required this.balance,
    required this.contentHash,
  })  : regionById = _index(regions, (r) => r.id),
        routeById = _index(routes, (r) => r.id),
        originById = _index(origins, (o) => o.id),
        traitById = _index(traits, (t) => t.id),
        treeById = _index(trees, (t) => t.id),
        geneById = _index(genes, (g) => g.id),
        eventById = _index(events, (e) => e.id),
        rivalById = _index(rivals, (r) => r.id);

  /// The seven content files, in the fixed order used for [contentHash] (D9).
  static const fileNames = [
    'world.json',
    'origins.json',
    'traits.json',
    'genes.json',
    'events.json',
    'rivals.json',
    'balance.json',
  ];

  /// Parses the seven files (name → file text). Throws
  /// [ContentFormatException] when a file breaks its schema's shape or a
  /// structural range; cross-file rules are checked by `ContentValidator`.
  factory ContentCatalog.fromFiles(Map<String, String> files) {
    final decoded = <String, JsonReader>{};
    for (final name in fileNames) {
      final text = files[name];
      if (text == null) throw ContentFormatException(name, 'file missing');
      final Object? json;
      try {
        json = jsonDecode(text);
      } on FormatException catch (e) {
        throw ContentFormatException(name, 'not valid JSON: ${e.message}');
      }
      decoded[name] = JsonReader(json, name);
    }
    final world = decoded['world.json']!;
    final genes = decoded['genes.json']!;
    return ContentCatalog._(
      schemaVersions: {for (final n in fileNames) n: decoded[n]!['schemaVersion'].asInt()},
      regions: [for (final (i, r) in world['regions'].items.indexed) RegionDef.fromJson(r, i)],
      routes: [for (final (i, r) in world['routes'].items.indexed) RouteDef.fromJson(r, i)],
      climateSchedule: [for (final e in world['climateSchedule'].items) ClimateScheduleEntry.fromJson(e)],
      routeSchedule: [for (final e in world['routeSchedule'].items) RouteScheduleEntry.fromJson(e)],
      origins: [for (final o in decoded['origins.json']!['origins'].items) OriginDef.fromJson(o)],
      traits: [for (final t in decoded['traits.json']!['traits'].items) TraitDef.fromJson(t)],
      trees: [for (final t in genes['trees'].items) GeneTreeDef.fromJson(t)],
      genes: [for (final (i, g) in genes['genes'].items.indexed) GeneDef.fromJson(g, i)],
      events: [for (final (i, e) in decoded['events.json']!['events'].items.indexed) EventDef.fromJson(e, i)],
      rivals: [for (final (i, r) in decoded['rivals.json']!['rivals'].items.indexed) RivalDef.fromJson(r, i)],
      balance: Balance.fromJson(decoded['balance.json']!),
      contentHash: _fnv1a64Hex([for (final n in fileNames) files[n]!]),
    );
  }

  final Map<String, int> schemaVersions;
  final List<RegionDef> regions;
  final List<RouteDef> routes;
  final List<ClimateScheduleEntry> climateSchedule;
  final List<RouteScheduleEntry> routeSchedule;
  final List<OriginDef> origins;
  final List<TraitDef> traits;
  final List<GeneTreeDef> trees;
  final List<GeneDef> genes;
  final List<EventDef> events;
  final List<RivalDef> rivals;
  final Balance balance;

  /// FNV-1a 64 of the seven files' bytes in [fileNames] order, as 16 hex
  /// digits (architecture §10 D9).
  final String contentHash;

  final Map<RegionId, RegionDef> regionById;
  final Map<RouteId, RouteDef> routeById;
  final Map<OriginId, OriginDef> originById;
  final Map<TraitId, TraitDef> traitById;
  final Map<TreeId, GeneTreeDef> treeById;
  final Map<GeneId, GeneDef> geneById;
  final Map<EventId, EventDef> eventById;
  final Map<RivalId, RivalDef> rivalById;

  /// The content as [difficulty] plays it (DIFF-1): this very catalog when the
  /// level is neutral, else a copy whose constants and rivals carry the
  /// level's levers. Same version and hash: they name the files. Call it on
  /// the catalog read from the files: an effective one throws, since its levers
  /// would apply twice.
  ContentCatalog effective(Difficulty difficulty) {
    if (!balance.level.isNeutral) throw StateError('this content already carries a level\'s levers');
    final level = balance.difficulty[difficulty]!;
    if (level.isNeutral) return this;
    final maxStrength = traitById[Traits.strength]?.maxLevel ?? 0;
    return ContentCatalog._(
      schemaVersions: schemaVersions,
      regions: regions,
      routes: routes,
      climateSchedule: climateSchedule,
      routeSchedule: routeSchedule,
      origins: origins,
      traits: traits,
      trees: trees,
      genes: genes,
      events: events,
      rivals: [for (final r in rivals) r.withLevers(level, maxStrength: maxStrength)],
      balance: balance.withLevers(level),
      contentHash: contentHash,
    );
  }

  String get contentVersion => balance.contentVersion;

  /// Genes that list [gene] among their parents, in content order.
  Iterable<GeneDef> childrenOf(GeneId gene) => genes.where((g) => g.requires.contains(gene));

  /// First occurrence wins; duplicates are reported by the validator.
  static Map<K, V> _index<K, V>(List<V> items, K Function(V) key) {
    final m = <K, V>{};
    for (final v in items) {
      m.putIfAbsent(key(v), () => v);
    }
    return Map.unmodifiable(m);
  }
}

/// FNV-1a 64 over the UTF-8 bytes of [texts], concatenated.
String _fnv1a64Hex(List<String> texts) {
  // 64-bit arithmetic wraps on the Dart VM, which is what FNV needs.
  var h = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  for (final t in texts) {
    for (final b in utf8.encode(t)) {
      h ^= b;
      h *= prime;
    }
  }
  // Dart ints are signed 64-bit: print the two 32-bit halves unsigned.
  String half(int v) => v.toRadixString(16).padLeft(8, '0');
  return half((h >>> 32) & 0xffffffff) + half(h & 0xffffffff);
}
