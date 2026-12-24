import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/game/map_layout.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';

void main() {
  final content = testContent;

  test('the seven regions never overlap and stay inside the map, on 375 and 440 pt phones', () {
    // Map area = screen − safe areas − HUD (56) − dock (64).
    for (final size in [const Size(375, 667 - 20 - 56 - 64), const Size(440, 956 - 62 - 34 - 56 - 64)]) {
      final layout = MapLayout(size, content.regions);
      final rects = layout.rects.values.toList();
      for (final r in rects) {
        expect(Offset.zero & size, predicate<Rect>((area) => area.contains(r.topLeft) && area.contains(r.bottomRight)));
      }
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse, reason: '$size: regions $i and $j');
        }
      }
    }
  });

  test('marks grow with the log of the population, and three of the largest fit in a region', () {
    expect(markRadius(0), 4);
    expect(markRadius(10), lessThan(markRadius(100)));
    expect(markRadius(1e6), MapGeometry.maxMarkRadius);
    const region = Rect.fromLTWH(0, 0, AppSize.regionWidth, AppSize.regionHeight);
    final xs = markCenters(region, List.filled(3, MapGeometry.maxMarkRadius));
    expect(xs.first - MapGeometry.maxMarkRadius - MapGeometry.ringGap, greaterThanOrEqualTo(0));
    expect(xs.last + MapGeometry.maxMarkRadius + MapGeometry.ringGap, lessThanOrEqualTo(AppSize.regionWidth));
  });

  Future<AppServices> pumpMap(WidgetTester tester, {String lang = 'en', double textScale = 1, Size size = const Size(375, 560)}) async {
    final services = testServices();
    services.controller
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 11) // every dial at normal at epoch 10
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(600);
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: AppScope(services: services, child: Scaffold(body: WorldMapView(services: services))),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    return services;
  }

  for (final lang in ['en', 'es']) {
    testWidgets('$lang: every region shows its name and chips without overflow, even at 200% text (capped at 130%)', (tester) async {
      await pumpMap(tester, lang: lang, textScale: 2);
      for (final r in content.regions) {
        expect(find.text(r.name.inLanguage(lang)), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each region is a button with its screen-reader label, and a tap selects it', (tester) async {
    final handle = tester.ensureSemantics();
    final services = await pumpMap(tester);
    final basin = find.bySemanticsLabel(RegExp(r'^Brimming Basin, Mild, Open, food 5 of 5, your population'));
    expect(basin, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Map, 7 regions')), findsOneWidget);
    await tester.tap(find.text('Glare Flats'));
    expect(services.map.selected.value, const RegionId('glare_flats'));
    expect(services.map.taps.value, 1);
    handle.dispose();
  });

  testWidgets('start placement lights the start regions with «Start here»', (tester) async {
    final services = await pumpMap(tester);
    services.map.highlight.value = const MapHighlight(MapHighlightKind.startRegions, {RegionId('brimming_basin'), RegionId('folded_ridges')});
    await tester.pump();
    expect(find.text('Start here'), findsNWidgets(2));
    services.map.highlight.value = MapHighlight.none;
    await tester.pump();
    expect(find.text('Start here'), findsNothing);
  });

  testWidgets('a Long Winter shows Glacial on Pale Crown and a moved-dial arrow everywhere', (tester) async {
    final services = await pumpMap(tester);
    final c = services.controller;
    debugStateOf(c.simulation!).events.add(EventInstance(
      id: 99,
      def: content.eventById[const EventId('long_winter')]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
    await tester.pump();
    expect(find.text('Glacial ▼'), findsOneWidget);
    final s = c.snapshot.value!;
    final moved = s.regions.where((r) => r.dials.temperature != r.dials.normalTemperature).length;
    expect(moved, greaterThanOrEqualTo(6));
    expect(find.textContaining('▼'), findsNWidgets(moved));
  });
}
