// Random taps all over the app while eras run: no screen may ever break. What
// one tap at a time never finds (QA round 2: the game screen stopped
// answering). A net, not a proof: a rare failure may need many seeds, so each
// one found gets its own test. For a longer hunt:
//   RANDOM_TAPS=1500 RANDOM_SEED=100 RANDOM_SEEDS=8 flutter test test/ui/random_taps_test.dart

import 'dart:io';
import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

int _asked(String name, int usual) => int.parse(Platform.environment[name] ?? '$usual');

void main() {
  final first = _asked('RANDOM_SEED', 1), seeds = _asked('RANDOM_SEEDS', 2), taps = _asked('RANDOM_TAPS', 300);

  for (var seed = first; seed < first + seeds; seed++) {
    testWidgets('$taps random taps, seed $seed', (tester) async {
      final random = Random(seed), mouse = seed.isEven;
      final ticks = ManualTicks();
      final s = testServices(
        settings: AppSettings(reduceMotion: seed % 4 < 2 ? ReduceMotionSetting.off : ReduceMotionSetting.on),
        ticks: ticks,
        map: true,
      );
      // From the Title, with an era to continue.
      s.controller
        ..newRun(const OriginId('air'), Difficulty.gentle)
        ..submit(const PlaceLife(RegionId('brimming_basin')));
      await s.saves.write(s.controller.simulation!.toSave());
      s.controller.close();
      onPhone(tester);
      await tester.pumpWidget(EvolutionIncApp(services: s));

      final hand = mouse ? await tester.createGesture(kind: PointerDeviceKind.mouse) : null;
      await hand?.addPointer(location: const Offset(1, 1));
      var elapsed = Duration.zero;
      Future<void> pass(int ms) async {
        const frame = Duration(milliseconds: 50);
        for (var left = ms; left > 0; left -= frame.inMilliseconds) {
          elapsed += frame;
          if (ticks.running) ticks.frame(elapsed * 8);
          await tester.pump(frame);
        }
      }

      FlutterErrorDetails? broken;
      final onError = FlutterError.onError;
      FlutterError.onError = (d) => broken ??= d;
      final done = <String>[];
      try {
        await pass(1500);
        for (var i = 0; i < taps && broken == null; i++) {
          final at = Offset(random.nextDouble() * smallPhone.width, random.nextDouble() * smallPhone.height);
          final kind = random.nextInt(20);
          done.add('$i: $at ($kind)');
          if (hand != null) {
            await hand.moveTo(at);
            if (kind > 0) {
              await hand.down(at);
              await hand.up();
            }
          } else if (kind < 2) {
            final finger = await tester.startGesture(at);
            await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
            await finger.up();
          } else if (kind < 4) {
            await tester.dragFrom(at, Offset(random.nextDouble() * 200 - 100, random.nextDouble() * 200 - 100));
          } else {
            await tester.tapAt(at);
          }
          await pass(const [50, 100, 200, 400, 900][random.nextInt(5)]);
        }
      } finally {
        FlutterError.onError = onError;
      }
      await hand?.removePointer();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      expect(broken, isNull, reason: 'after ${done.reversed.take(5).toList().reversed.join(', ')}');
    });
  }
}
