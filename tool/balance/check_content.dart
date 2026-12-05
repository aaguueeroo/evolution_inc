// PHASE 2 CONTENT CHECKER (throwaway, Game Content Designer).
//
//   dart run tool/balance/check_content.dart
//
// Validates assets/data/*.json against docs/design/schemas/*.schema.json with a
// small JSON Schema (draft 2020-12) interpreter that supports exactly the
// keywords those schemas use, then applies the cross-file rules V-01..V-19 of
// docs/design/schemas/README.md. Prints errors, warnings and derived sanity
// values; exits 1 on any error.
//
// It is not the production gate: phase 5 writes the Dart ContentValidator
// (lib/sim/content/) and test/sim/content_test.dart. Limits are listed at the
// end of the output.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const _files = [
  'world',
  'origins',
  'traits',
  'genes',
  'events',
  'rivals',
  'balance',
];

final List<String> errors = [];
final List<String> warnings = [];
final List<String> infos = [];

void err(String rule, String msg) => errors.add('$rule  $msg');
void warn(String rule, String msg) => warnings.add('$rule  $msg');
void info(String rule, String msg) => infos.add('$rule  $msg');

// ---------------------------------------------------------------------------
// JSON Schema subset
// ---------------------------------------------------------------------------

final class SchemaSet {
  SchemaSet(this.dir);
  final String dir;
  final Map<String, Map<String, dynamic>> docs = {};

  Map<String, dynamic> doc(String file) => docs.putIfAbsent(
    file,
    () =>
        jsonDecode(File('$dir/$file').readAsStringSync())
            as Map<String, dynamic>,
  );

  /// Resolves a `$ref` relative to [file]; returns (file, schema).
  (String, Map<String, dynamic>) resolve(String file, String ref) {
    final hash = ref.indexOf('#');
    final target = hash == 0 ? file : (hash < 0 ? ref : ref.substring(0, hash));
    final pointer = hash < 0 ? '' : ref.substring(hash + 1);
    dynamic node = doc(target);
    for (final part in pointer.split('/').where((p) => p.isNotEmpty)) {
      node = (node as Map<String, dynamic>)[part];
      if (node == null) throw StateError('Bad \$ref $ref in $file');
    }
    return (target, node as Map<String, dynamic>);
  }
}

bool _isInt(dynamic v) => v is int || (v is double && v == v.floorToDouble());

bool _deepEq(dynamic a, dynamic b) {
  if (a is num && b is num) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEq(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !_deepEq(a[k], b[k])) return false;
    }
    return true;
  }
  return a == b;
}

bool _typeOk(dynamic v, String t) => switch (t) {
  'object' => v is Map,
  'array' => v is List,
  'string' => v is String,
  'number' => v is num,
  'integer' => v is num && _isInt(v),
  'boolean' => v is bool,
  'null' => v == null,
  _ => throw StateError('type $t'),
};

