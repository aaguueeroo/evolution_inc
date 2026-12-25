// The land the game advises for a first era, and why (08 §6.3).

import 'package:evolution_inc/app/start_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';

void main() {
  test('the shipped world: the best start land of each origin, and what makes it the best', () {
    final c = testController();
    final best = {
      for (final origin in testContent.origins)
        origin.id.value: () {
          c.newRun(origin.id, Difficulty.gentle);
          final advice = bestStart(c.snapshot.value!)!;
          return (advice.region.value, advice.reason);
        }(),
    };
    expect(best, {
      'air': ('brimming_basin', StartReason.food),
      'fire': ('cinder_terraces', StartReason.climate),
      'earth': ('folded_ridges', StartReason.climate),
      'water': ('brimming_basin', StartReason.food),
    });
  });

  group('among', () {
    /// (heat or cold, Food, reach) of each land, in the world's order.
    StartAdvice? among(List<(int, int, double)> lands) => bestOf([
      for (final (i, (stress, food, reach)) in lands.indexed)
        (
          start: StartRegionView(
            region: RegionId('$i'),
            fit: 1,
            reach: reach,
            // Either hurts the same.
            stressHeat: i.isEven ? stress : 0,
            stressCold: i.isEven ? 0 : stress,
          ),
          food: food,
        ),
    ]);

    test('one land, there is nothing to advise', () => expect(among([(0, 5, 1)]), isNull));

    test('heat and cold weigh more than food', () {
      expect(among([(2, 5, 1), (1, 5, 1), (0, 1, 0.5)]), (region: const RegionId('2'), reason: StartReason.climate));
    });

    test('at the same climate, the food within reach, not the Food of the land', () {
      expect(among([(0, 5, 0.5), (0, 3, 1)]), (region: const RegionId('1'), reason: StartReason.food));
    });

    test('«the most food» is only said when no start land reaches more', () {
      expect(among([(0, 2, 1), (0, 3, 1), (1, 5, 1)]), (region: const RegionId('1'), reason: null));
    });

    test('equal lands: the first of the world, for no reason to tell', () {
      expect(among([(1, 5, 1), (0, 3, 1), (0, 3, 1)]), (region: const RegionId('1'), reason: null));
    });

    test('the best of the bad ones has no climate to boast of, nor food', () {
      expect(among([(2, 3, 1), (1, 3, 1)]), (region: const RegionId('1'), reason: null));
      expect(among([(1, 3, 1), (1, 4, 1)]), (region: const RegionId('1'), reason: null));
    });
  });
}
