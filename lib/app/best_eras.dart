// Best eras (architecture §14): finished eras by score, one list per
// difficulty level (DIFF-4), kept in the LeaderboardRepository as JSON.

import 'dart:math' show min;

import '../sim/sim.dart';
import 'achievements/era_epochs.dart';
import 'app_limits.dart';
import 'persistence/repositories.dart';

/// What the run summary's timeline marks (05 §5.14).
enum EraMarkerKind {
  stage('stage'),
  climate('climate'),
  rival('rival'),
  extinct('extinct');

  const EraMarkerKind(this.id);
  final String id;

  static EraMarkerKind fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// A moment on the timeline: a stage reached (ref: the stage), a world-wide
/// event (ref: the event), a rival's arrival (ref: the rival), extinction.
final class EraMarker {
  const EraMarker(this.epoch, this.kind, [this.ref]);

  factory EraMarker.fromJson(Map<String, Object?> j) =>
      EraMarker(j['epoch']! as int, EraMarkerKind.fromId(j['kind']! as String), j['ref'] as String?);

  /// 1-based.
  final int epoch;
  final EraMarkerKind kind;
  final String? ref;

  Map<String, Object?> toJson() => {'epoch': epoch, 'kind': kind.id, if (ref != null) 'ref': ref};
}

/// One finished era. [outcome] is null for a save that couldn't continue
/// (it counts as alive, §11.3); such a record has no story or timeline.
final class EraRecord {
  const EraRecord({
    required this.score,
    required this.tier,
    required this.maxStage,
    required this.epochsSurvived,
    required this.peakPopulation,
    required this.origin,
    required this.difficulty,
    required this.seed,
    required this.contentVersion,
    required this.endedAt,
    this.outcome,
    this.civilizationReached = false,
    this.endEpoch,
    this.civilizationEpoch,
    this.genes,
    this.lastLoss,
    this.markers = const [],
    this.needs = const [],
    this.recovery,
    this.hardest,
    this.fall,
  });

  /// A run that just ended, from its last snapshot and log. [knowledge] is
  /// the most the era had; it and [epochs] are null when they aren't known.
  factory EraRecord.ended(
    Snapshot s, {
    required String contentVersion,
    required DateTime endedAt,
    double? knowledge,
    EraEpochs? epochs,
  }) {
    final o = s.outcome!;
    int epochOf(int tick) => min(tick ~/ s.ticksPerEpoch + 1, s.epochsPerEra);
    var endTick = s.tick;
    int? civ;
    Cause? lastLoss;
    final markers = <EraMarker>[];
    for (final l in s.log) {
      switch (l.event) {
        case StageReached(:final stage) when stage != Stage.cells:
          markers.add(EraMarker(epochOf(l.tick), EraMarkerKind.stage, stage.id));
        case EventStarted(:final event, :final target) when target.region == null && target.route == null:
          markers.add(EraMarker(epochOf(l.tick), EraMarkerKind.climate, event.value));
        case RivalArrived(:final rival):
          markers.add(EraMarker(epochOf(l.tick), EraMarkerKind.rival, rival.value));
        case SpeciesExtinct(:final species) when species == SpeciesId.player:
          markers.add(EraMarker(epochOf(l.tick), EraMarkerKind.extinct));
        case CivilizationReached(:final tick):
          civ = epochOf(tick);
        case RegionLost(:final species, :final causes) when species == SpeciesId.player:
          final losses = [for (final c in causes) if (c.amount < 0) c]..sort((a, b) => a.amount.compareTo(b.amount));
          if (losses.isNotEmpty) lastLoss = losses.first;
        case RunEnded():
          endTick = l.tick;
        default:
          break;
      }
    }
    final extinct = o.outcome == RunOutcome.extinct;
    return EraRecord(
      score: o.score,
      tier: o.tier,
      maxStage: o.maxStage,
      epochsSurvived: o.epochsSurvived,
      peakPopulation: o.peakPopulation,
      origin: o.origin,
      difficulty: o.difficulty,
      seed: o.seed,
      contentVersion: contentVersion,
      endedAt: endedAt,
      outcome: o.outcome,
      civilizationReached: o.civilizationReached,
      endEpoch: epochOf(endTick),
      civilizationEpoch: civ,
      genes: s.genes.where((g) => g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping).length,
      lastLoss: lastLoss,
      markers: markers,
      needs: [
        for (final c in s.stageProgress.checks)
          ...switch (c.kind) {
            StageCheckKind.population => [c.having(o.peakPopulation)],
            StageCheckKind.settledRegions || StageCheckKind.trait => [c],
            StageCheckKind.knowledge => [if (knowledge != null) c.having(knowledge)],
            StageCheckKind.cohesion => const <StageCheck>[],
          },
      ],
      recovery: epochs?.recovery,
      // How it died out matters more than an old blow it got over.
      hardest: (extinct ? epochs?.hardestOfFall : null) ?? epochs?.hardest,
      fall: extinct ? epochs?.fall : null,
    );
  }

