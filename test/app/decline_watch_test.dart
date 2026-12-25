import 'package:evolution_inc/app/decline_watch.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';
import 'achievements/era_harness.dart';

/// An era of 100 people whose epochs change as each test says.
final class _Watched {
  _Watched() {
    watch.eraBegan();
    _start();
  }

  final _era = StagedEra();
  final watch = DeclineWatch();
  int _epoch = 0;
  double _people = 100;

  void _tick(int inEpoch, List<Cause> causes, [List<SimEvent> events = const []]) {
    _era.state.tick = _epoch * testContent.balance.ticksPerEpoch + inEpoch;
    _era.liveIn(['brimming_basin'], each: _people);
    _era.player.populations.single.last = TickResult(
      sizeLastTick: _people,
      fed: 1,
      rate: 0,
      gathered: 0,
      foragingLoss: 0,
      privateFood: 0,
      preyFood: 0,
      takenByOthers: 0,
      causes: causes,
    );
    _era.see();
    watch.observe(StepResult(_era.sim.snapshot, events));
  }

  void _start() => _tick(1, const [], [EpochStarted(_epoch)]);

  /// The epoch in play leaves [people], those lost to [kind]; what the watch
  /// says as the next one starts.
  Decline? to(double people, [CauseKind kind = CauseKind.hunger]) {
    final change = people - _people;
    _people = people;
    _tick(2, [if (change != 0) Cause(change < 0 ? kind : CauseKind.births, change)]);
    _epoch++;
    _start();
    return watch.current;
  }

  /// In the middle of the epoch in play.
  void now(double people) {
    _people = people;
    _tick(2, const []);
  }

  /// As after a save and Continue, in the middle of an epoch.
  void resume() => watch.eraResumed(_era.sim.snapshot);
}

void main() {
  test('a quarter gone in an epoch, or two fifths in three, is a collapse; a dip is not', () {
    final sudden = _Watched()..to(100)..to(100);
    expect(sudden.to(76), isNull);
    final fall = sudden.to(50, CauseKind.cold)!;
    expect((fall.lost, fall.cause, fall.news), (26, const Cause(CauseKind.cold, -26), true));

    final slow = _Watched()..to(100)..to(100);
    expect(slow.to(82), isNull);
    expect(slow.to(70), isNull);
    expect(slow.to(58)?.lost, 12);
    expect(slow.to(59), isNull, reason: 'fewer than three epochs before, but growing again');
  });

  test('it is over once the species grows again, without waiting for the next epoch', () {
    final w = _Watched()..to(100)..to(100)..to(50);
    w.now(49);
    expect(w.watch.current, isNotNull);
    w.now(51);
    expect(w.watch.current, isNull);
    w.now(48);
    expect(w.watch.current, isNull, reason: 'judged again with the next epoch');
  });

  test('never in the first two epochs, nor of an epoch not seen whole', () {
    final early = _Watched();
    expect(early.to(50), isNull);
    expect(early.to(25)?.cause?.kind, CauseKind.hunger, reason: 'the third epoch starts');

    final continued = _Watched()..to(100)..to(100)..to(60);
    continued.resume();
    expect(continued.watch.current, isNull);
    expect(continued.to(40), isNull);
    expect(continued.to(20)?.lost, 20);
  });

  test('it is news every third epoch at most, or at once for another cause', () {
    final w = _Watched()..to(1000)..to(1000);
    bool news(double people, [CauseKind kind = CauseKind.hunger]) => w.to(people, kind)!.news;
    expect(news(700), isTrue);
    expect(news(500), isFalse);
    expect(news(350, CauseKind.heat), isTrue);
    expect(news(250, CauseKind.transit), isFalse, reason: 'no sure cause is not another one');
    expect(news(180, CauseKind.heat), isFalse);
    expect(news(130, CauseKind.heat), isTrue, reason: 'three epochs on');
  });
}
