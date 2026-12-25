import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
import 'package:evolution_inc/game/world_map_game.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart' show EventInstance;
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// A player who has seen the tutorial.
const played = AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6});

/// A placed run (Water, in Brimming Basin) on the game screen, on the small phone, in English,
/// reduce motion on, with the real map.
Future<(AppServices, ManualTicks)> pumpGame(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(reduceMotion: ReduceMotionSetting.on),
  ContentCatalog? content,
  Size size = smallPhone,
  String language = 'en',
  double textScale = 1,
  EdgeInsets insets = EdgeInsets.zero,
  SaveRepository? saves,
  OriginId origin = const OriginId('water'),
  RegionId home = const RegionId('brimming_basin'),
  void Function(GameController)? beforeOpening,
  SoundEngine soundEngine = const SilentEngine(),
  Clock? clock,
}) async {
  final ticks = ManualTicks();
  final base = testServices(settings: settings, ticks: ticks, content: content, clock: clock);
  final s = AppServices(
    content: base.content,
    controller: base.controller,
    achievements: base.achievements,
    settings: base.settings,
    saves: saves ?? base.saves,
    leaderboard: base.leaderboard,
    clock: base.clock,
    soundEngine: soundEngine,
    mapBuilder: (context) => WorldMapView(services: AppScope.of(context)),
  );
  // As the app does: autosave and Best eras follow the run.
  await s.runs.start();
  s.controller
    ..newRun(origin, Difficulty.gentle)
    ..submit(PlaceLife(home));
  beforeOpening?.call(s.controller);
  onPhone(tester, size);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final padding = FakeViewPadding(left: insets.left * 3, right: insets.right * 3, bottom: insets.bottom * 3);
  tester.view
    ..padding = padding
    ..viewPadding = padding;
  await tester.pumpWidget(
    AppScope(
      services: s,
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: Locale(language),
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

/// Lets things open and close while the clock (and so the map) runs.
Future<void> settleFrames(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// What the player has to spend.
void setEp(GameController c, double ep) {
  debugStateOf(c.simulation!).player.ep = ep;
  c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
}

/// [event] comes with the second epoch: the simulation warns of it in the
/// era's first step.
void scheduleEvent(AppServices s, String event, EventTargetRef target) {
  final st = debugStateOf(s.controller.simulation!);
  st.events.add(EventInstance(
    id: st.nextEventInstance++,
    def: s.content.eventById[EventId(event)]!,
    target: target,
    startEpoch: 1,
    phase: EventPhase.scheduled,
  ));
}

/// The map drawn on the game screen.
WorldMapGame gameOf(WidgetTester tester) =>
    tester.widget<GameWidget<WorldMapGame>>(find.byWidgetPredicate((w) => w is GameWidget<WorldMapGame>)).game!;

/// Leaves a bonus on [region], as the simulation does.
Future<void> leaveBonus(
  WidgetTester tester,
  AppServices s,
  RegionId region, {
  double ep = 5,
  PickupKind kind = PickupKind.naturalSelection,
}) async {
  final c = s.controller, sim = c.simulation!;
  final came = debugStateOf(sim).player.addPickup(kind, region, ep, tick: sim.snapshot.tick, ttlTicks: sim.content.balance.pickupTtlTicks);
  c
    ..submit(const DropGene(Traits.communication)) // a rejected command republishes the snapshot
    ..debugPublish([came]);
  await tester.pump(const Duration(milliseconds: 16));
}

/// The player's species settles in [region] for the first time, which leaves
/// its bonus there.
void settleIn(AppServices s, RegionId region) {
  final c = s.controller, sim = c.simulation!, state = debugStateOf(sim), species = state.playerSpecies;
  if (!species.populations.any((p) => p.region.id == region)) {
    species.addPopulation(s.content.regions.firstWhere((r) => r.id == region), 50)
      ..reportedSize = 50
      ..settled = true;
    final b = s.content.balance;
    state.player.addPickup(PickupKind.newRegion, region, b.epColony, tick: sim.snapshot.tick, ttlTicks: b.pickupTtlTicks);
  }
  c
    ..submit(const DropGene(Traits.communication)) // a rejected command republishes the snapshot
    ..debugPublish([RegionSettled(region, SpeciesId.player, firstTimeForPlayer: true)]);
}

/// Where the bonus of [region] stands.
Offset bonusAt(WidgetTester tester, RegionId region) => gameOf(tester).pickupSpot(region);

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
