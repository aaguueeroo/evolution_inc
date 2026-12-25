// Run state (architecture §3.2): mutable inside lib/sim only, serializable.
// Derived values (fit, reach, need, eligibility, effective dials, G) are never
// stored here. The last tick's results are kept for the between-ticks
// snapshot; the save carries them so a resumed run shows the same sheets, but
// no rule reads them.

import '../commands.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../rng.dart';
import '../run_types.dart';
import '../sim_events.dart';

final class RegionState {
  RegionState(this.def)
      : temperature = def.temperature,
        terrain = def.terrain,
        food = def.food;

  final RegionDef def;

  /// Base dials: change only through ENV-2 and permanent event effects.
  int temperature;
  int terrain;
  int food;
  double stock = 0;

  RegionId get id => def.id;

  Map<String, Object?> toJson() =>
      {'id': id.value, 'temperature': temperature, 'terrain': terrain, 'food': food, 'stock': stock};
}

final class RouteState {
  RouteState(this.def) : open = def.open;

  final RouteDef def;
  bool open;

  RouteId get id => def.id;

  Map<String, Object?> toJson() => {'id': id.value, 'open': open};
}

/// What one tick did to a population, kept for the snapshot until the next
/// tick (architecture §9).
final class TickResult {
  TickResult.placed(double size)
      : sizeLastTick = 0,
        fed = 1,
        rate = 0,
        gathered = 0,
        foragingLoss = 0,
        privateFood = 0,
        preyFood = 0,
        takenByOthers = 0,
        causes = [Cause(CauseKind.placement, size)];

  TickResult({
    required this.sizeLastTick,
    required this.fed,
    required this.rate,
    required this.gathered,
    required this.foragingLoss,
    required this.privateFood,
    required this.preyFood,
    required this.takenByOthers,
    required this.causes,
  });

  final double sizeLastTick;
  final double fed;
  final double rate;
  final double gathered;
  final double foragingLoss;
  final double privateFood;
  final double preyFood;
  final double takenByOthers;
  final List<Cause> causes;

  factory TickResult.fromJson(Map<String, Object?> j) {
    double d(String k) => (j[k]! as num).toDouble();
    return TickResult(
      sizeLastTick: d('sizeLastTick'),
      fed: d('fed'),
      rate: d('rate'),
      gathered: d('gathered'),
      foragingLoss: d('foragingLoss'),
      privateFood: d('privateFood'),
      preyFood: d('preyFood'),
      takenByOthers: d('takenByOthers'),
      causes: [for (final c in j['causes']! as List) Cause.fromJson((c as Map).cast<String, Object?>())],
    );
  }

  Map<String, Object?> toJson() => {
        'sizeLastTick': sizeLastTick,
        'fed': fed,
        'rate': rate,
        'gathered': gathered,
        'foragingLoss': foragingLoss,
        'privateFood': privateFood,
        'preyFood': preyFood,
        'takenByOthers': takenByOthers,
        'causes': [for (final c in causes) c.toJson()],
      };
}

/// Key of a cause in a population's pending report (`kind` or `kind:ref`).
String causeKey(CauseKind kind, String? ref) => ref == null ? kind.id : '${kind.id}:$ref';

Cause causeFromKey(String key, double amount) {
  final i = key.indexOf(':');
  return i < 0 ? Cause(CauseKind.fromId(key), amount) : Cause(CauseKind.fromId(key.substring(0, i)), amount, key.substring(i + 1));
}

final class Population {
  Population({required this.region, required this.size, this.settled = false, double? reportedSize})
      : reportedSize = reportedSize ?? 0;

  final RegionDef region;
  double size;
  bool settled;

  /// CAUSE-2: size at the last report and causes accumulated since.
  double reportedSize;
  final Map<String, double> pending = {};

  /// The last tick's results (transient).
  TickResult? last;

  /// [last], or null while the population hasn't lived a whole tick: what
  /// [last] says of the one it was placed or founded in is not a meal.
  TickResult? get lastLived => (last?.sizeLastTick ?? 0) > 0 ? last : null;

