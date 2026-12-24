import 'dart:convert';

import 'package:evolution_inc/app/achievements/era_epochs.dart';
import 'package:evolution_inc/app/achievements/era_tally.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/test_app.dart';
import 'era_harness.dart';

void main() {
  final perEpoch = testContent.balance.ticksPerEpoch;
  const settled = RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true);

  /// The last tick of [epoch], which left [people] after [causes].
  void live(StagedEra e, int epoch, double people, [List<Cause> causes = const [], List<SimEvent> events = const []]) {
    e.state.tick = epoch * perEpoch;
    e.liveIn(['brimming_basin'], each: people);
    e.player.populations.single.last = TickResult(
      sizeLastTick: people,
      fed: 1,
      rate: 0,
      gathered: 0,
      foragingLoss: 0,
      privateFood: 0,
      preyFood: 0,
      takenByOthers: 0,
      causes: causes,
    );
    e.see(events);
  }

  EraEpochs epochsOf(StagedEra e) =>
      EraTally.fromJson((jsonDecode(jsonEncode(e.observer.tally!.toJson())) as Map).cast<String, Object?>()).epochs!;
  (int, double, int, Cause?)? told(EpochChange? c) =>
      c == null ? null : (c.epoch, double.parse(c.change.toStringAsFixed(3)), c.regions, c.cause);

  test('an era is told by the epoch it grew the most in and the one it lost the most in, never the first', () {
    final e = StagedEra();
    live(e, 1, 100, const [], [settled]);
    expect((epochsOf(e).best, epochsOf(e).hardest), (null, null), reason: 'everything grows at first');
    live(e, 2, 109);
    live(e, 3, 100);
    expect((epochsOf(e).best, epochsOf(e).hardest), (null, null), reason: 'under 10%');
    live(e, 4, 150, const [Cause(CauseKind.births, 50)], [settled, settled]);
    live(e, 5, 90, const [Cause(CauseKind.births, 10), Cause(CauseKind.hunger, -20), Cause(CauseKind.cold, -50)]);
    live(e, 6, 108);
    live(e, 7, 80, const [Cause(CauseKind.hunger, -28)]);
    final epochs = epochsOf(e);
    expect(told(epochs.best), (4, 0.5, 2, null));
    expect(told(epochs.hardest), (5, -0.4, 0, const Cause(CauseKind.cold, -50)));

    // As the record keeps it, and an older one without it.
    final record = EraRecord.ended(
      (e..end(RunOutcome.endedByPlayer)).sim.snapshot,
      contentVersion: '1.0.0',
      endedAt: DateTime.utc(2026),
      epochs: e.observer.tally!.epochs,
    );
    final stored = EraRecord.fromJson((jsonDecode(jsonEncode(record.toJson())) as Map).cast<String, Object?>());
    expect((told(stored.best), told(stored.hardest)), (told(epochs.best), told(epochs.hardest)));
    final older = EraRecord.fromJson(record.toJson()..remove('best')..remove('hardest'));
    expect((older.best, older.hardest), (null, null));
  });

  test('a loss names its cause only when it is sure', () {
    Cause? causeOf(double left, List<Cause> causes, [List<SimEvent> events = const []]) {
      final e = StagedEra();
      live(e, 1, 100);
      live(e, 2, left, causes, events);
      final hardest = epochsOf(e).hardest!;
      expect(hardest.change, closeTo(left / 100 - 1, 1e-9));
      return hardest.cause;
    }

    const hunger = Cause(CauseKind.hunger, -30);
    expect(causeOf(60, const [hunger, Cause(CauseKind.event, -10, 'blight')]), hunger);
    const hail = Cause(CauseKind.event, -20, 'burning_hail');
    expect(causeOf(70, const [Cause(CauseKind.hunger, -10), hail]), hail);
    expect(causeOf(45, const [hunger, Cause(CauseKind.births, 10), Cause(CauseKind.natural, -35)]), hunger, reason: 'old age is made up for first');
    expect(causeOf(25, const [hunger, Cause(CauseKind.births, 5), Cause(CauseKind.natural, -50)]), isNull, reason: 'fewer were born than grew old');
    expect(causeOf(55, const [hunger, Cause(CauseKind.migrationOut, -90, 'a'), Cause(CauseKind.migrationIn, 90, 'b'), Cause(CauseKind.transit, -15)]), hunger, reason: 'moving is no loss');
    expect(causeOf(30, const [hunger, Cause(CauseKind.transit, -40)]), isNull);
    expect(causeOf(30, const [hunger]), isNull, reason: '40 went unseen');
    expect(
      causeOf(50, const [hunger], const [
        RegionLost(RegionId('glare_flats'), SpeciesId.player, [hunger, Cause(CauseKind.dwindled, -20)]),
      ]),
      hunger,
      reason: 'the last few of a land are seen as it is lost',
    );
  });

  test('an era continued without its tally tells nothing of what it did not see', () {
    final e = StagedEra();
    live(e, 1, 100);
    live(e, 2, 200);
    e.observer.eraResumed(e.sim.snapshot, const OriginId('water'), null);
    live(e, 3, 100);
    expect(e.observer.tally!.epochs, isNull);
    final before = StagedEra().observer.tally!.toJson()..remove('epochs');
    expect(EraTally.fromJson(before).epochs, isNull, reason: 'a save from before it was kept');
  });
}
