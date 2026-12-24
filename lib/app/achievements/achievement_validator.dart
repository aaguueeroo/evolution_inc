// The checks of assets/data/achievements.json (docs/design/schemas/README.md
// A-01..A-08) against the simulation's content. Shapes are checked while
// parsing.

import '../../sim/sim.dart';
import 'achievement_defs.dart';

final class AchievementValidator {
  AchievementValidator._(this.list, this.c);

  final AchievementList list;
  final ContentCatalog c;
  final List<ContentIssue> _issues = [];

  /// Schema versions this loader reads (A-01).
  static const supportedSchemaVersions = {1};

  static const _maxName = 20, _maxDescription = 90;

  /// Genes a society needs (STAGE-2), so a lower limit can't be met (A-03).
  static const _genesOfSociety = 5;

  static List<ContentIssue> validate(AchievementList list, ContentCatalog content) =>
      AchievementValidator._(list, content)._run();

  void _error(String rule, String message) => _issues.add(ContentIssue(rule, IssueLevel.error, message));

  List<ContentIssue> _run() {
    if (!supportedSchemaVersions.contains(list.schemaVersion)) {
      _error('A-01', 'schemaVersion ${list.schemaVersion} is not supported');
    }
    final ids = <String>{};
    for (final a in list.all) {
      if (!ids.add(a.id)) _error('A-01', 'duplicate id "${a.id}"');
      _moment(a);
      for (final condition in a.conditions) {
        _condition(a, condition);
      }
      _alone(a);
      _named(a);
    }
    _curve();
    _texts();
    return _issues;
  }

  void _moment(AchievementDef a) {
    if (a.era.origin case final o? when _origin(o) == null) _error('A-02', '${a.id}: unknown origin ${o.value}');
    switch (a.at) {
      case AnyMoment():
        if (a.conditions.isEmpty) _error('A-04', '${a.id} is earned by nothing');
      case EventEndedMoment(:final event):
        final def = c.eventById[event];
        if (def == null) {
          _error('A-02', '${a.id}: unknown event ${event.value}');
        } else if (def.durationEpochs < 1) {
          _error('A-03', '${a.id}: ${event.value} ends as it starts');
        }
      case StageMoment() || EraEndMoment():
        break;
    }
  }

  void _condition(AchievementDef a, Condition condition) {
    void unmet(String why) => _error('A-03', '${a.id}: $why');
    switch (condition) {
      case RegionsCondition(:final min, :final max, :final include):
        for (final r in include) {
          if (!c.regionById.containsKey(r)) _error('A-02', '${a.id}: unknown region ${r.value}');
        }
        final all = c.regions.length;
        if ((min ?? 0) > all || (max ?? 0) > all) unmet('the world has $all regions');
        if (max != null && (max < (min ?? 0) || max < include.length)) unmet('max $max is below what else it asks');
      case GenesCondition(:final max, :final combinations, :final trait, :final minLevel):
        if (trait != null) {
          final def = c.traitById[trait];
          if (def == null) {
            _error('A-02', '${a.id}: unknown trait ${trait.value}');
          } else if (minLevel! > def.maxLevel) {
            unmet('${trait.value} only goes to ${def.maxLevel}');
          }
        }
        if ((combinations ?? 0) > c.genes.where((g) => g.combination).length) unmet('there are fewer combination genes');
        final late = switch (a.at) {
          StageMoment(:final stage) => stage.index >= Stage.society.index,
          _ => false,
        };
        if (max != null && late && max < _genesOfSociety) unmet('a society needs $_genesOfSociety genes');
      case HistoryCondition(:final steps, :final without):
        for (final h in [...steps, ...without]) {
          _happening(a, h);
        }
      case ComebackCondition():
        break;
      case NotebookCondition(:final page, :final count):
        final entries = page == NotebookPage.genes ? c.genes.length : c.origins.length;
        if ((count ?? 0) > entries) unmet('the ${page.name} page has $entries entries');
    }
  }

  void _happening(AchievementDef a, Happening h) {
    final ref = h.ref;
    if (ref == null) return;
    final known = switch (h.what) {
      HappeningKind.eventWarned || HappeningKind.eventStarted || HappeningKind.eventEnded => c.eventById.containsKey(EventId(ref)),
      HappeningKind.rivalArrived || HappeningKind.rivalExtinct => c.rivals.any((r) => r.id.value == ref),
      HappeningKind.traitDeveloped || HappeningKind.traitDropped => c.traitById.containsKey(TraitId(ref)),
    };
    if (!known) {
      _error('A-02', '${a.id}: ${h.what.id} names unknown "$ref"');
    } else if (h.what == HappeningKind.eventWarned && !c.eventById[EventId(ref)]!.warn) {
      _error('A-03', '${a.id}: $ref comes without a warning');
    }
  }

  /// A-06: a condition over the notebook spans eras, so nothing else about
  /// one era goes with it.
  void _alone(AchievementDef a) {
    if (a.notebook == null) return;
    if (a.at is! AnyMoment || !a.era.isAny || a.conditions.length > 1) _error('A-06', '${a.id}: a notebook condition stands alone');
  }

  /// A-08: the texts name the origin and regions the rule asks for.
  void _named(AchievementDef a) {
    final names = [
      if (a.era.origin case final o?) ?_origin(o)?.name,
      for (final condition in a.conditions.whereType<RegionsCondition>())
        for (final r in condition.include) ?c.regionById[r]?.name,
    ];
    for (final name in names) {
      for (final language in LocalizedText.languages) {
        final word = name.inLanguage(language);
        if (!a.description.inLanguage(language).contains(word)) _error('A-08', '${a.id}: its $language text does not say "$word"');
      }
    }
  }

  void _curve() {
    for (var i = 1; i < list.all.length; i++) {
      if (list.all[i].tier.index < list.all[i - 1].tier.index) _error('A-05', '${list.all[i].id} comes after a harder one');
    }
    final first = list.all.where((a) => a.tier == AchievementTier.first).toList();
    if (first.length < 5 || first.length > 6) _error('A-05', 'expected 5 or 6 first achievements, found ${first.length}');
    for (final a in first) {
      if (a.hidden || !a.era.isAny) _error('A-05', '${a.id} is a first one: neither hidden nor only for some eras');
    }
  }

  void _texts() {
    for (final language in LocalizedText.languages) {
      final names = <String>{};
      for (final a in list.all) {
        final name = a.name.inLanguage(language), description = a.description.inLanguage(language);
        if (name.trim().isEmpty || description.trim().isEmpty) _error('A-07', '${a.id} has no $language text');
        if (name.length > _maxName) _error('A-07', '${a.id}: its $language name is over $_maxName characters');
        if (description.length > _maxDescription) _error('A-07', '${a.id}: its $language text is over $_maxDescription characters');
        if (!names.add(name)) _error('A-07', '${a.id}: another achievement is called "$name"');
      }
    }
  }

  OriginDef? _origin(OriginId id) => c.origins.where((o) => o.id == id).firstOrNull;
}
