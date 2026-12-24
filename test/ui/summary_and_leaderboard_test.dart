import 'dart:async';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/notebook_view.dart';
import 'package:evolution_inc/app/achievements/era_epochs.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/screens/best_eras_screen.dart';
import 'package:evolution_inc/ui/screens/notebook_screen.dart';
import 'package:evolution_inc/ui/screens/origin_pick_screen.dart';
import 'package:evolution_inc/ui/screens/placement_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:evolution_inc/ui/widgets/buttons.dart';
import 'package:evolution_inc/ui/widgets/era_record_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'screen_harness.dart';
import 'test_app.dart';

void main() {
  final rival = testContent.rivals.first;
  final rivalName = rival.name.inLanguage('en');

  testWidgets('every way an era can end, from every stage, has its true story', (tester) async {
    const built = 'Your Water species built a civilization in epoch 15';
    const alive = 'You closed the era in epoch 17, with your Water species still alive.';
    const lived = 'Your Water species lived to the end of the era.';
    const died = 'Your Water species died out in epoch 17: the cold took its last population.';
    final stories = {
      (RunOutcome.eraEnd, Stage.cells): lived,
      (RunOutcome.eraEnd, Stage.complexLife): lived,
      (RunOutcome.eraEnd, Stage.society): 'Your Water species formed a society and lived to the end of the era.',
      (RunOutcome.eraEnd, Stage.civilization): '$built and lasted to the end of the era.',
      (RunOutcome.endedByPlayer, Stage.cells): alive,
      (RunOutcome.endedByPlayer, Stage.complexLife): alive,
      (RunOutcome.endedByPlayer, Stage.society): alive,
      (RunOutcome.endedByPlayer, Stage.civilization): '$built. You closed the era in epoch 17.',
      (RunOutcome.extinct, Stage.cells): died,
      (RunOutcome.extinct, Stage.complexLife): died,
      (RunOutcome.extinct, Stage.society): died,
      (RunOutcome.extinct, Stage.civilization): '$built. It died out in epoch 17: the cold took its last population.',
    };
    for (final outcome in RunOutcome.values) {
      for (final stage in Stage.values) {
        final record = era(
          // As the engine gives it (SCORE-3).
          tier: switch (stage) {
            Stage.civilization => Tier.civilization,
            _ when outcome == RunOutcome.extinct => Tier.extinct,
            Stage.society => Tier.society,
            _ => Tier.survivor,
          },
          outcome: outcome,
          maxStage: stage,
          civ: stage == Stage.civilization ? 15 : null,
          epochs: 16,
          end: 17,
          lastLoss: outcome == RunOutcome.extinct ? const Cause(CauseKind.cold, -5) : null,
        );
        await pumpScreen(tester, SummaryView(record: record));
        await tester.pumpAndSettle();
        expect(find.text(stories[(outcome, stage)]!), findsOneWidget, reason: '$outcome, $stage');
      }
    }
    await pumpScreen(
      tester,
      SummaryView(record: era(tier: Tier.extinct, outcome: RunOutcome.extinct, end: 6, lastLoss: Cause(CauseKind.predation, -5, rival.id.value))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your Water species died out in epoch 6: the $rivalName hunted its last population.'), findsOneWidget);
    await pumpScreen(tester, SummaryView(record: era(outcome: null)));
    await tester.pumpAndSettle();
    expect(find.text('This era was saved by an older version and scored as it stood.'), findsOneWidget);
  });

  testWidgets('an extinction whose end says nothing names what wore the species down', (tester) async {
    const few = Cause(CauseKind.dwindled, -5);
    Cause by(CauseKind kind, [String? ref]) => Cause(kind, -90, ref);
    final rivalEs = rival.name.inLanguage('es');
    Future<void> expectCause(String language, Cause? last, EpochChange? fall, String cause, {bool readOnly = false, int? civ}) async {
      final record = era(
        tier: civ == null ? Tier.extinct : Tier.civilization,
        outcome: RunOutcome.extinct,
        end: 13,
        civ: civ,
        lastLoss: last,
        fall: fall,
      );
      final phone = (size: smallPhone, insets: EdgeInsets.zero, language: language, textScale: 1.0);
      await pumpScreen(tester, SummaryView(record: record, readOnly: readOnly), phone: phone);
      await tester.pumpAndSettle();
      expect(find.textContaining(': $cause.'), findsOneWidget, reason: '$language, $cause');
    }

    final worn = [
      (by(CauseKind.hunger), 'hunger wore it down from epoch 9', 'el hambre la fue acabando desde la época 9'),
      (by(CauseKind.heat), 'the heat wore it down from epoch 9', 'el calor la fue acabando desde la época 9'),
      (by(CauseKind.cold), 'the cold wore it down from epoch 9', 'el frío la fue acabando desde la época 9'),
      (
        by(CauseKind.predation, rival.id.value),
        'the $rivalName hunted it down from epoch 9',
        'los $rivalEs la fueron cazando desde la época 9',
      ),
      (by(CauseKind.event, 'burning_hail'), 'the Burning Hail wore it down from epoch 9', 'el Granizo Ardiente la fue acabando desde la época 9'),
    ];
    for (final (cause, en, es) in worn) {
      final fall = EpochChange(9, -900, cause: cause);
      await expectCause('en', few, fall, en);
      await expectCause('es', few, fall, es, readOnly: true);
    }
    final hungry = EpochChange(9, -900, cause: by(CauseKind.hunger));
    await expectCause('en', few, hungry, 'hunger wore it down from epoch 9', civ: 8);
    await expectCause('en', null, hungry, 'hunger wore it down from epoch 9');
    await expectCause('en', by(CauseKind.cold), hungry, 'the cold took its last population');
    await expectCause('en', few, EpochChange(13, -900, cause: by(CauseKind.hunger)), 'hunger took its last population');
    await expectCause('en', few, null, 'too few were left to carry on');
  });

  testWidgets('the summary tells what shaped the era, live and from Best eras, in both languages', (tester) async {
    const recovery = EpochChange(7, 182.4, regions: 2);
    Future<void> expectLines(EpochChange? recovery, EpochChange? hardest, String language, List<String> lines, {bool readOnly = false}) async {
      final phone = (size: smallPhone, insets: EdgeInsets.zero, language: language, textScale: 1.0);
      await pumpScreen(tester, SummaryView(record: era(recovery: recovery, hardest: hardest), readOnly: readOnly), phone: phone);
      await tester.pumpAndSettle();
      final shown = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          if (RegExp('recovery|Hardest|recuperación|dura:').hasMatch(t.data ?? '')) t.data!.replaceAll('\u00a0', ' '),
      ];
      expect(shown, lines);
    }

    const hunger = EpochChange(12, -90.04, cause: Cause(CauseKind.hunger, -90));
    await expectLines(recovery, hunger, 'en', ['Best recovery: epoch 7, +182k · 2 new regions', 'Hardest: epoch 12, −90k, mostly hunger']);
    await expectLines(recovery, hunger, 'es', [
      'Mejor recuperación: época 7, +182 mil · 2 regiones nuevas',
      'Época más dura: la 12, −90 mil, sobre todo por hambre',
    ], readOnly: true);
    final hunted = EpochChange(12, -1234, cause: Cause(CauseKind.predation, -90, rival.id.value));
    await expectLines(null, hunted, 'en', ['Hardest: epoch 12, −1.23M, mostly the $rivalName']);
    const hail = EpochChange(12, -9.84, cause: Cause(CauseKind.event, -90, 'burning_hail'));
    await expectLines(const EpochChange(3, 150, regions: 1), hail, 'en', [
      'Best recovery: epoch 3, +150k · 1 new region',
      'Hardest: epoch 12, −9.84k, mostly the Burning Hail',
    ]);
    await expectLines(const EpochChange(3, 150), const EpochChange(12, -9.84), 'en', ['Best recovery: epoch 3, +150k', 'Hardest: epoch 12, −9.84k']);
    await expectLines(null, null, 'en', []);
  });

  testWidgets('the score shows its three parts, stage first, adding up to the score', (tester) async {
    final b = testContent.balance;
    final stage = b.wStage[Stage.society]!.round();
    final epochs = (b.wEpoch * 20).round();
    final record = era(tier: Tier.society, maxStage: Stage.society, epochs: 20, score: stage + epochs + 57);
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, SummaryView(record: record, rank: 3));
    await tester.pumpAndSettle();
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
    expect(find.text('Number 3 in Best eras, Gentle.'), findsOneWidget);
    expect(find.text('Water · Gentle · seed 42 · 9 genes'), findsOneWidget);
    final one = EraRecord.fromJson({...record.toJson(), 'genes': 1});
    await pumpScreen(tester, SummaryView(record: one));
    await tester.pumpAndSettle();
    expect(find.text('Water · Gentle · seed 42 · 1 gene'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the era record marks stages, world events, arrivals and extinction, and reads them aloud', (tester) async {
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
    expect(
      find.bySemanticsLabel(
        'Timeline: Complex life, epoch 4; Long Winter, epoch 7; The $rivalName arrive, epoch 9; Extinction, epoch 14',
      ),
      findsOneWidget,
    );
    // Its climate, for as long as it lasted, and its end.
    Color cell(int epoch) => tester
        .widget<ColoredBox>(find.descendant(of: find.byType(EraRecordStrip), matching: find.byType(ColoredBox)).at(epoch - 1))
        .color;
    final winter = testContent.eventById[const EventId('long_winter')]!.durationEpochs;
    expect(winter, greaterThan(1));
    expect({for (var e = 7; e < 7 + winter; e++) cell(e)}, hasLength(1));
    expect({cell(6), cell(7), cell(14)}, hasLength(3));
    expect(cell(7 + winter), cell(6));
    handle.dispose();
  });

  testWidgets('a finished run: its summary, «Your best Gentle era yet», then first in Best eras, read-only from there', (tester) async {
    final (s, _) = await pumpGame(tester);
    await s.bestEras.record(era(score: 10, day: 2));
    s.controller.advance(testContent.balance.ticksPerEpoch * 3 + 1);
    s.controller.submit(const EndRun());
    await tester.pumpAndSettle();
    expect(find.byType(SummaryView), findsOneWidget);
    final (last, rank) = s.runs.lastEra.value!;
    expect(rank, 1);
    expect(find.text('You closed the era in epoch ${last.endEpoch}, with your Water species still alive.'), findsOneWidget);
    expect(find.text('Your best Gentle era yet.'), findsOneWidget);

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

  testWidgets('Best eras opens on the level last played, one level at a time, and filters it by origin', (tester) async {
    final s = testServices();
    for (final e in [
      era(origin: 'fire', score: 900, day: 1),
      era(origin: 'water', score: 800, day: 2),
      era(origin: 'fire', score: 700, day: 9),
      era(origin: 'air', score: 950, day: 5, difficulty: Difficulty.harsh),
    ]) {
      await s.bestEras.record(e);
    }
    Future<void> open() async {
      await pumpScreen(tester, const BestErasScreen(), services: s);
      await tester.pumpAndSettle();
    }

    List<(int, int)> rows() => [
      for (final r in tester.widgetList<LeaderboardRow>(find.byType(LeaderboardRow))) (r.rank, r.record.score),
    ];
    final handle = tester.ensureSemantics();
    await open();
    expect(rows(), [(1, 900), (2, 800), (3, 700)]);
    await tester.tap(find.bySemanticsLabel('Fire eras'));
    await tester.pumpAndSettle();
    expect(rows(), [(1, 900), (3, 700)], reason: 'rows keep their place in the level');

    await tester.tap(find.text('Harsh'));
    await tester.pumpAndSettle();
    expect(find.text('No Fire eras on Harsh yet. Finish one and it will appear here.'), findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(rows(), [(1, 950)]);
    await tester.tap(find.text('Normal'));
    await tester.pumpAndSettle();
    expect(find.text('Finish an era on Normal and your score will appear here.'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Start an era'), findsOneWidget);

    // The era just closed, though it was too short for the list.
    s.runs.lastEra.value = (era(day: 10, difficulty: Difficulty.harsh), null);
    await open();
    expect(rows(), [(1, 950)]);
    // A saved era that a new one replaced after it.
    await s.bestEras.record(era(origin: 'water', score: 600, day: 11));
    await open();
    expect(rows(), [(1, 900), (2, 800), (3, 700), (4, 600)]);
    handle.dispose();
  });

  AchievementDef achievement(String id) => testAchievements.all.firstWhere((a) => a.id == id);
  EraNews news({List<String> earned = const ['first_society', 'after_the_winter'], int entries = 5}) => EraNews(
    achievements: [for (final id in earned) achievement(id)],
    newEntries: entries,
    nudge: Nudge(achievement('four_beginnings'), const NotebookProgress(page: NotebookPage.origins, have: 3, need: 4)),
  );

  testWidgets('a screen reader hears how the era ended, its score, its record, then what to do next', (tester) async {
    final handle = tester.ensureSemantics();
    final record = era(score: 4862, recovery: const EpochChange(7, 40), markers: const [EraMarker(3, EraMarkerKind.stage, 'complex_life')]);
    for (final size in [smallPhone, largePhone]) {
      for (final scale in [1.0, 2.0]) {
        for (final readOnly in [false, true]) {
          final phone = (size: size, insets: EdgeInsets.zero, language: 'en', textScale: scale);
          await pumpScreen(tester, SummaryView(record: record, news: readOnly ? null : news(), readOnly: readOnly), phone: phone);
          await tester.pumpAndSettle();
          final heard = [for (final n in tester.semantics.simulatedAccessibilityTraversal()) n.label];
          final told = [
            'Your Water species lived to the end of the era.',
            'Score',
            'What shaped it',
            'Best recovery: epoch 7',
            'Timeline: Complex life, epoch 3',
            if (!readOnly) ...['To try: Four Beginnings', 'New era'],
          ];
          final order = [for (final t in told) heard.indexWhere((l) => l.startsWith(t))];
          expect(order, everyElement(isNonNegative), reason: '$phone, read-only: $readOnly: $heard');
          expect(order, [...order]..sort(), reason: '$phone, read-only: $readOnly: $heard');
        }
      }
    }
    handle.dispose();
  });

  testWidgets('the summary says what the next stage lacked, and nothing for an era that did not keep it', (tester) async {
    StageCheck check(StageCheckKind kind, double required, double current, [String? trait]) =>
        StageCheck(kind: kind, required: required, current: current, trait: trait == null ? null : TraitId(trait));
    List<StageCheck> cells(double peak) => [
      check(StageCheckKind.population, 350, peak),
      check(StageCheckKind.settledRegions, 2, 1),
    ];
    final cases = <(EraRecord, String?)>[
      (era(maxStage: Stage.cells, needs: cells(21)), 'Complex life needs 350k across 2 regions. Your peak was 21k.'),
      (era(maxStage: Stage.cells, needs: cells(400)), 'Complex life needs 350k across 2 regions at the same time.'),
      (
        era(needs: [
          check(StageCheckKind.trait, 3, 2, 'intelligence'),
          check(StageCheckKind.trait, 1, 1, 'cooperation'),
          check(StageCheckKind.trait, 1, 0, 'communication'),
        ]),
        'Missing for a society: Intelligence 3 (you had 2) and Communication 1.',
      ),
      (
        era(maxStage: Stage.society, needs: [check(StageCheckKind.knowledge, 1000, 997)]),
        'Knowledge reached 99% of what a civilization needs.',
      ),
      (
        era(maxStage: Stage.society, needs: [check(StageCheckKind.knowledge, 100, 82)]),
        'Knowledge reached 82% of what a civilization needs.',
      ),
      (era(maxStage: Stage.civilization), null),
      (era(), null),
    ];
    for (final (record, line) in cases) {
      await pumpScreen(tester, SummaryView(record: record));
      await tester.pumpAndSettle();
      final said = find.textContaining(RegExp('^(Complex life needs|Missing|Knowledge)'));
      expect(said, line == null ? findsNothing : findsOneWidget, reason: '$line');
      if (line != null) expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets('the summary tells what the era left; its entries and the nudge open the notebook there', (tester) async {
    final s = testServices(
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on),
      notebook: testNotebook(clock: FixedClock(DateTime.utc(2026, 12, 24)), book: someNotebook()),
    );
    Future<void> open(EraNews news, {EraRecord? record}) async {
      await pumpScreen(tester, SummaryView(record: record ?? era(), news: news), services: s);
      await tester.pumpAndSettle();
    }

    final handle = tester.ensureSemantics();
    await open(news());
    expect(find.text('Noted in this era'), findsOneWidget);
    final names = [for (final id in ['first_society', 'after_the_winter']) achievement(id).name.inLanguage('en')];
    expect(tester.getTopLeft(find.text(names[0])).dy, lessThan(tester.getTopLeft(find.text(names[1])).dy));
    expect(find.bySemanticsLabel(RegExp('^${names[0]}, noted. ')), findsOneWidget);
    await tester.tap(find.text('5 new entries in your notebook'));
    await tester.pumpAndSettle();
    expect(find.byType(NotebookScreen), findsOneWidget);
    expect(find.text('Noted · new'), findsOneWidget);
    Navigator.of(tester.element(find.byType(NotebookScreen))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('To try: ${achievement('four_beginnings').name.inLanguage('en')}.', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(NotebookScreen), matching: find.text('1 of 4 origins')), findsOneWidget);

    await open(news(entries: 0));
    expect(find.text('Open the notebook'), findsOneWidget);
    await open(news(earned: const [], entries: 0));
    expect(find.text('Noted in this era'), findsNothing);
    expect(find.text('Open the notebook'), findsNothing);

    // Closed before it counts.
    await open(news(), record: era(outcome: RunOutcome.endedByPlayer, epochs: 2, end: 3));
    expect(find.text('Not in Best eras: you closed it before epoch 4.'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the era is told once: the bar works from the start, and a tap jumps to the end', (tester) async {
    final s = testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.off));
    await pumpScreen(tester, SummaryView(record: era(score: 4862), rank: 1, news: news()), services: s);
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('4,862'), findsNothing);
    expect(find.text('0'), findsNothing, reason: 'the score grows with the era');
    double shown(String text) => tester
        .widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first)
        .opacity;
    expect(shown('Your best Gentle era yet.'), 0);
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();
    expect(find.text('4,862'), findsOneWidget);
    expect(shown('Your best Gentle era yet.'), 1);
    expect(shown('Noted in this era'), 1);

    await pumpScreen(tester, SummaryView(record: era(), news: news()), services: s);
    await tester.pump();
    await tester.tap(find.text('New era'));
    await tester.pumpAndSettle();
    expect(find.byType(OriginPickScreen), findsOneWidget);
  });

  testWidgets('playing again is one tap: the same origin and level, where life begins; back leads to the origins', (tester) async {
    final s = testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on));
    await pumpScreen(tester, const Text('title'), services: s);
    final record = era(origin: 'fire', difficulty: Difficulty.harsh);
    unawaited(Navigator.of(tester.element(find.text('title'))).push(MaterialPageRoute(builder: (_) => SummaryView(record: record))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fire again'));
    await tester.pumpAndSettle();
    expect(find.byType(PlacementScreen), findsOneWidget);
    expect((s.controller.origin, s.controller.snapshot.value!.difficulty), (const OriginId('fire'), Difficulty.harsh));
    expect(s.settings.value.lastOrigin, 'fire');
    expect(s.map.highlight.value.kind, MapHighlightKind.startRegions);
    Navigator.of(tester.element(find.byType(PlacementScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(OriginPickScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(OriginPickScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.text('title'), findsOneWidget);
  });

  for (final phone in everyPhone) {
    testWidgets('the summary and Best eras are whole and clear of the notch: $phone', (tester) async {
      final record = era(
        tier: Tier.extinct,
        outcome: RunOutcome.extinct,
        origin: 'earth',
        difficulty: Difficulty.harsh,
        end: 11,
        lastLoss: const Cause(CauseKind.cold, -5),
        needs: const [
          StageCheck(kind: StageCheckKind.trait, required: 3, current: 2, trait: TraitId('intelligence')),
          StageCheck(kind: StageCheckKind.trait, required: 1, current: 0, trait: TraitId('communication')),
        ],
        recovery: const EpochChange(2, 1420, regions: 2),
        hardest: EpochChange(11, -1234, cause: Cause(CauseKind.predation, -90, rival.id.value)),
      );
      final s = testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on));
      Future<void> check(Widget screen, String what) async {
        await pumpScreen(tester, screen, services: s, phone: phone);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: what);
        expectClearOfInsets(tester, find.byType(Text), phone, reason: what);
        expectWholeTexts(tester, find.byType(screen.runtimeType), reason: what);
        for (final b in find.byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton).evaluate()) {
          final box = b.renderObject! as RenderBox;
          final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
          expect(bottom, lessThanOrEqualTo(phone.size.height - phone.insets.bottom), reason: what);
          expect(box.size.height, greaterThanOrEqualTo(48), reason: what);
        }
      }

      await check(SummaryView(record: record, rank: 7, news: news()), 'summary');
      final large = phone.textScale >= 1.3;
      final story = find.textContaining(phone.language == 'es' ? 'se extinguió' : 'died out');
      final bar = find.widgetWithText(PrimaryButton, phone.language == 'es' ? 'Nueva era' : 'New era');
      if (!large) {
        for (final text in [story, find.textContaining('Communication 1').hitTestable(), find.textContaining('Comunicación 1').hitTestable()]) {
          if (text.evaluate().isEmpty) continue;
          expect(tester.getRect(text).bottom, lessThan(tester.getRect(bar).top), reason: 'over the bar');
        }
      }
      await check(SummaryView(record: record, readOnly: true), 'read-only');
      expect(bar, findsNothing);
      await s.bestEras.record(record);
      await check(const BestErasScreen(), 'Best eras');
    });
  }
}

/// English number formatting as the app shows it.
abstract final class NumberFormatHelper {
  static String whole(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}
