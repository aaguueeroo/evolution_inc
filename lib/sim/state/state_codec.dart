// RunState ↔ save JSON (architecture §11).

import '../commands.dart';
import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../rng.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';

const int saveSchemaVersion = 4;

Map<String, Object?> encodeRun(RunState s, ContentCatalog c, {required String engineVersion}) {
  final revealed = [
    for (final g in c.genes)
      if (s.player.revealed.contains(g.id)) g.id.value,
  ];
  final settled = [
    for (final r in c.regions)
      if (s.player.regionsEverSettled.contains(r.id)) r.id.value,
  ];
  return {
    'format': saveFormat,
    'schemaVersion': saveSchemaVersion,
    'engineVersion': engineVersion,
    'contentVersion': c.contentVersion,
    'contentHash': c.contentHash,
    'seed': s.seed,
    'origin': s.origin.id.value,
    'difficulty': s.difficulty.id,
    'tick': s.tick,
    'ticksPerEpoch': c.balance.ticksPerEpoch,
    'rng': s.rng.toJson(),
    'run': {
      'status': s.status.id,
      'stage': s.stage.id,
      'outcome': s.outcome?.id,
      'tier': s.tier?.id,
      'score': s.finalScore,
      'nextEventInstance': s.nextEventInstance,
    },
    'world': {
      'regions': [for (final r in s.regions) r.toJson()],
      'routes': [for (final r in s.routes) r.toJson()],
    },
    'species': [for (final sp in s.species) sp.toJson()],
    'player': {
      'ep': s.player.ep,
      'revealed': revealed,
      'regionsEverSettled': settled,
      'offer': s.player.offer?.toJson(),
      'declined': {
        for (final g in c.genes) g.id.value: ?s.player.declined[g.id],
      },
      'nextPickup': s.player.nextPickup,
      'pickups': [for (final p in s.player.pickups) p.toJson()],
      'epIncome': {'population': s.lastEpFromPopulation, 'harsh': s.lastEpFromHarsh},
    },
    'society': s.society?.toJson(),
    'events': [for (final e in s.events) e.toJson()],
    'deck': [
      for (final e in c.events)
        if (s.deck[e.id] case final d?) {'event': e.id.value, 'drawn': d.drawn, 'availableFrom': d.availableFrom},
    ],
    'rivals': [for (final r in s.rivals) r.toJson()],
    'score': s.score.toJson(),
    'log': [for (final l in s.log) l.toJson()],
    'commandLog': [for (final l in s.commandLog) l.toJson()],
  };
}

const String saveFormat = 'evolution-inc-run';

/// A save that can't continue under the installed content: an id it names
/// no longer exists, or the world's regions and routes changed (§11.3).
final class SaveIncompatible implements Exception {
  const SaveIncompatible(this.reason);

  final String reason;

  @override
  String toString() => 'SaveIncompatible: $reason';
}

/// The level a current-schema save was played at. Throws [SaveIncompatible]
/// for one this engine doesn't know.
Difficulty decodeDifficulty(Map<String, Object?> j) {
  final id = j['difficulty']! as String;
  return Difficulty.tryFromId(id) ?? (throw SaveIncompatible('difficulty $id no longer exists'));
}