/// Validates [v] against [s]; adds messages to [out]; returns the property
/// names this schema evaluated (for unevaluatedProperties).
Set<String> validate(
  SchemaSet set,
  String file,
  Map<String, dynamic> s,
  dynamic v,
  String path,
  List<String> out,
) {
  final evaluated = <String>{};
  if (s.containsKey(r'$ref')) {
    final (f2, s2) = set.resolve(file, s[r'$ref'] as String);
    evaluated.addAll(validate(set, f2, s2, v, path, out));
  }
  if (s['type'] case final String t when !_typeOk(v, t)) {
    out.add('$path: expected $t, got ${v.runtimeType}');
    return evaluated;
  }
  if (s.containsKey('const') && !_deepEq(s['const'], v)) {
    out.add('$path: must equal ${jsonEncode(s['const'])}');
  }
  if (s['enum'] case final List e when !e.any((x) => _deepEq(x, v))) {
    out.add('$path: ${jsonEncode(v)} not in ${jsonEncode(e)}');
  }
  if (v is num) {
    if (s['minimum'] case final num m when v < m) out.add('$path: $v < $m');
    if (s['maximum'] case final num m when v > m) out.add('$path: $v > $m');
    if (s['exclusiveMinimum'] case final num m when v <= m) {
      out.add('$path: $v <= $m');
    }
    if (s['exclusiveMaximum'] case final num m when v >= m) {
      out.add('$path: $v >= $m');
    }
  }
  if (v is String) {
    if (s['minLength'] case final int m when v.length < m) {
      out.add('$path: shorter than $m');
    }
    if (s['pattern'] case final String p when !RegExp(p).hasMatch(v)) {
      out.add('$path: "$v" does not match $p');
    }
  }
  if (v is List) {
    if (s['minItems'] case final int m when v.length < m) {
      out.add('$path: fewer than $m items');
    }
    if (s['maxItems'] case final int m when v.length > m) {
      out.add('$path: more than $m items');
    }
    if (s['uniqueItems'] == true) {
      for (var i = 0; i < v.length; i++) {
        for (var j = i + 1; j < v.length; j++) {
          if (_deepEq(v[i], v[j])) out.add('$path: duplicate items');
        }
      }
    }
    if (s['items'] case final Map<String, dynamic> it) {
      for (var i = 0; i < v.length; i++) {
        validate(set, file, it, v[i], '$path[$i]', out);
      }
    }
    if (s['contains'] case final Map<String, dynamic> c) {
      var n = 0;
      for (var i = 0; i < v.length; i++) {
        if (_valid(set, file, c, v[i])) n++;
      }
      final min = s['minContains'] as int? ?? 1;
      if (n < min) out.add('$path: contains fewer than $min matches');
      if (s['maxContains'] case final int m when n > m) {
        out.add('$path: contains more than $m matches');
      }
    }
  }
  if (v is Map<String, dynamic>) {
    if (s['required'] case final List r) {
      for (final k in r) {
        if (!v.containsKey(k)) out.add('$path: missing "$k"');
      }
    }
    if (s['minProperties'] case final int m when v.length < m) {
      out.add('$path: fewer than $m properties');
    }
    final props = s['properties'] as Map<String, dynamic>? ?? const {};
    for (final e in props.entries) {
      if (v.containsKey(e.key)) {
        evaluated.add(e.key);
        validate(
          set,
          file,
          e.value as Map<String, dynamic>,
          v[e.key],
          '$path.${e.key}',
          out,
        );
      }
    }
    if (s.containsKey('additionalProperties')) {
      final ap = s['additionalProperties'];
      for (final k in v.keys.where((k) => !props.containsKey(k))) {
        if (ap == false) {
          out.add('$path: unexpected property "$k"');
        } else if (ap is Map<String, dynamic>) {
          validate(set, file, ap, v[k], '$path.$k', out);
        }
        evaluated.add(k);
      }
    }
    if (s['propertyNames'] case final Map<String, dynamic> pn) {
      for (final k in v.keys) {
        validate(set, file, pn, k, '$path{$k}', out);
      }
    }
  }
  if (s['allOf'] case final List all) {
    for (final sub in all) {
      evaluated.addAll(
        validate(set, file, sub as Map<String, dynamic>, v, path, out),
      );
    }
  }
  if (s['anyOf'] case final List any) {
    var ok = false;
    for (final sub in any) {
      final o = <String>[];
      final ev = validate(set, file, sub as Map<String, dynamic>, v, path, o);
      if (o.isEmpty) {
        ok = true;
        evaluated.addAll(ev);
      }
    }
    if (!ok) out.add('$path: matches none of anyOf');
  }
  if (s['oneOf'] case final List one) {
    var n = 0;
    final why = <String>[];
    for (final sub in one) {
      final o = <String>[];
      final ev = validate(set, file, sub as Map<String, dynamic>, v, path, o);
      if (o.isEmpty) {
        n++;
        evaluated.addAll(ev);
      } else {
        why.add(o.first);
      }
    }
    if (n != 1) {
      out.add('$path: matches $n of oneOf (${why.take(3).join('; ')})');
    }
  }
  if (s['not'] case final Map<String, dynamic> n) {
    if (_valid(set, file, n, v)) out.add('$path: matches a "not" schema');
  }
  if (s['if'] case final Map<String, dynamic> cond) {
    final o = <String>[];
    final ev = validate(set, file, cond, v, path, o);
    if (o.isEmpty) {
      evaluated.addAll(ev);
      if (s['then'] case final Map<String, dynamic> t) {
        evaluated.addAll(validate(set, file, t, v, path, out));
      }
    } else if (s['else'] case final Map<String, dynamic> e) {
      evaluated.addAll(validate(set, file, e, v, path, out));
    }
  }
  if (s['unevaluatedProperties'] == false && v is Map<String, dynamic>) {
    for (final k in v.keys.where((k) => !evaluated.contains(k))) {
      out.add('$path: unevaluated property "$k"');
    }
    evaluated.addAll(v.keys);
  }
  return evaluated;
}

bool _valid(SchemaSet set, String file, Map<String, dynamic> s, dynamic v) {
  final o = <String>[];
  validate(set, file, s, v, '', o);
  return o.isEmpty;
}

// ---------------------------------------------------------------------------
// Cross-file rules
// ---------------------------------------------------------------------------

typedef J = Map<String, dynamic>;

bool filterMatches(J? f, J region, {J? overrides}) {
  if (f == null) return true;
  bool inRange(String dial) {
    final r = f[dial] as J?;
    if (r == null) return true;
    final v = (overrides?[dial] ?? region[dial]) as num;
    if (r['min'] case final num m when v < m) return false;
    if (r['max'] case final num m when v > m) return false;
    return true;
  }

  // occupied filters depend on run state; treated as matchable here.
  return inRange('temperature') && inRange('terrain') && inRange('food');
}

void main(List<String> args) {
  final root = args.isNotEmpty ? args.first : Directory.current.path;
  final schemas = SchemaSet('$root/docs/design/schemas');
  final data = <String, J>{};
  for (final f in _files) {
    final file = File('$root/assets/data/$f.json');
    if (!file.existsSync()) {
      err('FILE', 'missing assets/data/$f.json');
      continue;
    }
    final json = jsonDecode(file.readAsStringSync()) as J;
    data[f] = json;
    final out = <String>[];
    validate(schemas, '$f.schema.json', schemas.doc('$f.schema.json'), json,
        f, out);
    for (final m in out) {
      err('SCHEMA', m);
    }
  }
  if (data.length == _files.length) crossFile(data);

  stdout.writeln('== Content check: ${errors.length} errors, '
      '${warnings.length} warnings, ${infos.length} notes');
  for (final e in errors) {
    stdout.writeln('ERROR   $e');
  }
  for (final w in warnings) {
    stdout.writeln('WARNING $w');
  }
  for (final i in infos) {
    stdout.writeln('INFO    $i');
  }
  stdout.writeln('''
Not checked here: V-17 process rules (released ids never renamed; TICKS_PER_EPOCH
and EPOCHS_PER_ERA never change without a major contentVersion bump) and V-19
"a version the loader supports" beyond schemaVersion = 1 (no loader exists yet).
Region filters with occupied/occupiedByPlayer are treated as matchable.''');
  exit(errors.isEmpty ? 0 : 1);
}

