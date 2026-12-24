// Achievements as data (docs/design/10-achievements.md §2, §3): when each is
// checked and what must hold then. The numbers and texts live in
// assets/data/achievements.json; its checks are in achievement_validator.dart.
// No rule of the simulation reads any of it, so it stays out of the content
// hash.

import 'dart:convert';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/services.dart' show AssetBundle;

import '../../sim/sim.dart';

const String achievementsFileName = 'achievements.json';

/// The achievements from [bundle], which keeps what it parsed.
Future<AchievementList> loadAchievements(AssetBundle bundle) => bundle.loadStructuredData(
  'assets/data/$achievementsFileName',
  (text) => SynchronousFuture(AchievementList.parse(text)),
);

/// Every achievement, in content order: the order on screen and of the nudge.
final class AchievementList {
  const AchievementList({required this.schemaVersion, required this.all});

  factory AchievementList.parse(String text) {
    final JsonReader j;
    try {
      j = JsonReader(jsonDecode(text), achievementsFileName);
    } on FormatException catch (e) {
      throw ContentFormatException(achievementsFileName, e.message);
    }
    j.allowOnly(const {r'$schema', 'schemaVersion', 'achievements'});
    return AchievementList(
      schemaVersion: j['schemaVersion'].asInt(),
      all: List.unmodifiable([for (final a in j['achievements'].items) AchievementDef.fromJson(a)]),
    );
  }

  final int schemaVersion;
  final List<AchievementDef> all;
}

/// The curve: a first era can earn the `first` ones.
enum AchievementTier { first, middle, hard }

final class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.tier,
    required this.hidden,
    required this.at,
    required this.era,
    required this.conditions,
    required this.name,
    required this.description,
  });

  factory AchievementDef.fromJson(JsonReader j) {
    j.allowOnly(const {'id', 'tier', 'hidden', 'at', 'era', 'all', 'name', 'description'});
    return AchievementDef(
      id: j['id'].asString,
      tier: _oneOf(j['tier'], AchievementTier.values, (t) => t.name),
      hidden: j['hidden'].asBool,
      at: Moment.fromJson(j['at']),
      era: EraFilter.fromJson(j.optional('era')),
      conditions: [for (final c in j['all'].items) Condition.fromJson(c)],
      name: LocalizedText.fromJson(j['name']),
      description: LocalizedText.fromJson(j['description']),
    );
  }

  /// Never renamed or reused once released: notebooks refer to it.
  final String id;
  final AchievementTier tier;

  /// Shown only as «?» until it is earned, and never the nudge.
  final bool hidden;
  final Moment at;
  final EraFilter era;

  /// All must hold at that moment; none: the moment is enough.
  final List<Condition> conditions;
  final LocalizedText name;
  final LocalizedText description;

  /// The condition over the notebook, which stands alone (A-06).
  NotebookCondition? get notebook => conditions.whereType<NotebookCondition>().firstOrNull;
}

/// When an achievement is checked.
sealed class Moment {
  const Moment();

  factory Moment.fromJson(JsonReader j) {
    final kind = j['moment'].asString;
    j.allowOnly({
      'moment',
      ...switch (kind) {
        'stage_reached' => const {'stage'},
        'event_ended' => const {'event'},
        _ => const {},
      },
    });
    return switch (kind) {
      'any' => const AnyMoment(),
      'stage_reached' => StageMoment(_stage(j['stage'])),
      'event_ended' => EventEndedMoment(EventId(j['event'].asString)),
      'era_end' => const EraEndMoment(),
      _ => j['moment'].fail('unknown moment "$kind"'),
    };
  }

  /// Whether one observation's [events] hold this moment.
  bool isIn(List<SimEvent> events);
}

/// After every tick and every command.
final class AnyMoment extends Moment {
  const AnyMoment();

  @override
  bool isIn(List<SimEvent> events) => true;
}

final class StageMoment extends Moment {
  const StageMoment(this.stage);

  final Stage stage;

  @override
  bool isIn(List<SimEvent> events) => events.any((e) => e is StageReached && e.stage == stage);
}

final class EventEndedMoment extends Moment {
  const EventEndedMoment(this.event);

  final EventId event;

  @override
  bool isIn(List<SimEvent> events) => events.any((e) => e is EventEnded && e.event == event);
}

/// The era ran its full length with the species alive.
final class EraEndMoment extends Moment {
  const EraEndMoment();

  @override
  bool isIn(List<SimEvent> events) => events.any((e) => e is RunEnded && e.outcome == RunOutcome.eraEnd);
}

/// Which eras count; null means any.
final class EraFilter {
  const EraFilter({this.origin, this.minDifficulty});

  factory EraFilter.fromJson(JsonReader? j) {
    if (j == null) return const EraFilter();
    j.allowOnly(const {'origin', 'minDifficulty'});
    final origin = j.optional('origin');
    return EraFilter(
      origin: origin == null ? null : OriginId(origin.asString),
      minDifficulty: _difficulty(j.optional('minDifficulty')),
    );
  }

  final OriginId? origin;
  final Difficulty? minDifficulty;

  bool get isAny => origin == null && minDifficulty == null;

  bool passes(OriginId origin, Difficulty difficulty) =>
      (this.origin == null || this.origin == origin) && difficulty.index >= (minDifficulty?.index ?? 0);
}

