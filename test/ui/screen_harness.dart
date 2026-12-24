import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/achievements/era_epochs.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// A phone as it is held, with its text size and language.
typedef Phone = ({Size size, EdgeInsets insets, String language, double textScale});

/// The two phones, the big one turned both ways, in both languages and at the
/// text sizes where layouts change.
final List<Phone> everyPhone = [
  for (final (size, insets) in [
    (smallPhone, EdgeInsets.zero),
    (largePhone, const EdgeInsets.only(left: 59, bottom: 21)),
    (largePhone, const EdgeInsets.only(right: 59, bottom: 21)),
  ])
    for (final language in ['en', 'es'])
      for (final textScale in [1.0, 1.3, 2.0]) (size: size, insets: insets, language: language, textScale: textScale),
];

/// [screen] alone, over the app's scope.
Future<AppServices> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  AppServices? services,
  Phone phone = (size: smallPhone, insets: EdgeInsets.zero, language: 'en', textScale: 1.0),
}) async {
  final s = services ?? testServices(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on));
  onPhone(tester, phone.size);
  tester.platformDispatcher.textScaleFactorTestValue = phone.textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final i = phone.insets;
  final padding = FakeViewPadding(left: i.left * 3, right: i.right * 3, bottom: i.bottom * 3);
  tester.view
    ..padding = padding
    ..viewPadding = padding;
  await tester.pumpWidget(
    AppScope(
      key: UniqueKey(),
      services: s,
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: Locale(phone.language),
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
  return s;
}

/// Every text under [within] is whole: neither cut nor broken inside a word.
void expectWholeTexts(WidgetTester tester, Finder within, {required String reason}) {
  for (final e in find.descendant(of: within, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    expect(p.didExceedMaxLines, isFalse, reason: '$reason: «${p.text.toPlainText()}» is cut');
  }
}

/// [finder] keeps clear of the notch and the home indicator.
void expectClearOfInsets(WidgetTester tester, Finder finder, Phone phone, {required String reason}) {
  for (final e in finder.evaluate()) {
    final box = e.renderObject! as RenderBox;
    final r = box.localToGlobal(Offset.zero) & box.size;
    expect(r.left, greaterThanOrEqualTo(phone.insets.left), reason: '$reason, left');
    expect(r.right, lessThanOrEqualTo(phone.size.width - phone.insets.right), reason: '$reason, right');
  }
}

/// An era of the past, as Best eras keeps it. Each [day] is another run.
EraRecord era({
  Tier tier = Tier.survivor,
  RunOutcome? outcome = RunOutcome.eraEnd,
  Stage maxStage = Stage.complexLife,
  int score = 1000,
  int epochs = 24,
  String origin = 'water',
  Difficulty difficulty = Difficulty.gentle,
  int? end,
  int? civ,
  Cause? lastLoss,
  List<EraMarker> markers = const [],
  List<StageCheck> needs = const [],
  EpochChange? recovery,
  EpochChange? hardest,
  EpochChange? fall,
  int day = 1,
}) => EraRecord(
  score: score,
  tier: tier,
  maxStage: maxStage,
  epochsSurvived: epochs,
  peakPopulation: 812,
  origin: OriginId(origin),
  difficulty: difficulty,
  seed: 41 + day,
  contentVersion: testContent.contentVersion,
  endedAt: DateTime.utc(2026, 12, day, 12),
  outcome: outcome,
  endEpoch: end ?? epochs,
  civilizationEpoch: civ,
  genes: 9,
  lastLoss: lastLoss,
  markers: markers,
  needs: needs,
  recovery: recovery,
  hardest: hardest,
  fall: fall,
);

/// A notebook opened on the 10th: before that, Complex life with Water and
/// Spark Nodes; after it, a world event (11th), Kin Bonds (12th) and the
/// first society (13th), the newest.
Notebook someNotebook() {
  DateTime day(int d) => DateTime.utc(2026, 12, d, 12);
  const water = OriginId('water');
  return Notebook()
    ..earn('complex_life', EarnedAchievement(at: day(5), origin: water, difficulty: Difficulty.normal, epoch: 5))
    ..reach(water, Difficulty.normal, Stage.society, day(5))
    ..develop(const GeneId('spark_nodes'), day(5), water)
    ..openedAt = day(10)
    ..lastNudge = 'every_region'
    ..meetEvent(const EventId('long_winter'), day(11), water)
    ..develop(const GeneId('kin_bonds'), day(12), water)
    ..earn('first_society', EarnedAchievement(at: day(13), origin: water, difficulty: Difficulty.normal, epoch: 9));
}