void crossFile(Map<String, J> d) {
  final world = d['world']!, origins = d['origins']!, traits = d['traits']!;
  final genes = d['genes']!, events = d['events']!, rivals = d['rivals']!;
  final b = d['balance']!;
  final regions = (world['regions'] as List).cast<J>();
  final routes = (world['routes'] as List).cast<J>();
  final regionIds = regions.map((r) => r['id'] as String).toList();
  final traitList = (traits['traits'] as List).cast<J>();
  final traitById = {for (final t in traitList) t['id'] as String: t};
  final geneList = (genes['genes'] as List).cast<J>();
  final geneById = {for (final g in geneList) g['id'] as String: g};
  final eventList = (events['events'] as List).cast<J>();
  final eventById = {for (final e in eventList) e['id'] as String: e};
  final epochs = b['epochsPerEra'] as int;

  // V-01
  if (regions.length != 7) err('V-01', '${regions.length} regions, need 7');
  if (regionIds.toSet().length != regionIds.length) {
    err('V-01', 'duplicate region ids');
  }

  // V-02
  final routeIds = routes.map((r) => r['id'] as String).toList();
  if (routeIds.toSet().length != routeIds.length) {
    err('V-02', 'duplicate route ids');
  }
  final pairs = <String>{};
  for (final r in routes) {
    final a = r['a'] as String, bb = r['b'] as String;
    if (!regionIds.contains(a) || !regionIds.contains(bb)) {
      err('V-02', 'route ${r['id']} joins an unknown region');
    }
    if (a == bb) err('V-02', 'route ${r['id']} joins a region to itself');
    final key = ([a, bb]..sort()).join('|');
    if (!pairs.add(key)) err('V-02', 'two routes join $key');
  }
  if (routes.length < 8 || routes.length > 12) {
    err('V-02', '${routes.length} routes, need 8-12');
  }

  // V-04 (before V-03, which needs the opened routes)
  final climate = (world['climateSchedule'] as List).cast<J>();
  final routeSched = (world['routeSchedule'] as List).cast<J>();
  final referenced = <String>{};
  bool windowOk(J e, String rule) {
    final ep = e['epoch'] as int, j = e['jitterEpochs'] as int;
    if (ep + j > epochs - 1 || ep - j < 1) {
      err(rule, 'schedule ${e['event']} at $ep±$j leaves 1..${epochs - 1}');
      return false;
    }
    return true;
  }

  for (final c in climate) {
    final ev = eventById[c['event']];
    referenced.add(c['event'] as String);
    if (ev == null) {
      err('V-04', 'climateSchedule references unknown event ${c['event']}');
      continue;
    }
    final effects = (ev['effects'] as List).cast<J>();
    if (ev['source'] != 'scheduled' ||
        (ev['target'] as J)['kind'] != 'world' ||
        !effects.any((x) => x['kind'] == 'global_climate')) {
      err('V-04', 'climate entry ${c['event']} is not a scheduled world '
          'global_climate event');
    }
    windowOk(c, 'V-04');
  }
  final opened = <String>{};
  var closings = 0, openings = 0;
  final windows = <String, List<(int, int)>>{};
  for (final r in routeSched) {
    final ev = eventById[r['event']];
    referenced.add(r['event'] as String);
    if (!routeIds.contains(r['route'])) {
      err('V-04', 'routeSchedule references unknown route ${r['route']}');
    }
    if (ev == null) {
      err('V-04', 'routeSchedule references unknown event ${r['event']}');
      continue;
    }
    final effects = (ev['effects'] as List).cast<J>();
    final routeEffect =
        effects.where((x) => x['kind'] == 'route').firstOrNull;
    if (ev['source'] != 'scheduled' ||
        (ev['target'] as J)['kind'] != 'route' ||
        routeEffect == null) {
      err('V-04', 'route entry ${r['event']} is not a scheduled route event');
      continue;
    }
    if (routeEffect['open'] == true) {
      openings++;
      opened.add(r['route'] as String);
    } else {
      closings++;
    }
    if (windowOk(r, 'V-04')) {
      final ep = r['epoch'] as int, j = r['jitterEpochs'] as int;
      final dur = ev['durationEpochs'] as int;
      final w = (ep - j, ep + dur + j);
      for (final o in windows[r['route']] ?? const <(int, int)>[]) {
        if (w.$1 <= o.$2 && o.$1 <= w.$2) {
          err('V-04', 'overlapping schedule windows on ${r['route']}');
        }
      }
      (windows[r['route'] as String] ??= []).add(w);
    }
  }
  if (closings < 1 || openings < 1) {
    err('V-04', 'route schedule needs a closing and an opening');
  }
  if (routeSched.length != 2) {
    warn('V-04', 'route schedule has ${routeSched.length} entries, not 2');
  }
  for (final e in eventList.where((e) => e['source'] == 'scheduled')) {
    if (!referenced.contains(e['id'])) {
      warn('V-04', 'scheduled event ${e['id']} is never referenced');
    }
  }

  // V-03 connectivity from every origin's start regions.
  final adj = {for (final id in regionIds) id: <String>{}};
  for (final r in routes) {
    if (r['open'] == true || opened.contains(r['id'])) {
      adj[r['a']]!.add(r['b'] as String);
      adj[r['b']]!.add(r['a'] as String);
    }
  }
  Set<String> reach(String from) {
    final seen = {from};
    final todo = [from];
    while (todo.isNotEmpty) {
      for (final n in adj[todo.removeLast()]!) {
        if (seen.add(n)) todo.add(n);
      }
    }
    return seen;
  }

  // V-05
  final originList = (origins['origins'] as List).cast<J>();
  final oids = originList.map((o) => o['id']).toList();
  if (oids.toSet().length != 4 ||
      !['air', 'fire', 'earth', 'water'].every(oids.contains)) {
    err('V-05', 'origins must be air, fire, earth, water once each');
  }
  final startSets = <String, String>{};
  for (final o in originList) {
    final starts = regions
        .where((r) => filterMatches(o['startRule'] as J, r))
        .map((r) => r['id'] as String)
        .toList();
    if (starts.isEmpty) err('V-05', 'origin ${o['id']} has no start region');
    final key = starts.join(',');
    if (startSets.containsKey(key)) {
      warn('V-05', 'origins ${startSets[key]} and ${o['id']} share starts');
    }
    startSets[key] = o['id'] as String;
    info('V-05', 'origin ${o['id']} starts in: $key');
    for (final s in starts) {
      final r = reach(s);
      if (r.length != regionIds.length) {
        err('V-03', 'from ${o['id']} start $s, unreachable: '
            '${regionIds.where((x) => !r.contains(x)).join(', ')}');
      }
    }
    if (!traitById.containsKey(o['traitBias'])) {
      err('V-05', 'origin ${o['id']} bias is not a trait');
    }
    final ab = o['ability'] as J;
    if (ab['kind'] == 'private_food') {
      final dial = ab['dial'] as String, min = ab['min'] as int;
      if (!regions.any((r) => (r[dial] as int) >= min)) {
        warn('V-05', 'ability of ${o['id']} matches no region');
      }
    }
  }

  // V-06
  const maxLevels = {
    'heat_resistance': 3,
    'cold_resistance': 3,
    'mobility': 3,
    'efficiency': 3,
    'strength': 3,
    'intelligence': 4,
    'cooperation': 2,
    'communication': 2,
  };
  if (traitList.length != 8 || traitById.length != 8) {
    err('V-06', 'need the 8 traits once each');
  }
  for (final e in maxLevels.entries) {
    final t = traitById[e.key];
    if (t == null) {
      err('V-06', 'missing trait ${e.key}');
      continue;
    }
    if (t['maxLevel'] != e.value) err('V-06', '${e.key} maxLevel');
    final social = e.key == 'cooperation' || e.key == 'communication';
    if (t['kind'] != (social ? 'social' : 'trait')) {
      err('V-06', '${e.key} kind');
    }
  }

  // V-07, V-10, V-11
  final treeIds = (genes['trees'] as List).map((t) => (t as J)['id']).toSet();
  if (geneById.length != geneList.length) err('V-07', 'duplicate gene ids');
  const stageOrder = ['cells', 'complex_life', 'society', 'civilization'];
  int stageIx(String s) => stageOrder.indexOf(s);
  var combos = 0;
  for (final g in geneList) {
    final id = g['id'] as String;
    if (!treeIds.contains(g['tree'])) err('V-07', '$id: unknown tree');
    final req = (g['requires'] as List).cast<String>();
    for (final p in req) {
      final pg = geneById[p];
      if (pg == null) {
        err('V-07', '$id requires unknown $p');
        continue;
      }
      if ((g['tier'] as int) < (pg['tier'] as int)) {
        err('V-07', '$id tier below parent $p');
      }
      if (stageIx(g['stage'] as String) < stageIx(pg['stage'] as String)) {
        err('V-07', '$id stage below parent $p');
      }
    }
    final effects = (g['effects'] as List).cast<J>();
    final tl = effects.where((e) => e['kind'] == 'trait_level').toList();
    if (tl.length > 1) err('V-11', '$id has more than one trait_level');
    final keys = effects
        .where((e) => e['kind'] == 'modifier')
        .map((e) => e['key'])
        .toList();
    if (keys.toSet().length != keys.length) {
      err('V-11', '$id has two modifiers on one key');
    }
    if (g['combination'] == true) {
      combos++;
      if (tl.isNotEmpty) err('V-11', 'combination $id has a trait_level');
      if (req.length == 2 &&
          (ancestors(req[0], geneById).contains(req[1]) ||
              ancestors(req[1], geneById).contains(req[0]))) {
        err('V-07', '$id: parents are ancestors of one another');
      }
    }
    // V-10
    if (tl.isNotEmpty) {
      final t = traitById[tl.first['trait']];
      if (t == null || (t['upkeepPerLevel'] as num) <= 0) {
        err('V-10', '$id raises a trait without upkeep');
      }
      if (g.containsKey('upkeep')) err('V-10', '$id: trait gene with upkeep');
    } else if (((g['upkeep'] as num?) ?? 0) <= 0) {
      err('V-10', '$id: non-trait gene needs upkeep > 0');
    }
  }
  // cycles
  for (final g in geneList) {
    if (ancestors(g['id'] as String, geneById).contains(g['id'])) {
      err('V-07', 'cycle through ${g['id']}');
    }
  }
  if (combos < 2 || combos > 3) warn('V-11', '$combos combination genes');
  for (final t in treeIds) {
    if (!geneList.any((g) =>
        g['tree'] == t && (g['requires'] as List).isEmpty)) {
      err('V-11', 'tree $t has no root');
    }
  }
  if (geneList.length < 23 || geneList.length > 27) {
    warn('V-11', '${geneList.length} genes, outside 23-27');
  }

  // V-08: per-trait gene count; reachability; bias info.
  final perTrait = <String, List<String>>{};
  for (final g in geneList) {
    for (final e in (g['effects'] as List).cast<J>()) {
      if (e['kind'] == 'trait_level') {
        (perTrait[e['trait'] as String] ??= []).add(g['id'] as String);
      }
    }
  }
  for (final e in perTrait.entries) {
    final max = traitById[e.key]?['maxLevel'] as int? ?? 0;
    if (e.value.length > max) {
      err('V-08', '${e.value.length} genes raise ${e.key}, max $max');
    }
  }
  for (final o in originList) {
    final bias = o['traitBias'] as String;
    final reachable = buyable(geneList, geneById, traitById, {bias: 1});
    for (final g in geneList) {
      if (!reachable.contains(g['id'])) {
        info('V-08', '${g['id']} cannot be bought by origin ${o['id']} '
            '(bias $bias)');
      }
    }
  }
  final reachableAny = buyable(geneList, geneById, traitById, const {});
  for (final g in geneList) {
    if (!reachableAny.contains(g['id'])) {
      err('V-08', '${g['id']} is unreachable');
    }
  }

  // V-09
  for (final g in geneList) {
    for (final f in ['goodWhen', 'badWhen']) {
      final t = g[f] as J?;
      if (t == null ||
          (t['en'] as String? ?? '').trim().isEmpty ||
          (t['es'] as String? ?? '').trim().isEmpty) {
        err('V-09', '${g['id']}: empty $f');
      }
    }
  }

  // V-12
  for (final t in maxLevels.keys) {
    if (!perTrait.containsKey(t)) err('V-12', 'no gene raises $t');
  }

  // V-13
  if (eventById.length != eventList.length) err('V-13', 'duplicate event ids');
  final bands = [false, false, false];
  for (final e in eventList) {
    final effects = (e['effects'] as List).cast<J>();
    final big = effects.any((x) =>
        x['kind'] == 'global_climate' ||
        x['kind'] == 'route' ||
        x['kind'] == 'population_loss' ||
        (x['kind'] == 'dial_delta' && x['permanent'] == true));
    if (big && e['warn'] != true) err('V-13', '${e['id']} must warn');
    if (e['source'] == 'deck') {
      final minEpoch = e['minEpoch'] as int;
      if (minEpoch > epochs - 1) err('V-13', '${e['id']} minEpoch too late');
      if (e['warn'] == true && minEpoch > epochs - 2) {
        err('V-13', '${e['id']} warns but minEpoch too late');
      }
      final w = e['weight'] as J;
      final byBand = (w['byBand'] as List).cast<num>();
      final byStage = (w['byStage'] as List).cast<num>();
      final edges = (b['bandEdges'] as List).cast<num>();
      for (var band = 0; band < 3; band++) {
        final lastEpochOfBand = band == 2
            ? epochs - 1
            : (edges[band] * epochs).ceil() - 1;
        if (byBand[band] > 0 &&
            byStage.any((x) => x > 0) &&
            minEpoch <= lastEpochOfBand) {
          bands[band] = true;
        }
      }
      // target must be satisfiable on base dials (occupied ignored)
      final target = e['target'] as J;
      if (target['kind'] == 'region' &&
          !regions.any((r) => filterMatches(target['filter'] as J?, r))) {
        warn('V-13', '${e['id']} filter matches no region on base dials');
      }
    }
  }
  for (var i = 0; i < 3; i++) {
    if (!bands[i]) warn('V-13', 'no deck event can be drawn in band $i');
  }
  if (eventList.length < 8 || eventList.length > 12) {
    warn('V-13', '${eventList.length} events, outside 8-12');
  }

  // V-14
  final rivalList = (rivals['rivals'] as List).cast<J>();
  if (rivalList.length != 2) err('V-14', 'need 2 rivals');
  if (rivalList.where((r) => r['predator'] == true).length != 1) {
    err('V-14', 'exactly one predator');
  }
  for (final r in rivalList) {
    final a = r['arrival'] as J;
    final mn = a['minEpoch'] as int, mx = a['maxEpoch'] as int;
    if (!(mn <= mx && mx <= epochs - 1)) {
      err('V-14', '${r['id']} arrival window');
    }
    if (!regions.any((g) => filterMatches(r['entry'] as J, g))) {
      err('V-14', '${r['id']} entry matches no region');
    }
    if ((r['startPopulation'] as num) < (b['pMin'] as num)) {
      err('V-14', '${r['id']} startPopulation < P_MIN');
    }
    for (final e in (r['baseLevels'] as J).entries) {
      if ((e.value as int) > (traitById[e.key]?['maxLevel'] as int? ?? 0)) {
        err('V-14', '${r['id']} ${e.key} above max');
      }
    }
    if (((r['ai'] as J)['traits'] as List).isEmpty) {
      err('V-14', '${r['id']} has no ai traits');
    }
  }

  // V-15 and derived sanity values
  num n(String k) => b[k] as num;
  if (!(n('pFound') <= n('pMin') &&
      n('pMin') < n('pColony') &&
      n('pColony') < n('pComplex'))) {
    err('V-15', 'P_FOUND <= P_MIN < P_COLONY < P_COMPLEX');
  }
  if (n('pStart') < n('pMin')) err('V-15', 'P_START < P_MIN');
  final tier = (b['tierCost'] as List).cast<num>();
  for (var i = 1; i < 4; i++) {
    if (tier[i] < tier[i - 1]) err('V-15', 'TIER_COST decreasing');
  }
  final edges = (b['bandEdges'] as List).cast<num>();
  if (!(edges[0] < edges[1])) err('V-15', 'BAND_EDGES order');
  if (n('kCoop') * 2 >= 1) err('V-15', 'K_COOP * 2 >= 1');
  if (n('cMin') > 1) err('V-15', 'C_MIN > 1');

  // Peak bound: world capacity at the highest Food dial each region can
  // reach (5) over the smallest upkeep per capita any gene set can have.
  final capMax = regions.length * 5 * n('kCap');
  final capBase =
      regions.fold<num>(0, (s, r) => s + (r['food'] as num)) * n('kCap');
  final effUp = traitById['efficiency']!['upkeepPerLevel'] as num;
  var bestRatio = double.infinity;
  for (var e = 0; e <= 3; e++) {
    final ratio = (1 + effUp * e) / (1 + n('kEff') * e);
    if (ratio < bestRatio) bestRatio = ratio.toDouble();
  }
  var mUpkeepMin = 1.0;
  for (final g in geneList) {
    for (final e in (g['effects'] as List).cast<J>()) {
      if (e['kind'] == 'modifier' &&
          e['key'] == 'upkeep' &&
          (e['factor'] as num) < 1) {
        mUpkeepMin *= (e['factor'] as num).toDouble();
      }
    }
  }
  final uMin = n('u0') * bestRatio * mUpkeepMin;
  final peakBound = capMax / uMin;
  final ws = b['wStage'] as J;
  final stageVals = [
    for (final s in stageOrder) (ws[s] as num).toDouble(),
  ];
  final within = n('wEpoch') * epochs + n('wPeak') * math.sqrt(peakBound);
  for (var i = 1; i < 4; i++) {
    final step = stageVals[i] - stageVals[i - 1];
    if (step < 0) err('V-15', 'W_STAGE decreasing');
    if (step <= within) {
      err('V-15', 'W_STAGE step ${stageOrder[i]} = $step <= '
          '${within.toStringAsFixed(0)} (stage first)');
    }
  }
  final sigmaStar = (n('kNatural') + n('kStarve')) /
      (n('kBirth') + n('kStarve'));
  if (sigmaStar >= 1) err('V-15', 'sigma* >= 1');
  // Modifier products one species can hold at once (genes + one active
  // timed drawback): every subset of gene modifiers on a key, times 1 or a
  // drawback factor on that key.
  List<double> products(String key) {
    final f = <double>[];
    for (final g in geneList) {
      for (final e in (g['effects'] as List).cast<J>()) {
        if (e['kind'] == 'modifier' && e['key'] == key) {
          f.add((e['factor'] as num).toDouble());
        }
      }
    }
    final timed = <double>[1.0];
    for (final dw in (b['offerDrawbacks'] as List).cast<J>()) {
      if (dw['kind'] == 'timed_modifier' && dw['key'] == key) {
        timed.add((dw['factor'] as num).toDouble());
      }
    }
    final out = <double>[];
    for (var mask = 0; mask < (1 << f.length); mask++) {
      var p = 1.0;
      for (var i = 0; i < f.length; i++) {
        if (mask & (1 << i) != 0) p *= f[i];
      }
      for (final t in timed) {
        out.add(p * t);
      }
    }
    return out;
  }

  // CR-03 (V-15): private food bounded below sigma*_min - 0.1.
  final mStarvMin = products('starvation').reduce(math.min);
  final mBirthsMax = products('births').reduce(math.max);
  final coopMax = traitById['cooperation']!['maxLevel'] as int;
  final kStarveMin = n('kStarve') * (1 - n('kCoop') * coopMax) * mStarvMin;
  final sigmaStarMin = (n('kNatural') + kStarveMin) /
      (n('kBirth') * mBirthsMax + kStarveMin);
  final shareLimit = sigmaStarMin - 0.1;
  for (final o in originList) {
    final ab = o['ability'] as J;
    if (ab['kind'] == 'private_food' &&
        (ab['shareOfNeed'] as num) >= shareLimit) {
      err('V-15', '${o['id']} shareOfNeed ${ab['shareOfNeed']} >= '
          'sigma*_min - 0.1 = ${shareLimit.toStringAsFixed(3)} (CR-03)');
    }
  }
  info('V-15', 'private food limit: shareOfNeed < ${shareLimit.toStringAsFixed(3)} '
      '(sigma*_min ${sigmaStarMin.toStringAsFixed(3)}, M_STARV_MIN '
      '${mStarvMin.toStringAsFixed(3)}, M_BIRTHS_MAX $mBirthsMax)');

  var mMigMax = 1.0;
  for (final g in geneList) {
    for (final e in (g['effects'] as List).cast<J>()) {
      if (e['kind'] == 'modifier' &&
          e['key'] == 'migration' &&
          (e['factor'] as num) > 1) {
        mMigMax *= (e['factor'] as num).toDouble();
      }
    }
  }
  var timedMig = 1.0;
  for (final dw in (b['offerDrawbacks'] as List).cast<J>()) {
    if (dw['kind'] == 'timed_modifier' &&
        dw['key'] == 'migration' &&
        (dw['factor'] as num) > timedMig) {
      timedMig = (dw['factor'] as num).toDouble();
    }
  }
  mMigMax *= timedMig;
  // MIG_GAIN worst case over stress levels and stress_deaths products
  // (spec MIG-3 v1.1).
  final maxMob = traitById['mobility']!['maxLevel'] as int;
  var migGain = 0.0;
  var worstAt = '';
  for (final msd in products('stress_deaths').toSet()) {
    for (var st = 0; st <= (b['tEffLimit'] as int); st++) {
      final phi = math.max(n('fitMin').toDouble(), 1 - n('kT') * st);
      final deaths = n('kNatural') + n('kStress') * st * msd + n('kStarve');
      final sig = deaths / (n('kBirth') * phi + n('kStarve'));
      if (sig >= 1) continue;
      final g = 2 *
          n('kMig') *
          (1 + n('kMob') * maxMob) *
          mMigMax *
          (1 - sig * phi) *
          deaths /
          n('kBirth');
      if (g > migGain) {
        migGain = g.toDouble();
        worstAt = 'stress $st, stress_deaths x${msd.toStringAsFixed(2)}';
      }
    }
  }
  if (migGain >= 1) {
    warn('V-15', 'MIG_GAIN worst case ${migGain.toStringAsFixed(3)} >= 1 ($worstAt)');
  } else if (migGain > 0.6) {
    warn('V-15', 'MIG_GAIN worst case ${migGain.toStringAsFixed(3)} above the '
        '0.6 aim ($worstAt)');
  }
  final f = n('regrowFloor').toDouble(), q = n('gatherShare').toDouble();
  final c = q / (1 - q) * n('kCap') / n('kRegrow');
  final a = 4 * (1 - f) - c;
  final xStar = (a + math.sqrt(a * a + 16 * f * (1 - f))) / (8 * (1 - f));
  if (xStar < 0.15) warn('V-15', 'x* ${xStar.toStringAsFixed(3)} < 0.15');
  final minutes = n('ticksPerEpoch') * epochs * n('tickSeconds') / 60;
  if (minutes < 20 || minutes > 30) {
    warn('V-15', 'era is ${minutes.toStringAsFixed(1)} min at 1x');
  }
  info('V-15', 'sigma* = ${sigmaStar.toStringAsFixed(4)}, x* = '
      '${xStar.toStringAsFixed(4)}, M_MIG_MAX = $mMigMax, MIG_GAIN worst case = '
      '${migGain.toStringAsFixed(3)} ($worstAt, Mobility $maxMob)');
  info('V-15', 'era = ${minutes.toStringAsFixed(1)} min at 1x; '
      'peak bound = ${peakBound.toStringAsFixed(0)} pop '
      '(capacity ${capMax.toStringAsFixed(0)} at Food 5 everywhere, base '
      '${capBase.toStringAsFixed(0)}; u_min ${uMin.toStringAsFixed(4)}); '
      'most one stage can add = ${within.toStringAsFixed(0)}');

  // V-16: every localized text has non-empty en and es (schema also checks).
  void walk(dynamic node, String path) {
    if (node is Map) {
      if (node.length == 2 && node.containsKey('en') && node.containsKey('es')) {
        for (final l in ['en', 'es']) {
          if ((node[l] as String).trim().isEmpty) err('V-16', '$path.$l empty');
        }
        return;
      }
      node.forEach((k, v) => walk(v, '$path.$k'));
    } else if (node is List) {
      for (var i = 0; i < node.length; i++) {
        walk(node[i], '$path[$i]');
      }
    }
  }

  d.forEach((k, v) => walk(v, k));

  // Writer's text rules (phase 2 review round 1): length limits, same in
  // EN and ES, and a few terminology checks. Warnings, so the writer decides.
  const limits = {
    'name': 20,
    'goodWhen': 60,
    'badWhen': 60,
    'flavor': 90,
    'description': 120,
    'warningText': 110,
  };
  final styleEn = {
    RegExp(r'\b(ice age|warm period)\b', caseSensitive: false):
        'use the event names (Long Winter, Warm Pulse)',
    RegExp(r'\broad\b', caseSensitive: false): 'route, not road',
  };
  final styleEs = {
    RegExp(r'\b(glaciación|periodo cálido)\b', caseSensitive: false):
        'use the event names (Largo Invierno, Pulso Cálido)',
    RegExp(r'\bcomida\b', caseSensitive: false): 'alimento, not comida',
    RegExp(r'(?<!por el )\bcaminos?\b', caseSensitive: false):
        'ruta, not camino (except "por el camino")',
    RegExp(r'\btodo el mundo\b', caseSensitive: false):
        'el mundo entero, not todo el mundo',
    RegExp(r'\b(sola|solo|listo|lista)\b(?= en)', caseSensitive: false):
        'do not gender the reader',
    RegExp(r'\d%'): 'Spanish percent needs a non-breaking space: "20 %"',
    RegExp(r'\d %'): 'use a non-breaking space before %',
  };
  void texts(dynamic node, String path, String? key) {
    if (node is Map) {
      if (node.length == 2 && node.containsKey('en') && node.containsKey('es')) {
        final max = limits[key];
        for (final l in ['en', 'es']) {
          final t = node[l] as String;
          if (max != null && t.length > max) {
            warn('TEXT', '$path.$l is ${t.length} chars (limit $max for $key)');
          }
          for (final e in (l == 'en' ? styleEn : styleEs).entries) {
            if (e.key.hasMatch(t)) warn('STYLE', '$path.$l: ${e.value}');
          }
        }
        return;
      }
      node.forEach((k, v) => texts(v, '$path.$k', k as String));
    } else if (node is List) {
      for (var i = 0; i < node.length; i++) {
        texts(node[i], '$path[$i]', key);
      }
    }
  }

  d.forEach((k, v) => texts(v, k, null));

  // V-17: id pattern and uniqueness across kinds; 'player' reserved.
  final idRe = RegExp(r'^[a-z][a-z0-9_]{1,47}$');
  final allIds = <String, String>{};
  void id(String kind, String v) {
    if (!idRe.hasMatch(v)) err('V-17', '$kind id "$v" pattern');
    final prev = allIds[v];
    if (prev != null && prev != kind) {
      warn('V-17', 'id "$v" used as $prev and $kind');
    }
    allIds[v] = kind;
  }

  for (final r in regions) {
    id('region', r['id'] as String);
  }
  for (final r in routes) {
    id('route', r['id'] as String);
  }
  for (final g in geneList) {
    id('gene', g['id'] as String);
  }
  for (final e in eventList) {
    id('event', e['id'] as String);
  }
  for (final r in rivalList) {
    id('rival', r['id'] as String);
    if (r['id'] == 'player') err('V-17', 'rival id player is reserved');
  }
  for (final t in genes['trees'] as List) {
    id('tree', (t as J)['id'] as String);
  }
  for (final o in originList) {
    id('ability', (o['ability'] as J)['id'] as String);
  }
  for (final dw in (b['offerDrawbacks'] as List).cast<J>()) {
    id('drawback', dw['id'] as String);
  }

  // V-18
  if (b['socInt'] != 3 || b['socCoop'] != 1 || b['socComm'] != 1) {
    err('V-18', 'society prerequisites differ from the core');
  }
  if (b['complexRegions'] != 2) err('V-18', 'complexRegions differs');

  // V-19
  for (final e in d.entries) {
    if (e.value['schemaVersion'] != 1) err('V-19', '${e.key} schemaVersion');
  }
  if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(b['contentVersion'] as String)) {
    err('V-19', 'contentVersion is not semantic');
  }

  // OI-18 guideline: thermal genes develop within about one epoch.
  for (final g in geneList) {
    final tl = (g['effects'] as List).cast<J>().where(
          (e) => e['kind'] == 'trait_level',
        );
    if (tl.isNotEmpty &&
        (tl.first['trait'] == 'heat_resistance' ||
            tl.first['trait'] == 'cold_resistance') &&
        (g['devTicks'] as int) > (b['ticksPerEpoch'] as int)) {
      warn('OI-18', '${g['id']} develops in ${g['devTicks']} ticks, '
          'more than one epoch');
    }
  }
}