/// Rebuilds the run state of a current-schema save under [c], the content as
/// the save's level plays it ([decodeDifficulty], DIFF-1). Throws
/// [SaveIncompatible] when an id is gone and [FormatException] (or a type
/// error) when the file is not a save. A deck event or a rival the save
/// doesn't know starts fresh, as at run start (§11.3).
RunState decodeRun(Map<String, Object?> j, ContentCatalog c) {
  T known<T>(T? value, String what) => value ?? (throw SaveIncompatible('$what no longer exists'));
  Map<String, Object?> obj(Object? v) => (v! as Map).cast<String, Object?>();
  List<Map<String, Object?>> objs(Object? v) => [for (final x in (v as List?) ?? const []) obj(x)];
  double dbl(Object? v) => (v! as num).toDouble();
  GeneId gene(Object? v) => known(c.geneById[GeneId(v! as String)], 'gene $v').id;
  TraitId trait(Object? v) => known(c.traitById[TraitId(v! as String)], 'trait $v').id;
  RegionDef region(Object? v) => known(c.regionById[RegionId(v! as String)], 'region $v');

  final seed = j['seed']! as int;
  final origin = known(c.originById[OriginId(j['origin']! as String)], 'origin ${j['origin']}');
  final world = obj(j['world']);

  // The world: the same regions and routes, with their saved values.
  final savedRegions = {for (final r in objs(world['regions'])) r['id']! as String: r};
  final savedRoutes = {for (final r in objs(world['routes'])) r['id']! as String: r};
  if (savedRegions.length != c.regions.length || savedRoutes.length != c.routes.length) {
    throw const SaveIncompatible('the world has different regions or routes');
  }
  final regions = [
    for (final def in c.regions)
      () {
        final r = known(savedRegions[def.id.value], 'region ${def.id.value}');
        return RegionState(def)
          ..temperature = r['temperature']! as int
          ..terrain = r['terrain']! as int
          ..food = r['food']! as int
          ..stock = dbl(r['stock']);
      }(),
  ];
  final routes = [
    for (final def in c.routes) RouteState(def)..open = known(savedRoutes[def.id.value], 'route ${def.id.value}')['open']! as bool,
  ];

  // Species: the player, then every rival in content order.
  final savedSpecies = {for (final sp in objs(j['species'])) sp['id']! as String: sp};
  for (final id in savedSpecies.keys) {
    if (id != SpeciesId.player.value) known(c.rivalById[RivalId(id)], 'rival $id');
  }
  SpeciesState species(SpeciesState sp) {
    final saved = savedSpecies[sp.id.value];
    if (saved == null) return sp; // a rival added by a content patch
    final levels = obj(saved['baseLevels']);
    sp.baseLevels
      ..clear()
      ..addAll({for (final e in levels.entries) trait(e.key): e.value! as int});
    sp.owned.addAll([for (final g in saved['owned']! as List) gene(g)]);
    sp.surcharges.addAll({for (final e in obj(saved['surcharges']).entries) gene(e.key): dbl(e.value)});
    for (final p in objs(saved['progress'])) {
      if (p['gene'] != null) gene(p['gene']);
      if (p['trait'] != null) trait(p['trait']);
      sp.progress.add(GeneProgress.fromJson(p));
    }
    for (final m in objs(saved['modifiers'])) {
      known(ModifierKey.tryFromId(m['key']! as String), 'modifier ${m['key']}');
      sp.modifiers.add(TimedModifier.fromJson(m));
    }
    for (final p in objs(saved['populations'])) {
      final pop = Population(
        region: region(p['region']),
        size: dbl(p['size']),
        settled: p['settled']! as bool,
        reportedSize: dbl(p['reportedSize']),
      );
      pop.pending.addAll({for (final e in obj(p['pending']).entries) e.key: dbl(e.value)});
      if (p['last'] != null) pop.last = TickResult.fromJson(obj(p['last']));
      sp.populations.add(pop);
    }
    return sp;
  }

  final player = obj(j['player']);
  final offer = player['offer'] == null ? null : PendingOffer.fromJson(obj(player['offer']));
  if (offer != null) {
    gene(offer.gene.value);
    known(c.balance.offerDrawbacks.where((d) => d.id == offer.drawback).firstOrNull, 'drawback ${offer.drawback.value}');
  }
  final playerSpecies = species(SpeciesState.player(origin));
  // Before engine 1.3 an offer outlived buying its gene (OFFER-2).
  final stands = offer != null && !playerSpecies.hasOrDevelops(offer.gene);
  final playerState = PlayerState(ep: dbl(player['ep']))..offer = stands ? offer : null;
  playerState.revealed.addAll([for (final g in player['revealed']! as List) gene(g)]);
  playerState.regionsEverSettled.addAll([for (final r in player['regionsEverSettled']! as List) region(r).id]);
  playerState.declined.addAll({for (final e in obj(player['declined']).entries) gene(e.key): e.value! as int});
  playerState.nextPickup = player['nextPickup']! as int;
  for (final p in objs(player['pickups'])) {
    region(p['region']);
    playerState.pickups.add(Pickup.fromJson(p));
  }

  final savedDeck = {for (final d in objs(j['deck'])) d['event']! as String: d};
  for (final id in savedDeck.keys) {
    known(c.eventById[EventId(id)], 'event $id');
  }
  final savedSlots = {for (final r in objs(j['rivals'])) r['rival']! as String: r};

  final s = RunState(
    seed: seed,
    origin: origin,
    difficulty: decodeDifficulty(j),
    regions: regions,
    routes: routes,
    species: [playerSpecies, for (final r in c.rivals) species(SpeciesState.rival(r))],
    player: playerState,
    rivals: [
      for (final r in c.rivals)
        () {
          final slot = RivalSlot(r);
          final saved = savedSlots[r.id.value];
          if (saved != null) {
            slot
              ..status = RivalStatus.fromId(saved['status']! as String)
              ..arrivesAt = saved['arrivesAt'] as int?
              ..nextThinkEpoch = saved['nextThinkEpoch'] as int?;
          }
          return slot;
        }(),
    ],
    deck: {
      for (final e in c.events)
        if (e.deck != null)
          e.id: switch (savedDeck[e.id.value]) {
            final d? => DeckRecord(drawn: d['drawn']! as int, availableFrom: d['availableFrom']! as int),
            null => DeckRecord(),
          },
    },
    rng: RngStreams.fromJson(obj(j['rng']), seed, c.rivals.map((r) => r.id)),
  );

  final run = obj(j['run']);
  s
    ..tick = j['tick']! as int
    ..status = RunStatus.fromId(run['status']! as String)
    ..stage = Stage.fromId(run['stage']! as String)
    ..outcome = run['outcome'] == null ? null : RunOutcome.fromId(run['outcome']! as String)
    ..tier = run['tier'] == null ? null : Tier.fromId(run['tier']! as String)
    ..finalScore = run['score'] as int?
    ..nextEventInstance = run['nextEventInstance']! as int;
  final income = player['epIncome'] == null ? null : obj(player['epIncome']);
  s
    ..lastEpFromPopulation = income == null ? 0 : dbl(income['population'])
    ..lastEpFromHarsh = income == null ? 0 : dbl(income['harsh']);

  if (j['society'] != null) {
    final soc = obj(j['society']);
    s.society = SocietyState(
      status: SocietyStatus.fromId(soc['status']! as String),
      cohesion: dbl(soc['cohesion']),
      knowledge: dbl(soc['knowledge']),
    );
  }
  for (final e in objs(j['events'])) {
    final target = EventTargetRef.fromJson(obj(e['target']));
    if (target.route != null) known(c.routeById[target.route], 'route ${target.route!.value}');
    if (target.region != null) region(target.region!.value);
    target.regions?.forEach((r) => region(r.value));
    s.events.add(EventInstance(
      id: e['id']! as int,
      def: known(c.eventById[EventId(e['event']! as String)], 'event ${e['event']}'),
      target: target,
      startEpoch: e['startEpoch']! as int,
      phase: EventPhase.fromId(e['phase']! as String),
    ));
  }
  final score = obj(j['score']);
  s.score
    ..peakPopulation = dbl(score['peakPopulation'])
    ..epochsSurvived = score['epochsSurvived']! as int
    ..civilizationReached = score['civilizationReached']! as bool;
  s.log.addAll([for (final l in objs(j['log'])) LogEntry(l['tick']! as int, SimEvent.fromJson(obj(l['event'])))]);
  s.commandLog.addAll([for (final l in objs(j['commandLog'])) LoggedCommand.fromJson(l)]);
  return s;
}
