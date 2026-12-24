import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// A placed Water run on the game screen, at 375 × 812 pt, English, reduce
/// motion on, with the real map.
Future<(AppServices, ManualTicks)> pumpGame(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(reduceMotion: ReduceMotionSetting.on),
  ContentCatalog? content,
}) async {
  final ticks = ManualTicks();
  final base = testServices(settings: settings, ticks: ticks, content: content);
  final s = AppServices(
    content: base.content,
    controller: base.controller,
    settings: base.settings,
    saves: base.saves,
    leaderboard: base.leaderboard,
    clock: base.clock,
    mapBuilder: (context) => WorldMapView(services: AppScope.of(context)),
  );
  // As the app does: autosave and Best eras follow the run.
  await s.runs.start();
  s.controller
    ..newRun(const OriginId('water'), Difficulty.gentle)
    ..submit(const PlaceLife(RegionId('brimming_basin')));
  tester.view.physicalSize = const Size(375 * 3, 812 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppScope(
      services: s,
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const GameHost(),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return (s, ticks);
}

final class GameHost extends StatelessWidget {
  const GameHost({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen())),
        child: const Text('open'),
      ),
    ),
  );
}
