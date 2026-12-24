import 'dart:convert';
import 'dart:io';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/achievements/notebook_store.dart';
import 'package:evolution_inc/app/achievements/notebook_view.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/test_app.dart';

final class FailingNotebooks implements NotebookRepository {
  final MemoryNotebookRepository files = MemoryNotebookRepository();
  bool full = false;

  @override
  Future<Notebook> load() => files.load();

  @override
  Future<void> store(Notebook book) =>
      full ? Future.error(const FileSystemException('no space left')) : files.store(book);
}

void main() {
  final at = DateTime.utc(2026, 12, 24);
  final water = testContent.originById[const OriginId('water')]!.id;

  EraRecord era(String origin, Stage stage, {Difficulty difficulty = Difficulty.gentle, RunOutcome? outcome, List<EraMarker> markers = const []}) =>
      EraRecord(
        score: 100,
        tier: Tier.survivor,
        maxStage: stage,
        epochsSurvived: 10,
        peakPopulation: 100,
        origin: OriginId(origin),
        difficulty: difficulty,
        seed: 1,
        contentVersion: '1.0.0',
        endedAt: DateTime.utc(2026),
        outcome: outcome,
        markers: markers,
      );

  group('from Best eras', () {
    Set<String> granted(List<EraRecord> eras) {
      final store = testNotebook(clock: FixedClock(at))..fillFromRecords(eras);
      return {for (final a in store.book.achievements) a.key};
    }

    test('the records grant the eight achievements they prove, and only them', () {
      final harsh = [
        for (final o in testContent.origins)
          era(o.id.value, Stage.civilization, difficulty: Difficulty.harsh, outcome: RunOutcome.eraEnd),
      ];
      expect(granted(harsh), {
        'complex_life', 'first_society', 'first_civilization', 'whole_era', //
        'stubborn_life', 'in_spite_of_it_all', 'four_beginnings', 'twice_over',
      });
      expect(granted([era('air', Stage.cells, outcome: RunOutcome.extinct)]), isEmpty);
      expect(granted([era('air', Stage.society)]), {'complex_life', 'first_society'});
    });

    test('a record from before levels grants no Harsh one', () {
      final old = era('air', Stage.civilization, difficulty: Difficulty.harsh, outcome: RunOutcome.eraEnd).toJson()
        ..remove('difficulty');
      expect(granted([EraRecord.fromJson(old)]), {'complex_life', 'first_society', 'first_civilization', 'whole_era'});
    });

    test('origins, rivals and world-wide events are filled; a second time changes nothing', () async {
      final files = MemoryNotebookRepository();
      final store = testNotebook(clock: FixedClock(at), repository: files);
      final eras = [
        era('water', Stage.society, markers: const [
          EraMarker(4, EraMarkerKind.stage, 'complex_life'),
          EraMarker(5, EraMarkerKind.climate, 'long_winter'),
          EraMarker(6, EraMarkerKind.rival, 'pale_drifters'),
        ]),
      ];
      store.fillFromRecords(eras);
      await store.flush();
      expect(store.book.origin(water)[Difficulty.gentle]!.stage, Stage.society);
      expect(store.book.event(const EventId('long_winter'))!.origin, water);
      expect(store.book.rival(const RivalId('pale_drifters')), isNotNull);
      expect(store.book.achievement('complex_life')!.fromRecords, isTrue);
      expect(store.hasNew, isTrue);
      final first = jsonEncode(files.saved);
      final writes = files.writes;
      store.fillFromRecords(eras);
      await store.flush();
      expect(jsonEncode(files.saved), first);
      expect(files.writes, writes);
    });
  });

  group('the file', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('evo-notebook'));
    tearDown(() => dir.deleteSync(recursive: true));
    File file(String name) => File('${dir.path}/$name.json');
    Notebook written() => Notebook()
      ..earn('complex_life', EarnedAchievement(at: at, run: at, origin: water, difficulty: Difficulty.normal, epoch: 5))
      ..see(const GeneId('heat_vents'), at)
      ..develop(const GeneId('ember_skin'), at, water)
      ..reach(water, Difficulty.normal, Stage.society, at)
      ..meetRival(const RivalId('pale_drifters'), at, water)
      ..meetEvent(const EventId('long_winter'), at, water)
      ..openedAt = at
      ..lastNudge = 'every_region';

    test('comes back as it was written, unknown and broken entries included', () async {
      final repository = FileNotebookRepository(dir);
      await repository.store(written());
      final json = jsonDecode(file('notebook').readAsStringSync()) as Map<String, dynamic>;
      expect(json, jsonDecode(jsonEncode(written().toJson())));

      (json['genes'] as Map)['from_the_future'] = {'seen': '2026-12-24T00:00:00.000Z'};
      (json['genes'] as Map)['stone_sinew'] = {'seen': 'yesterday'};
      (json['origins'] as Map)['air'] = {
        'brutal': {'stage': 'society', 'at': '2026-12-24T00:00:00.000Z'},
        'harsh': {'stage': 'society', 'at': '2026-12-24T00:00:00.000Z'},
        'normal': {'stage': 'nonsense'},
      };
      file('notebook').writeAsStringSync(jsonEncode(json));
      final book = await repository.load();
      expect(book.recovered, isFalse);
      expect(book.gene(const GeneId('stone_sinew')), isNull);
      expect(book.gene(const GeneId('ember_skin'))!.developed, at);
      expect(book.origin(const OriginId('air')).keys, [Difficulty.harsh], reason: 'the levels it can read');
      expect(book.toJson(), json);
      final count = NotebookView.of(book, testAchievements, testContent).geneCount;
      expect(count, (written: 1, total: testContent.genes.length));
    });

    for (final (what, text) in [('broken JSON', '{"schemaVersion": 1, "ach'), ('a newer schema', '{"schemaVersion": 2}'), ('another shape', '[]')]) {
      test('$what is put aside, and the backup read', () async {
        final repository = FileNotebookRepository(dir);
        await repository.store(written());
        await repository.store(written()..earn('first_society', EarnedAchievement(at: at)));
        file('notebook').writeAsStringSync(text);
        final book = await repository.load();
        expect(book.recovered, isTrue);
        expect(book.isEarned('complex_life'), isTrue);
        expect(book.isEarned('first_society'), isFalse);
        expect(file('notebook.unreadable').readAsStringSync(), text);
        // Told once, also across starts.
        await repository.store(book);
        expect((await repository.load()).recovered, isTrue);
      });
    }

    test('with no good backup it starts empty, keeps both files, and Best eras gives back what it can', () async {
      file('notebook').writeAsStringSync('?');
      file('notebook.bak').writeAsStringSync('??');
      final store = await NotebookStore.open(
        achievements: testAchievements,
        content: testContent,
        clock: FixedClock(at),
        repository: FileNotebookRepository(dir),
      );
      store.fillFromRecords([era('water', Stage.complexLife)]);
      await store.flush();
      expect(file('notebook.unreadable').readAsStringSync(), '?');
      expect(file('notebook.unreadable.2').readAsStringSync(), '??');
      final view = store.openNotebook();
      expect(view.recovered, isTrue);
      expect(view.achievementCount.written, 1);
      expect(store.openNotebook().recovered, isFalse);
      await store.flush();
    });

    test('a failed write is tried again with the next change', () async {
      final files = FailingNotebooks()..full = true;
      final store = testNotebook(clock: FixedClock(at), repository: files);
      store.fillFromRecords([era('water', Stage.complexLife)]);
      await store.flush();
      expect(files.files.saved, isNull);
      files.full = false;
      store.openNotebook();
      await store.flush();
      expect((files.files.saved!['achievements']! as Map).keys, ['complex_life']);
    });
  });

  group('the pages', () {
    NotebookView view(Notebook book) => NotebookView.of(book, testAchievements, testContent);
    Map<String, GeneNoteView> known(NotebookView v) => {
      for (final t in v.trees)
        for (final g in t.genes)
          if (g.gene != null) g.gene!.id.value: g,
    };
    List<GeneNoteView> unknown(NotebookView v) => [
      for (final t in v.trees)
        for (final g in t.genes)
          if (g.state == GeneKnowledge.unknown) g,
    ];

    test('an empty notebook shows root genes, what grows from them without its name, and hides the rest', () {
      final v = view(Notebook());
      expect(known(v).keys, unorderedEquals([for (final g in testContent.genes) if (g.requires.isEmpty) g.id.value]));
      expect(known(v).values.map((g) => g.state).toSet(), {GeneKnowledge.seen});
      expect(unknown(v), everyElement(isA<GeneNoteView>().having((g) => g.gene, 'gene', isNull)));
      final expected = testContent.genes.where(
        (g) => g.requires.isNotEmpty && g.requires.any((p) => testContent.geneById[p]!.requires.isEmpty),
      );
      expect(unknown(v), hasLength(expected.length));
      expect(v.geneCount, (written: 0, total: testContent.genes.length));
      expect(v.origins.map((o) => o.reached), everyElement(isEmpty));
      expect(v.rivals.map((r) => r.def), everyElement(isNull));
      expect(v.events.map((e) => e.def), everyElement(isNull));
      expect(v.achievements.where((a) => a.def == null), hasLength(1));
      expect(v.achievementCount, (written: 0, total: 24));
    });

    test('a combination gene names only the parents seen', () {
      // Common Larder grows from Thrift Cells and Kin Bonds.
      List<GeneNoteView> larder(Notebook book) =>
          unknown(view(book)).where((g) => g.seenParents.any((p) => p.id == const GeneId('kin_bonds')) && g.hasUnseenParent).toList();
      final book = Notebook()..see(const GeneId('kin_bonds'), at);
      expect(larder(book).single.seenParents.map((p) => p.id.value), ['kin_bonds']);
      book.see(const GeneId('thrift_cells'), at);
      expect(larder(book), isEmpty);
      expect(unknown(view(book)).where((g) => g.seenParents.any((p) => p.id == const GeneId('thrift_cells')) && g.seenParents.length == 2), hasLength(1));
    });

    test('what came since it was last opened is new, once', () {
      final clock = FixedClock(at);
      final store = testNotebook(clock: clock);
      expect(store.hasNew, isFalse);
      store.book.develop(const GeneId('ember_skin'), at, water);
      expect(store.hasNew, isTrue);
      expect(known(store.openNotebook())['ember_skin']!.isNew, isTrue);
      expect(store.hasNew, isFalse);
      expect(known(store.openNotebook())['ember_skin']!.isNew, isFalse);
      store.book.see(const GeneId('heat_vents'), at.add(const Duration(days: 1)));
      expect(store.hasNew, isFalse, reason: 'a gene only seen is not an entry');
    });
  });

  group('the nudge', () {
    String? nudge(Notebook book) => nudgeOf(book, testAchievements, testContent)?.def.id;
    void earn(Notebook book, Iterable<AchievementDef> which) {
      for (final a in which) {
        book.earn(a.id, EarnedAchievement(at: at));
      }
    }

    test('goes round the lowest tier with any left, one per era', () {
      final store = testNotebook(clock: FixedClock(at));
      final first = [for (final a in testAchievements.all) if (a.tier == AchievementTier.first) a.id];
      expect([for (var i = 0; i <= first.length; i++) store.closeEra(null).nudge!.def.id], [...first, first.first]);
      earn(store.book, testAchievements.all.where((a) => a.id == first[1]));
      expect(store.closeEra(null).nudge!.def.id, first[2]);
    });

    test('prefers one that lacks a single entry, with its progress', () {
      final book = Notebook();
      for (final o in testContent.origins.skip(1)) {
        book.reach(o.id, Difficulty.gentle, Stage.society, at);
      }
      final n = nudgeOf(book, testAchievements, testContent)!;
      expect((n.def.id, n.progress!.have, n.progress!.need), ('four_beginnings', 3, 4));
      earn(book, [n.def]);
      expect(nudge(book), 'complex_life');
    });

    test('never names the hidden one, and stops when all are earned', () {
      final book = Notebook();
      earn(book, testAchievements.all.where((a) => !a.hidden));
      expect(nudge(book), isNull);
    });
  });
}
