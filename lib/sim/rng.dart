// Seeded, serializable randomness (architecture §10 D1–D3).

import 'ids.dart';

const int _mask32 = 0xffffffff;

int _rotl(int x, int k) => ((x << k) | (x >>> (32 - k))) & _mask32;

/// FNV-1a 32 of a string's UTF-16 code units (names are ASCII ids).
int fnv1a32(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & _mask32;
  }
  return h;
}

/// xoshiro128** (Blackman & Vigna): 32-bit output, 128-bit state.
final class Xoshiro128ss {
  Xoshiro128ss.fromState(List<int> state)
      : _s0 = state[0] & _mask32,
        _s1 = state[1] & _mask32,
        _s2 = state[2] & _mask32,
        _s3 = state[3] & _mask32 {
    if (_s0 | _s1 | _s2 | _s3 == 0) throw ArgumentError('xoshiro state must not be all zero');
  }

  /// A stream seeded by SplitMix32 from (seed, FNV-1a 32 of its name) (D1).
  factory Xoshiro128ss.named(int seed, String name) {
    var x = (seed ^ fnv1a32(name)) & _mask32;
    int next() {
      x = (x + 0x9e3779b9) & _mask32;
      var z = x;
      z = ((z ^ (z >>> 16)) * 0x85ebca6b) & _mask32;
      z = ((z ^ (z >>> 13)) * 0xc2b2ae35) & _mask32;
      return (z ^ (z >>> 16)) & _mask32;
    }

    final s = [next(), next(), next(), next()];
    if (s.every((v) => v == 0)) s[0] = 1;
    return Xoshiro128ss.fromState(s);
  }

  int _s0, _s1, _s2, _s3;

  List<int> get state => [_s0, _s1, _s2, _s3];

  int nextUint32() {
    final result = (_rotl((_s1 * 5) & _mask32, 7) * 9) & _mask32;
    final t = (_s1 << 9) & _mask32;
    _s2 ^= _s0;
    _s3 ^= _s1;
    _s1 ^= _s2;
    _s0 ^= _s3;
    _s2 ^= t;
    _s3 = _rotl(_s3, 11);
    return result;
  }

  /// Uniform in [0, 1): the top 24 bits / 2²⁴ (D3).
  double nextDouble() => (nextUint32() >>> 8) / 16777216.0;

  /// Uniform in 0..n−1, unbiased by rejection sampling (D3).
  int uniformInt(int n) {
    if (n <= 0) throw ArgumentError.value(n, 'n');
    final limit = (0x100000000 ~/ n) * n;
    while (true) {
      final r = nextUint32();
      if (r < limit) return r % n;
    }
  }

  /// Uniform in lo..hi inclusive.
  int uniformRange(int lo, int hi) => lo + uniformInt(hi - lo + 1);

  bool chance(double p) => nextDouble() < p;

  /// Index picked by weight, walking the weights in their (content) order
  /// (D3). Returns −1 if every weight is 0.
  int weightedPick(List<double> weights) {
    var total = 0.0;
    for (final w in weights) {
      total += w;
    }
    if (total <= 0) return -1;
    final r = nextDouble() * total;
    var acc = 0.0;
    var last = -1;
    for (var i = 0; i < weights.length; i++) {
      if (weights[i] <= 0) continue;
      last = i;
      acc += weights[i];
      if (r < acc) return i;
    }
    return last;
  }
}

/// The run's named streams (D1): a system draws only from its own stream.
final class RngStreams {
  RngStreams({required this.climate, required this.events, required this.offers, required this.pickups, required this.rivals});

  factory RngStreams.seeded(int seed, Iterable<RivalId> rivals) => RngStreams(
        climate: Xoshiro128ss.named(seed, 'climate'),
        events: Xoshiro128ss.named(seed, 'events'),
        offers: Xoshiro128ss.named(seed, 'offers'),
        pickups: pickupStream(seed),
        rivals: {for (final r in rivals) r: rivalStream(seed, r)},
      );

  factory RngStreams.fromJson(Map<String, Object?> j, int seed, Iterable<RivalId> rivalIds) {
    List<int> words(Object? v) => [for (final x in v! as List) x as int];
    final saved = (j['rivals'] as Map?)?.cast<String, Object?>() ?? const {};
    return RngStreams(
      climate: Xoshiro128ss.fromState(words(j['climate'])),
      events: Xoshiro128ss.fromState(words(j['events'])),
      offers: Xoshiro128ss.fromState(words(j['offers'])),
      // A save from before pickups has none: seeded as at run start (§11.2).
      pickups: j['pickups'] == null ? pickupStream(seed) : Xoshiro128ss.fromState(words(j['pickups'])),
      rivals: {
        // A rival added by a content patch is seeded as at run start (§11.3).
        for (final r in rivalIds)
          r: saved.containsKey(r.value) ? Xoshiro128ss.fromState(words(saved[r.value])) : rivalStream(seed, r),
      },
    );
  }

  static Xoshiro128ss pickupStream(int seed) => Xoshiro128ss.named(seed, 'pickups');

  /// A rival's stream is named `rival:<id>` so it never collides with a
  /// system stream (D1).
  static Xoshiro128ss rivalStream(int seed, RivalId id) => Xoshiro128ss.named(seed, 'rival:${id.value}');

  final Xoshiro128ss climate;
  final Xoshiro128ss events;
  final Xoshiro128ss offers;
  final Xoshiro128ss pickups;
  final Map<RivalId, Xoshiro128ss> rivals;

  Map<String, Object?> toJson() => {
        'climate': climate.state,
        'events': events.state,
        'offers': offers.state,
        'pickups': pickups.state,
        'rivals': {for (final e in rivals.entries) e.key.value: e.value.state},
      };
}
