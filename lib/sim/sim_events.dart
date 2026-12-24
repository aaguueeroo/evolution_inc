// Outputs of the simulation (architecture §8): one list per step or submit.
// Every population and condition change carries cause tags that add up to the
// change (spec CAUSE-1).

import 'commands.dart';
import 'ids.dart';
import 'run_types.dart';

/// The closed list of cause tags (CAUSE-1).
enum CauseKind {
  births('births'),
  natural('natural'),
  heat('heat'),
  cold('cold'),
  hunger('hunger'),
  predation('predation'),
  event('event'),
  migrationIn('migration_in'),
  migrationOut('migration_out'),
  transit('transit'),
  dwindled('dwindled'),
  mutation('mutation'),
  placement('placement'),
  climateShift('climate_shift'),
  globalClimate('global_climate');

  const CauseKind(this.id);

  final String id;

  static CauseKind fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// One tagged amount. [ref] names the species, region or event it refers to.
final class Cause {
  const Cause(this.kind, this.amount, [this.ref]);

  factory Cause.fromJson(Map<String, Object?> j) =>
      Cause(CauseKind.fromId(j['kind']! as String), (j['amount']! as num).toDouble(), j['ref'] as String?);

  final CauseKind kind;
  final double amount;
  final String? ref;

  Map<String, Object?> toJson() => {'kind': kind.id, 'amount': amount, if (ref != null) 'ref': ref};

  @override
  bool operator ==(Object other) => other is Cause && other.kind == kind && other.amount == amount && other.ref == ref;

  @override
  int get hashCode => Object.hash(kind, amount, ref);
}

/// Where an event instance acts.
final class EventTargetRef {
  const EventTargetRef.world()
      : region = null,
        route = null,
        allRegions = false,
        regions = null;
  const EventTargetRef.region(RegionId this.region)
      : route = null,
        allRegions = false,
        regions = null;

  /// Every region, or with [regions] only those that passed the target's
  /// filter when it was chosen (EVT-1: never re-checked while it runs).
  const EventTargetRef.allRegions([this.regions])
      : region = null,
        route = null,
        allRegions = true;
  const EventTargetRef.route(RouteId this.route)
      : region = null,
        allRegions = false,
        regions = null;

  factory EventTargetRef.fromJson(Map<String, Object?> j) => switch (j['kind']) {
        'region' => EventTargetRef.region(RegionId(j['region']! as String)),
        'all_regions' => EventTargetRef.allRegions(
            j['regions'] == null ? null : [for (final r in j['regions']! as List) RegionId(r as String)],
          ),
        'route' => EventTargetRef.route(RouteId(j['route']! as String)),
        _ => const EventTargetRef.world(),
      };

  final RegionId? region;
  final RouteId? route;
  final bool allRegions;
  final List<RegionId>? regions;

  /// The whole world, not a list of its regions.
  bool get isWorld => region == null && route == null && !allRegions;

  /// Whether this target covers region [r].
  bool hits(RegionId r) => region == r || (allRegions && (regions?.contains(r) ?? true));

  Map<String, Object?> toJson() => region != null
      ? {'kind': 'region', 'region': region!.value}
      : route != null
          ? {'kind': 'route', 'route': route!.value}
          : allRegions
              ? {'kind': 'all_regions', if (regions != null) 'regions': [for (final r in regions!) r.value]}
              : {'kind': 'world'};

  @override
  bool operator ==(Object other) =>
      other is EventTargetRef &&
      other.region == region &&
      other.route == route &&
      other.allRegions == allRegions &&
      _sameRegions(other.regions, regions);

  @override
  int get hashCode => Object.hash(region, route, allRegions, regions == null ? null : Object.hashAll(regions!));

