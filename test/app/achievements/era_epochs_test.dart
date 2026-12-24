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
      c == null ? null : (c.epoch, c.people, c.regions, c.cause);

  test('an era is told by its best recovery and its hardest epoch, by people, never from its start', () {
    final e = StagedEra();
    live(e, 1, 100, const [], [settled]);
    live(e, 2, 95);
    live(e, 3, 400, const [], [settled]);
    live(e, 4, 380);
    expect((epochsOf(e).recovery, epochsOf(e).hardest), (null, null), reason: 'filling its first regions, and losses under 10%');
    live(e, 5, 420);
    expect(epochsOf(e).recovery?.epoch, 5, reason: 'the first that can be one');
    live(e, 6, 600);
    expect(epochsOf(e).recovery?.epoch, 5, reason: 'it had never been more: growth, not recovery');
    live(e, 7, 300, const [Cause(CauseKind.births, 20), Cause(CauseKind.hunger, -100), Cause(CauseKind.cold, -220)]);
    live(e, 8, 350, const [], [settled, settled]);
    live(e, 9, 60, const [Cause(CauseKind.hunger, -290)]); // more of what was left, but fewer people
    live(e, 10, 105); // nearly twice as many, but fewer people
    final epochs = epochsOf(e);
    expect(told(epochs.recovery), (8, 50, 2, null));
    expect(told(epochs.hardest), (7, -300, 0, const Cause(CauseKind.cold, -220)));

    // As the record keeps it, and an older one without it.
    final record = EraRecord.ended(
      (e..end(RunOutcome.endedByPlayer)).sim.snapshot,
      contentVersion: '1.0.0',
      endedAt: DateTime.utc(2026),
      epochs: e.observer.tally!.epochs,
    );
    final stored = EraRecord.fromJson((jsonDecode(jsonEncode(record.toJson())) as Map).cast<String, Object?>());
    expect((told(stored.recovery), told(stored.hardest)), (told(epochs.recovery), told(epochs.hardest)));
    final older = EraRecord.fromJson(record.toJson()..remove('recovery')..remove('hardest'));
    expect((older.recovery, older.hardest), (null, null));
  });

  test('a loss names its cause only when it is sure', () {
    Cause? causeOf(double left, List<Cause> causes, [List<SimEvent> events = const []]) {
      final e = StagedEra();
      live(e, 1, 100);
      live(e, 2, left, causes, events);
      final hardest = epochsOf(e).hardest!;
      expect(hardest.people, left - 100);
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
