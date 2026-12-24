// The way into an era (08 §6.1–§6.3) on three phones, with the notch at
// either side, in both languages and with large text: nothing cut, nothing
// under the notch, everything big enough to tap.

import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_backdrop.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/l10n/formats.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/widgets/difficulty_picker.dart';
import 'package:evolution_inc/ui/widgets/page_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  const frames = [
    (smallPhone, EdgeInsets.zero),
    (smallPhone, EdgeInsets.only(right: 44)),
    (Size(844, 390), EdgeInsets.only(left: 47, bottom: 21)),
    (largePhone, EdgeInsets.only(left: 59, bottom: 21)),
    (largePhone, EdgeInsets.only(right: 59, bottom: 21)),
  ];

  /// Without the map: its names slide under the notch.
  Iterable<Element> outsideMap(Finder what) sync* {
    for (final e in what.evaluate()) {
      var inMap = false;
      e.visitAncestorElements((a) => !(inMap = a.widget is WorldMapView || a.widget is WorldBackdrop));
      if (!inMap) yield e;
    }
  }

  void looksRight(WidgetTester tester, Size size, EdgeInsets insets, String where) {
    expect(tester.takeException(), isNull, reason: where);
    // The game takes the larger side for both (08 §2.1).
    final side = insets.left > insets.right ? insets.left : insets.right;
    Rect rect(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero) & (e.renderObject! as RenderBox).size;

    var texts = 0;
    for (final e in outsideMap(find.byType(RichText))) {
      final paragraph = e.renderObject! as RenderParagraph, r = rect(e), text = paragraph.text.toPlainText();
      texts++;
      expect(r.left, greaterThanOrEqualTo(side), reason: '$where: «$text»');
      expect(r.right, lessThanOrEqualTo(size.width - side), reason: '$where: «$text»');
      // Cut: more lines than shown, or lines taller than their box, or a word
      // that only fits broken in two.
      expect(paragraph.didExceedMaxLines, isFalse, reason: '$where: «$text» is cut');
      expect(paragraph.getMaxIntrinsicHeight(r.width), lessThanOrEqualTo(r.height + 0.5), reason: '$where: «$text» is cut');
      expect(paragraph.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(r.width + 0.5), reason: '$where: «$text» breaks a word');
    }
    expect(texts, greaterThan(0), reason: where);
    for (final e in outsideMap(find.bySubtype<ButtonStyleButton>()).followedBy(outsideMap(find.byType(InkWell)))) {
      expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: ${e.widget}');
    }
    for (final e in outsideMap(find.descendant(of: find.byType(PageStrip), matching: find.byType(RichText)))) {
      expect(rect(e).top, greaterThanOrEqualTo(0), reason: where);
      expect(rect(e).bottom, lessThanOrEqualTo(AppSize.stripHeight), reason: '$where: over the strip');
    }
  }

  /// «Start here» leaves every climate readable.
  void startsClearTheClimates(WidgetTester tester) {
    final formats = Formats(AppLocalizations.of(tester.element(find.byType(WorldMapView))));
    final startHere = formats.l10n.placementStartHere;
    final climates = {for (var t = -3; t <= 3; t++) formats.temperature(t)};
    final starts = find.ancestor(of: find.text(startHere), matching: find.byType(Container));
    final onMap = find.descendant(of: find.byType(WorldMapView), matching: find.byType(RichText));
    var checked = 0;
    for (final start in starts.evaluate()) {
      final chip = tester.getRect(find.byElementPredicate((e) => e == start));
      for (final e in onMap.evaluate()) {
        final text = (e.widget as RichText).text.toPlainText();
        if (!climates.contains(text)) continue;
        checked++;
        expect(chip.overlaps(tester.getRect(find.byElementPredicate((x) => x == e))), isFalse, reason: '«$startHere» over «$text»');
      }
    }
    expect(checked, greaterThan(0));
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    for (final e in find.byType(Scrollable).hitTestable().evaluate()) {
      final position = (e as StatefulElement).state as ScrollableState;
      position.position.jumpTo(position.position.maxScrollExtent);
    }
    await tester.pumpAndSettle();
  }

  for (final (size, insets) in frames) {
    for (final language in LanguageSetting.values.skip(1)) {
      for (final scale in [1.0, 1.3, 2.0]) {
        final notch = insets.left > 0 ? ', notch left' : (insets.right > 0 ? ', notch right' : '');
        testWidgets('the Title, the origin pick and the placement fit ${size.width.round()}×${size.height.round()}$notch, '
            '${language.name} at ${(scale * 100).round()}%', (tester) async {
          final settings = AppSettings(reduceMotion: ReduceMotionSetting.on, language: language);
          onPhone(tester, size);
          final padding = FakeViewPadding(left: insets.left * 3, right: insets.right * 3, bottom: insets.bottom * 3);
          tester.view
            ..padding = padding
            ..viewPadding = padding;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          Future<void> check(String where) async {
            await tester.pumpAndSettle();
            looksRight(tester, size, insets, where);
            await scrollToEnd(tester);
            looksRight(tester, size, insets, '$where, scrolled');
          }

          // The Title in each of its states.
          final run = testServices().controller
            ..newRun(const OriginId('earth'), Difficulty.normal)
            ..submit(const PlaceLife(RegionId('folded_ridges')))
            ..advance(testContent.balance.ticksPerEpoch * 3);
          final save = run.simulation!.toSave();
          final major = int.parse(testContent.contentVersion.split('.').first);
          for (final (name, slot) in [
            ('no save', null),
            ('an unreadable save', {'format': 'evolution-inc-run', 'schemaVersion': 1}),
            ('an old save', {...save, 'contentVersion': '${major + 1}.0.0'}),
            ('a save', save),
          ]) {
            final s = testServices(settings: settings, map: true);
            (s.saves as MemorySaveRepository).saved = slot;
            await tester.pumpWidget(EvolutionIncApp(key: UniqueKey(), services: s));
            await check('Title, $name');
          }

          final s = testServices(settings: settings, map: true);
          await tester.pumpWidget(EvolutionIncApp(key: UniqueKey(), services: s));
          await tester.pumpAndSettle();
          Future<void> tapText(String en, String es) async {
            final button = find.text(language == LanguageSetting.english ? en : es).last;
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            await tester.tap(button, warnIfMissed: false); // a card takes the tap for its texts
            await tester.pumpAndSettle();
          }

          await tapText('New era', 'Nueva era');
          await check('Origin pick');
          await tester.tap(find.byType(DifficultyChip));
          await check('Difficulty');
          await tapText('Harsh', 'Hostil');
          // Between the two, the lands that hurt by heat and by cold, and the longest names.
          for (final (en, es, refused) in [('Fire', 'Fuego', 'brimming_basin'), ('Air', 'Aire', 'furnace_spires')]) {
            await tapText(en, es);
            await tapText('Choose $en', 'Elegir $es');
            await check('Placement');
            startsClearTheClimates(tester);
            s.map.tap(RegionId(refused));
            await check('Placement, a refused land');
            for (final start in s.controller.snapshot.value!.startRegions) {
              s.map.tap(start.region);
              await check('Placement, ${start.region.value}');
              expect(
                find.text(language == LanguageSetting.english ? 'Place life here' : 'Poner vida aquí').hitTestable(),
                findsOneWidget,
              );
            }
            await tester.tap(find.byTooltip(language == LanguageSetting.english ? 'Back' : 'Atrás'));
            await tester.pumpAndSettle();
          }
        });
      }
    }
  }
}
