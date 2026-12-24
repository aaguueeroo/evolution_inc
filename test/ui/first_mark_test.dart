import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

void main() {
  for (final (size, insets) in [(smallPhone, EdgeInsets.zero), (largePhone, const EdgeInsets.only(left: 59, bottom: 21))]) {
    for (final language in ['en', 'es']) {
      testWidgets('the first mark points at the first circle, off it and off its land\'s name, for every origin and start land: '
          '${size.width.round()}×${size.height.round()}, $language, 100 to 200%', (tester) async {
        final homes = testServices().controller;
        for (final origin in testContent.origins) {
          homes.newRun(origin.id, Difficulty.normal, seed: 1);
          for (final home in homes.snapshot.value!.startRegions.map((r) => r.region).toList()) {
            for (final scale in [1.0, 1.3, 2.0]) {
              final (s, _) = await pumpGame(tester,
                  settings: const AppSettings(reduceMotion: ReduceMotionSetting.on), size: size, insets: insets, language: language, textScale: scale, origin: origin.id, home: home);
              await settleFrames(tester);
              final what = '${origin.id.value} in ${home.value} at $scale';
              expect(tester.takeException(), isNull, reason: what);
              final mark = tester.getRect(find.byType(CoachMark));
              final life = s.map.standsOn!(home)!.life;
              final name = tester.getRect(find.text(testContent.regionById[home]!.name.inLanguage(language)));
              expect(find.byType(CoachMarkPointer), findsOneWidget, reason: what);
              final pointer = tester.getRect(find.byType(CoachMarkPointer));
              expect(pointer.center.dy, lessThanOrEqualTo(life.center.dy + 1), reason: what);
              for (final part in [mark, pointer]) {
                expect(part.overlaps(name), isFalse, reason: '$what: the name');
                expect(part.overlaps(life), isFalse, reason: '$what: the circle');
              }
              final view = find.descendant(of: find.byType(CoachMark), matching: find.byType(SingleChildScrollView));
              if (scale == 1) expect(tester.getSize(find.descendant(of: view, matching: find.byType(Text))).height, tester.getSize(view).height, reason: '$what: all its text');
              // Its buttons are in reach and at least two lines can be read.
              expect(tester.getSize(view).height, greaterThanOrEqualTo(2 * scale * AppType.body.fontSize! * AppType.body.height! - 1), reason: what);
              for (final button in find.descendant(of: find.byType(CoachMark), matching: find.byType(TextButton)).evaluate()) {
                expect(find.byWidget(button.widget).hitTestable(), findsOneWidget, reason: what);
              }
              await tester.pumpWidget(const SizedBox());
            }
          }
        }
      });
    }
  }
}
