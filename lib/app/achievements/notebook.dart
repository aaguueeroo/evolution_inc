// The field notebook (docs/design/10-achievements.md §4, §6): what the player
// has earned and met, across eras. It only grows, and the first time wins.
// Ids are kept as text, so entries of content this version doesn't know
// survive a write.

import '../../sim/sim.dart';

/// Version of the file's shape.
const int notebookSchemaVersion = 1;

final class EarnedAchievement {
  const EarnedAchievement({
    required this.at,
    this.run,
    this.origin,
    this.difficulty,
    this.epoch,
    this.fromRecords = false,
  });

  factory EarnedAchievement._fromJson(Map<String, Object?> j) => EarnedAchievement(
    at: _date(j['at'])!,
    run: _date(j['run']),
    origin: _origin(j['origin']),
    difficulty: j['difficulty'] == null ? null : Difficulty.tryFromId(j['difficulty']! as String)!,
    epoch: j['epoch'] as int?,
    fromRecords: j['fromRecords'] as bool? ?? false,
  );

  final DateTime at;

  /// The era it was earned in (`EraTally.startedAt`); null from records.
  final DateTime? run;
  final OriginId? origin;
  final Difficulty? difficulty;

  /// 1-based.
  final int? epoch;

  /// Granted by what Best eras proves (ACH-6).
  final bool fromRecords;

  Map<String, Object?> _toJson() => {
    'at': _text(at),
    if (run != null) 'run': _text(run!),
    if (origin != null) 'origin': origin!.value,
    if (difficulty != null) 'difficulty': difficulty!.id,
    if (epoch != null) 'epoch': epoch,
    if (fromRecords) 'fromRecords': true,
  };
}

final class GeneEntry {
  const GeneEntry({required this.seen, this.developed, this.origin});

  factory GeneEntry._fromJson(Map<String, Object?> j) =>
      GeneEntry(seen: _date(j['seen'])!, developed: _date(j['developed']), origin: _origin(j['origin']));

  /// The first time the game showed its name.
  final DateTime seen;
  final DateTime? developed;

  /// The origin it was first developed with.
  final OriginId? origin;

  Map<String, Object?> _toJson() => {
    'seen': _text(seen),
    if (developed != null) 'developed': _text(developed!),
    if (origin != null) 'origin': origin!.value,
  };
}

/// The highest stage an origin reached at one level, and when it first
/// reached Complex life there.
typedef OriginEntry = ({Stage stage, DateTime at});

/// The first time a rival or an event was met.
typedef FirstMet = ({DateTime at, OriginId? origin});

/// Each method that writes says whether it added anything.
final class Notebook {
  Notebook();

