import 'dart:convert';

import 'package:evolution_inc/sim/rules/derive.dart';
import 'package:evolution_inc/sim/rules/environment.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

// Spec DIFF (docs/design/01-systems-spec.md §5.20).
void main() {
  final files = shippedContentFiles();
  final content = shippedContent();
  const basin = RegionId('brimming_basin');

  const neutral = {
    'epIncome': 1,
    'knowledgeNeeded': 1,
    'eventChance': 1,
    'rivalArrivalShift': 0,
    'rivalPopulation': 1,
    'rivalStrength': 0,
    'playerModifiers': <String, num>{},
  };

  /// The shipped content with Harsh neutral except [levers].
  ContentCatalog harshWith(Map<String, Object> levers) => ContentCatalog.fromFiles(
      mutated(files, 'balance.json', (j) => (j['difficulty'] as Map)['harsh'] = {...neutral, ...levers}));

  /// Everything a lever can change.
  Map<String, Object> levered(ContentCatalog c) {
    final b = c.balance;
    return {
      'kEp': b.kEp,
      'kHarsh': b.kHarsh,
      'kCiv': b.kCiv,
      'deckChance': b.deckChance,
      'playerModifiers': b.playerModifiers,
      for (final r in c.rivals) ...{
        '${r.id.value} arrives': [r.arrivalMinEpoch, r.arrivalMaxEpoch],
        '${r.id.value} lands': r.startPopulation,
        '${r.id.value} levels': r.baseLevels,
      },
    };
  }

  test('a neutral level plays the very content of the files', () {
    expect(content.effective(Difficulty.gentle), same(content));
    final c = harshWith({});
    expect(c.effective(Difficulty.harsh), same(c));
  });

  test('levers never apply twice', () {
    final harsh = content.effective(Difficulty.harsh);
    expect(() => harsh.effective(Difficulty.harsh), throwsStateError);
    expect(() => newRun(harsh), throwsStateError);
  });

  test('each lever changes its own constants and nothing else', () {
    final b = content.balance;
    Map<String, Object> rivals(Object Function(RivalDef r) value, String what) =>
        {for (final r in content.rivals) '${r.id.value} $what': value(r)};
    final max = content.traitById[Traits.strength]!.maxLevel;
    final cases = <(Map<String, Object>, Map<String, Object>)>[
      ({'epIncome': 0.5}, {'kEp': b.kEp * 0.5, 'kHarsh': b.kHarsh * 0.5}),
      ({'knowledgeNeeded': 1.5}, {'kCiv': b.kCiv * 1.5}),
      ({'eventChance': 1.25}, {'deckChance': b.deckChance * 1.25}),
      ({'rivalArrivalShift': -2}, rivals((r) => [r.arrivalMinEpoch - 2, r.arrivalMaxEpoch - 2], 'arrives')),
      ({'rivalPopulation': 2}, rivals((r) => r.startPopulation * 2, 'lands')),
      (
        {'rivalStrength': 3},
        rivals((r) {
          final raised = (r.baseLevels[Traits.strength] ?? 0) + 3;
          return {...r.baseLevels, Traits.strength: raised > max ? max : raised};
        }, 'levels'),
      ),
      (
        {'playerModifiers': {'starvation': 1.5}},
        {'playerModifiers': {ModifierKey.starvation: 1.5}},
      ),
    ];
    for (final (lever, changed) in cases) {
      expect(levered(harshWith(lever).effective(Difficulty.harsh)), {...levered(content), ...changed}, reason: '$lever');
    }
  });

  test('player modifiers reach the player\'s fed reference and previews, never a rival\'s', () {
    final c = harshWith({'playerModifiers': {'starvation': 1.5, 'upkeep': 2}});
    Simulation at(Difficulty d) => newRun(c, difficulty: d)
      ..submit(const PlaceLife(basin))
      ..put(1, 'chill_drift', 40);
    final easy = at(Difficulty.gentle), hard = at(Difficulty.harsh);

    Genome genome(Simulation sim, int species) => Genome.of(sim.state.species[species], sim.content, 0);
    expect(genome(hard, 0).modifiers, {ModifierKey.starvation: 1.5, ModifierKey.upkeep: 2.0});
    expect(genome(hard, 1).modifiers, isEmpty);

    double reference(Simulation sim) {
      final g = genome(sim, 0), b = sim.content.balance;
      final dials = effectiveDials(sim.state, sim.state.region(basin), b);
      return sigmaStar(g, unitValues(g, sim.state.origin, dials, b), b);
    }

    expect(reference(hard), greaterThan(reference(easy)));

    // The Basin feeds this population at Gentle but not twice its need, so
    // only there does a thriftier gene help.
    GenePreview slowBurn(Simulation sim) {
      sim.state.playerSpecies.populations.single.size = 400;
      sim.step();
      return sim.snapshot.genes.firstWhere((g) => g.id == const GeneId('slow_burn')).preview!;
    }

    expect((slowBurn(easy).helped, slowBurn(hard).helped), (0, 1));
  });

  test('a run never feels the other levels\' values', () {
    final other = harshWith({'epIncome': 0.5, 'eventChance': 0});
    final a = newRun(content)..submit(const PlaceLife(basin));
    final z = newRun(other)..submit(const PlaceLife(basin));
    playScript(a, content.balance.eraTicks);
    playScript(z, content.balance.eraTicks);
    // The content hash is that of the files, which do differ.
    String save(Simulation s) => jsonEncode({...s.toSave()}..remove('contentHash'));
    expect(save(z), save(a));
  });
}
