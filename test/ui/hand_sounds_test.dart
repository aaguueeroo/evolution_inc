import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/widgets/side_panel.dart';
import 'package:evolution_inc/ui/play/gene_tree.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/sound/recording_engine.dart';
import 'game_harness.dart';
import 'test_app.dart';

/// Every touch sounds once, and vibrates once at most (09 §2.1, §6, §8).
void main() {
  late RecordingEngine engine;
  late FixedClock clock;
  late List<String> vibrations;

  /// Android's own, that Flutter gives.
  late int clicks;

  void listen(WidgetTester tester) {
    engine = RecordingEngine();
    clock = FixedClock(DateTime.utc(2026, 12, 6));
    vibrations = [];
    clicks = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.startsWith('HapticFeedback')) vibrations.add('${call.arguments ?? 'vibrate'}'.split('.').last);
      if (call.method == 'SystemSound.play') clicks++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  Future<AppServices> open(WidgetTester tester, {AppSettings settings = played, bool sound = true}) async {
    listen(tester);
    final (s, _) = await pumpGame(tester, settings: settings.copyWith(sound: sound), soundEngine: engine, clock: clock);
    s.sound.start();
    await settleFrames(tester); // its files load
    return s;
  }

  /// What [act] plays and how it vibrates, a while after the last one.
  Future<(List<String>, List<String>)> heard(WidgetTester tester, Future<void> Function() act) async {
    clock.time = clock.time.add(const Duration(minutes: 1));
    engine.played.clear();
    vibrations.clear();
    clicks = 0;
    await act();
    await settleFrames(tester);
    if (!tester.platformDispatcher.accessibilityFeatures.accessibleNavigation) expect(clicks, 0);
    return ([...engine.played], [...vibrations]);
  }

  Matcher only(String sound, [String? vibration]) => isA<(List<String>, List<String>)>()
      .having((h) => h.$1, 'sounds', [sound])
      .having((h) => h.$2, 'vibrations', [?vibration]);

  const tap = 'ui_tap.wav', select = 'ui_select.wav', opens = 'ui_open.wav', closes = 'ui_close.wav';

  testWidgets('the map, the strip, the panels and the menu', (tester) async {
    final s = await open(tester);
    const sea = Offset(20, 80);
    Future<void> touches(Finder f, String sound) async => expect(await heard(tester, () => tester.tap(f)), only(sound), reason: '$f');
    Future<void> back() async => expect(await heard(tester, () => tester.binding.handlePopRoute()), only(closes));

    await touches(find.text('2×'), tap);
    await touches(find.bySemanticsLabel('Pause'), tap);
    await touches(find.bySemanticsLabel('Zoom in'), tap);
    s.map.zoom.value = 1;

    // A land: its panel comes with this sound only, and so does its neighbor.
    expect(await heard(tester, () async => s.map.tap(const RegionId('brimming_basin'))), only(select));
    final route = find.bySemanticsLabel(RegExp('^Route from Brimming Basin to Folded Ridges'));
    await scrollTo(tester, route);
    await touches(route, select);
    await touches(find.byTooltip('Close'), closes);
    expect(await heard(tester, () async => s.map.tap(const RegionId('brimming_basin'))), only(select));
    expect(await heard(tester, () async => s.map.tapSea()), only(closes));

    await touches(find.text('World'), opens);
    await touches(find.descendant(of: find.byType(SidePanelSlot), matching: find.text('Log')), tap);
    expect(await heard(tester, () => tester.tapAt(sea)), only(closes));
    await touches(find.bySemanticsLabel(RegExp('^Your species:')), opens);
    await back();

    await touches(find.byTooltip('Menu'), opens);
    await back();
    await touches(find.byTooltip('Menu'), opens);
    await touches(find.text('Resume'), closes);
    s.sound.dispose();
  });

  testWidgets('Genes: a command sounds by itself, and vibrates once', (tester) async {
    final s = await open(tester);
    Future<(List<String>, List<String>)> touch(Finder f) => heard(tester, () => tester.tap(f));
    expect(await touch(find.text('Genes')), only(opens));
    expect(await touch(find.widgetWithText(GeneNode, 'Frost Lattice')), only(tap));
    expect(await touch(find.textContaining('Develop for')), only('gene_develop.m4a', 'lightImpact'));
    expect(await touch(find.byTooltip('What the marks mean')), only(tap));
    expect(await touch(find.byTooltip('Close')), only(closes));
    // The empty part of the tree, which closes what is beside it.
    const empty = Offset(330, 200);
    expect(await heard(tester, () => tester.tapAt(empty)), only(closes));
    expect((await heard(tester, () => tester.tapAt(empty))).$1, isEmpty, reason: 'nothing to close');
    debugStateOf(s.controller.simulation!).playerSpecies.owned.add(const GeneId('slow_burn'));
    s.controller.submit(const DropGene(Traits.communication)); // republish
    await tester.pump();
    expect(await touch(find.text('Slow Burn')), only(tap));
    expect(await touch(find.text('Drop gene')), only(tap));
    expect(await touch(find.text('Drop gene').last), only('gene_drop.m4a', 'lightImpact'));
    expect(await touch(find.byTooltip('Back')), only(closes));
    s.sound.dispose();
  });

  testWidgets('the start of an era: the Title, the origin, the difficulty and the first land', (tester) async {
    listen(tester);
    final s = testServices(settings: played.copyWith(sound: true), soundEngine: engine, clock: clock, map: true);
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await settleFrames(tester);
    Future<void> touches(Finder f, String sound, [String? vibration]) async =>
        expect(await heard(tester, () => tester.tap(f, warnIfMissed: false)), only(sound, vibration), reason: '$f');
    Future<void> land(String id, String sound, [String? vibration]) async =>
        expect(await heard(tester, () async => s.map.tap(RegionId(id))), only(sound, vibration), reason: id);

    await touches(find.text('Best eras'), tap);
    await touches(find.byTooltip('Back'), tap);
    await touches(find.text('New era'), tap);
    await touches(find.bySemanticsLabel(RegExp('^Fire, 2 of 4')), tap);
    final difficulty = find.bySemanticsLabel(RegExp('^Difficulty, '));
    await touches(difficulty, tap);
    await touches(find.text('Harsh'), tap);
    await touches(difficulty, tap);
    expect(await heard(tester, () => tester.tapAt(const Offset(20, 300))), only(tap), reason: 'beside the card');
    expect(find.text('Harsh'), findsOneWidget, reason: 'only the chip');
    await touches(find.bySemanticsLabel(RegExp('^Air, 1 of 4')), tap);
    await touches(find.text('Choose Air'), tap);

    await land('pale_crown', 'ui_refused.wav', 'vibrate');
    await land('brimming_basin', select);
    await touches(find.byTooltip('Close'), closes);
    await land('brimming_basin', select);
    await land('glare_flats', select);
    expect(await heard(tester, () => tester.binding.handlePopRoute()), only(closes), reason: "the phone's back");
    await land('glare_flats', select);
    expect(await heard(tester, () async => s.map.tapSea()), only(closes), reason: 'the sea');
    await land('glare_flats', select);
    await land('pale_crown', 'ui_refused.wav', 'vibrate');

    // Another origin while the placement leaves: only the button is heard.
    await land('glare_flats', select);
    clock.time = clock.time.add(const Duration(minutes: 1));
    engine.played.clear();
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    clock.time = clock.time.add(const Duration(minutes: 1));
    await tester.tapAt(tester.getCenter(find.text('Choose Air')));
    await settleFrames(tester);
    expect(engine.played, [tap, tap]);
    await land('brimming_basin', select);
    await touches(find.text('Place life here'), 'region_settled.m4a');
    s.sound.dispose();
  });

  testWidgets('Settings: turning the sounds on is heard once, the first time too; off, never', (tester) async {
    final s = await open(tester, sound: false);
    Future<(List<String>, List<String>)> touch(Finder f) => heard(tester, () => tester.tap(f));
    expect((await touch(find.byTooltip('Menu'))).$1, isEmpty);
    await touch(find.text('Settings'));
    expect(await touch(find.text('Sounds')), only(tap));
    expect(await touch(find.text('Español')), only(tap));
    expect(await touch(find.text('English')), only(tap));
    expect(await touch(find.text('Vibration')), only(tap));
    expect((await touch(find.text('Sounds'))).$1, isEmpty);
    s.sound.dispose();
  });

  testWidgets('cards come with the sound of what they tell, and Genes from one opens once', (tester) async {
    final s = await open(tester);
    Future<(List<String>, List<String>)> publish(SimEvent e) => heard(tester, () async => s.controller.debugPublish([e]));
    scheduleEvent(s, 'long_winter', const EventTargetRef.world());
    expect(await heard(tester, () async => s.controller.advance(1)), only('warning.m4a', 'mediumImpact'));
    expect(await heard(tester, () => tester.tap(find.text('See genes'))), only(opens));
    expect(await heard(tester, () => tester.tap(find.byTooltip('Back'))), only(closes));
    expect(await publish(RivalWarned(s.content.rivals.first.id, 1)), only('rival_arrives.m4a', 'mediumImpact'));
    expect(await heard(tester, () => tester.tap(find.text('Got it'))), only(tap));
    expect(await publish(const CivilizationReached(0)), only('civilization.m4a', 'heavyImpact'));
    expect(await heard(tester, () => tester.tap(find.text('Keep going'))), only(tap));
    // What the world tells without a card vibrates once too.
    expect(await publish(const StageReached(Stage.complexLife)), only('stage_reached.m4a', 'mediumImpact'));
    s.sound.dispose();
  });

  testWidgets('the tip about Genes opens it, and news of the land in sight only taps', (tester) async {
    final s = await open(tester, settings: played.copyWith(tutorialSeen: {1, 7, 3, 4, 5, 6}));
    expect(await heard(tester, () => tester.tap(find.text('Next'))), only(opens));
    expect(await heard(tester, () => tester.tap(find.byTooltip('Back'))), only(closes));

    const land = RegionId('glare_flats');
    Future<void> warned() => heard(tester, () async => s.controller.debugPublish([const EventWarned(90, EventId('drought'), EventTargetRef.region(land), 1)]));
    await warned();
    expect(await heard(tester, () => tester.tap(find.byType(NewsLine))), only(select));
    await warned();
    expect(await heard(tester, () => tester.tap(find.byType(NewsLine))), only(tap));
    s.sound.dispose();
  });

  testWidgets("with a screen reader on, Android's own click answers, and tells it", (tester) async {
    listen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final handle = tester.ensureSemantics();
    final s = testServices(settings: played.copyWith(sound: true), soundEngine: engine, clock: clock);
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await settleFrames(tester);
    Future<void> clicksOnce(String label) async {
      expect((await heard(tester, () async => tester.semantics.tap(find.semantics.byLabel(label)))).$1, isEmpty, reason: label);
      expect(clicks, 1, reason: label);
    }

    await clicksOnce('Settings'); // an ink
    await clicksOnce('Español'); // a button in its own words
    handle.dispose();
    s.sound.dispose();
  });

  testWidgets('a keyboard reaches the buttons over the map', (tester) async {
    final s = await open(tester);
    bool onMenu() => find
        .ancestor(of: find.byElementPredicate((e) => e == FocusManager.instance.primaryFocus?.context), matching: find.byTooltip('Menu'))
        .evaluate()
        .isNotEmpty;
    for (var i = 0; i < 30 && !onMenu(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onMenu(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleFrames(tester);
    expect(find.text('Resume'), findsOneWidget);
    s.sound.dispose();
  });
}
