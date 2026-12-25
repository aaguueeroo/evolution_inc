// Immutable content definitions (architecture §3.1), parsed from
// assets/data/*.json with the structural ranges of the schemas and spec §4.2.
// Cross-file rules (V-01..V-22) live in content_validator.dart.

import 'dart:math' show min;

import '../ids.dart';
import '../run_types.dart' show Difficulty;
import 'json_reader.dart';

/// A player-facing text in every product language (OI-12).
final class LocalizedText {
  const LocalizedText({required this.en, required this.es});

  factory LocalizedText.fromJson(JsonReader j) =>
      LocalizedText(en: j['en'].asString, es: j['es'].asString);

  final String en;
  final String es;

  /// Languages the product ships (plan §1.4).
  static const languages = ['en', 'es'];

  String inLanguage(String language) => language == 'es' ? es : en;
}

/// `min`/`max` bounds on one dial (common.schema.json).
final class DialRange {
  const DialRange({this.min, this.max});

  factory DialRange.fromJson(JsonReader j) => DialRange(
        min: j.optional('min')?.asInt(),
        max: j.optional('max')?.asInt(),
      );

  final int? min;
  final int? max;

  bool contains(int v) => (min == null || v >= min!) && (max == null || v <= max!);
}

/// A filter on a region's dials only (start rules, rival entry: CR-02).
final class DialFilter {
  const DialFilter({this.temperature, this.terrain, this.food});

  factory DialFilter.fromJson(JsonReader j) {
    for (final k in j.keys) {
      if (!_dialKeys.contains(k)) {
        throw ContentFormatException('${j.path}.$k', 'not a dial (dial filters read only dials)');
      }
    }
    return DialFilter(
      temperature: _range(j, 'temperature'),
      terrain: _range(j, 'terrain'),
      food: _range(j, 'food'),
    );
  }

  static const _dialKeys = {'temperature', 'terrain', 'food'};

  final DialRange? temperature;
  final DialRange? terrain;
  final DialRange? food;

  bool matches({required int temperature, required int terrain, required int food}) =>
      (this.temperature?.contains(temperature) ?? true) &&
      (this.terrain?.contains(terrain) ?? true) &&
      (this.food?.contains(food) ?? true);
}

DialRange? _range(JsonReader j, String key) {
  final r = j.optional(key);
  return r == null ? null : DialRange.fromJson(r);
}

/// An event target filter: dials plus occupancy (spec EVT-1).
final class RegionFilter {
  const RegionFilter({required this.dials, this.occupied, this.occupiedByPlayer});

  factory RegionFilter.fromJson(JsonReader j) {
    for (final k in j.keys) {
      if (!_keys.contains(k)) throw ContentFormatException('${j.path}.$k', 'not a region filter field');
    }
    return RegionFilter._fromChecked(j);
  }

  factory RegionFilter._fromChecked(JsonReader j) => RegionFilter(
        dials: DialFilter(
          temperature: _range(j, 'temperature'),
          terrain: _range(j, 'terrain'),
          food: _range(j, 'food'),
        ),
        occupied: j.optional('occupied')?.asBool,
        occupiedByPlayer: j.optional('occupiedByPlayer')?.asBool,
      );

  static const none = RegionFilter(dials: DialFilter());

  static const _keys = {'temperature', 'terrain', 'food', 'occupied', 'occupiedByPlayer'};

  final DialFilter dials;
  final bool? occupied;
  final bool? occupiedByPlayer;
}

// ---------------------------------------------------------------------------
// world.json
// ---------------------------------------------------------------------------

final class RegionDef {
  const RegionDef({
    required this.id,
    required this.index,
    required this.name,
    required this.description,
    required this.temperature,
    required this.terrain,
    required this.food,
    required this.layoutX,
    required this.layoutY,
  });

  factory RegionDef.fromJson(JsonReader j, int index) => RegionDef(
        id: RegionId(j['id'].asString),
        index: index,
        name: LocalizedText.fromJson(j['name']),
        description: LocalizedText.fromJson(j['description']),
        temperature: j['temperature'].asInt(min: -2, max: 2),
        terrain: j['terrain'].asInt(min: 0, max: 3),
        food: j['food'].asInt(min: 1, max: 5),
        layoutX: j['layout']['x'].asDouble(min: 0, max: 1),
        layoutY: j['layout']['y'].asDouble(min: 0, max: 1),
      );

  final RegionId id;

  /// Position in world.json: the content order ties are broken by (spec §1).
  final int index;
  final LocalizedText name;
  final LocalizedText description;

  /// Normal dials (spec ENV): the base the run starts from and the dials start
  /// rules and rival entry filters read (CR-02).
  final int temperature;
  final int terrain;
  final int food;

  /// Display only (CR-05): no rule may read it.
  final double layoutX;
  final double layoutY;

  bool matches(DialFilter f) => f.matches(temperature: temperature, terrain: terrain, food: food);
}

final class RouteDef {
  const RouteDef({
    required this.id,
    required this.index,
    required this.a,
    required this.b,
    required this.cost,
    required this.open,
  });

