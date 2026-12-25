// The immutable view the UI and Flame read (architecture §9). Built after every
// step() and submit(); it already holds every derived value and breakdown a
// screen shows, so widgets never compute game rules.

import 'commands.dart';
import 'ids.dart';
import 'run_types.dart';
import 'sim_events.dart';

final class Snapshot {
  Snapshot({
    required this.tick,
    required this.epoch,
    required this.ticksPerEpoch,
    required this.epochsPerEra,
    required this.status,
    required this.stage,
    required this.difficulty,
    required this.outcome,
    required this.ep,
    required this.epIncome,
    required this.globalClimate,
    required List<RegionView> regions,
    required List<RouteView> routes,
    required List<SpeciesView> species,
    required List<GeneView> genes,
    required this.offer,
    required List<PickupView> pickups,
    required this.society,
    required this.stageProgress,
    required List<EventView> events,
    required List<StartRegionView> startRegions,
    required List<LogLine> log,
    required this.contentVersion,
    required this.seed,
  })  : regions = List.unmodifiable(regions),
        routes = List.unmodifiable(routes),
        species = List.unmodifiable(species),
        genes = List.unmodifiable(genes),
        pickups = List.unmodifiable(pickups),
        events = List.unmodifiable(events),
        startRegions = List.unmodifiable(startRegions),
        log = List.unmodifiable(log);

  final int tick;
  final int epoch;
  final int ticksPerEpoch;
  final int epochsPerEra;
  final RunStatus status;
  final Stage stage;

  /// For labels only: every value here already carries its levers.
  final Difficulty difficulty;
  final OutcomeView? outcome;
  final double ep;
  final EpIncomeView epIncome;

  /// `G` (ENV-1).
  final int globalClimate;

  /// The 7 regions, in content order.
  final List<RegionView> regions;
  final List<RouteView> routes;

  /// The player first.
  final List<SpeciesView> species;

  /// Every tree node with its display status.
  final List<GeneView> genes;
  final OfferView? offer;

  /// On the map now, in order of appearance; empty once the run ended.
  final List<PickupView> pickups;
  final SocietyView? society;
  final StageProgressView stageProgress;

  /// Warned and active event instances.
  final List<EventView> events;

  /// While awaiting placement: the origin's start regions (CR-04).
  final List<StartRegionView> startRegions;

  /// The bounded log of significant events, newest last.
  final List<LogLine> log;
  final String contentVersion;
  final int seed;

  double get playerTotal => species.isEmpty ? 0 : species.first.total;
}

final class DialsView {
  const DialsView({
    required this.baseTemperature,
    required this.baseTerrain,
    required this.baseFood,
    required this.normalTemperature,
    required this.normalFood,
    required this.temperature,
    required this.terrain,
    required this.food,
  });

  final int baseTemperature;
  final int baseTerrain;
  final int baseFood;

  /// The region's normal dials (content).
  final int normalTemperature;
  final int normalFood;

  /// Effective dials (ENV-1).
  final int temperature;
  final int terrain;
  final int food;
}

final class RegionView {
  RegionView({
    required this.id,
    required this.dials,
    required this.stock,
    required this.capacity,
    required List<PopulationView> populations,
    required List<EventId> activeEvents,
  })  : populations = List.unmodifiable(populations),
        activeEvents = List.unmodifiable(activeEvents);

  final RegionId id;
  final DialsView dials;
  final double stock;
  final double capacity;

  /// In species order.
  final List<PopulationView> populations;
  final List<EventId> activeEvents;
}

final class PopulationView {
  PopulationView({
    required this.species,
    required this.region,
    required this.size,
    required this.sizeLastTick,
    required this.settled,
    required this.fed,
    required this.fit,
    required this.reach,
    required this.rate,
    required this.fedBand,
    required this.stressHeat,
    required this.stressCold,
    required this.upkeepPerCapita,
    required this.need,
    required this.needFromGenes,
    required this.gathered,
    required this.foragingLoss,
    required this.privateFood,
    required this.preyFood,
    required this.takenByOthers,
    required List<Cause> lastTick,
  }) : lastTick = List.unmodifiable(lastTick);

  final SpeciesId species;
  final RegionId region;
  final double size;
  final double sizeLastTick;
  final bool settled;

  /// σ, φ, α (COMP-3, DER-3, DER-4).
  final double fed;
  final double fit;
  final double reach;

  /// Net growth per unit last tick (GROW-3).
  final double rate;
  final FedBand fedBand;
  final int stressHeat;
  final int stressCold;
  final double upkeepPerCapita;
  final double need;

