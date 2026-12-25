// RunState → Snapshot (architecture §9). Every derived value comes from
// rules/, so widgets never compute game rules.

import 'content/content_catalog.dart';
import 'content/defs.dart';
import 'ids.dart';
import 'limits.dart';
import 'math.dart';
import 'rules/derive.dart';
import 'rules/environment.dart';
import 'rules/genes.dart' as genes;
import 'rules/society.dart';
import 'run_types.dart';
import 'snapshot.dart';
import 'state/run_state.dart';

final class SnapshotBuilder {
  SnapshotBuilder(this.c);

  final ContentCatalog c;

  Balance get b => c.balance;

  Snapshot build(RunState s) {
    final epoch = clampInt(s.tick ~/ b.ticksPerEpoch, 0, b.epochsPerEra - 1);
    final g = globalClimate(s);
    final genomes = {for (final sp in s.species) sp.id: Genome.of(sp, c, epoch)};
    final previews = genes.PreviewBase(s, c);
    return Snapshot(
      tick: s.tick,
      epoch: epoch,
      ticksPerEpoch: b.ticksPerEpoch,
      epochsPerEra: b.epochsPerEra,
      status: s.status,
      stage: s.stage,
      difficulty: s.difficulty,
      outcome: _outcome(s),
      ep: s.player.ep,
      epIncome: EpIncomeView(fromPopulation: s.lastEpFromPopulation, fromHarsh: s.lastEpFromHarsh),
      globalClimate: g,
      regions: [for (final r in s.regions) _region(s, r, g, genomes)],
      routes: [
        for (final r in s.routes)
          RouteView(id: r.id, a: r.def.a, b: r.def.b, cost: r.def.cost, open: routeOpen(s, r), baseOpen: r.open),
      ],
      species: [
        for (final sp in s.species)
          SpeciesView(
            id: sp.id,
            present: sp.populations.isNotEmpty,
            total: sp.total,
            levels: genomes[sp.id]!.levels,
            developing: [
              for (final p in sp.progress)
                DevelopmentView(
                  target: (p.gene?.value ?? p.trait?.value)!,
                  drop: p.drop,
                  ticksLeft: p.ticksLeft,
                  source: p.source,
                ),
            ],
          ),
      ],
      genes: [for (final gene in c.genes) _gene(s, gene, previews)],
      offer: _offer(s, previews),
      pickups: [
        for (final p in s.player.pickups)
          PickupView(
            id: p.id,
            region: p.region,
            kind: p.kind,
            value: p.value,
            ticksLeft: p.expiresAt - s.tick,
            ttlTicks: b.pickupTtlTicks,
          ),
      ],
      society: _society(s, genomes[SpeciesId.player]!),
      stageProgress: _stageProgress(s, genomes[SpeciesId.player]!),
      events: [
        for (final e in s.events)
          if (e.phase != EventPhase.scheduled)
            EventView(
              instance: e.id,
              event: e.def.id,
              target: e.target,
              phase: e.phase,
              startEpoch: e.startEpoch,
              endEpoch: e.endEpoch,
            ),
      ],
      startRegions: s.status == RunStatus.awaitingPlacement ? _startRegions(s, genomes[SpeciesId.player]!, g) : const [],
      log: [for (final l in s.log) LogLine(l.tick, l.event)],
      contentVersion: c.contentVersion,
      seed: s.seed,
    );
  }

  RegionView _region(RunState s, RegionState r, int g, Map<SpeciesId, Genome> genomes) {
    final d = effectiveDials(s, r, b, g: g);
    return RegionView(
      id: r.id,
      dials: DialsView(
        baseTemperature: r.temperature,
        baseTerrain: r.terrain,
        baseFood: r.food,
        normalTemperature: r.def.temperature,
        normalFood: r.def.food,
        temperature: d.temperature,
        terrain: d.terrain,
        food: d.food,
      ),
      stock: r.stock,
      capacity: capacity(b, d),
      populations: [
        for (final sp in s.species)
          if (sp.populationIn(r.id) case final p?) _population(sp, p, genomes[sp.id]!, d),
      ],
      activeEvents: [
        for (final e in activeEvents(s))
          if (e.target.hits(r.id)) e.def.id,
      ],
    );
  }