  factory RouteDef.fromJson(JsonReader j, int index) => RouteDef(
        id: RouteId(j['id'].asString),
        index: index,
        a: RegionId(j['a'].asString),
        b: RegionId(j['b'].asString),
        cost: j['cost'].asInt(min: 1, max: 3),
        open: j['open'].asBool,
      );

  final RouteId id;
  final int index;
  final RegionId a;
  final RegionId b;
  final int cost;

  /// Open at run start.
  final bool open;

  /// The region at the other end, or null if [r] is not an end.
  RegionId? other(RegionId r) => r == a ? b : (r == b ? a : null);
}

final class ClimateScheduleEntry {
  const ClimateScheduleEntry({required this.event, required this.epoch, required this.jitterEpochs});

  factory ClimateScheduleEntry.fromJson(JsonReader j) => ClimateScheduleEntry(
        event: EventId(j['event'].asString),
        epoch: j['epoch'].asInt(min: 1),
        jitterEpochs: j['jitterEpochs'].asInt(min: 0),
      );

  final EventId event;
  final int epoch;
  final int jitterEpochs;
}

final class RouteScheduleEntry {
  const RouteScheduleEntry({
    required this.event,
    required this.route,
    required this.epoch,
    required this.jitterEpochs,
  });

  factory RouteScheduleEntry.fromJson(JsonReader j) => RouteScheduleEntry(
        event: EventId(j['event'].asString),
        route: RouteId(j['route'].asString),
        epoch: j['epoch'].asInt(min: 1),
        jitterEpochs: j['jitterEpochs'].asInt(min: 0),
      );

  final EventId event;
  final RouteId route;
  final int epoch;
  final int jitterEpochs;
}

// ---------------------------------------------------------------------------
// origins.json
// ---------------------------------------------------------------------------

sealed class AbilityDef {
  const AbilityDef({required this.id, required this.name, required this.description});

  factory AbilityDef.fromJson(JsonReader j) {
    final id = j['id'].asString;
    final name = LocalizedText.fromJson(j['name']);
    final description = LocalizedText.fromJson(j['description']);
    return switch (j['kind'].asString) {
      'spores' => SporesAbility(
          id: id,
          name: name,
          description: description,
          sporeRate: j['sporeRate'].asDouble(above: 0, max: 1),
        ),
      'private_food' => PrivateFoodAbility(
          id: id,
          name: name,
          description: description,
          dial: _dialOf(j['dial']),
          min: j['min'].asInt(),
          shareOfNeed: j['shareOfNeed'].asDouble(above: 0, below: 1),
        ),
      'dev_speed' => DevSpeedAbility(
          id: id,
          name: name,
          description: description,
          traits: [for (final t in j['traits'].items) TraitId(t.asString)],
          percent: j['percent'].asInt(min: 1, max: 100),
        ),
      final k => j['kind'].fail('unknown ability kind "$k"'),
    };
  }

  final String id;
  final LocalizedText name;
  final LocalizedText description;
}

Dial _dialOf(JsonReader j) {
  final s = j.asString;
  for (final d in Dial.values) {
    if (d.id == s) return d;
  }
  j.fail('unknown dial "$s"');
}

/// Air: migrates over closed routes and two routes away (MIG-3).
final class SporesAbility extends AbilityDef {
  const SporesAbility({required super.id, required super.name, required super.description, required this.sporeRate});

  final double sporeRate;
}

/// Fire, Earth: private food where a dial is high enough (DER-7).
final class PrivateFoodAbility extends AbilityDef {
  const PrivateFoodAbility({
    required super.id,
    required super.name,
    required super.description,
    required this.dial,
    required this.min,
    required this.shareOfNeed,
  });

  final Dial dial;
  final int min;
  final double shareOfNeed;
}

/// Water: faster development and drops of some traits (GENE-5, GENE-7).
final class DevSpeedAbility extends AbilityDef {
  const DevSpeedAbility({
    required super.id,
    required super.name,
    required super.description,
    required this.traits,
    required this.percent,
  });

  final List<TraitId> traits;

  /// Integer percentage of the normal duration (D10: integer durations).
  final int percent;
}

final class OriginDef {
  const OriginDef({
    required this.id,
    required this.name,
    required this.flavor,
    required this.startRule,
    required this.traitBias,
    required this.ability,
    this.firstEra = false,
  });

  factory OriginDef.fromJson(JsonReader j) => OriginDef(
        id: OriginId(j['id'].asString),
        name: LocalizedText.fromJson(j['name']),
        flavor: LocalizedText.fromJson(j['flavor']),
        startRule: DialFilter.fromJson(j['startRule']),
        traitBias: TraitId(j['traitBias'].asString),
        ability: AbilityDef.fromJson(j['ability']),
        firstEra: j.optional('firstEra')?.asBool ?? false,
      );

  final OriginId id;
  final LocalizedText name;
  final LocalizedText flavor;

  /// Read on normal dials (RUN-2, CR-02).
  final DialFilter startRule;
  final TraitId traitBias;
  final AbilityDef ability;