  void addCause(CauseKind kind, double amount, [String? ref]) {
    if (amount == 0) return;
    final k = causeKey(kind, ref);
    pending[k] = (pending[k] ?? 0) + amount;
  }

  Map<String, Object?> toJson() => {
        'region': region.id.value,
        'size': size,
        'settled': settled,
        'reportedSize': reportedSize,
        'pending': {for (final k in (pending.keys.toList()..sort())) k: pending[k]},
        if (last != null) 'last': last!.toJson(),
      };
}

final class GeneProgress {
  GeneProgress.develop(GeneId this.gene, this.ticksLeft, this.source)
      : trait = null,
        drop = false,
        total = ticksLeft;

  GeneProgress.drop(GeneId this.gene, this.ticksLeft)
      : trait = null,
        drop = true,
        source = ProgressSource.bought,
        total = ticksLeft;

  /// A rival's new level (rivals have no trees, spec §8.3).
  GeneProgress.rivalTrait(TraitId this.trait, this.ticksLeft, this.source)
      : gene = null,
        drop = false,
        total = ticksLeft;

  GeneProgress._(this.gene, this.trait, this.drop, this.ticksLeft, this.total, this.source);

  factory GeneProgress.fromJson(Map<String, Object?> j) => GeneProgress._(
        j['gene'] == null ? null : GeneId(j['gene']! as String),
        j['trait'] == null ? null : TraitId(j['trait']! as String),
        j['kind'] == 'drop',
        j['ticksLeft']! as int,
        (j['total'] ?? j['ticksLeft'])! as int,
        ProgressSource.fromId(j['source']! as String),
      );

  final GeneId? gene;
  final TraitId? trait;
  final bool drop;
  int ticksLeft;

  /// The full duration, for progress display.
  final int total;
  final ProgressSource source;

  /// 0..1 done.
  double get done => total <= 0 ? 1 : 1 - ticksLeft / total;

  Map<String, Object?> toJson() => {
        if (gene != null) 'gene': gene!.value,
        if (trait != null) 'trait': trait!.value,
        'kind': drop ? 'drop' : 'develop',
        'ticksLeft': ticksLeft,
        'total': total,
        'source': source.id,
      };
}

final class TimedModifier {
  const TimedModifier(this.key, this.factor, this.untilEpoch);

  factory TimedModifier.fromJson(Map<String, Object?> j) => TimedModifier(
      ModifierKey.tryFromId(j['key']! as String)!, (j['factor']! as num).toDouble(), j['untilEpoch']! as int);

  final ModifierKey key;
  final double factor;

  /// Active while the epoch is below this.
  final int untilEpoch;

  Map<String, Object?> toJson() => {'key': key.id, 'factor': factor, 'untilEpoch': untilEpoch};
}

final class SpeciesState {
  SpeciesState.player(OriginDef this.origin)
      : id = SpeciesId.player,
        index = 0,
        rival = null,
        baseLevels = {origin.traitBias: 1};

  SpeciesState.rival(RivalDef this.rival)
      : id = SpeciesId(rival.id.value),
        index = rival.index + 1,
        origin = null,
        baseLevels = Map.of(rival.baseLevels);

  final SpeciesId id;

  /// The player is 0; rivals follow in rivals.json order (spec §1).
  final int index;
  final OriginDef? origin;
  final RivalDef? rival;

  /// Origin bias (player) or the rival's levels, raised by its AI.
  final Map<TraitId, int> baseLevels;

  /// Player genes owned or dropping, in the order they became owned (GENE-7).
  final List<GeneId> owned = [];
  final Map<GeneId, double> surcharges = {};
  final List<GeneProgress> progress = [];
  final List<TimedModifier> modifiers = [];

  /// Kept in region content order.
  final List<Population> populations = [];

  bool get isPlayer => rival == null;

  bool isDeveloping(GeneId gene) => progress.any((p) => p.gene == gene && !p.drop);

  /// Owned (dropping included) or developing.
  bool hasOrDevelops(GeneId gene) => owned.contains(gene) || isDeveloping(gene);