  /// Throws [FormatException] for something that isn't a notebook, or one
  /// from a newer version. One broken entry is only left out of the pages.
  factory Notebook.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('the notebook is not an object');
    final version = json['schemaVersion'];
    if (version is! int || version > notebookSchemaVersion) throw FormatException('notebook schema $version is not supported');
    final book = Notebook()
      ..lastNudge = json['lastNudge'] is String ? json['lastNudge'] as String : null
      ..recovered = json['recovered'] == true;
    try {
      book.openedAt = _date(json['openedAt']);
    } on Object {
      // Everything counts as new again.
    }
    book
      .._read(json, 'achievements', book._achievements, (_, j) => EarnedAchievement._fromJson(j))
      .._read(json, 'genes', book._genes, (_, j) => GeneEntry._fromJson(j))
      .._read(json, 'origins', book._origins, book._levelsFromJson)
      .._read(json, 'rivals', book._rivals, (_, j) => _metFromJson(j))
      .._read(json, 'events', book._events, (_, j) => _metFromJson(j));
    return book;
  }

  /// When the player last opened it; what came later is new.
  DateTime? openedAt;

  /// The last achievement the summary suggested (NUDGE-1).
  String? lastNudge;

  /// The file couldn't be read, and the player hasn't been told yet.
  bool recovered = false;

  final Map<String, EarnedAchievement> _achievements = {};
  final Map<String, GeneEntry> _genes = {};
  final Map<String, Map<Difficulty, OriginEntry>> _origins = {};
  final Map<String, FirstMet> _rivals = {};
  final Map<String, FirstMet> _events = {};

  /// Entries this version can't read, by section and id: written back as they
  /// were, until the player earns or meets the same again.
  final Map<String, Map<String, Object?>> _unread = {};

  /// The same for one level of an origin, by origin and level.
  final Map<String, Map<String, Object?>> _unreadLevels = {};

  /// By id, in the order earned.
  Iterable<MapEntry<String, EarnedAchievement>> get achievements => _achievements.entries;

  EarnedAchievement? achievement(String id) => _achievements[id];
  GeneEntry? gene(GeneId id) => _genes[id.value];
  FirstMet? rival(RivalId id) => _rivals[id.value];
  FirstMet? event(EventId id) => _events[id.value];

  /// By level.
  Map<Difficulty, OriginEntry> origin(OriginId id) => _origins[id.value] ?? const {};

  /// The first time [id] reached Complex life at any level.
  DateTime? originSince(OriginId id) => _firstOf(origin(id));

  bool isEarned(String id) => _achievements.containsKey(id);

  bool earn(String id, EarnedAchievement earned) => _putNew(_achievements, id, earned);

  bool see(GeneId id, DateTime at) => _putNew(_genes, id.value, GeneEntry(seen: at));

  bool develop(GeneId id, DateTime at, OriginId? origin) {
    final before = _genes[id.value];
    if (before?.developed != null) return false;
    _genes[id.value] = GeneEntry(seen: before?.seen ?? at, developed: at, origin: origin);
    return true;
  }

  /// Complex life or later, with [id] at [level].
  bool reach(OriginId id, Difficulty level, Stage stage, DateTime at) {
    if (stage == Stage.cells) return false;
    final levels = _origins.putIfAbsent(id.value, () => {});
    final before = levels[level];
    if (before != null && before.stage.index >= stage.index) return false;
    levels[level] = (stage: stage, at: before?.at ?? at);
    return true;
  }

  bool meetRival(RivalId id, DateTime at, OriginId? origin) => _putNew(_rivals, id.value, (at: at, origin: origin));

  bool meetEvent(EventId id, DateTime at, OriginId? origin) => _putNew(_events, id.value, (at: at, origin: origin));

  /// When each entry was written: genes developed, origins, rivals, events.
  Iterable<DateTime> get entryDates => [
    for (final g in _genes.values) ?g.developed,
    for (final levels in _origins.values) ?_firstOf(levels),
    for (final m in _rivals.values) m.at,
    for (final m in _events.values) m.at,
  ];

  /// Whether anything came after the player last opened it.
  bool get hasNew => [for (final a in _achievements.values) a.at, ...entryDates].any(isNew);

  bool isNew(DateTime at) => openedAt == null || at.isAfter(openedAt!);

  Map<String, Object?> toJson() {
    Map<String, Object?> section<T>(String name, Map<String, T> entries, Object? Function(String id, T) toJson) => {
      ...?_unread[name],
      for (final e in entries.entries) e.key: toJson(e.key, e.value),
    };
    Object? met(String _, FirstMet m) => {'at': _text(m.at), if (m.origin != null) 'origin': m.origin!.value};
    return {
      'schemaVersion': notebookSchemaVersion,
      if (openedAt != null) 'openedAt': _text(openedAt!),
      if (lastNudge != null) 'lastNudge': lastNudge,
      if (recovered) 'recovered': true,
      'achievements': section('achievements', _achievements, (_, a) => a._toJson()),
      'genes': section('genes', _genes, (_, g) => g._toJson()),
      'origins': section(
        'origins',
        _origins,
        (id, levels) => {
          ...?_unreadLevels[id],
          for (final e in levels.entries) e.key.id: {'stage': e.value.stage.id, 'at': _text(e.value.at)},
        },
      ),
      'rivals': section('rivals', _rivals, met),
      'events': section('events', _events, met),
    };
  }

  void _read<T>(Map<Object?, Object?> json, String name, Map<String, T> into, T Function(String id, Map<String, Object?>) parse) {
    final section = json[name] ?? const <String, Object?>{};
    if (section is! Map) throw FormatException('the notebook\'s $name are not an object');
    for (final MapEntry(key: id as String, :value) in section.entries) {
      try {
        into[id] = parse(id, (value! as Map).cast<String, Object?>());
      } on Object {
        (_unread[name] ??= {})[id] = value;
      }
    }
  }

  /// Level by level: one that can't be read doesn't hide the others.
  Map<Difficulty, OriginEntry> _levelsFromJson(String id, Map<String, Object?> j) {
    final levels = <Difficulty, OriginEntry>{};
    for (final MapEntry(:key, :value) in j.entries) {
      try {
        final entry = value! as Map;
        levels[Difficulty.tryFromId(key)!] = (stage: Stage.fromId(entry['stage']! as String), at: _date(entry['at'])!);
      } on Object {
        (_unreadLevels[id] ??= {})[key] = value;
      }
    }
    return levels;
  }

  static bool _putNew<T>(Map<String, T> entries, String id, T entry) {
    if (entries.containsKey(id)) return false;
    entries[id] = entry;
    return true;
  }
}

DateTime? _firstOf(Map<Difficulty, OriginEntry> levels) {
  DateTime? first;
  for (final l in levels.values) {
    if (first == null || l.at.isBefore(first)) first = l.at;
  }
  return first;
}

FirstMet _metFromJson(Map<String, Object?> j) => (at: _date(j['at'])!, origin: _origin(j['origin']));

DateTime? _date(Object? j) => j == null ? null : DateTime.parse(j as String);

String _text(DateTime at) => at.toUtc().toIso8601String();

OriginId? _origin(Object? j) => j == null ? null : OriginId(j as String);