  /// The one the app advises to a player who has never placed life (CR-31).
  /// No rule reads it.
  final bool firstEra;
}

// ---------------------------------------------------------------------------
// traits.json
// ---------------------------------------------------------------------------

final class TraitDef {
  const TraitDef({
    required this.id,
    required this.social,
    required this.maxLevel,
    required this.upkeepPerLevel,
    required this.name,
    required this.description,
  });

  factory TraitDef.fromJson(JsonReader j) {
    final kind = j['kind'].asString;
    if (kind != 'trait' && kind != 'social') j['kind'].fail('expected "trait" or "social"');
    return TraitDef(
      id: TraitId(j['id'].asString),
      social: kind == 'social',
      maxLevel: j['maxLevel'].asInt(min: 1, max: 9),
      upkeepPerLevel: j['upkeepPerLevel'].asDouble(min: 0),
      name: LocalizedText.fromJson(j['name']),
      description: LocalizedText.fromJson(j['description']),
    );
  }

  final TraitId id;
  final bool social;
  final int maxLevel;
  final double upkeepPerLevel;
  final LocalizedText name;
  final LocalizedText description;
}

// ---------------------------------------------------------------------------
// genes.json
// ---------------------------------------------------------------------------

final class GeneTreeDef {
  const GeneTreeDef({required this.id, required this.name, required this.description});

  factory GeneTreeDef.fromJson(JsonReader j) => GeneTreeDef(
        id: TreeId(j['id'].asString),
        name: LocalizedText.fromJson(j['name']),
        description: LocalizedText.fromJson(j['description']),
      );

  final TreeId id;
  final LocalizedText name;
  final LocalizedText description;
}

/// The closed list of gene effects (GENE-9).
sealed class GeneEffect {
  const GeneEffect();

  factory GeneEffect.fromJson(JsonReader j) => switch (j['kind'].asString) {
        'trait_level' => TraitLevelEffect(TraitId(j['trait'].asString)),
        'modifier' => ModifierEffect(_modifierKey(j['key']), j['factor'].asDouble(min: 0.5, max: 1.5)),
        final k => j['kind'].fail('unknown effect kind "$k"'),
      };
}

ModifierKey _modifierKey(JsonReader j) =>
    ModifierKey.tryFromId(j.asString) ?? j.fail('unknown modifier key "${j.asString}"');

/// +1 level of a trait.
final class TraitLevelEffect extends GeneEffect {
  const TraitLevelEffect(this.trait);

  final TraitId trait;
}

/// Multiplies one named term while the gene is owned.
final class ModifierEffect extends GeneEffect {
  const ModifierEffect(this.key, this.factor);

  final ModifierKey key;
  final double factor;
}

final class GeneDef {
  const GeneDef({
    required this.id,
    required this.index,
    required this.tree,
    required this.tier,
    required this.requires,
    required this.combination,
    required this.stage,
    required this.costFactor,
    required this.devTicks,
    required this.upkeep,
    required this.effects,
    required this.name,
    required this.flavor,
    required this.goodWhen,
    required this.badWhen,
  });

  factory GeneDef.fromJson(JsonReader j, int index) {
    final stageJ = j['stage'];
    final stage = Stage.values.where((s) => s.id == stageJ.asString).firstOrNull ??
        stageJ.fail('unknown stage "${stageJ.asString}"');
    return GeneDef(
      id: GeneId(j['id'].asString),
      index: index,
      tree: TreeId(j['tree'].asString),
      tier: j['tier'].asInt(min: 1, max: 4),
      requires: [for (final r in j['requires'].items) GeneId(r.asString)],
      combination: j['combination'].asBool,
      stage: stage,
      costFactor: j['costFactor'].asDouble(above: 0),
      devTicks: j['devTicks'].asInt(min: 1),
      upkeep: j.optional('upkeep')?.asDouble(min: 0),
      effects: [for (final e in j['effects'].items) GeneEffect.fromJson(e)],
      name: LocalizedText.fromJson(j['name']),
      flavor: LocalizedText.fromJson(j['flavor']),
      goodWhen: LocalizedText.fromJson(j['goodWhen']),
      badWhen: LocalizedText.fromJson(j['badWhen']),
    );
  }

  final GeneId id;
  final int index;
  final TreeId tree;
  final int tier;
  final List<GeneId> requires;
  final bool combination;

  /// Stage gate (GENE-4 #4).
  final Stage stage;
  final double costFactor;
  final int devTicks;

  /// Only on genes without a trait_level effect (GENE-2, V-10).
  final double? upkeep;
  final List<GeneEffect> effects;
  final LocalizedText name;
  final LocalizedText flavor;
  final LocalizedText goodWhen;
  final LocalizedText badWhen;

  /// The trait this gene raises, if any (at most one, V-11).
  TraitId? get trait {
    for (final e in effects) {
      if (e is TraitLevelEffect) return e.trait;
    }
    return null;
  }

  Iterable<ModifierEffect> get modifiers => effects.whereType<ModifierEffect>();
}