  /// A save that can't continue, scored as it stood.
  factory EraRecord.saved(SavedRunScore s, {required DateTime endedAt}) => EraRecord(
        score: s.score,
        tier: s.tier,
        maxStage: s.maxStage,
        epochsSurvived: s.epochsSurvived,
        peakPopulation: s.peakPopulation,
        origin: OriginId(s.origin),
        difficulty: s.difficulty,
        seed: s.seed,
        contentVersion: s.contentVersion,
        endedAt: endedAt,
      );

  factory EraRecord.fromJson(Map<String, Object?> j) => EraRecord(
        score: j['score']! as int,
        tier: Tier.fromId(j['tier']! as String),
        maxStage: Stage.fromId(j['maxStage']! as String),
        epochsSurvived: j['epochsSurvived']! as int,
        peakPopulation: (j['peakPopulation']! as num).toDouble(),
        origin: OriginId(j['origin']! as String),
        // Eras from before levels were played at Gentle's values (DIFF-5).
        difficulty: j['difficulty'] == null ? Difficulty.gentle : Difficulty.tryFromId(j['difficulty']! as String)!,
        seed: j['seed']! as int,
        contentVersion: j['contentVersion']! as String,
        endedAt: DateTime.parse(j['endedAt']! as String),
        outcome: j['outcome'] == null ? null : RunOutcome.fromId(j['outcome']! as String),
        civilizationReached: (j['civilizationReached'] as bool?) ?? false,
        endEpoch: j['endEpoch'] as int?,
        civilizationEpoch: j['civilizationEpoch'] as int?,
        genes: j['genes'] as int?,
        lastLoss: j['lastLoss'] == null ? null : Cause.fromJson((j['lastLoss']! as Map).cast<String, Object?>()),
        markers: [
          for (final m in (j['markers'] as List?) ?? const []) EraMarker.fromJson((m as Map).cast<String, Object?>()),
        ],
        needs: [for (final n in (j['needs'] as List?) ?? const []) _needFromJson((n as Map).cast<String, Object?>())],
        recovery: EpochChange.maybe(j['recovery']),
        hardest: EpochChange.maybe(j['hardest']),
        fall: EpochChange.maybe(j['fall']),
      );

  final int score;
  final Tier tier;
  final Stage maxStage;
  final int epochsSurvived;
  final double peakPopulation;
  final OriginId origin;
  final Difficulty difficulty;
  final int seed;
  final String contentVersion;
  final DateTime endedAt;
  final RunOutcome? outcome;
  final bool civilizationReached;

  /// The epoch the run ended in (1-based).
  final int? endEpoch;
  final int? civilizationEpoch;

  /// Genes owned at the end.
  final int? genes;

  /// The largest cause of the last region the species left: for an
  /// extinction, what took its last population.
  final Cause? lastLoss;
  final List<EraMarker> markers;

  /// What the stage after [maxStage] asks for, as the rules were then, and
  /// what the era had of it: the most population and knowledge it reached, and
  /// its regions and trait levels at the end. Empty in Civilization, and in
  /// eras from before it was kept.
  final List<StageCheck> needs;

  /// The epochs it recovered and lost the most in; null when none changed it
  /// enough, and in eras from before they were kept.
  final EpochChange? recovery;
  final EpochChange? hardest;

  /// Of an extinct species, the fall that ended it: from which epoch, and what
  /// took the most over all of it. Null when that isn't sure, and in eras from
  /// before it was kept.
  final EpochChange? fall;

  /// The run it is, whatever its score: seeds are drawn from 32 random bits.
  bool isSameRun(EraRecord other) => isRun(other.seed, other.origin, other.difficulty);

  bool isRun(int seed, OriginId origin, Difficulty difficulty) =>
      this.seed == seed && this.origin == origin && this.difficulty == difficulty;