  /// The part of [need] due to genes (COMP explanation).
  final double needFromGenes;
  final double gathered;
  final double foragingLoss;
  final double privateFood;
  final double preyFood;
  final double takenByOthers;

  /// Last tick's tagged changes; they add up to `size − sizeLastTick`.
  final List<Cause> lastTick;
}

final class RouteView {
  const RouteView({required this.id, required this.a, required this.b, required this.cost, required this.open, required this.baseOpen});

  final RouteId id;
  final RegionId a;
  final RegionId b;
  final int cost;

  /// `open_eff` (ENV-1).
  final bool open;
  final bool baseOpen;
}

final class DevelopmentView {
  const DevelopmentView({required this.target, required this.drop, required this.ticksLeft, required this.source});

  /// Gene id (player) or trait id (rival).
  final String target;
  final bool drop;
  final int ticksLeft;
  final ProgressSource source;
}

final class SpeciesView {
  SpeciesView({
    required this.id,
    required this.present,
    required this.total,
    required Map<TraitId, int> levels,
    required List<DevelopmentView> developing,
  })  : levels = Map.unmodifiable(levels),
        developing = List.unmodifiable(developing);

  final SpeciesId id;
  final bool present;
  final double total;
  final Map<TraitId, int> levels;
  final List<DevelopmentView> developing;
}

/// Display status of a tree node (spec §8.3).
enum GeneDisplay { hidden, unknown, revealed, developing, owned, dropping }

/// CR-04 / PREVIEW-1: what a gene would do to the player's populations now.
final class GenePreview {
  GenePreview({
    required this.helped,
    required this.unchanged,
    required this.hurt,
    required List<RegionId> helpedRegions,
    required List<RegionId> hurtRegions,
    required List<RegionId> opens,
    this.during,
  })  : helpedRegions = List.unmodifiable(helpedRegions),
        hurtRegions = List.unmodifiable(hurtRegions),
        opens = List.unmodifiable(opens);

  final int helped;
  final int unchanged;
  final int hurt;
  final List<RegionId> helpedRegions;
  final List<RegionId> hurtRegions;

  /// The lands the gene would open, in content order: those where the species
  /// doesn't live, that it can reach now, and where it could live with the
  /// gene but not without it (CR-30). On an offer, with its drawback too,
  /// which the counts leave out. What holds now, not a forecast.
  final List<RegionId> opens;

  /// The same on the climate of the event that is coming, when the gene could
  /// be ready before it ends and the counts or lands would differ (CR-13).
  final ({EventId event, GenePreview preview})? during;
}

final class GeneView {
  const GeneView({
    required this.id,
    required this.display,
    required this.eligible,
    required this.affordable,
    required this.blockedBy,
    required this.cost,
    required this.progress,
    required this.ticksLeft,
    required this.devTicks,
    required this.preview,
    this.society = SocietyEffect.none,
    this.canDrop = false,
    this.requiredBy,
    this.dropTicks,
  });

  final GeneId id;
  final GeneDisplay display;

  /// Owned and `DropGene(its trait)` would drop it now (GENE-7).
  final bool canDrop;

  /// Owned, and pinned by this gene, owned or developing (GENE-7).
  final GeneId? requiredBy;

  /// Drop time if dropped now, with origin speed-ups (owned trait genes).
  final int? dropTicks;

  /// GENE-4 conditions 1–6 hold.
  final bool eligible;

  /// All seven GENE-4 conditions hold.
  final bool affordable;

  /// The first failing GENE-4 condition.
  final RejectionReason? blockedBy;
  final double? cost;

  /// 0..1 while developing or dropping.
  final double progress;
  final int? ticksLeft;

  /// Development time if bought now, with origin speed-ups (CR-04).
  final int? devTicks;
  final GenePreview? preview;

  /// What it would do for the society: developed, for a gene the player could
  /// have; dropped, for one that can be (CR-09).
  final SocietyEffect society;
}

final class OfferView {
  const OfferView({
    required this.gene,
    required this.drawback,
    required this.expiresAt,
    required this.ticksLeft,
    required this.acceptable,
    required this.blockedBy,
    required this.preview,
    required this.society,
  });

  final GeneId gene;
  final DrawbackId drawback;
  final int expiresAt;
  final int ticksLeft;

  /// OFFER-2's re-check holds.
  final bool acceptable;
  final RejectionReason? blockedBy;
  final GenePreview? preview;