// ---------------------------------------------------------------------------
// events.json
// ---------------------------------------------------------------------------

enum TargetKind {
  region('region'),
  allRegions('all_regions'),
  route('route'),
  world('world');

  const TargetKind(this.id);

  final String id;
}

final class TargetDef {
  const TargetDef({required this.kind, required this.filter});

  factory TargetDef.fromJson(JsonReader j) {
    final kj = j['kind'];
    final kind = TargetKind.values.where((k) => k.id == kj.asString).firstOrNull ??
        kj.fail('unknown target kind "${kj.asString}"');
    final f = j.optional('filter');
    return TargetDef(kind: kind, filter: f == null ? RegionFilter.none : RegionFilter.fromJson(f));
  }

  final TargetKind kind;
  final RegionFilter filter;
}

/// The closed list of event effects (EVT-1).
sealed class EventEffect {
  const EventEffect();

  factory EventEffect.fromJson(JsonReader j) => switch (j['kind'].asString) {
        'dial_delta' => DialDeltaEffect(
            dial: _dialOf(j['dial']),
            delta: j['delta'].asInt(min: -4, max: 4),
            permanent: j['permanent'].asBool,
          ),
        'global_climate' => GlobalClimateEffect(j['delta'].asInt(min: -2, max: 2)),
        'stock_fraction' => StockFractionEffect(j['fraction'].asDouble(min: 0, max: 1)),
        'population_loss' => PopulationLossEffect(
            fraction: j['fraction'].asDouble(above: 0, max: 1),
            perTick: j['perTick'].asBool,
            crowdingScaled: j['crowdingScaled'].asBool,
          ),
        'route' => RouteEffect(open: j['open'].asBool, permanent: j['permanent'].asBool),
        final k => j['kind'].fail('unknown event effect "$k"'),
      };

  /// Applied once at start, with nothing to undo at the end (EVT-1, V-13).
  bool get oneShot;
}

final class DialDeltaEffect extends EventEffect {
  const DialDeltaEffect({required this.dial, required this.delta, required this.permanent});

  final Dial dial;
  final int delta;
  final bool permanent;

  @override
  bool get oneShot => permanent;
}

final class GlobalClimateEffect extends EventEffect {
  const GlobalClimateEffect(this.delta);

  final int delta;

  @override
  bool get oneShot => false;
}

final class StockFractionEffect extends EventEffect {
  const StockFractionEffect(this.fraction);

  final double fraction;

  @override
  bool get oneShot => true;
}

final class PopulationLossEffect extends EventEffect {
  const PopulationLossEffect({required this.fraction, required this.perTick, required this.crowdingScaled});

  final double fraction;
  final bool perTick;
  final bool crowdingScaled;

  @override
  bool get oneShot => !perTick;
}

final class RouteEffect extends EventEffect {
  const RouteEffect({required this.open, required this.permanent});

  final bool open;
  final bool permanent;

  @override
  bool get oneShot => permanent;
}

final class EventWeight {
  const EventWeight({required this.base, required this.byStage, required this.byBand});

  factory EventWeight.fromJson(JsonReader j) => EventWeight(
        base: j['base'].asDouble(min: 0),
        byStage: j['byStage'].asDoubles(length: Stage.values.length, min: 0),
        byBand: j['byBand'].asDoubles(length: 3, min: 0),
      );

  final double base;
  final List<double> byStage;
  final List<double> byBand;
}

final class DeckRules {
  const DeckRules({
    required this.weight,
    required this.minEpoch,
    required this.maxCount,
    required this.cooldownEpochs,
  });

  final EventWeight weight;
  final int minEpoch;
  final int maxCount;
  final int cooldownEpochs;
}

final class EventDef {
  const EventDef({
    required this.id,
    required this.index,
    required this.category,
    required this.scheduled,
    required this.warn,
    required this.durationEpochs,
    required this.target,
    required this.effects,
    required this.deck,
    required this.name,
    required this.nameInSentence,
    required this.description,
    required this.warningText,
  });

  factory EventDef.fromJson(JsonReader j, int index) {
    final source = j['source'].asString;
    if (source != 'deck' && source != 'scheduled') j['source'].fail('expected "deck" or "scheduled"');
    final isDeck = source == 'deck';
    const deckKeys = ['weight', 'minEpoch', 'maxCount', 'cooldownEpochs'];
    for (final k in deckKeys) {
      if (!isDeck && j.has(k)) throw ContentFormatException('${j.path}.$k', 'only deck events have $k');
    }
    final warnText = j.optional('warningText');
    return EventDef(
      id: EventId(j['id'].asString),
      index: index,
      category: j['category'].asString,
      scheduled: !isDeck,
      warn: j['warn'].asBool,
      durationEpochs: j['durationEpochs'].asInt(min: 0),
      target: TargetDef.fromJson(j['target']),
      effects: [for (final e in j['effects'].items) EventEffect.fromJson(e)],
      deck: isDeck
          ? DeckRules(
              weight: EventWeight.fromJson(j['weight']),
              minEpoch: j['minEpoch'].asInt(min: 1),
              maxCount: j['maxCount'].asInt(min: 1),
              cooldownEpochs: j['cooldownEpochs'].asInt(min: 0),
            )
          : null,
      name: LocalizedText.fromJson(j['name']),
      nameInSentence: LocalizedText.fromJson(j['nameInSentence']),
      description: LocalizedText.fromJson(j['description']),
      warningText: warnText == null ? null : LocalizedText.fromJson(warnText),
    );
  }

