// The way into an era (08 §6.1–§6.3) on five phones, with the notch at either
// side, in both languages and with large text: nothing cut, nothing under the
// notch, everything big enough to tap, and every hint of a first era in sight.

import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/map_labels.dart';
import 'package:evolution_inc/game/start_tag.dart';
import 'package:evolution_inc/game/world_backdrop.dart';
import 'package:evolution_inc/game/world_map_game.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/map_tokens.dart';
import 'package:evolution_inc/theme/start_fit_icon.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/screens/origin_pick_screen.dart';
import 'package:evolution_inc/ui/widgets/difficulty_picker.dart';
import 'package:evolution_inc/ui/widgets/labelled_button.dart';
import 'package:evolution_inc/ui/widgets/origin_cards.dart';
import 'package:evolution_inc/ui/widgets/page_strip.dart';
import 'package:evolution_inc/ui/widgets/side_panel.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  const frames = [
    (smallPhone, EdgeInsets.zero),
    (smallPhone, EdgeInsets.only(right: 44)),
    (Size(800, 360), EdgeInsets.only(left: 28, bottom: 24)),
    (Size(812, 375), EdgeInsets.only(left: 50, bottom: 21)),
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

  Rect placeOf(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero) & (e.renderObject! as RenderBox).size;
  String said(Element e) => (e.widget as RichText).text.toPlainText(includeSemanticsLabels: false);

  void looksRight(WidgetTester tester, Size size, EdgeInsets insets, String where) {
    expect(tester.takeException(), isNull, reason: where);
    // The game takes the larger side for both (08 §2.1).
    final side = insets.left > insets.right ? insets.left : insets.right;

    var texts = 0;
    for (final e in outsideMap(find.byType(RichText))) {
      final paragraph = e.renderObject! as RenderParagraph, r = placeOf(e), text = paragraph.text.toPlainText();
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
      expect(placeOf(e).top, greaterThanOrEqualTo(0), reason: where);
      expect(placeOf(e).bottom, lessThanOrEqualTo(AppSize.stripHeight), reason: '$where: over the strip');
    }
  }

  /// The start tags are whole on the map, apart from each other, and leave
  /// every name, every chip and the sign of a closed route readable.
  void tagsClearTheLabels(WidgetTester tester, String where) {
    final game = tester.widget<GameWidget<WorldMapGame>>(find.byWidgetPredicate((w) => w is GameWidget<WorldMapGame>)).game!;
    final signs = [
      for (final route in game.snapshot.value!.routes)
        if (!route.open)
          Rect.fromCircle(center: game.driver.camera.toScreen(game.atlas.routeById[route.id]!.middle), radius: MapSize.routeDisc),
    ];
    expect(signs, isNotEmpty);
    final names = {for (final region in testContent.regions) ...[region.name.en, region.name.es]};
    // Each label on the map is its own layer.
    final labels = find.descendant(of: find.byType(MapLabels), matching: find.byType(RepaintBoundary));
    final tags = find.ancestor(of: find.byType(StartTag), matching: labels).evaluate().toSet();
    expect(tags, isNotEmpty, reason: where);
    String text(Element label) =>
        said(find.descendant(of: find.byElementPredicate((e) => e == label), matching: find.byType(RichText)).evaluate().first);
    final map = tester.getRect(find.byType(WorldMapView));
    for (final tag in tags) {
      final at = placeOf(tag).deflate(0.1); // sums of doubles are not exact
      expect(map.expandToInclude(at), map, reason: '$where: «${text(tag)}» is out of the map');
      for (final other in labels.evaluate().where((e) => e != tag)) {
        final its = placeOf(other);
        final kept = tags.contains(other)
            ? its.inflate(MapSize.chipGap)
            : (names.contains(text(other)) ? nameLetters(its, game.look.textScaler) : its);
        expect(at.overlaps(kept), isFalse, reason: '$where: «${text(tag)}» over «${text(other)}»');
      }
      expect(signs.any(at.overlaps), isFalse, reason: '$where: «${text(tag)}» over a closed route');
    }
  }

  /// The cards are whole on the page, compare across, and stay as they are
  /// when another one is chosen.
  Future<void> cardsStand(WidgetTester tester, List<String> names, String where) async {
    final page = find.descendant(of: find.byType(OriginPickScreen), matching: find.byType(Scrollable));
    expect(tester.state<ScrollableState>(page).position.maxScrollExtent, 0, reason: '$where: the cards scroll');
    Iterable<Element> texts() => find.descendant(of: find.byType(OriginCards), matching: find.byType(RichText)).evaluate();
    for (final mark in ['▲', '▼']) {
      final tops = {for (final e in texts().where((e) => said(e).contains(mark))) placeOf(e).top};
      expect(tops, hasLength(1), reason: '$where: the lines with $mark start at $tops');
    }
    (Size, List<Offset>) stand() => (tester.getSize(find.byType(OriginCards)), [for (final e in texts()) placeOf(e).topLeft]);
    final (size, places) = stand();
    for (final name in names) {
      await tester.tap(find.text(name), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(stand().$1, size, reason: '$where: $name resizes the cards');
      expect(stand().$2, places, reason: '$where: $name moves what is in the cards');
    }
  }

  /// Where a list ends for whoever reads it: before its fade, if it goes on.
  double endOf(WidgetTester tester, Finder list) {
    final more = tester.state<ScrollableState>(list).position.extentAfter > 0;
    return tester.getRect(list).bottom - (more ? AppSize.scrollFade : 0);
  }

  /// The chosen card opens in sight, down to its mark.
  void chosenInSight(WidgetTester tester, String where) {
    final list = find.descendant(of: find.byType(OriginPickScreen), matching: find.byType(Scrollable));
    final card = tester.getRect(find.byWidgetPredicate((w) => w is LabelledButton && w.selected == true));
    final mark = tester.getRect(find.textContaining(RegExp('Good first start|Buen comienzo')));
    expect(card.top, greaterThanOrEqualTo(tester.getRect(list).top), reason: '$where: the chosen card');
    expect(mark.bottom, lessThanOrEqualTo(endOf(tester, list)), reason: '$where: the mark of the chosen card');
  }

  /// How life fits in the land, and how much it reaches there, without
  /// scrolling its panel.
  void verdictInSight(WidgetTester tester, String where) {
    Finder inPanel(Finder what) => find.descendant(of: find.byType(SidePanelSlot), matching: what);
    final end = endOf(tester, inPanel(find.byType(Scrollable)));
    final fit = find.ancestor(of: inPanel(find.byType(StartFitIcon)), matching: find.byType(Row)).first;
    for (final line in [fit, inPanel(find.textContaining(RegExp('Rough ground|Terreno abrupto')))]) {
      for (final e in line.evaluate()) {
        expect(placeOf(e).bottom, lessThanOrEqualTo(end), reason: '$where: $line');
      }
    }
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
      for (final scale in [1.0, 1.12, 1.3, 2.0]) {
        final notch = insets.left > 0 ? ', notch left' : (insets.right > 0 ? ', notch right' : '');
        testWidgets('the Title, the origin pick and the placement fit ${size.width.round()}×${size.height.round()}$notch, '
            '${language.name} at ${(scale * 100).round()}%', (tester) async {
          final settings = AppSettings(reduceMotion: ReduceMotionSetting.on, language: language);
          // No phone this small is known to have a notch: with one, the cards may scroll.
          final known = size != smallPhone || insets == EdgeInsets.zero;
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
          chosenInSight(tester, 'Origin pick');
          await check('Origin pick');
          final names = [for (final o in s.content.origins) language == LanguageSetting.english ? o.name.en : o.name.es];
          if (known && scale <= 1.3) await cardsStand(tester, names, 'Origin pick');
          await tester.tap(find.byType(DifficultyChip));
          await check('Difficulty');
          await tapText('Harsh', 'Hostil');
          for (final (i, refused) in ['furnace_spires', 'brimming_basin', 'glare_flats', 'chill_drift'].indexed) {
            final name = names[i];
            await tapText(name, name);
            await tapText('Choose $name', 'Elegir $name');
            await check('Placement');
            tagsClearTheLabels(tester, name);
            s.map.tap(RegionId(refused));
            await check('Placement, a refused land');
            for (final start in s.controller.snapshot.value!.startRegions) {
              s.map.tap(start.region);
              await tester.pumpAndSettle();
              if (scale <= 1.3) verdictInSight(tester, 'Placement, ${start.region.value}');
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
