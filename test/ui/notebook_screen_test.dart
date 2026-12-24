import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/notebook/notebook_pages.dart';
import 'package:evolution_inc/ui/notebook/notebook_pane.dart';
import 'package:evolution_inc/ui/notebook/notebook_pick.dart';
import 'package:evolution_inc/ui/notebook/notebook_texts.dart';
import 'package:evolution_inc/ui/screens/notebook_screen.dart';
import 'package:evolution_inc/ui/widgets/gene_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_harness.dart';
import 'test_app.dart';

void main() {
  AppServices over(Notebook book) {
    final clock = FixedClock(DateTime.utc(2026, 12, 24));
    return testServices(
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on),
      clock: clock,
      notebook: testNotebook(clock: clock, book: book),
    );
  }

  Future<void> open(WidgetTester tester, Notebook book, {NotebookOpening opening = const OpenOnNews(), Phone? phone}) async {
    final s = over(book);
    final screen = NotebookScreen(view: s.notebook.openNotebook(), opening: opening);
    if (phone == null) {
      await pumpScreen(tester, screen, services: s);
    } else {
      await pumpScreen(tester, screen, services: s, phone: phone);
    }
    await tester.pumpAndSettle();
  }

  Finder inPane(String text) => find.descendant(of: find.byType(NotebookPane), matching: find.text(text));
  String gene(String id) => testContent.geneById[GeneId(id)]!.name.inLanguage('en');
  String event(String id) => testContent.eventById[EventId(id)]!.name.inLanguage('en');
  String achievement(String id) => testAchievements.all.firstWhere((a) => a.id == id).name.inLanguage('en');

  testWidgets('it opens on the newest entry, and each section on the newest there; its dot goes once opened', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, someNotebook());
    expect(inPane(achievement('first_society')), findsOneWidget);
    expect(inPane('Noted · new'), findsOneWidget);
    expect(find.bySemanticsLabel('Achievements, 2 of 24, selected'), findsOneWidget);
    expect(find.bySemanticsLabel('Genes, 2 of 26, new entries'), findsOneWidget);

    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
    expect(inPane(gene('kin_bonds')), findsOneWidget);
    expect(find.bySemanticsLabel('Genes, 2 of 26, selected'), findsOneWidget);
    expect(find.bySemanticsLabel('Mind, 2 of 9, selected'), findsOneWidget, reason: 'its tree');
    expect(find.bySemanticsLabel('${gene('kin_bonds')}, Cooperation, developed, new'), findsOneWidget);

    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    expect(inPane(event('long_winter')), findsOneWidget);
    expect(find.bySemanticsLabel('Genes, 2 of 26'), findsOneWidget);
    expect(find.bySemanticsLabel('${event('long_winter')}, new entry'), findsOneWidget);
    expect(find.bySemanticsLabel('Climate, not noted yet'), findsOneWidget);

    // Back where it was being read, and still new for this visit.
    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    expect(inPane('Noted · new'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the Title says there is something new until the notebook is opened', (tester) async {
    final handle = tester.ensureSemantics();
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: over(someNotebook())));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Notebook, new entries'));
    await tester.pumpAndSettle();
    expect(inPane('Noted · new'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Notebook'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('with nothing new it opens on the achievement last suggested; from the summary, on what was tapped', (tester) async {
    await open(tester, someNotebook()..openedAt = DateTime.utc(2026, 12, 20));
    expect(inPane(achievement('every_region')), findsOneWidget);
    expect(inPane('Not yet'), findsOneWidget);
    await open(tester, someNotebook(), opening: const OpenOnAchievement('four_beginnings'));
    expect(inPane(achievement('four_beginnings')), findsOneWidget);
    expect(inPane('1 of 4 origins'), findsOneWidget);
    await open(tester, someNotebook()..openedAt = DateTime.utc(2026, 12, 20), opening: const OpenOnNewest());
    expect(inPane(achievement('first_society')), findsOneWidget);
  });

  testWidgets('an empty notebook says what it is until a mark is tapped, and gives nothing away', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, Notebook());
    expect(inPane('Nothing noted yet'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Hidden achievement'));
    await tester.pumpAndSettle();
    expect(inPane('It will show itself when it happens.'), findsOneWidget);
    expect(find.textContaining(achievement('back_from_little')), findsNothing);

    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
    expect(inPane('Nothing noted yet'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Gene not found yet').first);
    await tester.pumpAndSettle();
    expect(inPane('Not found yet'), findsOneWidget);
    expect(find.descendant(of: find.byType(NotebookPane), matching: find.textContaining('Grows from ${gene('ember_skin')}')), findsOneWidget);
    for (final (tree, name) in [(0, 'Survival'), (1, 'Body'), (2, 'Mind')]) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      for (final g in testContent.genes.where((g) => g.requires.isNotEmpty)) {
        expect(find.text(context(tester).geneName(g)), findsNothing, reason: '${g.id.value} in tree $tree');
      }
    }
    handle.dispose();
  });

  testWidgets('a notebook that could not be read says so until it is closed', (tester) async {
    await open(tester, someNotebook()..recovered = true);
    final banner = find.text("Your notebook couldn't be read. This is what was recovered.");
    expect(banner, findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
  });

  /// Everything there is, with the longest texts.
  Notebook full() {
    final at = DateTime.utc(2026, 12, 20);
    final book = Notebook();
    for (final a in testAchievements.all) {
      book.earn(a.id, EarnedAchievement(at: at, origin: const OriginId('earth'), difficulty: Difficulty.gentle, epoch: 24));
    }
    for (final g in testContent.genes) {
      book.develop(g.id, at, const OriginId('earth'));
    }
    for (final o in testContent.origins) {
      for (final d in Difficulty.values) {
        book.reach(o.id, d, Stage.civilization, at);
      }
    }
    for (final r in testContent.rivals) {
      book.meetRival(r.id, at, const OriginId('earth'));
    }
    for (final e in testContent.events) {
      book.meetEvent(e.id, at, const OriginId('earth'));
    }
    return book;
  }

  for (final phone in everyPhone) {
    testWidgets('every entry can be tapped and read whole: $phone', (tester) async {
      await open(tester, full(), phone: phone);
      final small = phone.textScale == 1 && phone.size == smallPhone;
      final es = phone.language == 'es';

      Future<void> check(String page, Finder entries, int count) async {
        expect(entries, findsNWidgets(count), reason: page);
        expectWholeTexts(tester, entries, reason: page);
        expectClearOfInsets(tester, entries, phone, reason: page);
        expectClearOfInsets(tester, find.descendant(of: find.byType(NotebookPane), matching: find.byType(Text)), phone, reason: 'pane');
        for (final e in entries.evaluate()) {
          expect(e.size!.height, greaterThanOrEqualTo(48), reason: page);
          expect(e.size!.width, greaterThanOrEqualTo(48), reason: page);
        }
        if (small) {
          expect(tester.getRect(entries.last).bottom, lessThanOrEqualTo(phone.size.height + 1), reason: '$page fits');
        }
        await tester.ensureVisible(entries.last);
        await tester.pumpAndSettle();
        await tester.tap(entries.last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: page);
      }

      await check('achievements', find.byType(NotebookCell), testAchievements.all.length);
      expect(find.descendant(of: find.byType(NotebookPane), matching: find.text(es ? 'La segunda cumbre' : 'The Second Summit')), findsOneWidget);
      await tester.tap(find.text('Genes'));
      await tester.pumpAndSettle();
      for (final t in testContent.trees) {
        // With large text the trees' names scroll away with the page.
        final tab = find.text(t.name.inLanguage(phone.language));
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        await check(t.id.value, find.byType(GeneNodeFrame), testContent.genes.where((g) => g.tree == t.id).length);
      }
      await tester.tap(find.text(es ? 'Mundo' : 'World'));
      await tester.pumpAndSettle();
      await check('world', find.byType(NotebookCell), testContent.origins.length + testContent.rivals.length + testContent.events.length);
    });
  }

  test('a name breaks into its two most even lines', () {
    expect(evenLines('Still Here'), 'Still Here');
    expect(evenLines('Beginnings and Ends'), 'Beginnings\nand Ends');
    expect(evenLines('Communicate'), 'Communicate');
  });
}

BuildContext context(WidgetTester tester) => tester.element(find.byType(NotebookPane));

extension on BuildContext {
  String geneName(GeneDef g) => g.name.inLanguage(Localizations.localeOf(this).languageCode);
}