  final EventId id;
  final int index;
  final String category;
  final bool scheduled;
  final bool warn;

  /// 0 = instant: starts and ends at the same boundary (EVT-5).
  final int durationEpochs;

  /// It happens at once, and what it changed stays: it has no end to tell.
  bool get instant => durationEpochs == 0;
  final TargetDef target;
  final List<EventEffect> effects;

  /// Present only for deck events (EVT-2).
  final DeckRules? deck;
  final LocalizedText name;

  /// With its article, for the middle of a sentence («the Blight», V-22).
  final LocalizedText nameInSentence;
  final LocalizedText description;
  final LocalizedText? warningText;
}

// ---------------------------------------------------------------------------
// rivals.json
// ---------------------------------------------------------------------------

final class RivalDef {
  const RivalDef({
    required this.id,
    required this.index,
    required this.name,
    required this.description,
    required this.predator,
    required this.arrivalMinEpoch,
    required this.arrivalMinStage,
    required this.arrivalMaxEpoch,
    required this.entry,
    required this.startPopulation,
    required this.baseLevels,
    required this.thinkEveryEpochs,
    required this.noise,
    required this.aiTraits,
  });

  factory RivalDef.fromJson(JsonReader j, int index) {
    final arrival = j['arrival'];
    final stageJ = arrival['minStage'];
    final ai = j['ai'];
    final levels = j['baseLevels'];
    return RivalDef(
      id: RivalId(j['id'].asString),
      index: index,
      name: LocalizedText.fromJson(j['name']),
      description: LocalizedText.fromJson(j['description']),
      predator: j['predator'].asBool,
      arrivalMinEpoch: arrival['minEpoch'].asInt(min: 1),
      arrivalMinStage: Stage.values.where((s) => s.id == stageJ.asString).firstOrNull ??
          stageJ.fail('unknown stage "${stageJ.asString}"'),
      arrivalMaxEpoch: arrival['maxEpoch'].asInt(min: 1),
      entry: DialFilter.fromJson(j['entry']),
      startPopulation: j['startPopulation'].asDouble(above: 0),
      baseLevels: {for (final k in levels.keys) TraitId(k): levels[k].asInt(min: 0)},
      thinkEveryEpochs: ai['thinkEveryEpochs'].asInt(min: 1),
      noise: ai['noise'].asDouble(min: 0),
      aiTraits: [for (final t in ai['traits'].items) TraitId(t.asString)],
    );
  }

  /// The rival as [level] plays it (DIFF-2). [maxStrength] caps the trait.
  RivalDef withLevers(DifficultyDef level, {required int maxStrength}) => RivalDef(
        id: id,
        index: index,
        name: name,
        description: description,
        predator: predator,
        arrivalMinEpoch: arrivalMinEpoch + level.rivalArrivalShift,
        arrivalMinStage: arrivalMinStage,
        arrivalMaxEpoch: arrivalMaxEpoch + level.rivalArrivalShift,
        entry: entry,
        startPopulation: startPopulation * level.rivalPopulation,
        baseLevels: level.rivalStrength == 0
            ? baseLevels
            : {...baseLevels, Traits.strength: min(maxStrength, (baseLevels[Traits.strength] ?? 0) + level.rivalStrength)},
        thinkEveryEpochs: thinkEveryEpochs,
        noise: noise,
        aiTraits: aiTraits,
      );

  final RivalId id;

  /// Species index − 1: rivals follow the player in rivals.json order (spec §1).
  final int index;
  final LocalizedText name;
  final LocalizedText description;
  final bool predator;
  final int arrivalMinEpoch;
  final Stage arrivalMinStage;
  final int arrivalMaxEpoch;

  /// Read on normal dials (RIV-2, CR-02).
  final DialFilter entry;
  final double startPopulation;
  final Map<TraitId, int> baseLevels;
  final int thinkEveryEpochs;
  final double noise;
  final List<TraitId> aiTraits;
}

// ---------------------------------------------------------------------------
// balance.json: free-mutation drawbacks and every constant of spec §4.2
// ---------------------------------------------------------------------------

/// The closed list of drawback kinds (OFFER-3).
sealed class DrawbackDef {
  const DrawbackDef({required this.id, required this.weight, required this.name, required this.description});

