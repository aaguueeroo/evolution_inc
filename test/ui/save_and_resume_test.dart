import 'dart:io';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// A slot that can't be emptied, as when the phone's storage fails.
final class StuckSaves implements SaveRepository {
  final _slot = MemorySaveRepository();
  var stuck = true;

  @override
  Future<Map<String, Object?>?> read() => _slot.read();

  @override
  Future<void> write(Map<String, Object?> save) => _slot.write(save);

  @override
  Future<void> clear() => stuck ? Future.error(const FileSystemException('in use')) : _slot.clear();
}

void main() {
  final perEpoch = testContent.balance.ticksPerEpoch;

  /// A dot never starts a line.
  const card = 'Saved era\u00a0· Water\u00a0· Epoch 4 of 24\u00a0· Complex life';

  /// The app on the Title, with a Water run three epochs in in the slot.
  Future<AppServices> titleWithSave(WidgetTester tester, {SaveRepository? saves}) async {
    final s = testServices(
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6}),
      saves: saves,
    );
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(perEpoch * 3 + 4);
    await s.saves.write(s.controller.simulation!.toSave());
    s.controller.close();
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await tester.pumpAndSettle();
    return s;
  }

  testWidgets('with a save the Title shows its card and Continue, which opens the game paused', (tester) async {
    final handle = tester.ensureSemantics();
    final s = await titleWithSave(tester);
    expect(find.text(card), findsOneWidget);
    expect(find.bySemanticsLabel('Saved era, Water, Epoch 4 of 24, Complex life'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Continue'), findsOneWidget);
    expect(find.widgetWithText(SecondaryButton, 'New era'), findsOneWidget);

    final saved = (s.saves as MemorySaveRepository).saved!;
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    expect(s.controller.simulation!.toSave(), saved);

    // Save and quit returns to the Title, with the run on its card.
    await tester.binding.handlePopRoute();
    await settleCard(tester);
    await tester.tap(find.text('Save and quit'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text(card), findsOneWidget);
    handle.dispose();
  });

  testWidgets('New era with a save asks first; keeping it changes nothing, starting over scores it', (tester) async {
    final s = await titleWithSave(tester);
    await tester.tap(find.text('New era'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new era?'), findsOneWidget);
    expect(find.text('Your saved era ends now and gets its score.'), findsOneWidget);
    await tester.tap(find.text('Keep playing it'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(await s.bestEras.load(Difficulty.gentle), isEmpty);

    await tester.tap(find.text('New era'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start new era'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your origin'), findsOneWidget);
    expect((s.saves as MemorySaveRepository).saved, isNull);
    final best = await s.bestEras.load(Difficulty.gentle);
    expect(best.single.outcome, RunOutcome.endedByPlayer);
  });

  testWidgets('New era waits until the slot is read, so it never replaces an era without asking', (tester) async {
    await titleWithSave(tester);
    VoidCallback? newEra() => tester.widget<ButtonStyleButton>(
          find.ancestor(of: find.text('New era'), matching: find.bySubtype<ButtonStyleButton>()),
        ).onPressed;
    expect(newEra(), isNotNull);
    // The app opened again: before the slot is read.
    await tester.pumpWidget(EvolutionIncApp(key: UniqueKey(), services: testServices()));
    expect(newEra(), isNull);
  });

  testWidgets('an unreadable save shows the error, hides Continue, and stays until a new era is saved over it', (tester) async {
    final s = testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, lastOrigin: 'air'), map: true);
    final slot = s.saves as MemorySaveRepository;
    const unreadable = {'format': 'evolution-inc-run', 'schemaVersion': 1};
    slot.saved = unreadable;
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await tester.pumpAndSettle();
    expect(find.text("Your saved era couldn't be loaded. You can start a new one."), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect(find.widgetWithText(PrimaryButton, 'New era'), findsOneWidget);
    Future<void> tap(Finder what) async {
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    await tap(find.text('New era'));
    expect(find.text('Choose your origin'), findsOneWidget);
    expect(slot.saved, unreadable);
    await tap(find.byTooltip('Back'));
    expect(find.text("Your saved era couldn't be loaded. You can start a new one."), findsOneWidget);

    await tap(find.text('New era'));
    await tap(find.text('Choose Air'));
    await tap(find.text('Glare Flats'));
    await tap(find.text('Place life here'));
    expect(slot.saved, unreadable);
    s.controller.advance(1); // the first epoch's autosave
    await tester.pumpAndSettle();
    expect(slot.saved, containsPair('origin', 'air'));
  });

  testWidgets('a saved era that cannot be replaced says so, asks again, and can still continue', (tester) async {
    final slot = StuckSaves();
    final s = await titleWithSave(tester, saves: slot);
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await settleCard(tester);
    }

    const failed = "Your saved era couldn't be ended and is still here. Freeing space on your phone may help.";
    await tap('New era');
    await tap('Start new era');
    expect(find.text(failed), findsOneWidget);
    await tap('Try again');
    expect(find.text(failed), findsOneWidget);
    await tap('Keep playing it');
    await tap('Continue');
    expect(s.controller.snapshot.value!.status, RunStatus.running);

    await tester.binding.handlePopRoute();
    await settleCard(tester);
    await tap('Save and quit');
    await tap('New era');
    slot.stuck = false;
    await tap('Start new era');
    expect(find.text('Choose your origin'), findsOneWidget);
    expect(await s.bestEras.load(Difficulty.gentle), hasLength(1));
  });

  for (final (epochs, ranked) in [(3, true), (1, false)]) {
    testWidgets('a save from an incompatible version, from epoch ${epochs + 1}, says whether its score is in Best eras', (tester) async {
    final s = testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on));
    s.controller
      ..newRun(const OriginId('fire'), Difficulty.gentle)
      ..submit(PlaceLife(s.controller.snapshot.value!.startRegions.first.region))
      ..advance(perEpoch * epochs + 1);
    final major = int.parse(testContent.contentVersion.split('.').first);
    await s.saves.write({...s.controller.simulation!.toSave(), 'contentVersion': '${major + 1}.0.0'});
    s.controller.close();
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await tester.pumpAndSettle();
    final next = ranked ? 'Its score is in Best eras.' : 'You can start a new one.';
    expect(find.text("Your saved era is from an older version and can't continue. $next"), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect((await s.bestEras.load(Difficulty.gentle)).map((e) => e.origin), [if (ranked) const OriginId('fire')]);
  });
  }
}
