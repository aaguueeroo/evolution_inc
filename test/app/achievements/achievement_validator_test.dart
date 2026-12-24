import 'dart:io';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/achievement_validator.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../sim/helpers/content_files.dart';

void main() {
  final content = shippedContent();
  final file = {achievementsFileName: File('assets/data/$achievementsFileName').readAsStringSync()};
  AchievementList parse(Map<String, String> f) => AchievementList.parse(f[achievementsFileName]!);
  Set<String> rules(Map<String, String> f) => {for (final i in AchievementValidator.validate(parse(f), content)) i.rule};
  Map<String, String> broken(String id, void Function(Map<String, dynamic> a) edit) =>
      mutated(file, achievementsFileName, (j) => edit(byId(j, 'achievements', id)));

  test('the shipped achievements pass every check', () {
    expect(AchievementValidator.validate(parse(file), content), isEmpty);
    expect(parse(file).all, hasLength(24));
  });

  // Failing fixtures for each check.
  Map<String, dynamic> first(Map<String, dynamic> a) => (a['all'] as List).first as Map<String, dynamic>;
  final fixtures = <(String, String), Map<String, String>>{
    ('A-01', 'a repeated id'): broken('first_society', (a) => a['id'] = 'complex_life'),
    ('A-01', 'a newer schema'): mutated(file, achievementsFileName, (j) => j['schemaVersion'] = 2),
    ('A-02', 'an unknown region'): broken('white_night', (a) => first(a)['include'] = ['atlantis']),
    ('A-02', 'an unknown event'): broken('after_the_winter', (a) => (a['at'] as Map)['event'] = 'long_summer'),
    ('A-02', 'an unknown rival'): broken('still_here', (a) => first(a)['steps'] = [{'what': 'rival_extinct', 'ref': 'nobody'}]),
    ('A-03', 'eight regions'): broken('every_region', (a) => first(a)['min'] = 8),
    ('A-03', 'Strength 4'): broken('set_in_stone', (a) => first(a)['minLevel'] = 4),
    ('A-03', 'a society with four genes'): broken('few_and_enough', (a) => first(a)['max'] = 4),
    ('A-03', 'five origins'): broken('twice_over', (a) => first(a)['count'] = 5),
    ('A-04', 'nothing asked'): broken('grown_together', (a) => a['all'] = <Object>[]),
    ('A-05', 'out of order'): broken('complex_life', (a) => a['tier'] = 'hard'),
    ('A-05', 'a hidden first one'): broken('grown_together', (a) => a['hidden'] = true),
    ('A-06', 'the notebook and an origin'): broken('four_beginnings', (a) => a['era'] = {'origin': 'air'}),
    ('A-07', 'a long name'): broken('whole_era', (a) => (a['name'] as Map)['es'] = 'Una era entera y verdadera'),
    ('A-07', 'a repeated name'): broken('whole_era', (a) => (a['name'] as Map)['en'] = 'Life in Common'),
    ('A-08', 'an unnamed origin'): broken('carried_by_wind', (a) => (a['description'] as Map)['en'] = 'Live in six regions.'),
  };
  for (final MapEntry(key: (rule, what), value: f) in fixtures.entries) {
    test('$rule fires on $what', () => expect(rules(f), contains(rule)));
  }

  test('an unknown field or a condition that asks nothing is reported with its path', () {
    Matcher at(String path) => throwsA(isA<ContentFormatException>().having((e) => e.path, 'path', path));
    expect(() => parse(broken('complex_life', (a) => a['reward'] = 5)), at('achievements.json.achievements[0].reward'));
    expect(
      () => parse(broken('grown_together', (a) => a['all'] = [{'kind': 'regions'}])),
      at('achievements.json.achievements[2].all[0]'),
    );
  });
}
