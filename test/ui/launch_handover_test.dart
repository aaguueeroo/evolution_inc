import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/launch_handover.dart';
import 'package:evolution_inc/ui/screens/settings_screen.dart';
import 'package:evolution_inc/ui/screens/title_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  final mark = find.descendant(of: find.byType(LaunchHandover), matching: find.byType(Image));

  Future<void> start(WidgetTester tester, ReduceMotionSetting reduceMotion) async {
    tester.view.physicalSize = const Size(844 * 3, 390 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(EvolutionIncApp(services: testServices(settings: AppSettings(reduceMotion: reduceMotion))));
  }

  testWidgets('a cold start crosses from the launch mark to a Title that already works, only once', (tester) async {
    await start(tester, ReduceMotionSetting.off);
    expect(tester.getRect(mark), Rect.fromCenter(center: const Offset(422, 195), width: 128, height: 128));
    final title = tester.element(find.byType(TitleScreen));
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TitleScreen), findsOneWidget);
    expect(tester.element(find.byType(TitleScreen)), same(title));
    expect(mark, findsNothing);
  });

  testWidgets('with reduce motion the Title is simply there', (tester) async {
    await start(tester, ReduceMotionSetting.on);
    expect(mark, findsNothing);
    expect(find.text('New era'), findsOneWidget);
  });
}