  static bool _sameRegions(List<RegionId>? a, List<RegionId>? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

sealed class SimEvent {
  const SimEvent();

  /// Reads an event written by [toJson] (the save's log, architecture §11).
  factory SimEvent.fromJson(Map<String, Object?> j) {
    String str(String k) => j[k]! as String;
    int integer(String k) => j[k]! as int;
    double dbl(String k) => (j[k]! as num).toDouble();
    Map<String, Object?> map(String k) => (j[k]! as Map).cast<String, Object?>();
    List<Cause> causes(String k) => [for (final c in j[k]! as List) Cause.fromJson((c as Map).cast<String, Object?>())];
    EventTargetRef target() => EventTargetRef.fromJson(map('target'));
    return switch (j['type']) {
      'life_placed' => LifePlaced(RegionId(str('region')), dbl('size')),
      'epoch_started' => EpochStarted(integer('epoch')),
      'population_changed' =>
        PopulationChanged(RegionId(str('region')), SpeciesId(str('species')), dbl('from'), dbl('to'), causes('causes')),
      'region_settled' =>
        RegionSettled(RegionId(str('region')), SpeciesId(str('species')), firstTimeForPlayer: j['firstTimeForPlayer']! as bool),
      'region_lost' => RegionLost(RegionId(str('region')), SpeciesId(str('species')), causes('causes')),
      'gene_revealed' => GeneRevealed(GeneId(str('gene'))),
      'gene_development_started' =>
        GeneDevelopmentStarted(GeneId(str('gene')), dbl('cost'), integer('ticks'), ProgressSource.fromId(str('cause'))),
      'gene_developed' => GeneDeveloped(SpeciesId(str('species')), str('target'), ProgressSource.fromId(str('cause'))),
      'gene_drop_started' => GeneDropStarted(GeneId(str('gene')), integer('ticks')),
      'gene_dropped' => GeneDropped(GeneId(str('gene'))),
      'offer_made' => OfferMade(GeneId(str('gene')), DrawbackId(str('drawback')), integer('expiresAt')),
      'offer_resolved' => OfferResolved(GeneId(str('gene')), OfferResult.fromId(str('result'))),
      'ep_bonus' => EpBonus(dbl('amount'), EpBonusReason.fromId(str('reason')), str('ref')),
      'pickup_appeared' => PickupAppeared(
          integer('pickup'), RegionId(str('region')), PickupKind.fromId(str('kind')), dbl('value'), integer('expiresAt')),
      'pickup_collected' => PickupCollected(
          integer('pickup'), RegionId(str('region')), PickupKind.fromId(str('kind')), dbl('value'), auto: j['auto']! as bool),
      'pickup_expired' =>
        PickupExpired(integer('pickup'), RegionId(str('region')), PickupKind.fromId(str('kind')), dbl('value')),
      'event_warned' => EventWarned(integer('instance'), EventId(str('event')), target(), integer('startsAtEpoch')),
      'event_started' => EventStarted(integer('instance'), EventId(str('event')), target()),
      'event_ended' => EventEnded(integer('instance'), EventId(str('event')), target()),
      'conditions_changed' => ConditionsChanged(
          j['region'] == null ? null : RegionId(str('region')),
          Dial.fromId(str('dial')),
          integer('from'),
          integer('to'),
          Cause.fromJson(map('cause')),
        ),
      'route_changed' => RouteChanged(RouteId(str('route')), open: j['open']! as bool, cause: Cause.fromJson(map('cause'))),
      'rival_warned' => RivalWarned(RivalId(str('rival')), integer('arrivesAtEpoch')),
      'rival_arrived' => RivalArrived(RivalId(str('rival')), RegionId(str('region'))),
      'rival_evolved' =>
        RivalEvolved(RivalId(str('rival')), TraitId(str('trait')), integer('level'), ProgressSource.fromId(str('cause'))),
      'stage_reached' => StageReached(Stage.fromId(str('stage'))),
      'society_state_changed' => SocietyStateChanged(
          j['from'] == null ? null : SocietyStatus.fromId(str('from')),
          SocietyStatus.fromId(str('to')),
        ),
      'civilization_reached' => CivilizationReached(integer('tick')),
      'species_extinct' => SpeciesExtinct(SpeciesId(str('species'))),
      'command_rejected' =>
        CommandRejected(Command.fromJson(map('command')), RejectionReason.fromId(str('reason')), j['ref'] as String?),
      'run_ended' => RunEnded(RunOutcome.fromId(str('outcome')), Tier.fromId(str('tier')), integer('score')),
      final t => throw FormatException('unknown event type $t'),
    };
  }

  String get type;
  Map<String, Object?> get fields;

  Map<String, Object?> toJson() => {'type': type, ...fields};

  /// Whether the run's bounded log keeps it for the event-log screen
  /// (architecture §8).
  bool get significant => true;
}

final class LifePlaced extends SimEvent {
  const LifePlaced(this.region, this.size);
  final RegionId region;
  final double size;
  @override
  String get type => 'life_placed';
  @override
  Map<String, Object?> get fields => {'region': region.value, 'size': size};
}

final class EpochStarted extends SimEvent {
  const EpochStarted(this.epoch);
  final int epoch;
  @override
  String get type => 'epoch_started';
  @override
  Map<String, Object?> get fields => {'epoch': epoch};
  @override
  bool get significant => false;
}

final class PopulationChanged extends SimEvent {
  const PopulationChanged(this.region, this.species, this.from, this.to, this.causes);
  final RegionId region;
  final SpeciesId species;
  final double from;
  final double to;
  final List<Cause> causes;
  @override
  String get type => 'population_changed';
  @override
  Map<String, Object?> get fields => {
        'region': region.value,
        'species': species.value,
        'from': from,
        'to': to,
        'causes': [for (final c in causes) c.toJson()],
      };

  /// Only the player's populations go in the log; rivals' show through
  /// their arrivals, spread and the causes of the player's changes.
  @override
  bool get significant => species == SpeciesId.player;
}

final class RegionSettled extends SimEvent {
  const RegionSettled(this.region, this.species, {required this.firstTimeForPlayer});
  final RegionId region;
  final SpeciesId species;
  final bool firstTimeForPlayer;
  @override
  String get type => 'region_settled';
  @override
  Map<String, Object?> get fields =>
      {'region': region.value, 'species': species.value, 'firstTimeForPlayer': firstTimeForPlayer};
}

final class RegionLost extends SimEvent {
  const RegionLost(this.region, this.species, this.causes);
  final RegionId region;
  final SpeciesId species;
  final List<Cause> causes;
  @override
  String get type => 'region_lost';
  @override
  Map<String, Object?> get fields => {
        'region': region.value,
        'species': species.value,
        'causes': [for (final c in causes) c.toJson()],
      };
}

final class GeneRevealed extends SimEvent {
  const GeneRevealed(this.gene);
  final GeneId gene;
  @override
  String get type => 'gene_revealed';
  @override
  Map<String, Object?> get fields => {'gene': gene.value};
  @override
  bool get significant => false;
}

final class GeneDevelopmentStarted extends SimEvent {
  const GeneDevelopmentStarted(this.gene, this.cost, this.ticks, this.cause);
  final GeneId gene;
  final double cost;
  final int ticks;
  final ProgressSource cause;
  @override
  String get type => 'gene_development_started';
  @override
  Map<String, Object?> get fields => {'gene': gene.value, 'cost': cost, 'ticks': ticks, 'cause': cause.id};
}

/// [target] is a gene id for the player, a trait id for a rival.
final class GeneDeveloped extends SimEvent {
  const GeneDeveloped(this.species, this.target, this.cause);
  final SpeciesId species;
  final String target;
  final ProgressSource cause;
  @override
  String get type => 'gene_developed';
  @override
  Map<String, Object?> get fields => {'species': species.value, 'target': target, 'cause': cause.id};
}

final class GeneDropStarted extends SimEvent {
  const GeneDropStarted(this.gene, this.ticks);
  final GeneId gene;
  final int ticks;
  @override
  String get type => 'gene_drop_started';
  @override
  Map<String, Object?> get fields => {'gene': gene.value, 'ticks': ticks};
}

final class GeneDropped extends SimEvent {
  const GeneDropped(this.gene);
  final GeneId gene;
  @override
  String get type => 'gene_dropped';
  @override
  Map<String, Object?> get fields => {'gene': gene.value};
}

final class OfferMade extends SimEvent {
  const OfferMade(this.gene, this.drawback, this.expiresAt);
  final GeneId gene;
  final DrawbackId drawback;
  final int expiresAt;
  @override
  String get type => 'offer_made';
  @override
  Map<String, Object?> get fields => {'gene': gene.value, 'drawback': drawback.value, 'expiresAt': expiresAt};
}

final class OfferResolved extends SimEvent {
  const OfferResolved(this.gene, this.result);
  final GeneId gene;
  final OfferResult result;
  @override
  String get type => 'offer_resolved';
  @override
  Map<String, Object?> get fields => {'gene': gene.value, 'result': result.id};
}

enum EpBonusReason {
  stage('stage'),

  /// Paid at settlement before pickups (CR-07): only old saves' logs have it.
  colony('colony');

  const EpBonusReason(this.id);
  final String id;

  static EpBonusReason fromId(String id) => values.firstWhere((v) => v.id == id);
}

final class EpBonus extends SimEvent {
  const EpBonus(this.amount, this.reason, this.ref);
  final double amount;
  final EpBonusReason reason;
  final String ref;
  @override
  String get type => 'ep_bonus';
  @override
  Map<String, Object?> get fields => {'amount': amount, 'reason': reason.id, 'ref': ref};
}

/// A pickup came, was collected or faded (spec PICK). The map shows them;
/// none goes in the log.
sealed class PickupEvent extends SimEvent {
  const PickupEvent(this.pickup, this.region, this.kind, this.value);
  final int pickup;
  final RegionId region;
  final PickupKind kind;
  final double value;
  @override
  Map<String, Object?> get fields => {'pickup': pickup, 'region': region.value, 'kind': kind.id, 'value': value};
  @override
  bool get significant => false;
}

final class PickupAppeared extends PickupEvent {
  const PickupAppeared(super.pickup, super.region, super.kind, super.value, this.expiresAt);
  final int expiresAt;
  @override
  String get type => 'pickup_appeared';
  @override
  Map<String, Object?> get fields => {...super.fields, 'expiresAt': expiresAt};
}

/// [auto]: its time was up and it paid itself (new-region pickups).
final class PickupCollected extends PickupEvent {
  const PickupCollected(super.pickup, super.region, super.kind, super.value, {required this.auto});
  final bool auto;
  @override
  String get type => 'pickup_collected';
  @override
  Map<String, Object?> get fields => {...super.fields, 'auto': auto};
}

final class PickupExpired extends PickupEvent {
  const PickupExpired(super.pickup, super.region, super.kind, super.value);
  @override
  String get type => 'pickup_expired';
}

final class EventWarned extends SimEvent {
  const EventWarned(this.instance, this.event, this.target, this.startsAtEpoch);
  final int instance;
  final EventId event;
  final EventTargetRef target;
  final int startsAtEpoch;
  @override
  String get type => 'event_warned';
  @override
  Map<String, Object?> get fields =>
      {'instance': instance, 'event': event.value, 'target': target.toJson(), 'startsAtEpoch': startsAtEpoch};
}

final class EventStarted extends SimEvent {
  const EventStarted(this.instance, this.event, this.target);
  final int instance;
  final EventId event;
  final EventTargetRef target;
  @override
  String get type => 'event_started';
  @override
  Map<String, Object?> get fields => {'instance': instance, 'event': event.value, 'target': target.toJson()};
}

final class EventEnded extends SimEvent {
  const EventEnded(this.instance, this.event, this.target);
  final int instance;
  final EventId event;
  final EventTargetRef target;
  @override
  String get type => 'event_ended';
  @override
  Map<String, Object?> get fields => {'instance': instance, 'event': event.value, 'target': target.toJson()};
}

/// A dial changed. [region] is null for the global climate `G`.
final class ConditionsChanged extends SimEvent {
  const ConditionsChanged(this.region, this.dial, this.from, this.to, this.cause);
  final RegionId? region;
  final Dial dial;
  final int from;
  final int to;
  final Cause cause;
  @override
  String get type => 'conditions_changed';
  @override
  Map<String, Object?> get fields =>
      {'region': region?.value, 'dial': dial.id, 'from': from, 'to': to, 'cause': cause.toJson()};
}

final class RouteChanged extends SimEvent {
  const RouteChanged(this.route, {required this.open, required this.cause});
  final RouteId route;
  final bool open;
  final Cause cause;
  @override
  String get type => 'route_changed';
  @override
  Map<String, Object?> get fields => {'route': route.value, 'open': open, 'cause': cause.toJson()};
}

final class RivalWarned extends SimEvent {
  const RivalWarned(this.rival, this.arrivesAtEpoch);
  final RivalId rival;
  final int arrivesAtEpoch;
  @override
  String get type => 'rival_warned';
  @override
  Map<String, Object?> get fields => {'rival': rival.value, 'arrivesAtEpoch': arrivesAtEpoch};
}

final class RivalArrived extends SimEvent {
  const RivalArrived(this.rival, this.region);
  final RivalId rival;
  final RegionId region;
  @override
  String get type => 'rival_arrived';
  @override
  Map<String, Object?> get fields => {'rival': rival.value, 'region': region.value};
}

final class RivalEvolved extends SimEvent {
  const RivalEvolved(this.rival, this.trait, this.level, this.cause);
  final RivalId rival;
  final TraitId trait;
  final int level;
  final ProgressSource cause;
  @override
  String get type => 'rival_evolved';
  @override
  Map<String, Object?> get fields => {'rival': rival.value, 'trait': trait.value, 'level': level, 'cause': cause.id};
}

final class StageReached extends SimEvent {
  const StageReached(this.stage);
  final Stage stage;
  @override
  String get type => 'stage_reached';
  @override
  Map<String, Object?> get fields => {'stage': stage.id};
}

final class SocietyStateChanged extends SimEvent {
  const SocietyStateChanged(this.from, this.to);
  final SocietyStatus? from;
  final SocietyStatus to;
  @override
  String get type => 'society_state_changed';
  @override
  Map<String, Object?> get fields => {'from': from?.id, 'to': to.id};
}

final class CivilizationReached extends SimEvent {
  const CivilizationReached(this.tick);
  final int tick;
  @override
  String get type => 'civilization_reached';
  @override
  Map<String, Object?> get fields => {'tick': tick};
}

final class SpeciesExtinct extends SimEvent {
  const SpeciesExtinct(this.species);
  final SpeciesId species;
  @override
  String get type => 'species_extinct';
  @override
  Map<String, Object?> get fields => {'species': species.value};
}

final class CommandRejected extends SimEvent {
  const CommandRejected(this.command, this.reason, [this.ref]);
  final Command command;
  final RejectionReason reason;
  final String? ref;
  @override
  String get type => 'command_rejected';
  @override
  Map<String, Object?> get fields => {'command': command.toJson(), 'reason': reason.id, if (ref != null) 'ref': ref};
  @override
  bool get significant => false;
}

final class RunEnded extends SimEvent {
  const RunEnded(this.outcome, this.tier, this.score);
  final RunOutcome outcome;
  final Tier tier;
  final int score;
  @override
  String get type => 'run_ended';
  @override
  Map<String, Object?> get fields => {'outcome': outcome.id, 'tier': tier.id, 'score': score};
}
