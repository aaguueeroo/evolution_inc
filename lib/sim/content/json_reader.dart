/// A content file that can't be read as its schema says (wrong type, missing
/// field, value out of its structural range). Carries the JSON path so the
/// error points at the exact place.
final class ContentFormatException implements Exception {
  ContentFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'ContentFormatException at $path: $message';
}

/// Typed, path-aware access to decoded JSON. Each getter checks the type and,
/// where given, the structural range of a value (the schemas' contract).
final class JsonReader {
  JsonReader(this.value, this.path);

  final Object? value;
  final String path;

  Never fail(String message) => throw ContentFormatException(path, message);

  Map<String, Object?> get _map {
    final v = value;
    if (v is Map<String, Object?>) return v;
    fail('expected an object');
  }

  List<Object?> get _list {
    final v = value;
    if (v is List<Object?>) return v;
    fail('expected an array');
  }

  bool has(String key) => _map.containsKey(key);

  JsonReader operator [](String key) {
    final m = _map;
    if (!m.containsKey(key)) {
      throw ContentFormatException('$path.$key', 'missing');
    }
    return JsonReader(m[key], '$path.$key');
  }

  JsonReader? optional(String key) =>
      has(key) ? JsonReader(_map[key], '$path.$key') : null;

  List<JsonReader> get items {
    final l = _list;
    return [for (var i = 0; i < l.length; i++) JsonReader(l[i], '$path[$i]')];
  }

  Iterable<String> get keys => _map.keys;

  /// Fails on a key outside [allowed] (the schemas' additionalProperties).
  void allowOnly(Set<String> allowed) {
    for (final k in keys) {
      if (!allowed.contains(k)) throw ContentFormatException('$path.$k', 'unknown field');
    }
  }

  String get asString {
    final v = value;
    if (v is String) return v;
    fail('expected a string');
  }

  bool get asBool {
    final v = value;
    if (v is bool) return v;
    fail('expected true or false');
  }

  int asInt({int? min, int? max}) {
    final v = value;
    if (v is! int) fail('expected an integer');
    if (min != null && v < min) fail('$v is below $min');
    if (max != null && v > max) fail('$v is above $max');
    return v;
  }

  double asDouble({double? min, double? max, double? above, double? below}) {
    final v = value;
    if (v is! num) fail('expected a number');
    final d = v.toDouble();
    if (!d.isFinite) fail('expected a finite number');
    if (min != null && d < min) fail('$d is below $min');
    if (max != null && d > max) fail('$d is above $max');
    if (above != null && d <= above) fail('$d must be above $above');
    if (below != null && d >= below) fail('$d must be below $below');
    return d;
  }

  List<double> asDoubles({required int length, double? min}) {
    final l = items;
    if (l.length != length) fail('expected $length numbers, got ${l.length}');
    return [for (final x in l) x.asDouble(min: min)];
  }
}
