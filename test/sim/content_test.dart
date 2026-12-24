import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';

List<ContentIssue> _validate(Map<String, String> files) =>
    ContentValidator.validate(ContentCatalog.fromFiles(files));

void main() {
  final files = shippedContentFiles();

  test('the shipped content passes every rule with no warning', () {
    final issues = _validate(files).where((i) => i.level != IssueLevel.info).toList();
    expect(issues, isEmpty, reason: issues.join('\n'));
  });

  test('the content hash is stable and changes with any byte', () {
    final a = ContentCatalog.fromFiles(files).contentHash;
    final b = ContentCatalog.fromFiles(files).contentHash;
    final changed = {...files, 'world.json': '${files['world.json']} '};
    expect(a, b);
    expect(a, hasLength(16));
    expect(ContentCatalog.fromFiles(changed).contentHash, isNot(a));
  });

  test('a field of the wrong type is reported with its path', () {
    final broken = mutated(files, 'world.json', (j) => byId(j, 'regions', 'pale_crown')['food'] = 'lots');
    expect(
      () => ContentCatalog.fromFiles(broken),
      throwsA(isA<ContentFormatException>().having((e) => e.path, 'path', 'world.json.regions[0].food')),
    );
  });

  // One failing fixture per rule (architecture §15 «Content»): each mutates the
  // shipped content just enough to break that rule.
  final fixtures = <String, Map<String, String>>{
    'V-01': mutated(files, 'world.json', (j) => (j['regions'] as List).add({...byId(j, 'regions', 'glare_flats')})),
    'V-02': mutated(files, 'world.json', (j) => (j['routes'] as List).add({...byId(j, 'routes', 'crown_drift'), 'id': 'crown_drift_twin'})),
    'V-03': mutated(files, 'world.json', (j) {
      byId(j, 'routes', 'ridges_spires')['open'] = false;
      byId(j, 'routes', 'spires_terraces')['open'] = false;
    }),
    'V-04': mutated(files, 'world.json', (j) => (j['climateSchedule'] as List).first['epoch'] = 1),
    'V-05': mutated(files, 'origins.json', (j) => byId(j, 'origins', 'air')['startRule'] = {'terrain': {'max': -1}}),
    'V-06': mutated(files, 'traits.json', (j) => byId(j, 'traits', 'cooperation')['maxLevel'] = 3),
    'V-07': mutated(files, 'genes.json', (j) => byId(j, 'genes', 'ember_skin')['requires'] = ['heat_vents']),
    'V-08': mutated(files, 'genes.json', (j) => (j['genes'] as List).add({...byId(j, 'genes', 'kin_bonds'), 'id': 'kin_bonds_twin'})),
    'V-09': mutated(files, 'genes.json', (j) => byId(j, 'genes', 'slow_burn')['goodWhen'] = {'en': 'Often.', 'es': ' '}),
    'V-10': mutated(files, 'genes.json', (j) => byId(j, 'genes', 'slow_burn')['upkeep'] = 0.1),
    'V-11': mutated(files, 'genes.json', (j) => (byId(j, 'genes', 'slow_burn')['effects'] as List).add({'kind': 'trait_level', 'trait': 'mobility'})),
    'V-12': mutated(files, 'genes.json', (j) {
      for (final id in ['kin_bonds', 'rooted_kin']) {
        ((byId(j, 'genes', id)['effects'] as List).first as Map)['trait'] = 'intelligence';
      }
    }),
    'V-13': mutated(files, 'events.json', (j) => byId(j, 'events', 'great_flood')['durationEpochs'] = 0),
    'V-14': mutated(files, 'rivals.json', (j) => byId(j, 'rivals', 'pale_drifters')['startPopulation'] = 0.5),
    'V-15': mutated(files, 'balance.json', (j) => j['pStart'] = 0.5),
    'V-16': mutated(files, 'world.json', (j) => byId(j, 'regions', 'pale_crown')['name'] = {'en': '', 'es': 'Corona Pálida'}),
    'V-17': mutated(files, 'balance.json', (j) => byId(j, 'offerDrawbacks', 'heavy_gene')['id'] = 'Heavy Gene'),
    'V-18': mutated(files, 'balance.json', (j) => j['socInt'] = 2),
    'V-20': mutated(files, 'balance.json', (j) => j['pickupTtlTicks'] = (j['pickupEveryTicks'] as int) + 1),
    'V-19': mutated(files, 'balance.json', (j) => j['contentVersion'] = '1.0'),
  };

  for (final MapEntry(key: rule, value: broken) in fixtures.entries) {
    test('$rule fires on its fixture', () {
      final errors = _validate(broken).where((i) => i.level == IssueLevel.error).map((i) => i.rule);
      expect(errors, contains(rule));
    });
  }

  test('V-20: the new-region pickup must be a whole number', () {
    final broken = mutated(files, 'balance.json', (j) => j['epColony'] = 10.5);
    expect(_validate(broken).where((i) => i.level == IssueLevel.error).map((i) => i.rule), ['V-20']);
  });

  test('CR-03: private food at or above the normal fed level is rejected', () {
    final broken = mutated(files, 'origins.json', (j) => byId(j, 'origins', 'earth')['ability']['shareOfNeed'] = 0.5);
    final errors = _validate(broken).where((i) => i.level == IssueLevel.error);
    expect(errors.map((i) => i.message), contains(contains('CR-03')));
  });
}