  /// Whether it can enter Best eras (RANK-1): it ended on its own, or the
  /// player closed it after the epoch [minEraEpochs], as the game counts them.
  bool get counts =>
      outcome == RunOutcome.extinct ||
      outcome == RunOutcome.eraEnd ||
      // Without its last epoch, the next to those it lived through.
      (endEpoch ?? epochsSurvived + 1) > minEraEpochs;

  Map<String, Object?> toJson() => {
        'score': score,
        'tier': tier.id,
        'maxStage': maxStage.id,
        'epochsSurvived': epochsSurvived,
        'peakPopulation': peakPopulation,
        'origin': origin.value,
        'difficulty': difficulty.id,
        'seed': seed,
        'contentVersion': contentVersion,
        'endedAt': endedAt.toUtc().toIso8601String(),
        'outcome': outcome?.id,
        'civilizationReached': civilizationReached,
        if (endEpoch != null) 'endEpoch': endEpoch,
        if (civilizationEpoch != null) 'civilizationEpoch': civilizationEpoch,
        if (genes != null) 'genes': genes,
        if (lastLoss != null) 'lastLoss': lastLoss!.toJson(),
        if (markers.isNotEmpty) 'markers': [for (final m in markers) m.toJson()],
        if (needs.isNotEmpty) 'needs': [for (final n in needs) _needToJson(n)],
        if (recovery != null) 'recovery': recovery!.toJson(),
        if (hardest != null) 'hardest': hardest!.toJson(),
        if (fall != null) 'fall': fall!.toJson(),
      };
}

StageCheck _needFromJson(Map<String, Object?> j) => StageCheck(
      kind: StageCheckKind.values.byName(j['kind']! as String),
      required: (j['required']! as num).toDouble(),
      current: (j['current']! as num).toDouble(),
      trait: j['trait'] == null ? null : TraitId(j['trait']! as String),
    );

Map<String, Object?> _needToJson(StageCheck c) => {
      'kind': c.kind.name,
      'required': c.required,
      'current': c.current,
      if (c.trait != null) 'trait': c.trait!.value,
    };

final class BestEras {
  BestEras(this._repository, {this.onEraEnded});

  final LeaderboardRepository _repository;

  /// Called whenever this learns that an era has ended: every one comes to
  /// [record], also those that don't count, and the stored ones to [loadAll].
  final void Function()? onEraEnded;

  /// Every level's eras, best first.
  Future<List<EraRecord>> loadAll() async {
    final (:read, :unread) = await _all();
    if (read.isNotEmpty || unread.isNotEmpty) onEraEnded?.call();
    return read;
  }

  /// The eras played at [level], best first.
  Future<List<EraRecord>> load(Difficulty level) async => [for (final e in (await _all()).read) if (e.difficulty == level) e];

  /// Every level's, best first, and apart the entries this version can't
  /// read: never shown, never lost.
  Future<({List<EraRecord> read, List<Map<String, Object?>> unread})> _all() async {
    final out = <EraRecord>[];
    final unread = <Map<String, Object?>>[];
    for (final j in await _repository.load()) {
      try {
        out.add(EraRecord.fromJson(j));
      } on Object {
        unread.add(j);
      }
    }
    out.sort(_byScore);
    return (read: out, unread: unread);
  }

  /// Adds [era] and keeps the best [leaderboardSize] of its level. Returns its
  /// rank among them (1 is best), or null when it didn't make the list
  /// or doesn't count. The same run recorded before gives way: the app was
  /// killed before its save was cleared, and the player ended it again.
  Future<int?> record(EraRecord era) async {
    onEraEnded?.call();
    if (!era.counts) return null;
    final (:read, :unread) = await _all();
    final all = read.where((e) => !e.isSameRun(era)).toList();
    final kept = ([for (final e in all) if (e.difficulty == era.difficulty) e, era]..sort(_byScore)).take(leaderboardSize).toList();
    await _repository.store([
      for (final e in all) if (e.difficulty != era.difficulty) e.toJson(),
      for (final e in kept) e.toJson(),
      ...unread,
    ]);
    final i = kept.indexOf(era);
    return i < 0 ? null : i + 1;
  }

  /// Higher score first; on a tie, the earlier era keeps its place.
  static int _byScore(EraRecord a, EraRecord b) {
    final s = b.score.compareTo(a.score);
    return s != 0 ? s : a.endedAt.compareTo(b.endedAt);
  }
}
