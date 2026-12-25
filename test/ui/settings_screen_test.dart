import 'dart:io';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/app_version.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/haptics.dart';
import 'package:evolution_inc/ui/screens/how_to_play_screen.dart';
import 'package:evolution_inc/ui/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  Future<AppServices> openSettings(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(reduceMotion: ReduceMotionSetting.on),
    Size size = smallPhone,
  }) async {
    final s = testServices(settings: settings);
    onPhone(tester, size);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    // The title may drift forever: fixed pumps, then settle once it is covered.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(settings.language == LanguageSetting.spanish ? 'Ajustes' : 'Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    return s;
  }

  testWidgets('changing the language switches every text at once, and back on the Title', (tester) async {
    final h = await openSettings(tester);
    expect(find.text('Pause for offers and warnings'), findsOneWidget);
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(h.settings.value.language, LanguageSetting.spanish);
    expect(find.text('Pausar con ofertas y avisos'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva era'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Igual que el teléfono').first);
    await tester.pumpAndSettle();
    expect(h.settings.value.language, LanguageSetting.system);
    expect(find.text('Settings'), findsOneWidget, reason: 'the test phone is in English');
  });

  testWidgets('the toggles and reduce motion apply at once and are saved', (tester) async {
    final h = await openSettings(tester, settings: const AppSettings());
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value, isTrue);
    await tester.tap(find.text('Pause for offers and warnings'));
    await tester.pumpAndSettle();
    expect(h.settings.value.pauseForDecisions, isFalse);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value, isFalse, reason: 'the switch follows');
    await tester.tap(find.text('Collect bonuses automatically'));
    await tester.pumpAndSettle();
    expect(h.settings.value.collectPickups, isTrue);
    await tester.tap(find.text('Vibration'));
    await tester.pumpAndSettle();
    expect(h.settings.value.haptics, isFalse);
    await tester.tap(find.text('Sounds'));
    await tester.pumpAndSettle();
    expect((h.settings.value.sound, h.settings.value.haptics), (false, false));
    await scrollTo(tester, find.text('On'));
    await tester.tap(find.text('On'));
    await tester.pumpAndSettle();
    expect(h.settings.value.reduceMotion, ReduceMotionSetting.on);
    final context = tester.element(find.byType(SettingsScreen));
    expect(resolveReduceMotion(h.settings.value, system: false), isTrue);
    expect(Theme.of(context).pageTransitionsTheme.builders[TargetPlatform.iOS].runtimeType.toString(), '_InstantTransitions');
  });

  for (final size in [smallPhone, largePhone]) {
    for (final language in [LanguageSetting.english, LanguageSetting.spanish]) {
      testWidgets('Settings and How to play fit ${size.width.round()}×${size.height.round()} in ${language.name} at 200%, to the last line', (tester) async {
        await openSettings(
          tester,
          settings: AppSettings(reduceMotion: ReduceMotionSetting.on, language: language),
          size: size,
        );
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        final english = language == LanguageSetting.english;
        final howTo = find.text(english ? 'How to play' : 'Cómo se juega');
        expect(tester.takeException(), isNull);
        await scrollTo(tester, find.textContaining(appVersion));
        expect(tester.takeException(), isNull);
        await scrollTo(tester, howTo);
        await tester.tap(howTo);
        await tester.pumpAndSettle();
        expect(find.byType(HowToPlayScreen), findsOneWidget);
        await scrollTo(tester, find.text(english ? 'Civilization' : 'Civilización'));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('with vibration off no haptic reaches the phone', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.startsWith('HapticFeedback')) calls.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final h = await openSettings(tester);
    final context = tester.element(find.byType(SettingsScreen));
    haptic(context, Haptic.light);
    await tester.pump();
    expect(calls, hasLength(1));
    await h.settings.update((s) => s.copyWith(haptics: false));
    haptic(context, Haptic.light);
    haptic(context, Haptic.error);
    await tester.pump();
    expect(calls, hasLength(1));
  });

  testWidgets('«Show the tutorial again» asks for it, leaving the beats seen, then rests', (tester) async {
    final h = await openSettings(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3}));
    final button = find.widgetWithText(TextButton, 'Show the tutorial again');
    await scrollTo(tester, button);
    expect(tester.widget<TextButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(h.settings.value.tutorialAgain, isTrue);
    expect(h.settings.value.tutorialSeen, {1, 2, 3}, reason: 'the era being played goes on as it was');
    expect(tester.widget<TextButton>(button).onPressed, isNull);
    expect(find.text('It will show in your next era.'), findsOneWidget);
  });

  testWidgets('About shows the app and content versions', (tester) async {
    await openSettings(tester);
    await scrollTo(tester, find.textContaining('Version $appVersion'));
    expect(find.text('Version $appVersion · content ${testContent.contentVersion}'), findsOneWidget);
  });

  test('the version in Settings is pubspec.yaml\'s', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, appVersion);
  });
}
