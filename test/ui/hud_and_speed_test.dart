import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/l10n/app_localizations_en.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart' show settleCard, testAchievements;

void main() {
  testWidgets('the strip shows epoch, stage and society, also while paused', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    expect(find.text('Cells'), findsOneWidget);
    // Paused, the epoch stays: «Paused» has its own chip (QA 5).
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('1/24'), findsOneWidget);
    s.controller.play();
    await settleFrames(tester);
    expect(find.text('Paused'), findsNothing);
    expect(find.text('1/24'), findsOneWidget);
    s.controller.pause();
    await tester.pump(const Duration(seconds: 1));
    final hud = find.byType(GameScreen);
    expect(hud, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Society:')), findsNothing);

    final handle = tester.ensureSemantics();
    final c = s.controller;
    debugStateOf(c.simulation!)
      ..stage = Stage.society
      ..society = SocietyState(status: SocietyStatus.active, cohesion: 0.6, knowledge: 100);
    c.submit(const DropGene(Traits.communication)); // republishes the snapshot
    await tester.pump();
    expect(find.text('Society'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Stage, Society, cohesion enough, knowledge 10%')), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('points that arrive in one go never cover the EP\'s number (08 §2.1)', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    for (final ep in [42.0, 1042.0, 88888.0]) {
      debugStateOf(c.simulation!).player.ep = ep;
      c
        ..submit(const DropGene(Traits.communication)) // republishes the snapshot
        ..debugPublish([EpBonus(125, EpBonusReason.values.first, '')]);
      await tester.pump();
      final number = tester.getRect(find.text(ep == 42 ? '42' : (ep == 1042 ? '1,042' : '88,888')));
      final gain = tester.getRect(find.ancestor(of: find.textContaining(RegExp(r'^\+\d')), matching: find.byType(DecoratedBox)).first);
      expect(gain.left, greaterThanOrEqualTo(number.right), reason: '$ep');
      expect(gain.right, lessThanOrEqualTo(tester.getRect(find.byType(SpeedControl)).left), reason: '$ep');
      await tester.pump(AppMotion.epGain);
    }
  });

  testWidgets('news waits while Genes is open (08 §2.3)', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    await tester.tap(find.text('Genes'));
    await settleFrames(tester);
    settleIn(s, const RegionId('pale_crown'));
    await tester.pump(AppMotion.bannerLong);
    expect(find.text('New region: Pale Crown', skipOffstage: false), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await settleFrames(tester);
    expect(find.text('New region: Pale Crown'), findsOneWidget);
  });

  testWidgets('the stage moment and the news wait behind the menu and the screens over it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final moment = find.byType(StageMoment, skipOffstage: false), news = find.text('New region: Pale Crown', skipOffstage: false);
    Future<void> lookAtTheMenu() async {
      await tester.tap(find.byTooltip('Menu'));
      await settleFrames(tester);
      await tester.tap(find.text('Settings'));
      await settleFrames(tester);
      await tester.pump(AppMotion.bannerLong);
      await tester.binding.handlePopRoute();
      await settleFrames(tester);
      await tester.binding.handlePopRoute();
      await settleFrames(tester);
      expect(find.text('Resume'), findsNothing);
    }

    settleIn(s, const RegionId('pale_crown'));
    s.controller.debugPublish(const [StageReached(Stage.complexLife)]);
    await settleFrames(tester);
    expect(moment, findsOneWidget);
    await lookAtTheMenu();
    expect(moment, findsOneWidget);
    await tester.pump(AppMotion.stageMoment);
    await settleFrames(tester);
    expect(moment, findsNothing);
    expect(news, findsOneWidget);
    await lookAtTheMenu();
    expect(news, findsNothing, reason: 'it was up long enough to be read');
  });

  testWidgets('speeds change the clock; pause only pauses, and Play goes on at the last speed', (tester) async {
    final (s, ticks) = await pumpGame(tester, settings: played);
    final c = s.controller;
    await tester.tap(find.text('2×'));
    await tester.pump();
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    expect(ticks.running, isTrue);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pumpAndSettle();
    expect(c.clock.value.paused, isTrue);
    expect(find.text('Resume'), findsNothing, reason: 'the menu has its own button');
    await tester.tap(find.bySemanticsLabel('Play'));
    await tester.pump();
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    c.pause();
    await tester.pump();
    await tester.tap(find.text('4×'));
    expect(c.clock.value, const ClockState(paused: false, speed: 4));
    c.pause();
  });

  testWidgets('closing the menu gives back the state before it; only Resume plays a paused game (QA 2)', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    Future<void> openMenu() async {
      await tester.tap(find.byTooltip('Menu'));
      await settleFrames(tester);
      expect(c.clock.value.paused, isTrue);
      expect(find.text('Resume'), findsOneWidget);
    }

    for (final wasPaused in [true, false]) {
      wasPaused ? c.pause() : c.play(2);
      await tester.pump();
      await openMenu();
      await tester.tapAt(const Offset(5, 200)); // outside the card
      await settleFrames(tester);
      expect(find.text('Resume'), findsNothing);
      expect(c.clock.value.paused, wasPaused);
      await openMenu();
      await tester.binding.handlePopRoute();
      await settleFrames(tester);
      expect(c.clock.value.paused, wasPaused);
    }
    c.pause();
    await openMenu();
    await tester.tap(find.text('Resume'));
    await settleFrames(tester);
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    c.pause();
  });

  testWidgets('back opens the pause menu; End this era asks first, then ends and opens the summary', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    await tester.binding.handlePopRoute();
    await settleCard(tester);
    expect(find.text('End this era'), findsOneWidget);
    await tester.tap(find.text('End this era'));
    await settleCard(tester);
    expect(find.text('End this era?'), findsOneWidget);
    await tester.tap(find.text('Keep playing'));
    await settleCard(tester);
    expect(c.snapshot.value!.status, RunStatus.running);

    await tester.binding.handlePopRoute();
    await settleCard(tester);
    await tester.tap(find.text('End this era'));
    await settleCard(tester);
    await tester.tap(find.text('End era'));
    await settleCard(tester);
    expect(c.snapshot.value!.status, RunStatus.ended);
    expect(find.byType(SummaryView), findsOneWidget);
  });

  testWidgets('news that is no longer so when its turn comes is never told', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, perEpoch = s.content.balance.ticksPerEpoch;
    const crown = EventTargetRef.region(RegionId('pale_crown')), warned = RegionId('glare_flats');
    c.advance(1);
    await tester.tap(find.text('Genes'));
    await settleFrames(tester);
    c.debugPublish(const [
      EventWarned(90, EventId('drought'), EventTargetRef.region(warned), 1),
      EventStarted(91, EventId('eruption'), crown),
    ]);
    c.advance(perEpoch);
    expect(c.snapshot.value!.epoch, 1);
    c.debugPublish(const [EventStarted(92, EventId('blight'), crown)]);
    await tester.tap(find.byTooltip('Back'));
    final told = <String>{};
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(NewsLine).evaluate().isNotEmpty) told.add(tester.widget<NewsLine>(find.byType(NewsLine).last).item.kind);
    }
    expect(told, contains('started:blight'));
    expect(told, isNot(contains('warned:drought')));
    expect(told, isNot(contains('started:eruption')));
  });

  test('a lost land goes before small news, after a collapse', () {
    NewsItem item(String kind, [NewsRank rank = NewsRank.plain]) => NewsItem(kind: kind, text: kind, rank: rank);
    final queue = NewsQueue();
    addTearDown(queue.dispose);
    queue
      ..add(item('a'))
      ..add(item('b'))
      ..add(item('lost 1', NewsRank.loss))
      ..add(item('lost 2', NewsRank.loss))
      ..add(item('collapse', NewsRank.urgent));
    final told = <String>[];
    while (queue.current != null) {
      told.add(queue.current!.kind);
      queue.dismiss();
    }
    expect(told, ['collapse', 'lost 1', 'lost 2', 'a', 'b']);
  });

  testWidgets('quiet news waits for all the rest, even of its own tick, and none is lost', (tester) async {
    final queue = NewsQueue();
    final shown = <String>[];
    queue.addListener(() {
      if (queue.current case final item?) shown.add(item.text);
    });
    queue
      ..add(const NewsItem(kind: 'noted:1', text: 'noted 1', rank: NewsRank.quiet))
      ..add(const NewsItem(kind: 'noted:2', text: 'noted 2', rank: NewsRank.quiet))
      ..add(const NewsItem(kind: 'a', text: 'a'));
    await tester.pump();
    queue.add(const NewsItem(kind: 'b', text: 'b'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(queue.showFor);
    }
    expect(shown, ['a', 'b', 'noted 1', 'noted 2']);

    // Two in one tick, and nothing else to say.
    shown.clear();
    queue
      ..add(const NewsItem(kind: 'noted:3', text: 'noted 3', rank: NewsRank.quiet))
      ..add(const NewsItem(kind: 'noted:4', text: 'noted 4', rank: NewsRank.quiet));
    await tester.pump(const Duration(milliseconds: 1));
    expect(shown, ['noted 3']);
    await tester.pump(queue.showFor);
    expect(shown, ['noted 3', 'noted 4']);
    queue.dispose();
  });

  testWidgets('what the era earns is noted in play after all other news, and a tap does nothing', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    while (s.notebook.book.achievements.isEmpty) {
      s.controller.advance(1);
    }
    await tester.idle(); // the notebook's news is in the queue
    s.runs.failedAutosaves.value++; // comes later, and is told before
    final id = s.notebook.book.achievements.first.key;
    final name = testAchievements.all.firstWhere((a) => a.id == id).name.inLanguage('en');
    final noted = find.textContaining('Noted: $name', findRichText: true);
    final failed = find.text(AppLocalizationsEn().saveFailed);
    var toldFailed = false;
    for (var i = 0; i < 60 && noted.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      toldFailed |= failed.evaluate().isNotEmpty;
    }
    expect(noted, findsOneWidget);
    expect(toldFailed, isTrue, reason: 'it waits for the rest');
    await settleFrames(tester);
    await tester.tapAt(tester.getCenter(noted));
    await settleFrames(tester);
    expect(noted, findsOneWidget, reason: 'a tap does nothing');
    await tester.pump(AppMotion.banner);
    await settleFrames(tester);
  });

  testWidgets('news show one at a time, a newer one of a kind replaces a queued one, and they time out', (
    tester,
  ) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    c.advance(1);
    await tester.pump();
    final queue = NewsQueue();
    queue
      ..add(const NewsItem(kind: 'a', text: 'first'))
      ..add(const NewsItem(kind: 'b', text: 'second'))
      ..add(const NewsItem(kind: 'b', text: 'third'));
    expect(queue.current!.text, 'first');
    queue.dismiss();
    expect(queue.current!.text, 'third');
    queue.dispose();

    // A real event: the gene the player develops is reported when ready.
    c.submit(const BuyGene(GeneId('frost_lattice')));
    c.advance(25);
    await tester.pump();
    // Banners queue: earlier ones (a settled region) show first, 4 s each.
    var seen = false;
    for (var i = 0; i < 4 && !seen; i++) {
      seen = find.text('Frost Lattice is ready.').evaluate().isNotEmpty;
      if (!seen) {
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }
    expect(seen, isTrue);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Frost Lattice is ready.'), findsNothing);
  });

  testWidgets('reaching Complex life shows the stage moment for 3 s; the Stage tab says what it opened and what Society needs (QA 3)', (
    tester,
  ) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    final st = debugStateOf(c.simulation!);
    for (final r in ['folded_ridges', 'chill_drift']) {
      st.playerSpecies.addPopulation(c.content.regionById[RegionId(r)]!, 260).reportedSize = 260;
    }
    c.advance(1);
    await tester.pump();
    expect(find.text('Complex life'), findsWidgets);
    expect(find.text('Stronger genes are open. The path to a society begins.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Stronger genes are open. The path to a society begins.'), findsNothing);

    await tester.tap(find.text('Complex life'));
    await tester.pumpAndSettle();
    expect(find.text('Stronger genes are open. The path to a society begins.'), findsOneWidget);
    expect(find.textContaining('The last genes'), findsNothing, reason: 'that is what Society opens');
    expect(find.text('Next: Society'), findsOneWidget);
    expect(find.text('Cooperation 1 · you have 0'), findsOneWidget);
    // A trait it needs opens Genes on its first gene.
    await tester.tap(find.text('Intelligence 3 · you have 0'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(GenePane), matching: find.text('Spark Nodes')), findsOneWidget);
  });

  testWidgets('in Cells, the Stage tab promises nothing yet opened (QA 3)', (tester) async {
    await pumpGame(tester, settings: played);
    await tester.tap(find.text('Cells'));
    await tester.pumpAndSettle();
    expect(find.text('Next: Complex life'), findsOneWidget);
    expect(find.textContaining('genes are open'), findsNothing);
  });

  testWidgets('panels and tabs changed faster than they fade break nothing', (tester) async {
    await pumpGame(tester, settings: played);
    Future<void> quickly(List<Finder> buttons) async {
      for (final button in buttons) {
        await tester.tap(button);
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    }

    final stage = find.byType(StageChip), species = find.text('EP');
    await quickly([stage]);
    await quickly([species, stage, species, stage]);
    await quickly([for (final tab in ['Log', 'Stage', 'Log', 'Stage']) find.text(tab)]);
  });
}
