import 'dart:convert';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/era_tally.dart';
import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/test_app.dart';
import 'era_harness.dart';

final class FailingClock implements Clock {
  bool failing = false;

  @override
  DateTime now() => failing ? throw StateError('no time') : DateTime.utc(2026);
}

/// How each achievement is earned. With [short], the same but for one thing.
typedef Recipe = StagedEra Function({required bool short});

void main() {
  const civilization = StageReached(Stage.civilization);
  final regions = [for (final r in testContent.regions) r.id.value];
  final genes = [for (final g in testContent.genes) g.id.value];
  final at = DateTime.utc(2026);

  StagedEra era(void Function(StagedEra e) play, {String origin = 'water', Difficulty difficulty = Difficulty.gentle, Notebook? book}) {
    final e = StagedEra(origin: origin, difficulty: difficulty, book: book);
    play(e);
    return e;
  }

  final recipes = <String, Recipe>{
    'complex_life': ({required short}) => era((e) => e.see([if (!short) const StageReached(Stage.complexLife)])),
    'after_the_winter': ({required short}) => era((e) => e.see([short ? started('long_winter') : ended('long_winter')])),
    // Tempered Hide grows from two genes.
    'grown_together': ({required short}) =>
        era((e) => (e..own(['ember_skin', 'frost_lattice', if (!short) 'tempered_hide'])).see()),
    'first_society': ({required short}) => era((e) => e.see([StageReached(short ? Stage.complexLife : Stage.society)])),
    'whole_era': ({required short}) => era((e) => e.end(short ? RunOutcome.endedByPlayer : RunOutcome.eraEnd)),
    'lighter_again': ({required short}) => era((e) {
      final moments = [developed('frost_lattice'), ended('long_winter'), dropped('frost_lattice')];
      // Short: dropped before the winter was over.
      for (final m in short ? [moments[0], moments[2], moments[1]] : moments) {
        e.see([m]);
      }
    }),
    'first_civilization': ({required short}) => era((e) => e.see([if (!short) civilization])),
    'carried_by_wind': ({required short}) =>
        era(origin: 'air', (e) => (e..liveIn(regions.take(6))).see([if (short) started('long_winter')])),
    'embers_in_the_snow': ({required short}) => era(
      origin: 'fire',
      (e) => (e..liveIn(['cinder_terraces', if (!short) 'furnace_spires'])).see([ended('long_winter')]),
    ),
    'set_in_stone': ({required short}) => era(
      origin: 'earth', // Strength 1 of its own
      (e) => (e..own(['stone_sinew', if (!short) 'basalt_bulk'])).see([civilization]),
    ),
    'two_seasons': ({required short}) => era((e) {
      for (final m in [
        developed('frost_lattice'),
        ended('long_winter'),
        dropped('frost_lattice'),
        developed('ember_skin'),
        ended('warm_pulse'),
        if (!short) dropped('ember_skin'),
      ]) {
        e.see([m]);
      }
    }),
    'four_beginnings': ({required short}) {
      final book = Notebook()
        ..reach(const OriginId('air'), Difficulty.gentle, Stage.society, at)
        ..reach(const OriginId('fire'), Difficulty.harsh, Stage.civilization, at)
        ..reach(const OriginId('earth'), Difficulty.normal, short ? Stage.complexLife : Stage.society, at);
      return era(book: book, (e) => e.see([const StageReached(Stage.society)]));
    },
    'every_region': ({required short}) => era((e) => (e..liveIn(regions.skip(short ? 1 : 0))).see()),
    'white_night': ({required short}) =>
        era((e) => (e..liveIn([short ? 'brimming_basin' : 'pale_crown'])).see([ended('long_winter')])),
    'still_here': ({required short}) =>
        era((e) => e.see([SpeciesExtinct(short ? SpeciesId.player : SpeciesId(testContent.rivals.first.id.value))])),
    'back_from_little': ({required short}) => era((e) {
      e.state.stage = Stage.complexLife;
      for (final size in [100.0, short ? 51.0 : 50.0, 101.0]) {
        (e..liveIn(['brimming_basin'], each: size)).see();
      }
    }),
    'quiet_corner': ({required short}) => era((e) => (e..liveIn(regions.take(short ? 3 : 2))).see([civilization])),
    'far_voices': ({required short}) => era((e) => (e..liveIn(regions.take(short ? 4 : 5))).see([civilization])),
    'few_and_enough': ({required short}) => era((e) => (e..own(genes.take(short ? 12 : 11))).see([civilization])),
    'before_the_heat': ({required short}) => era((e) => e.see([if (short) started('warm_pulse'), civilization])),
    'full_notebook': ({required short}) {
      final book = Notebook();
      for (final g in genes.skip(short ? 2 : 1)) {
        book.develop(GeneId(g), at, null);
      }
      return era(book: book, (e) => e.see([developed(genes.first)]));
    },
    'stubborn_life': ({required short}) =>
        era(difficulty: Difficulty.harsh, (e) => (e..liveIn(regions.take(short ? 2 : 3))).end(RunOutcome.eraEnd)),
    'in_spite_of_it_all': ({required short}) =>
        era(difficulty: short ? Difficulty.normal : Difficulty.harsh, (e) => e.see([civilization])),
    'twice_over': ({required short}) {
      final book = Notebook()
        ..reach(const OriginId('air'), short ? Difficulty.normal : Difficulty.harsh, Stage.civilization, at);
      return era(book: book, difficulty: Difficulty.harsh, (e) => e.see([civilization]));
    },
  };

  test('every achievement has a recipe', () {
    expect(recipes.keys, [for (final a in testAchievements.all) a.id]);
  });
  for (final MapEntry(key: id, value: recipe) in recipes.entries) {
    test('$id is earned, and not when one thing is missing', () {
      expect(recipe(short: false).earned, contains(id));
      expect(recipe(short: true).earned, isNot(contains(id)));
    });
  }

  group('conditions:', () {
    /// An era watched for one achievement only, that asks for [conditions].
    StagedEra asking(List<Map<String, Object?>> conditions, {ContentCatalog? content}) => StagedEra(
      content: content,
      achievements: AchievementList.parse(
        jsonEncode({
          'schemaVersion': 1,
          'achievements': [
            {
              'id': 'it',
              'tier': 'first',
              'hidden': false,
              'at': {'moment': 'any'},
              'all': conditions,
              'name': {'en': 'It', 'es': 'Eso'},
              'description': {'en': 'It.', 'es': 'Eso.'},
            },
          ],
        }),
      ),
    );

    test('a dropping gene still counts, a developing one does not', () {
      final e = asking([
        {'kind': 'genes', 'combinations': 1},
      ]);
      e.player.progress.add(GeneProgress.develop(const GeneId('tempered_hide'), 5, ProgressSource.bought));
      e.see();
      expect(e.earned, isEmpty);
      e.own(['tempered_hide']);
      e.player.progress
        ..clear()
        ..add(GeneProgress.drop(const GeneId('tempered_hide'), 5));
      e.see();
      expect(e.earned, {'it'});
    });

    test('an unsettled population is not living there', () {
      final e = asking([
        {'kind': 'regions', 'min': 2},
      ])..liveIn(['brimming_basin', 'pale_crown']);
      e.player.populations.last.settled = false;
      e.see();
      expect(e.earned, isEmpty);
    });

    test('an instant event starts, then ends, in one observation', () {
      List<Map<String, Object?>> steps(List<String> what) => [
        {
          'kind': 'history',
          'steps': [
            for (final w in what) {'what': w},
          ],
        },
      ];
      final both = [started('meteor'), ended('meteor')];
      expect((asking(steps(['event_started', 'event_ended']))..see(both)).earned, {'it'});
      expect((asking(steps(['event_ended', 'event_started']))..see(both)).earned, isEmpty);
    });

    test('a comeback needs a peak passed, and a fall since Complex life', () {
      final condition = [
        {'kind': 'comeback', 'share': 0.5},
      ];
      Set<String> after(Stage stage, List<double> sizes) {
        final e = asking(condition)..state.stage = stage;
        for (final size in sizes) {
          (e..liveIn(['brimming_basin'], each: size)).see();
        }
        return e.earned;
      }

      expect(after(Stage.complexLife, [100, 50, 100]), isEmpty, reason: 'at the peak, not above it');
      expect(after(Stage.cells, [100, 50, 101]), isEmpty, reason: 'before Complex life');
      expect(after(Stage.complexLife, [100, 40, 120, 90, 130]), {'it'});
      expect(after(Stage.complexLife, [100, 60, 120, 60, 119]), isEmpty);
    });
  });

  test('nothing is earned on the tick the species dies, though a rival dies with it', () {
    final e = StagedEra()
      ..end(RunOutcome.extinct, [
        SpeciesExtinct(SpeciesId(testContent.rivals.first.id.value)),
        const SpeciesExtinct(SpeciesId.player),
        const StageReached(Stage.complexLife),
      ]);
    expect(e.earned, isEmpty);
  });

  test('what an era earns is dated, and told while it goes on; its end tells only the summary', () async {
    final e = StagedEra();
    final told = <List<String>>[];
    e.observer.earned.listen((l) => told.add([for (final a in l) a.id]));
    final perEpoch = testContent.balance.ticksPerEpoch;
    e.state.tick = perEpoch * 4;
    e.see([const StageReached(Stage.society), ended('long_winter')]);
    e.see([const StageReached(Stage.society)]);
    e.end(RunOutcome.eraEnd);
    await pumpEventQueue();
    expect(told, [
      ['after_the_winter', 'first_society'],
    ]);
    final got = e.book.achievement('first_society')!;
    // The step that brought tick 4 × perEpoch was the fourth epoch's last.
    expect((got.epoch, got.origin, got.difficulty, got.run), (4, const OriginId('water'), Difficulty.gentle, e.observer.tally!.startedAt));
    final news = e.observer.notebook.closeEra(e.observer.tally!.startedAt);
    expect([for (final a in news.achievements) a.id], ['whole_era', 'first_society', 'after_the_winter']);
    expect(news.newEntries, 1, reason: 'the origin');
  });

  test('an error stops the watching for this era, not the game; the next era is watched again', () {
    final clock = FailingClock();
    final e = StagedEra(clock: clock);
    clock.failing = true;
    expect(() => e.see([civilization]), returnsNormally);
    clock.failing = false;
    e.see([civilization]);
    expect(e.earned, isEmpty);
    expect(e.observer.tally, isNull, reason: 'the save goes without one');
    e.observer.eraBegan(const OriginId('water'));
    e.see([civilization]);
    expect(e.earned, contains('first_civilization'));
  });

  group('a save without a tally', () {
    test('is rebuilt from its log, and says what it cannot know', () {
      final e = StagedEra();
      e.state.log.addAll([
        LogEntry(5, developed('frost_lattice')),
        LogEntry(9, started('long_winter')),
        LogEntry(12, const RivalArrived(RivalId('pale_drifters'), RegionId('pale_crown'))),
      ]);
      e
        ..liveIn(['brimming_basin'], each: 80)
        ..see();
      final snapshot = e.sim.snapshot;
      final tally = EraTally.rebuilt(snapshot, testContent, startedAt: at);
      expect((tally.complete, tally.rebuilt, tally.peak, tally.low), (true, true, 80, null));
      expect([for (final m in tally.moments) (m.what, m.ref)], [
        (HappeningKind.traitDeveloped, 'cold_resistance'),
        (HappeningKind.eventStarted, 'long_winter'),
        (HappeningKind.rivalArrived, 'pale_drifters'),
      ]);

      final other = StagedEra();
      other.observer.eraResumed(snapshot, const OriginId('water'), null);
      expect(other.book.gene(const GeneId('frost_lattice'))!.developed, isNotNull);
      expect(other.book.event(const EventId('long_winter')), isNotNull);
      expect(other.book.gene(const GeneId('spark_nodes')), isNotNull, reason: 'the snapshot shows root genes');
      expect(other.earned, isEmpty);
    });

    test('from a full log grants nothing that asks for what did not happen, nor a comeback', () {
      final e = StagedEra(origin: 'air')..state.stage = Stage.complexLife;
      e.state.log.addAll([for (var i = 0; i < logSize; i++) LogEntry(i, dropped('frost_lattice'))]);
      e.liveIn(['brimming_basin'], each: 100);
      final resumed = StagedEra(origin: 'air')..state.stage = Stage.complexLife;
      resumed.observer.eraResumed(e.sim.submit(const CollectPickup(-1)).snapshot, const OriginId('air'), null);
      expect(resumed.observer.tally!.complete, isFalse);
      resumed
        ..liveIn(regions.take(6), each: 5)
        ..see()
        ..liveIn(regions.take(6), each: 50)
        ..see([civilization]);
      expect(resumed.earned, contains('first_civilization'));
      expect(resumed.earned.intersection({'carried_by_wind', 'before_the_heat', 'back_from_little'}), isEmpty);
    });
  });
}