  /// What it would do for the society (CR-09).
  final SocietyEffect society;
}

/// EP waiting on a region (spec PICK).
final class PickupView {
  const PickupView({
    required this.id,
    required this.region,
    required this.kind,
    required this.value,
    required this.ticksLeft,
    required this.ttlTicks,
  });

  /// What `CollectPickup` takes.
  final int id;
  final RegionId region;
  final PickupKind kind;

  /// EP, a whole number.
  final double value;

  /// From [ttlTicks] down to 1, the last chance.
  final int ticksLeft;
  final int ttlTicks;
}

enum CohesionTermKind { base, cooperation, communication, hunger, spread }

final class CohesionTerm {
  const CohesionTerm(this.kind, this.value, [this.regions]);

  final CohesionTermKind kind;

  /// Signed contribution to the cohesion target.
  final double value;

  /// For [CohesionTermKind.spread]: settled regions.
  final int? regions;
}

final class SocietyView {
  SocietyView({
    required this.status,
    required this.cohesion,
    required this.cohesionTarget,
    required this.cohesionNeeded,
    required this.knowledge,
    required this.knowledgeMax,
    required this.knowledgePerTick,
    this.knowledgeTicksLeft,
    this.knowledgeInTime = false,
    required List<CohesionTerm> cohesionTerms,
  }) : cohesionTerms = List.unmodifiable(cohesionTerms);

  final SocietyStatus status;
  final double cohesion;
  final double cohesionTarget;

  /// `C_MIN`.
  final double cohesionNeeded;
  final double knowledge;
  final double knowledgeMax;
  final double knowledgePerTick;

  /// Until it is full at this pace; null while it doesn't grow.
  final int? knowledgeTicksLeft;

  /// Full before the era ends, at this pace.
  final bool knowledgeInTime;

  /// They add up to [cohesionTarget] before its clamp to 0..1.
  final List<CohesionTerm> cohesionTerms;
}

final class StageCheck {
  const StageCheck({required this.kind, required this.required, required this.current, this.trait});

  final StageCheckKind kind;
  final double required;
  final double current;
  final TraitId? trait;

  bool get met => current >= required;

  /// The same need, for a player who had [current] of it.
  StageCheck having(double current) => StageCheck(kind: kind, required: required, current: current, trait: trait);
}

final class StageProgressView {
  StageProgressView({
    required this.current,
    required this.next,
    required List<StageCheck> checks,
    List<({Stage stage, List<StageCheck> checks})> later = const [],
  })  : checks = List.unmodifiable(checks),
        later = List.unmodifiable(later);

  final Stage current;
  final Stage? next;

  /// What [next] needs.
  final List<StageCheck> checks;

  /// The stages after [next], in order, with what each needs.
  final List<({Stage stage, List<StageCheck> checks})> later;
}

final class EventView {
  const EventView({
    required this.instance,
    required this.event,
    required this.target,
    required this.phase,
    required this.startEpoch,
    required this.endEpoch,
  });

  final int instance;
  final EventId event;
  final EventTargetRef target;
  final EventPhase phase;
  final int startEpoch;
  final int endEpoch;
}

/// CR-04: a start region's fit for the chosen origin at its starting levels.
final class StartRegionView {
  const StartRegionView({
    required this.region,
    required this.fit,
    required this.reach,
    required this.stressHeat,
    required this.stressCold,
  });

  final RegionId region;
  final double fit;
  final double reach;
  final int stressHeat;
  final int stressCold;
}

final class EpIncomeView {
  const EpIncomeView({required this.fromPopulation, required this.fromHarsh});

  static const zero = EpIncomeView(fromPopulation: 0, fromHarsh: 0);

  /// EP per tick.
  final double fromPopulation;
  final double fromHarsh;

  double get perTick => fromPopulation + fromHarsh;
}

final class OutcomeView {
  const OutcomeView({
    required this.outcome,
    required this.tier,
    required this.score,
    required this.epochsSurvived,
    required this.peakPopulation,
    required this.maxStage,
    required this.civilizationReached,
    required this.seed,
    required this.origin,
    required this.difficulty,
  });

  final RunOutcome outcome;
  final Tier tier;
  final int score;
  final int epochsSurvived;
  final double peakPopulation;
  final Stage maxStage;
  final bool civilizationReached;
  final int seed;
  final OriginId origin;
  final Difficulty difficulty;
}

final class LogLine {
  const LogLine(this.tick, this.event);

  final int tick;
  final SimEvent event;
}
