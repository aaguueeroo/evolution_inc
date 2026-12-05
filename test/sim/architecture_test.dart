import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Iterable<File> _dartFiles(String dir) =>
    Directory(dir).existsSync() ? Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')) : const [];

final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]([^;]*);''', multiLine: true);

void main() {
  // Architecture §15 «sim is pure» (A1, D5, D6).
  test('lib/sim is pure Dart: allowed imports only, no clock, async or isolates', () {
    const allowed = {'dart:core', 'dart:convert', 'dart:collection', 'dart:typed_data', 'dart:math'};
    final forbidden = RegExp(r'\b(DateTime|Stopwatch|Future|async|Isolate|Random\()');
    for (final f in _dartFiles('lib/sim')) {
      final src = f.readAsStringSync();
      for (final m in _import.allMatches(src)) {
        final uri = m.group(1)!;
        if (!uri.startsWith('dart:')) {
          expect(uri.startsWith('package:'), isFalse, reason: '${f.path} imports $uri');
          continue;
        }
        expect(allowed, contains(uri), reason: '${f.path} imports $uri');
        if (uri == 'dart:math') {
          final shown = RegExp(r'show\s+([\w\s,]+)').firstMatch(m.group(2)!)?.group(1)?.split(',').map((s) => s.trim()).toSet();
          expect(shown, isNotNull, reason: '${f.path}: dart:math must be imported with show');
          expect({'sqrt', 'min', 'max'}.containsAll(shown!), isTrue, reason: '${f.path} shows $shown from dart:math');
        }
      }
      final code = src.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');
      expect(forbidden.hasMatch(code), isFalse, reason: '${f.path} uses ${forbidden.firstMatch(code)?.group(0)}');
    }
  });

  // Architecture §15 «Layers»: ui and game reach the simulation only through
  // its public surface. (The rule that ui and game never import each other
  // joins when the app shell replaces the hello-world skeleton.)
  test('ui and game import only sim/sim.dart from the simulation', () {
    for (final dir in ['lib/ui', 'lib/game', 'lib/app']) {
      for (final f in _dartFiles(dir)) {
        for (final m in _import.allMatches(f.readAsStringSync())) {
          final uri = m.group(1)!;
          if (uri.contains('sim/')) {
            expect(uri.endsWith('sim/sim.dart'), isTrue, reason: '${f.path} imports $uri');
          }
        }
      }
    }
  });
}