  factory DrawbackDef.fromJson(JsonReader j) {
    final id = DrawbackId(j['id'].asString);
    final weight = j['weight'].asDouble(above: 0);
    final name = LocalizedText.fromJson(j['name']);
    final description = LocalizedText.fromJson(j['description']);
    return switch (j['kind'].asString) {
      'upkeep_surcharge' => UpkeepSurchargeDrawback(
          id: id, weight: weight, name: name, description: description, factor: j['factor'].asDouble(above: 0)),
      'timed_modifier' => TimedModifierDrawback(
          id: id,
          weight: weight,
          name: name,
          description: description,
          key: _modifierKey(j['key']),
          factor: j['factor'].asDouble(min: 0.5, max: 1.5),
          epochs: j['epochs'].asInt(min: 1),
        ),
      'population_loss' => PopulationLossDrawback(
          id: id, weight: weight, name: name, description: description, fraction: j['fraction'].asDouble(above: 0, below: 1)),
      final k => j['kind'].fail('unknown drawback kind "$k"'),
    };
  }

  final DrawbackId id;
  final double weight;
  final LocalizedText name;
  final LocalizedText description;
}

final class UpkeepSurchargeDrawback extends DrawbackDef {
  const UpkeepSurchargeDrawback({
    required super.id,
    required super.weight,
    required super.name,
    required super.description,
    required this.factor,
  });

  final double factor;
}

final class TimedModifierDrawback extends DrawbackDef {
  const TimedModifierDrawback({
    required super.id,
    required super.weight,
    required super.name,
    required super.description,
    required this.key,
    required this.factor,
    required this.epochs,
  });

  final ModifierKey key;
  final double factor;
  final int epochs;
}

final class PopulationLossDrawback extends DrawbackDef {
  const PopulationLossDrawback({
    required super.id,
    required super.weight,
    required super.name,
    required super.description,
    required this.fraction,
  });

  final double fraction;
}

/// The levers of one difficulty level (DIFF-2): every level states them all.
final class DifficultyDef {
  const DifficultyDef({
    this.epIncome = 1,
    this.knowledgeNeeded = 1,
    this.eventChance = 1,
    this.rivalArrivalShift = 0,
    this.rivalPopulation = 1,
    this.rivalStrength = 0,
    this.playerModifiers = const {},
  });

  factory DifficultyDef.fromJson(JsonReader j) {
    j.allowOnly(const {
      'epIncome', 'knowledgeNeeded', 'eventChance', 'rivalArrivalShift', //
      'rivalPopulation', 'rivalStrength', 'playerModifiers',
    });
    final modifiers = j['playerModifiers'];
    return DifficultyDef(
      epIncome: j['epIncome'].asDouble(min: 0.5, max: 2),
      knowledgeNeeded: j['knowledgeNeeded'].asDouble(min: 0.5, max: 2),
      eventChance: j['eventChance'].asDouble(min: 0, max: 2),
      rivalArrivalShift: j['rivalArrivalShift'].asInt(min: -6, max: 6),
      rivalPopulation: j['rivalPopulation'].asDouble(min: 0.5, max: 3),
      rivalStrength: j['rivalStrength'].asInt(min: 0, max: 3),
      playerModifiers: {
        for (final k in modifiers.keys)
          ModifierKey.tryFromId(k) ?? modifiers.fail('unknown modifier key "$k"'): modifiers[k].asDouble(min: 0.5, max: 2),
      },
    );
  }

  /// The constants as written in the files.
  static const neutral = DifficultyDef();

  /// Factors, 1 = no change, except the arrival shift (epochs) and Strength
  /// (levels), 0 = no change.
  final double epIncome;
  final double knowledgeNeeded;
  final double eventChance;
  final int rivalArrivalShift;
  final double rivalPopulation;
  final int rivalStrength;

  /// Multiplied into the player species' GENE-9 modifiers, always on.
  final Map<ModifierKey, double> playerModifiers;

  bool get isNeutral => sameAs(neutral);

  bool sameAs(DifficultyDef o) =>
      epIncome == o.epIncome &&
      knowledgeNeeded == o.knowledgeNeeded &&
      eventChance == o.eventChance &&
      rivalArrivalShift == o.rivalArrivalShift &&
      rivalPopulation == o.rivalPopulation &&
      rivalStrength == o.rivalStrength &&
      playerModifiers.length == o.playerModifiers.length &&
      playerModifiers.entries.every((e) => o.playerModifiers[e.key] == e.value);
}

