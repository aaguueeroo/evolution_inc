// An era of the past in words and signs (07 §13, §17.10): the summary and
// Best eras tell it alike.

import 'package:flutter/widgets.dart';

import '../app/best_eras.dart';
import '../sim/sim.dart';
import '../theme/icons.dart';
import 'context_ext.dart';
import 'names.dart';

/// A tier's icon: extinct ✕, survivor ✓, society, civilization its own.
GameIcon tierIcon(Tier t) => switch (t) {
  Tier.extinct => GameIcon.close,
  Tier.survivor => GameIcon.check,
  Tier.society => GameIcon.society,
  Tier.civilization => GameIcon.achFirstCivilization,
};

String tierName(BuildContext context, Tier t) {
  final l10n = context.l10n;
  return switch (t) {
    Tier.extinct => l10n.tierExtinct,
    Tier.survivor => l10n.tierSurvivor,
    Tier.society => l10n.tierSociety,
    Tier.civilization => l10n.tierCivilization,
  };
}

/// The one-line story (07 §13).
String eraStory(BuildContext context, EraRecord r) {
  final l10n = context.l10n;
  final names = Names(context);
  final origin = names.origin(r.origin);
  final outcome = r.outcome;
  if (outcome == null) return l10n.summaryStorySaved;
  final end = '${r.endEpoch ?? r.epochsSurvived}';
  final civ = r.tier == Tier.civilization ? '${r.civilizationEpoch ?? end}' : null;
  return switch (outcome) {
    RunOutcome.extinct =>
      civ == null
          ? l10n.summaryStoryExtinct(origin, end, _extinctionCause(context, r))
          : l10n.summaryStoryCivExtinct(origin, civ, end, _extinctionCause(context, r)),
    RunOutcome.endedByPlayer =>
      civ == null ? l10n.summaryStoryClosed(end, origin) : l10n.summaryStoryCivEnded(origin, civ, end),
    RunOutcome.eraEnd => switch (r.tier) {
      Tier.civilization => l10n.summaryStoryCiv(origin, civ!),
      Tier.society => l10n.summaryStorySociety(origin),
      Tier.survivor || Tier.extinct => l10n.summaryStorySurvivor(origin),
    },
  };
}

/// What the species died of (07 §13, extinction causes). When the end itself
/// says nothing (too few were left), what wore it down to that.
String _extinctionCause(BuildContext context, EraRecord r) {
  final fall = r.fall, cause = fall?.cause;
  if (cause == null || _tells(r.lastLoss)) return _lastCause(context, r.lastLoss);
  if (fall!.epoch == r.endEpoch) return _lastCause(context, cause);
  final l10n = context.l10n;
  final names = Names(context);
  final from = '${fall.epoch}';
  return switch (cause.kind) {
    CauseKind.cold => l10n.summaryWornCold(from),
    CauseKind.heat => l10n.summaryWornHeat(from),
    CauseKind.hunger => l10n.summaryWornHunger(from),
    CauseKind.predation => l10n.summaryWornPredation(names.rival(RivalId(cause.ref!)), from),
    CauseKind.event => l10n.summaryWornEvent(names.eventInSentence(EventId(cause.ref!)), from),
    _ => _lastCause(context, r.lastLoss),
  };
}

/// Whether [lastLoss] is something a player can understand the end by.
bool _tells(Cause? lastLoss) => switch (lastLoss?.kind) {
  CauseKind.cold || CauseKind.heat || CauseKind.hunger || CauseKind.predation || CauseKind.event => true,
  CauseKind.climateShift || CauseKind.globalClimate => lastLoss!.ref != null,
  _ => false,
};

/// What took the last population (07 §13, extinction causes).
String _lastCause(BuildContext context, Cause? c) {
  final l10n = context.l10n;
  final names = Names(context);
  final ref = c?.ref ?? '';
  return switch (c?.kind) {
    CauseKind.cold => l10n.summaryCauseCold,
    CauseKind.heat => l10n.summaryCauseHeat,
    CauseKind.hunger => l10n.summaryCauseHunger,
    CauseKind.predation => l10n.summaryCausePredation(names.rival(RivalId(ref))),
    CauseKind.event ||
    CauseKind.climateShift ||
    CauseKind.globalClimate when ref.isNotEmpty => l10n.summaryCauseEvent(names.eventInSentence(EventId(ref))),
    CauseKind.dwindled => l10n.summaryCauseDwindled,
    _ => l10n.summaryCauseOther,
  };
}

/// What the era lacked for the next stage (07 §17.10); null when it reached
/// the last one, lacked nothing, or was recorded before that was kept.
String? eraMissing(BuildContext context, EraRecord r) {
  final l10n = context.l10n;
  final names = Names(context);
  final f = names.formats;
  StageCheck? need(StageCheckKind kind) => r.needs.where((n) => n.kind == kind).firstOrNull;
  switch (r.maxStage) {
    case Stage.cells:
      final population = need(StageCheckKind.population), regions = need(StageCheckKind.settledRegions);
      if (population == null || regions == null) return null;
      final people = f.population(population.required), lands = f.whole(regions.required);
      return population.met
          ? l10n.summaryMissingRegions(people, lands)
          : l10n.summaryMissingComplex(people, lands, f.population(population.current));
    case Stage.complexLife:
      final missing = [
        for (final n in r.needs)
          if (n.trait case final trait? when !n.met)
            n.current == 0
                ? l10n.summaryNeed(names.trait(trait), f.whole(n.required))
                : l10n.summaryNeedPartial(names.trait(trait), f.whole(n.required), f.whole(n.current)),
      ];
      return missing.isEmpty ? null : l10n.summaryMissingSociety(f.list(missing));
    case Stage.society:
      final knowledge = need(StageCheckKind.knowledge);
      if (knowledge == null) return null;
      // Down: 99.7% isn't there yet. The tolerance is for 0.82 × 100.
      final hundredths = (knowledge.current / knowledge.required * 100 + 1e-9).floor();
      return l10n.summaryMissingCivilization(f.percent(hundredths / 100));
    case Stage.civilization:
      return null;
  }
}

/// What shaped the era, a line each with its icon (07 §17.10): its best
/// recovery and its hardest epoch, when they were and are known.
List<({GameIcon icon, String text, bool good})> eraShapedBy(BuildContext context, EraRecord r) {
  final l10n = context.l10n;
  final names = Names(context);
  final people = names.formats.population;
  final cause = r.hardest?.cause;
  return [
    if (r.recovery case final recovery?)
      (
        icon: GameIcon.check,
        text: l10n.summaryBestRecovery('${recovery.epoch}', people(recovery.people), recovery.regions),
        good: true,
      ),
    if (r.hardest case final hardest?)
      (
        icon: switch (cause?.kind) {
          CauseKind.hunger => GameIcon.food,
          CauseKind.heat || CauseKind.cold => GameIcon.temperature,
          CauseKind.event => iconForId(cause!.ref!) ?? GameIcon.warning,
          _ => GameIcon.warning,
        },
        text: cause == null
            ? l10n.summaryHardestEpoch('${hardest.epoch}', people(-hardest.people))
            : l10n.summaryHardestEpochCause(
                '${hardest.epoch}',
                people(-hardest.people),
                cause.kind == CauseKind.predation
                    ? l10n.summaryHardestHunters(names.rival(RivalId(cause.ref!)))
                    : names.causeInSentence(cause),
              ),
        good: false,
      ),
  ];
}
