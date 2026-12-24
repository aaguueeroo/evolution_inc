import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/ui/screens/best_eras_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:evolution_inc/ui/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

EraRecord era({
  Tier tier = Tier.survivor,
  RunOutcome? outcome = RunOutcome.eraEnd,
  Stage maxStage = Stage.complexLife,
  int score = 1000,
  int epochs = 24,
  String origin = 'water',
  int? end,
  int? civ,
  Cause? lastLoss,
  List<EraMarker> markers = const [],
  int day = 1,
  int seed = 42,
}) =>
    EraRecord(
      score: score,
      tier: tier,
      maxStage: maxStage,
      epochsSurvived: epochs,
      peakPopulation: 812,
      origin: OriginId(origin),
      difficulty: Difficulty.gentle,
      seed: seed,
      contentVersion: testContent.contentVersion,
      endedAt: DateTime.utc(2026, 12, day),
      outcome: outcome,
      endEpoch: end ?? epochs,
      civilizationEpoch: civ,
      genes: 9,
      lastLoss: lastLoss,
      markers: markers,
    );

Future<AppServices> pumpScreen(WidgetTester tester, Widget screen, {AppServices? services}) async {
  final s = services ?? testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on));
  onPhone(tester);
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
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return s;
}

void main() {
  final rival = testContent.rivals.first;
  final rivalName = rival.name.inLanguage('en');

  testWidgets('each tier tells its story; the extinct story names what took the last population', (tester) async {
    final cases = <(EraRecord, String)>[
      (
        era(tier: Tier.civilization, maxStage: Stage.civilization, civ: 19),
        'Your Water species built a civilization in epoch 19 and lasted to the end of the era.',
      ),
      (
        era(tier: Tier.civilization, maxStage: Stage.civilization, outcome: RunOutcome.endedByPlayer, civ: 15, epochs: 16, end: 17),
        'Your Water species built a civilization in epoch 15. You closed the era in epoch 17.',
      ),
      (era(tier: Tier.society, maxStage: Stage.society), 'Your Water species formed a society and lived to the end of the era.'),
      (era(), 'Your Water species lived to the end of the era.'),
      (
        era(outcome: RunOutcome.endedByPlayer, epochs: 8, end: 9),
        'You closed the era in epoch 9, with your Water species still alive.',
      ),
      (
        era(tier: Tier.extinct, outcome: RunOutcome.extinct, epochs: 13, end: 14, lastLoss: const Cause(CauseKind.cold, -5)),
        'Your Water species died out in epoch 14: the cold took its last population.',
      ),
      (
        era(tier: Tier.extinct, outcome: RunOutcome.extinct, epochs: 5, end: 6, lastLoss: Cause(CauseKind.predation, -5, rival.id.value)),
        'Your Water species died out in epoch 6: the $rivalName hunted its last population.',
      ),
      (era(outcome: null), 'This era was saved by an older version and scored as it stood.'),
    ];
    for (final (record, story) in cases) {
      await pumpScreen(tester, SummaryView(record: record));
      expect(find.text(story), findsOneWidget, reason: record.tier.id);
    }
  });

  testWidgets('the score shows its three parts, stage first, adding up to the score', (tester) async {
    final b = testContent.balance;
    final stage = b.wStage[Stage.society]!.round();
    final epochs = (b.wEpoch * 20).round();
    final record = era(tier: Tier.society, maxStage: Stage.society, epochs: 20, score: stage + epochs + 57);
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, SummaryView(record: record, rank: 3));
    expect(find.text('Society'), findsWidgets);
    final f = NumberFormatHelper.whole;
    expect(find.bySemanticsLabel('Stage reached, Society, ${f(stage)} points'), findsOneWidget);
    expect(find.bySemanticsLabel('Epochs survived, 20, ${f(epochs)} points'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Peak population, 812k, 57 points$')), findsOneWidget);
    final labels = [
      for (final t in ['Stage reached', 'Epochs survived', 'Peak population'])
        tester.getTopLeft(find.bySemanticsLabel(RegExp('^$t'))).dy,
    ];
    expect(labels, orderedEquals([...labels]..sort()), reason: 'stage first');
    await scrollTo(tester, find.text('Number 3 in Best eras.'));
    expect(find.text('Water · seed 42 · 9 genes'), findsOneWidget);
    final one = EraRecord.fromJson({...record.toJson(), 'genes': 1});
    await pumpScreen(tester, SummaryView(record: one));
    await scrollTo(tester, find.textContaining('seed 42'));
    expect(find.text('Water · seed 42 · 1 gene'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the timeline marks stages, world events, arrivals and extinction, and reads them aloud', (tester) async {
    final handle = tester.ensureSemantics();
    final record = era(
      tier: Tier.extinct,
      outcome: RunOutcome.extinct,
      epochs: 13,
      end: 14,
      markers: [
        const EraMarker(4, EraMarkerKind.stage, 'complex_life'),
        const EraMarker(7, EraMarkerKind.climate, 'long_winter'),
        EraMarker(9, EraMarkerKind.rival, rival.id.value),
        const EraMarker(14, EraMarkerKind.extinct),
      ],
    );
    await pumpScreen(tester, SummaryView(record: record));
    await scrollTo(tester, find.byType(TimelineStrip));
    expect(
      find.bySemanticsLabel(
        'Timeline: Complex life, epoch 4; Long Winter, epoch 7; The $rivalName arrive, epoch 9; Extinction, epoch 14',
      ),
      findsOneWidget,
    );
    expect(find.byType(TimelineStrip), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a finished run: its summary, «Your best era yet», then first in Best eras, read-only from there', (tester) async {
    final (s, _) = await pumpGame(tester);
    await s.bestEras.record(era(score: 10, day: 1));
    s.controller.advance(testContent.balance.ticksPerEpoch * 3);
    s.controller.submit(const EndRun());
    await tester.pumpAndSettle();
    expect(find.byType(SummaryView), findsOneWidget);
    final (last, rank) = s.runs.lastEra.value!;
    expect(rank, 1);
    expect(find.text('You closed the era in epoch ${last.endEpoch}, with your Water species still alive.'), findsOneWidget);
    await scrollTo(tester, find.text('Your best era yet.'));

    await scrollTo(tester, find.text('Best eras'));
    await tester.tap(find.text('Best eras'));
    await tester.pumpAndSettle();
    expect(find.byType(BestErasScreen), findsOneWidget);
    final rows = find.byType(LeaderboardRow);
    expect(rows, findsNWidgets(2));
    expect(tester.widget<LeaderboardRow>(rows.first).record.score, last.score);

    await tester.tap(rows.first);
    await tester.pumpAndSettle();
    expect(find.byType(SummaryView), findsWidgets);
    expect(find.widgetWithText(PrimaryButton, 'New era'), findsNothing, reason: 'read-only');
  });

  testWidgets('Best eras filters by origin, and is empty with a way to start', (tester) async {
    final s = testServices();
    await s.bestEras.record(era(origin: 'fire', score: 900));
    await s.bestEras.record(era(origin: 'water', score: 800));
    await s.bestEras.record(era(origin: 'fire', score: 700, seed: 43));
    await pumpScreen(tester, const BestErasScreen(), services: s);
    expect(find.byType(LeaderboardRow), findsNWidgets(3));
    await tester.tap(find.text('Fire'));
    await tester.pumpAndSettle();
    final rows = tester.widgetList<LeaderboardRow>(find.byType(LeaderboardRow)).toList();
    expect([for (final r in rows) r.rank], [1, 3], reason: 'rows keep their place in Best eras');
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.byType(LeaderboardRow), findsNWidgets(3));

    await pumpScreen(tester, BestErasScreen(key: UniqueKey()));
    expect(find.text('Finish an era and your score will appear here.'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Start an era'), findsOneWidget);
  });
}

/// English number formatting as the app shows it.
abstract final class NumberFormatHelper {
  static String whole(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}