/// Every constant of spec §4.2, by its lowerCamelCase name (spec §1), as
/// [level] plays it: the files' own values when it is neutral (DIFF-1).
final class Balance {
  Balance._(JsonReader j, this.level)
      : contentVersion = j['contentVersion'].asString,
        tickSeconds = j['tickSeconds'].asDouble(min: 0.25, max: 2),
        ticksPerEpoch = j['ticksPerEpoch'].asInt(min: 10, max: 600),
        epochsPerEra = j['epochsPerEra'].asInt(min: 5, max: 100),
        pStart = j['pStart'].asDouble(above: 0),
        epStart = j['epStart'].asDouble(min: 0),
        kCap = j['kCap'].asDouble(above: 0),
        kRegrow = j['kRegrow'].asDouble(above: 0),
        regrowFloor = j['regrowFloor'].asDouble(above: 0, below: 1),
        gatherShare = j['gatherShare'].asDouble(above: 0, below: 1),
        u0 = j['u0'].asDouble(above: 0),
        kEff = j['kEff'].asDouble(min: 0),
        tEffLimit = j['tEffLimit'].asInt(min: 3, max: 4),
        kT = j['kT'].asDouble(min: 0, max: 1),
        fitMin = j['fitMin'].asDouble(above: 0, max: 1),
        kH = j['kH'].asDouble(min: 0, max: 1),
        kInt = j['kInt'].asDouble(min: 0),
        reachMin = j['reachMin'].asDouble(above: 0, max: 1),
        kStr = j['kStr'].asDouble(min: 0),
        kBirth = j['kBirth'].asDouble(above: 0, max: 1),
        kNatural = j['kNatural'].asDouble(min: 0, max: 1),
        kStress = j['kStress'].asDouble(min: 0, max: 1),
        kStarve = j['kStarve'].asDouble(min: 0, max: 1),
        kCoop = j['kCoop'].asDouble(min: 0, below: 0.5),
        kPred = j['kPred'].asDouble(min: 0),
        predHalf = j['predHalf'].asDouble(above: 0),
        predMaxShare = j['predMaxShare'].asDouble(min: 0, max: 1),
        kDef = j['kDef'].asDouble(min: 0),
        kPreyFood = j['kPreyFood'].asDouble(min: 0),
        kMig = j['kMig'].asDouble(min: 0),
        kMob = j['kMob'].asDouble(min: 0),
        migMargin = j['migMargin'].asDouble(min: 0, max: 1),
        migMaxShare = j['migMaxShare'].asDouble(min: 0, max: 1),
        kTransit = j['kTransit'].asDouble(min: 0),
        pFound = j['pFound'].asDouble(above: 0),
        pMin = j['pMin'].asDouble(above: 0),
        pColony = j['pColony'].asDouble(above: 0),
        crowdingCap = j['crowdingCap'].asDouble(min: 1),
        devSlots = j['devSlots'].asInt(min: 1, max: 5),
        kComplex = j['kComplex'].asDouble(min: 0),
        dropPercent = j['dropPercent'].asInt(min: 1, max: 500),
        kFree = j['kFree'].asDouble(min: 0, max: 1),
        offerAptChance = j['offerAptChance'].asDouble(min: 0, max: 1),
        offerTtlTicks = j['offerTtlTicks'].asInt(min: 1),
        offerRepeatEpochs = j['offerRepeatEpochs'].asInt(min: 0),
        kEp = j['kEp'].asDouble(min: 0) * level.epIncome,
        kHarsh = j['kHarsh'].asDouble(min: 0) * level.epIncome,
        harshMax = j['harshMax'].asInt(min: 1, max: 6),
        epColony = j['epColony'].asDouble(min: 0),
        pickupEveryTicks = j['pickupEveryTicks'].asInt(min: 10, max: 600),
        pickupChance = j['pickupChance'].asDouble(min: 0, max: 1),
        pickupTtlTicks = j['pickupTtlTicks'].asInt(min: 5, max: 600),
        pickupMaxAlive = j['pickupMaxAlive'].asInt(min: 1, max: 7),
        pickupHarshWeight = j['pickupHarshWeight'].asDouble(min: 1),
        pickupIncomeTicks = j['pickupIncomeTicks'].asDouble(min: 0),
        pickupMinEp = j['pickupMinEp'].asInt(min: 1),
        deckStartEpoch = j['deckStartEpoch'].asInt(min: 1),
        deckChance = j['deckChance'].asDouble(min: 0, max: 1) * level.eventChance,
        shiftEveryEpochs = j['shiftEveryEpochs'].asInt(min: 1),
        shiftTempChance = j['shiftTempChance'].asDouble(min: 0, max: 1),
        shiftReturnChance = j['shiftReturnChance'].asDouble(min: 0, max: 1),
        shiftMaxDrift = j['shiftMaxDrift'].asInt(min: 1, max: 2),
        rivalDevTicks = j['rivalDevTicks'].asInt(min: 1),
        socInt = j['socInt'].asInt(min: 0),
        socCoop = j['socCoop'].asInt(min: 0),
        socComm = j['socComm'].asInt(min: 0),
        cStart = j['cStart'].asDouble(min: 0, max: 1),
        cBase = j['cBase'].asDouble(min: -1, max: 1),
        kCohCoop = j['kCohCoop'].asDouble(min: 0),
        kCohComm = j['kCohComm'].asDouble(min: 0),
        kCohHunger = j['kCohHunger'].asDouble(min: 0),
        kCohSpread = j['kCohSpread'].asDouble(min: 0),
        spreadFree = j['spreadFree'].asInt(min: 1, max: 7),
        kCohRate = j['kCohRate'].asDouble(above: 0, max: 1),
        cMin = j['cMin'].asDouble(min: 0, max: 1),
        kKnow = j['kKnow'].asDouble(min: 0),
        kDecay = j['kDecay'].asDouble(min: 0, max: 1),
        kCiv = j['kCiv'].asDouble(above: 0) * level.knowledgeNeeded,
        pComplex = j['pComplex'].asDouble(above: 0),
        complexRegions = j['complexRegions'].asInt(min: 1),
        wEpoch = j['wEpoch'].asDouble(min: 0),
        wPeak = j['wPeak'].asDouble(min: 0),
        reportThreshold = j['reportThreshold'].asDouble(above: 0, max: 0.1),
        tierCost = j['tierCost'].asDoubles(length: 4, min: 0),
        epStage = _stageMap(j['epStage'], from: Stage.complexLife),
        wStage = _stageMap(j['wStage'], from: Stage.cells),
        bandEdges = j['bandEdges'].asDoubles(length: 2, min: 0),
        offerDrawbacks = [for (final d in j['offerDrawbacks'].items) DrawbackDef.fromJson(d)],
        difficulty = _difficulties(j['difficulty']),
        _source = j {
    if (offerDrawbacks.isEmpty) j['offerDrawbacks'].fail('needs at least one drawback');
    for (var i = 0; i < tierCost.length; i++) {
      if (tierCost[i] <= 0) throw ContentFormatException('${j.path}.tierCost[$i]', 'must be above 0');
    }
  }