/// What must hold (§2). A condition's fields must all hold; null means the
/// field asks nothing.
sealed class Condition {
  const Condition();

  factory Condition.fromJson(JsonReader j) {
    final kind = j['kind'].asString;
    j.allowOnly({
      'kind',
      ...switch (kind) {
        'regions' => const {'min', 'max', 'include'},
        'genes' => const {'max', 'combinations', 'trait', 'minLevel'},
        'history' => const {'steps', 'without'},
        'comeback' => const {'share'},
        'notebook' => const {'page', 'stage', 'minDifficulty', 'count'},
        _ => j['kind'].fail('unknown condition "$kind"'),
      },
    });
    if (j.keys.length < 2) j.fail('asks nothing');
    int? count(String key) => j.optional(key)?.asInt(min: 1);
    switch (kind) {
      case 'regions':
        return RegionsCondition(
          min: count('min'),
          max: count('max'),
          include: [for (final r in j.optional('include')?.items ?? const <JsonReader>[]) RegionId(r.asString)],
        );
      case 'genes':
        if (j.has('trait') != j.has('minLevel')) j.fail('trait and minLevel go together');
        return GenesCondition(
          max: count('max'),
          combinations: count('combinations'),
          trait: j.has('trait') ? TraitId(j['trait'].asString) : null,
          minLevel: count('minLevel'),
        );
      case 'history':
        List<Happening> list(String key) => [
          for (final h in j.optional(key)?.items ?? const <JsonReader>[]) Happening.fromJson(h),
        ];
        return HistoryCondition(steps: list('steps'), without: list('without'));
      case 'comeback':
        return ComebackCondition(j['share'].asDouble(above: 0, below: 1));
      default:
        final page = _oneOf(j['page'], NotebookPage.values, (p) => p.name);
        if ((page == NotebookPage.origins) != j.has('stage')) j.fail('only the origins page has a stage');
        if (page == NotebookPage.genes && j.has('minDifficulty')) j.fail('the genes page has no level');
        return NotebookCondition(
          page: page,
          stage: page == NotebookPage.origins ? _stage(j['stage']) : null,
          minDifficulty: _difficulty(j.optional('minDifficulty')) ?? Difficulty.gentle,
          count: count('count'),
        );
    }
  }
}

/// The regions with a settled player population.
final class RegionsCondition extends Condition {
  const RegionsCondition({this.min, this.max, this.include = const []});

  final int? min;
  final int? max;
  final List<RegionId> include;
}

/// The genes the species has: owned or dropping, not developing.
final class GenesCondition extends Condition {
  const GenesCondition({this.max, this.combinations, this.trait, this.minLevel});

  final int? max;

  /// At least this many combination genes.
  final int? combinations;

  /// This trait at [minLevel] or above, the origin's bias included.
  final TraitId? trait;
  final int? minLevel;
}

/// What happened earlier in the era: [steps] in this order, other things
/// allowed between them, and nothing in [without].
final class HistoryCondition extends Condition {
  const HistoryCondition({this.steps = const [], this.without = const []});

  final List<Happening> steps;
  final List<Happening> without;
}

/// The population fell to [share] of its peak or less and is now above it.
final class ComebackCondition extends Condition {
  const ComebackCondition(this.share);

  final double share;
}

enum NotebookPage { genes, origins }

/// Entries of the field notebook, across eras: genes developed, or origins
/// that reached [stage] at [minDifficulty] or above.
final class NotebookCondition extends Condition {
  const NotebookCondition({required this.page, this.stage, this.minDifficulty = Difficulty.gentle, this.count});

  final NotebookPage page;
  final Stage? stage;
  final Difficulty minDifficulty;

  /// Null: every entry the content has.
  final int? count;
}

enum HappeningKind {
  eventWarned('event_warned'),
  eventStarted('event_started'),
  eventEnded('event_ended'),
  rivalArrived('rival_arrived'),
  rivalExtinct('rival_extinct'),
  traitDeveloped('trait_developed'),
  traitDropped('trait_dropped');

  const HappeningKind(this.id);

  final String id;
}

/// Something that happened in an era. In a condition, a null [ref] means any;
/// in a tally there is always one: the event, rival or trait.
final class Happening {
  const Happening(this.what, [this.ref]);

  factory Happening.fromJson(JsonReader j) {
    j.allowOnly(const {'what', 'ref'});
    return Happening(_oneOf(j['what'], HappeningKind.values, (k) => k.id), j.optional('ref')?.asString);
  }

  final HappeningKind what;
  final String? ref;

  /// Whether [happened] is what this one asks for.
  bool matches(Happening happened) => what == happened.what && (ref == null || ref == happened.ref);
}

T _oneOf<T>(JsonReader j, List<T> values, String Function(T) id) =>
    values.where((v) => id(v) == j.asString).firstOrNull ?? j.fail('unknown value "${j.asString}"');

/// Cells is where every era starts: nothing to reach.
Stage _stage(JsonReader j) => _oneOf(j, [for (final s in Stage.values) if (s != Stage.cells) s], (s) => s.id);

Difficulty? _difficulty(JsonReader? j) => j == null ? null : _oneOf<Difficulty>(j, Difficulty.values, (d) => d.id);
