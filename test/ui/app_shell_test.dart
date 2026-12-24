import 'dart:convert';
import 'dart:io';

import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/screens/content_error_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  testWidgets('the app opens on the Title in English', (tester) async {
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: testServices()));
    await tester.pump();
    expect(find.text('Seed a world. Guide its genes. Let nature decide.'), findsOneWidget);
    expect(find.text('New era'), findsOneWidget);
    expect(find.text('Best eras'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.bySemanticsLabel('Evolution Inc.'), findsOneWidget);
  });

  testWidgets('a Spanish phone gets Spanish, and the setting overrides the phone', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'ES')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(EvolutionIncApp(services: testServices()));
    await tester.pump();
    expect(find.text('Nueva era'), findsOneWidget);
    expect(find.text('Mejores eras'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);

    final services = testServices(settings: const AppSettings(language: LanguageSetting.english));
    await tester.pumpWidget(EvolutionIncApp(key: UniqueKey(), services: services)); // the app, opened again
    await tester.pump();
    expect(find.text('New era'), findsOneWidget);
    await services.settings.update((s) => s.copyWith(language: LanguageSetting.spanish));
    await tester.pump();
    expect(find.text('Nueva era'), findsOneWidget);
  });

  testWidgets('with reduce motion the title is still, so nothing keeps animating', (tester) async {
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on))));
    await tester.pumpAndSettle();
    expect(find.text('New era'), findsOneWidget);
  });

  testWidgets('New era, Best eras and Settings each open their screen, and back returns', (tester) async {
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on))));
    await tester.pumpAndSettle();
    for (final (button, title) in [('New era', 'Choose your origin'), ('Best eras', 'Best eras'), ('Settings', 'Settings')]) {
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('New era'), findsOneWidget);
    }
  });

  testWidgets('content errors show on a plain screen in debug builds', (tester) async {
    await tester.pumpWidget(const ContentErrorApp(problems: ['ERROR V-05: no start region for water']));
    expect(find.text('ERROR V-05: no start region for water'), findsOneWidget);
  });

  test('every English text has its Spanish text, with the same placeholders', () {
    Map<String, dynamic> arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
    final en = arb('en'), es = arb('es');
    final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
    expect(es.keys.where((k) => !k.startsWith('@')).toSet(), keys);
    // Placeholders at the top level only: ICU branches hold text, not names.
    Set<String> placeholders(String message) {
      final names = <String>{};
      var depth = 0;
      for (var i = 0; i < message.length; i++) {
        if (message[i] == '{') {
          if (depth == 0) {
            final m = RegExp(r'\w+').matchAsPrefix(message, i + 1);
            if (m != null) names.add(m[0]!);
          }
          depth++;
        } else if (message[i] == '}') {
          depth--;
        }
      }
      return names;
    }

    for (final k in keys) {
      expect(placeholders(es[k] as String), placeholders(en[k] as String), reason: k);
    }
  });

  test('no hard-coded color or duration in lib/ui outside the theme (06: tokens only)', () {
    final forbidden = RegExp(r'\bColor\(0x|\bColors\.|\bDuration\(');
    for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      // tokens live in lib/theme, outside lib/ui
      final code = f.readAsLinesSync().where((l) => !l.trimLeft().startsWith('//')).join('\n');
      expect(forbidden.hasMatch(code), isFalse, reason: '${f.path}: ${forbidden.firstMatch(code)?.group(0)}');
    }
  });
}