  factory Balance.fromJson(JsonReader j) => Balance._(j, DifficultyDef.neutral);

  /// The same constants as [level] plays them (DIFF-2).
  Balance withLevers(DifficultyDef level) => Balance._(_source, level);

  final JsonReader _source;

  final String contentVersion;
  final double tickSeconds;
  final int ticksPerEpoch;
  final int epochsPerEra;
  final double pStart;
  final double epStart;
  final double kCap;
  final double kRegrow;
  final double regrowFloor;
  final double gatherShare;
  final double u0;
  final double kEff;
  final int tEffLimit;
  final double kT;
  final double fitMin;
  final double kH;
  final double kInt;
  final double reachMin;
  final double kStr;
  final double kBirth;
  final double kNatural;
  final double kStress;
  final double kStarve;
  final double kCoop;
  final double kPred;
  final double predHalf;
  final double predMaxShare;
  final double kDef;
  final double kPreyFood;
  final double kMig;
  final double kMob;
  final double migMargin;
  final double migMaxShare;
  final double kTransit;
  final double pFound;
  final double pMin;
  final double pColony;
  final double crowdingCap;
  final int devSlots;
  final double kComplex;
  final int dropPercent;
  final double kFree;
  final double offerAptChance;
  final int offerTtlTicks;
  final int offerRepeatEpochs;
  final double kEp;
  final double kHarsh;
  final int harshMax;
  final double epColony;
  final int pickupEveryTicks;
  final double pickupChance;
  final int pickupTtlTicks;
  final int pickupMaxAlive;
  final double pickupHarshWeight;
  final double pickupIncomeTicks;
  final int pickupMinEp;
  final int deckStartEpoch;
  final double deckChance;
  final int shiftEveryEpochs;
  final double shiftTempChance;
  final double shiftReturnChance;
  final int shiftMaxDrift;
  final int rivalDevTicks;
  final int socInt;
  final int socCoop;
  final int socComm;
  final double cStart;
  final double cBase;
  final double kCohCoop;
  final double kCohComm;
  final double kCohHunger;
  final double kCohSpread;
  final int spreadFree;
  final double kCohRate;
  final double cMin;
  final double kKnow;
  final double kDecay;
  final double kCiv;
  final double pComplex;
  final int complexRegions;
  final double wEpoch;
  final double wPeak;
  final double reportThreshold;

  /// Base cost per tier 1..4 (index 0 = tier 1).
  final List<double> tierCost;

  /// Stage bonus for complex_life, society, civilization (EP-2).
  final Map<Stage, double> epStage;

  /// Score per stage reached (END-2).
  final Map<Stage, double> wStage;
  final List<double> bandEdges;
  final List<DrawbackDef> offerDrawbacks;

  /// The levers of every level (DIFF-2). Rules never read them: they get an
  /// effective catalog (`ContentCatalog.effective`).
  final Map<Difficulty, DifficultyDef> difficulty;

  /// The levers these constants carry: neutral in the files' own catalog.
  final DifficultyDef level;

  /// Always-on factors of the player species (GENE-9), from [level].
  Map<ModifierKey, double> get playerModifiers => level.playerModifiers;

  int get eraTicks => ticksPerEpoch * epochsPerEra;

  DrawbackDef drawback(DrawbackId id) => offerDrawbacks.firstWhere((d) => d.id == id);
}

Map<Difficulty, DifficultyDef> _difficulties(JsonReader j) {
  j.allowOnly({for (final d in Difficulty.values) d.id});
  return {for (final d in Difficulty.values) d: DifficultyDef.fromJson(j[d.id])};
}

Map<Stage, double> _stageMap(JsonReader j, {required Stage from}) => {
      for (final s in Stage.values.skip(from.index)) s: j[s.id].asDouble(min: 0),
    };