  Population? populationIn(RegionId region) {
    for (final p in populations) {
      if (p.region.id == region) return p;
    }
    return null;
  }

  Population addPopulation(RegionDef region, double size) {
    final p = Population(region: region, size: size);
    final i = populations.indexWhere((x) => x.region.index > region.index);
    populations.insert(i < 0 ? populations.length : i, p);
    return p;
  }

  double get total => sumAscending(populations.map((p) => p.size));

  /// A copy of all that the player's genome comes from, with no populations
  /// and nothing developing: for trying a change on (PREVIEW-1).
  SpeciesState genomeCopy() => SpeciesState.player(origin!)
    ..baseLevels.addAll(baseLevels)
    ..owned.addAll(owned)
    ..surcharges.addAll(surcharges)
    ..modifiers.addAll(modifiers);

  Map<String, Object?> toJson() => {
        'id': id.value,
        'baseLevels': {for (final k in (baseLevels.keys.toList()..sort((a, b) => a.value.compareTo(b.value)))) k.value: baseLevels[k]},
        'owned': [for (final g in owned) g.value],
        'surcharges': {for (final e in surcharges.entries) e.key.value: e.value},
        'progress': [for (final p in progress) p.toJson()],
        'modifiers': [for (final m in modifiers) m.toJson()],
        'populations': [for (final p in populations) p.toJson()],
      };
}

final class PendingOffer {
  const PendingOffer(this.gene, this.drawback, this.expiresAt);

  factory PendingOffer.fromJson(Map<String, Object?> j) =>
      PendingOffer(GeneId(j['gene']! as String), DrawbackId(j['drawback']! as String), j['expiresAt']! as int);

  final GeneId gene;
  final DrawbackId drawback;
  final int expiresAt;

  Map<String, Object?> toJson() => {'gene': gene.value, 'drawback': drawback.value, 'expiresAt': expiresAt};
}

/// EP waiting on a region for the player to collect (spec PICK).
final class Pickup {
  const Pickup({required this.id, required this.region, required this.kind, required this.value, required this.expiresAt});

  factory Pickup.fromJson(Map<String, Object?> j) => Pickup(
        id: j['id']! as int,
        region: RegionId(j['region']! as String),
        kind: PickupKind.fromId(j['kind']! as String),
        value: (j['value']! as num).toDouble(),
        expiresAt: j['expiresAt']! as int,
      );

  final int id;
  final RegionId region;
  final PickupKind kind;

  /// EP, a whole number.
  final double value;

  /// It can be collected before every tick below this.
  final int expiresAt;

  Map<String, Object?> toJson() =>
      {'id': id, 'region': region.value, 'kind': kind.id, 'value': value, 'expiresAt': expiresAt};
}

final class PlayerState {
  PlayerState({required this.ep});

  double ep;

  /// Sticky reveal (GENE-3); iterated in content order only.
  final Set<GeneId> revealed = {};
  final Set<RegionId> regionsEverSettled = {};
  PendingOffer? offer;

  /// Genes the player declined, and the epoch of the last time (OFFER-1).
  final Map<GeneId, int> declined = {};

  /// On the map now, in order of appearance; at most one per region.
  final List<Pickup> pickups = [];
  int nextPickup = 1;

  /// Puts a pickup on [region] during tick [tick], collectable before each of
  /// the next [ttlTicks] ticks (PICK-1, PICK-2).
  PickupAppeared addPickup(PickupKind kind, RegionId region, double value, {required int tick, required int ttlTicks}) {
    final p = Pickup(id: nextPickup++, region: region, kind: kind, value: value, expiresAt: tick + 1 + ttlTicks);
    pickups.add(p);
    return PickupAppeared(p.id, region, kind, value, p.expiresAt);
  }

  /// Pays [p] and takes it off the map: tapped, or by itself ([auto]).
  PickupCollected collect(Pickup p, {required bool auto}) {
    pickups.remove(p);
    ep += p.value;
    return PickupCollected(p.id, p.region, p.kind, p.value, auto: auto);
  }
}

