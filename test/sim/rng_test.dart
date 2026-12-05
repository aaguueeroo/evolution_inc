import 'package:evolution_inc/sim/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('xoshiro128** matches the reference vectors (D3)', () {
    final r = Xoshiro128ss.fromState([1, 2, 3, 4]);
    expect([r.nextUint32(), r.nextUint32(), r.nextUint32()], [11520, 0, 5927040]);
  });

  test('named streams are deterministic, independent and serializable (D1)', () {
    final a = Xoshiro128ss.named(42, 'events');
    final b = Xoshiro128ss.named(42, 'events');
    final c = Xoshiro128ss.named(42, 'climate');
    final first = [for (var i = 0; i < 5; i++) a.nextUint32()];
    expect([for (var i = 0; i < 5; i++) b.nextUint32()], first);
    expect([for (var i = 0; i < 5; i++) c.nextUint32()], isNot(first));
    final copy = Xoshiro128ss.fromState(a.state);
    expect(copy.nextUint32(), a.nextUint32());
  });

  test('uniform draws stay in range and use every value', () {
    final r = Xoshiro128ss.named(7, 'test');
    final seen = <int>{};
    for (var i = 0; i < 2000; i++) {
      final v = r.uniformRange(-1, 1);
      expect(v, inInclusiveRange(-1, 1));
      seen.add(v);
      expect(r.nextDouble(), allOf(greaterThanOrEqualTo(0), lessThan(1)));
    }
    expect(seen, {-1, 0, 1});
  });

  test('weighted picks skip zero weights', () {
    final r = Xoshiro128ss.named(3, 'pick');
    for (var i = 0; i < 500; i++) {
      expect(r.weightedPick([0, 2, 0, 1]), anyOf(1, 3));
    }
    expect(r.weightedPick([0, 0]), -1);
  });
}
