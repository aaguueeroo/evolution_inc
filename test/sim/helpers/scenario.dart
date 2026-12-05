import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';

import 'content_files.dart';

/// Fixture content: the shipped files with both rivals made identical,
/// non-predator copies of the Pale Drifters (fixtures are test inputs, not
/// balance). [edit] can change them further.
/// [quiet] removes every scheduled and deck event.
ContentCatalog twinRivalContent({
  void Function(Map<String, dynamic> rival, int index)? edit,
  int? shiftEveryEpochs,
  int? epochsPerEra,
  bool quiet = false,
}) {
  var files = shippedContentFiles();
  if (quiet) files = _quiet(files);
  files = mutated(files, 'rivals.json', (j) {
    final rivals = (j['rivals'] as List).cast<Map<String, dynamic>>();
    final base = Map<String, dynamic>.from(rivals.first)..['predator'] = false;
    for (var i = 0; i < rivals.length; i++) {
      final copy = {...base, 'id': rivals[i]['id'], 'baseLevels': Map<String, dynamic>.from(base['baseLevels'] as Map)};
      edit?.call(copy, i);
      rivals[i] = copy;
    }
  });
  if (shiftEveryEpochs != null || epochsPerEra != null) {
    files = mutated(files, 'balance.json', (j) {
      if (shiftEveryEpochs != null) j['shiftEveryEpochs'] = shiftEveryEpochs;
      if (epochsPerEra != null) j['epochsPerEra'] = epochsPerEra;
    });
  }
  return ContentCatalog.fromFiles(files);
}

/// Fixture content: the shipped files with no scheduled or deck events, for
/// tests of the ecology at rest.
ContentCatalog quietContent() => ContentCatalog.fromFiles(_quiet(shippedContentFiles()));

Map<String, String> _quiet(Map<String, String> files) {
  var f = mutated(files, 'world.json', (j) {
    j['climateSchedule'] = <Object>[];
    j['routeSchedule'] = <Object>[];
  });
  f = mutated(f, 'balance.json', (j) => j['deckChance'] = 0.0);
  return f;
}

extension ScenarioSim on Simulation {
  RunState get state => debugStateOf(this);

  /// Places a population of species [index] (0 = player) directly.
  void put(int index, String region, double size) {
    final s = state;
    final def = content.regionById[RegionId(region)]!;
    s.species[index].addPopulation(def, size).reportedSize = size;
  }

  double sizeOf(int index, String region) => state.species[index].populationIn(RegionId(region))?.size ?? 0;

  void closeAllRoutes() {
    for (final r in state.routes) {
      r.open = false;
    }
  }

  void run(int ticks, [void Function(StepResult r)? each]) {
    for (var i = 0; i < ticks; i++) {
      final r = step();
      each?.call(r);
    }
  }
}