final class SocietyState {
  SocietyState({required this.status, required this.cohesion, required this.knowledge});

  SocietyStatus status;
  double cohesion;
  double knowledge;

  Map<String, Object?> toJson() => {'status': status.id, 'cohesion': cohesion, 'knowledge': knowledge};
}

final class EventInstance {
  EventInstance({required this.id, required this.def, required this.target, required this.startEpoch, required this.phase});

  final int id;
  final EventDef def;
  final EventTargetRef target;
  final int startEpoch;
  EventPhase phase;

  int get endEpoch => startEpoch + def.durationEpochs;

  Map<String, Object?> toJson() => {
        'id': id,
        'event': def.id.value,
        'target': target.toJson(),
        'startEpoch': startEpoch,
        'endEpoch': endEpoch,
        'phase': phase.id,
      };
}

final class DeckRecord {
  DeckRecord({this.drawn = 0, this.availableFrom = 0});

  int drawn;
  int availableFrom;
}

final class RivalSlot {
  RivalSlot(this.def);

  final RivalDef def;
  RivalStatus status = RivalStatus.notScheduled;
  int? arrivesAt;
  int? nextThinkEpoch;

  Map<String, Object?> toJson() =>
      {'rival': def.id.value, 'status': status.id, 'arrivesAt': arrivesAt, 'nextThinkEpoch': nextThinkEpoch};
}

final class ScoreCard {
  double peakPopulation = 0;
  int epochsSurvived = 0;
  bool civilizationReached = false;

  Map<String, Object?> toJson() =>
      {'peakPopulation': peakPopulation, 'epochsSurvived': epochsSurvived, 'civilizationReached': civilizationReached};
}

final class LogEntry {
  const LogEntry(this.tick, this.event);

  final int tick;
  final SimEvent event;

  Map<String, Object?> toJson() => {'tick': tick, 'event': event.toJson()};
}

final class RunState {
  RunState({
    required this.seed,
    required this.origin,
    required this.difficulty,
    required this.regions,
    required this.routes,
    required this.species,
    required this.player,
    required this.rivals,
    required this.deck,
    required this.rng,
  });

  final int seed;
  final OriginDef origin;

  /// Chosen before the run; for labels and records only (DIFF-1).
  final Difficulty difficulty;
  int tick = 0;
  RunStatus status = RunStatus.awaitingPlacement;
  Stage stage = Stage.cells;
  RunOutcome? outcome;
  int? finalScore;
  Tier? tier;

  final List<RegionState> regions;
  final List<RouteState> routes;

  /// Player at index 0, then every rival (present or not) in content order.
  final List<SpeciesState> species;
  final PlayerState player;
  SocietyState? society;
  final List<EventInstance> events = [];
  final Map<EventId, DeckRecord> deck;
  final List<RivalSlot> rivals;
  final ScoreCard score = ScoreCard();
  final List<LogEntry> log = [];
  final List<LoggedCommand> commandLog = [];
  final RngStreams rng;
  int nextEventInstance = 1;

  /// EP earned per tick at the last tick, by source (for the snapshot's EP
  /// income; saved). No later tick reads them: PICK-2 reads the ones T9 just
  /// wrote.
  double lastEpFromPopulation = 0;
  double lastEpFromHarsh = 0;

  SpeciesState get playerSpecies => species[0];

  RegionState region(RegionId id) => regions.firstWhere((r) => r.id == id);

  RouteState route(RouteId id) => routes.firstWhere((r) => r.id == id);

  int epochOf(int tick, int ticksPerEpoch) => tick ~/ ticksPerEpoch;

  /// The world part of the state: what no command may change (A4, §15).
  Map<String, Object?> worldJson() => {
        'regions': [for (final r in regions) r.toJson()],
        'routes': [for (final r in routes) r.toJson()],
        'events': [for (final e in events) e.toJson()],
        'deck': [
          for (final e in deck.entries) {'event': e.key.value, 'drawn': e.value.drawn, 'availableFrom': e.value.availableFrom},
        ],
        'rivals': [for (final r in rivals) r.toJson()],
      };
}