Set<String> ancestors(String id, Map<String, J> byId) {
  final seen = <String>{};
  final todo = [...((byId[id]?['requires'] as List?) ?? const []).cast<String>()];
  while (todo.isNotEmpty) {
    final g = todo.removeLast();
    if (seen.add(g)) {
      todo.addAll(((byId[g]?['requires'] as List?) ?? const []).cast<String>());
    }
  }
  return seen;
}

/// Genes a species with [bias] can eventually own, honoring parents,
/// maxLevel (GENE-4 #5) and the stage order.
Set<String> buyable(
  List<J> genes,
  Map<String, J> byId,
  Map<String, J> traits,
  Map<String, int> bias,
) {
  final owned = <String>{};
  final levels = Map<String, int>.from(bias);
  var changed = true;
  while (changed) {
    changed = false;
    for (final g in genes) {
      final id = g['id'] as String;
      if (owned.contains(id)) continue;
      final req = (g['requires'] as List).cast<String>();
      if (!req.every(owned.contains)) continue;
      final tl = (g['effects'] as List).cast<J>().where(
            (e) => e['kind'] == 'trait_level',
          );
      if (tl.isNotEmpty) {
        final t = tl.first['trait'] as String;
        final max = traits[t]!['maxLevel'] as int;
        if ((levels[t] ?? 0) >= max) continue;
        levels[t] = (levels[t] ?? 0) + 1;
      }
      owned.add(id);
      changed = true;
    }
  }
  return owned;
}