  PopulationView _population(SpeciesState sp, Population p, Genome genome, EffectiveDials d) {
    final unit = unitValues(genome, sp.origin, d, b);
    final last = p.last;
    final fed = last?.fed ?? 1;
    final need = p.size * unit.upkeep;
    return PopulationView(
      species: sp.id,
      region: p.region.id,
      size: p.size,
      sizeLastTick: last?.sizeLastTick ?? p.size,
      settled: p.settled,
      fed: fed,
      fit: unit.fit,
      reach: unit.reach,
      rate: last?.rate ?? 0,
      fedBand: fedBand(fed, sigmaStar(genome, unit, b)),
      stressHeat: unit.sHeat,
      stressCold: unit.sCold,
      upkeepPerCapita: unit.upkeep,
      need: need,
      needFromGenes: need - p.size * b.u0,
      gathered: last?.gathered ?? 0,
      foragingLoss: last?.foragingLoss ?? 0,
      privateFood: last?.privateFood ?? 0,
      preyFood: last?.preyFood ?? 0,
      takenByOthers: last?.takenByOthers ?? 0,
      lastTick: last?.causes ?? const [],
    );
  }

  GeneView _gene(RunState s, GeneDef gene, genes.PreviewBase previews) {
    final sp = s.playerSpecies;
    final progress = sp.progress.where((p) => p.gene == gene.id).firstOrNull;
    final GeneDisplay display;
    if (progress != null && progress.drop) {
      display = GeneDisplay.dropping;
    } else if (sp.owned.contains(gene.id)) {
      display = GeneDisplay.owned;
    } else if (progress != null) {
      display = GeneDisplay.developing;
    } else if (s.player.revealed.contains(gene.id)) {
      display = GeneDisplay.revealed;
    } else if (gene.requires.any(s.player.revealed.contains)) {
      display = GeneDisplay.unknown;
    } else {
      display = GeneDisplay.hidden;
    }
    final blockedBy = genes.eligibility(gene, s, c);
    final buyable = display == GeneDisplay.revealed;
    // GENE-7: an owned gene is the one its trait would drop, or another holds
    // it in place.
    final owned = display == GeneDisplay.owned;
    final trait = gene.trait;
    final canDrop = owned && trait != null && genes.dropTarget(trait, s, c).gene?.id == gene.id;
    final preview = buyable ? previews.of(gene) : null;
    final requiredBy = owned ? genes.holderOf(gene.id, sp, c) : null;
    return GeneView(
      id: gene.id,
      display: display,
      eligible: genes.eligibility(gene, s, c, last: 6) == null,
      affordable: blockedBy == null,
      blockedBy: blockedBy,
      cost: buyable ? genes.geneCost(gene, sp, b) : null,
      progress: progress?.done ?? 0,
      ticksLeft: progress?.ticksLeft,
      devTicks: buyable ? genes.devTicksFor(gene, s.origin) : null,
      preview: preview == null ? null : _preview(preview),
      society: preview?.society ?? (canDrop ? previews.dropping(gene) : SocietyEffect.none),
      canDrop: canDrop,
      requiredBy: requiredBy,
      dropTicks: owned && trait != null ? genes.dropTicksFor(gene, s.origin, b) : null,
    );
  }

  OfferView? _offer(RunState s, genes.PreviewBase previews) {
    final offer = s.player.offer;
    if (offer == null) return null;
    final gene = c.geneById[offer.gene]!;
    final blockedBy = genes.eligibility(gene, s, c, first: 2, last: 5);
    final preview = previews.of(gene, drawback: b.drawback(offer.drawback));
    return OfferView(
      gene: offer.gene,
      drawback: offer.drawback,
      expiresAt: offer.expiresAt,
      ticksLeft: offer.expiresAt - s.tick,
      acceptable: blockedBy == null,
      blockedBy: blockedBy,
      preview: _preview(preview),
      society: preview.society,
    );
  }

  GenePreview _preview(genes.GeneFit fit) => _counts(
        fit.now,
        fit.during == null ? null : (event: fit.during!.event, preview: _counts(fit.during!.counts)),
      );

  GenePreview _counts(genes.GeneCounts p, [({EventId event, GenePreview preview})? during]) => GenePreview(
      helped: p.helped,
      unchanged: p.unchanged,
      hurt: p.hurt,
      helpedRegions: p.helpedRegions,
      hurtRegions: p.hurtRegions,
      opens: p.opens,
      during: during,
    );

  /// SOC-2/3 as of the last tick: each population's start-of-tick size and
  /// fed ratio from its last report, with today's genome.
  SocietyView? _society(RunState s, Genome genome) {
    final society = s.society;
    if (society == null) return null;
    final inputs = societyInputs(s, genome, b);
    final terms = cohesionTerms(inputs, genome, settledRegions(s), b);
    final total = inputs.fold(0.0, (a, p) => a + p.size);
    final double perTick;
    if (society.status == SocietyStatus.civilized) {
      perTick = 0;
    } else if (societyPrerequisites(genome, b) && society.cohesion >= b.cMin) {
      final gain = knowledgeGain(total, genome, b);
      perTick = society.knowledge + gain < b.kCiv ? gain : b.kCiv - society.knowledge;
    } else {
      perTick = -society.knowledge * b.kDecay;
    }
    final ticksLeft = society.status == SocietyStatus.civilized ? null : ticksToCivilization(society.knowledge, perTick, b);
    return SocietyView(
      status: society.status,
      cohesion: society.cohesion,
      cohesionTarget: terms.target,
      cohesionNeeded: b.cMin,
      knowledge: society.knowledge,
      knowledgeMax: b.kCiv,
      knowledgePerTick: perTick,
      knowledgeTicksLeft: ticksLeft,
      knowledgeInTime: ticksLeft != null && ticksLeft <= b.eraTicks - s.tick,
      cohesionTerms: [
        CohesionTerm(CohesionTermKind.base, terms.base),
        CohesionTerm(CohesionTermKind.cooperation, terms.cooperation),
        CohesionTerm(CohesionTermKind.communication, terms.communication),
        CohesionTerm(CohesionTermKind.hunger, terms.hunger),
        CohesionTerm(CohesionTermKind.spread, terms.spread, terms.settled),
      ],
    );
  }

  /// What the next stage needs and what the player has (STAGE).
  StageProgressView _stageProgress(RunState s, Genome genome) {
    final after = Stage.values.skip(s.stage.index + 1);
    return StageProgressView(
      current: s.stage,
      next: after.firstOrNull,
      checks: _checksAfter(s.stage, s, genome),
      later: [for (final stage in after.skip(1)) (stage: stage, checks: _checksAfter(Stage.values[stage.index - 1], s, genome))],
    );
  }

  /// What leaving [stage] for the next one takes (STAGE-1..3).
  List<StageCheck> _checksAfter(Stage stage, RunState s, Genome genome) {
    final society = s.society;
    return switch (stage) {
      Stage.cells => [
          StageCheck(kind: StageCheckKind.population, required: b.pComplex, current: s.playerSpecies.total),
          StageCheck(
            kind: StageCheckKind.settledRegions,
            required: b.complexRegions.toDouble(),
            current: settledRegions(s).toDouble(),
          ),
        ],
      Stage.complexLife => [
          for (final (trait, needed) in societyNeeds(b))
            StageCheck(
              kind: StageCheckKind.trait,
              required: needed.toDouble(),
              current: genome.level(trait).toDouble(),
              trait: trait,
            ),
        ],
      Stage.society => [
          StageCheck(kind: StageCheckKind.knowledge, required: b.kCiv, current: society?.knowledge ?? 0),
          StageCheck(kind: StageCheckKind.cohesion, required: b.cMin, current: society?.cohesion ?? 0),
        ],
      Stage.civilization => const <StageCheck>[],
    };
  }

  List<StartRegionView> _startRegions(RunState s, Genome genome, int g) => [
        for (final r in s.regions)
          if (r.def.matches(s.origin.startRule))
            () {
              final u = unitValues(genome, s.origin, effectiveDials(s, r, b, g: g), b);
              return StartRegionView(region: r.id, fit: u.fit, reach: u.reach, stressHeat: u.sHeat, stressCold: u.sCold);
            }(),
      ];

  OutcomeView? _outcome(RunState s) {
    final outcome = s.outcome;
    if (outcome == null) return null;
    return OutcomeView(
      outcome: outcome,
      tier: s.tier!,
      score: s.finalScore!,
      epochsSurvived: s.score.epochsSurvived,
      peakPopulation: s.score.peakPopulation,
      maxStage: s.stage,
      civilizationReached: s.score.civilizationReached,
      seed: s.seed,
      origin: s.origin.id,
      difficulty: s.difficulty,
    );
  }
}

/// OI-11: the band of a fed ratio relative to the normal fed level σ*.
FedBand fedBand(double fed, double sigmaStar) {
  final ref = sigmaStar < 1 ? sigmaStar : 1.0;
  if (fed >= 1 || fed >= ref + fedBandThrivingMargin) return FedBand.thriving;
  if (fed < ref * fedBandStarvingShare) return FedBand.starving;
  return FedBand.atCapacity;
}
