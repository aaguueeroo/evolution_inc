// An era of the past in words and signs (07 §13, §17.10): the summary and
// Best eras tell it alike.

import 'package:flutter/widgets.dart';

import '../app/best_eras.dart';
import '../sim/sim.dart';
import '../theme/icons.dart';
import 'context_ext.dart';
import 'names.dart';

/// A tier's icon: extinct ✕, survivor ✓, society, civilization's stage.
GameIcon tierIcon(Tier t) => switch (t) {
  Tier.extinct => GameIcon.close,
  Tier.survivor => GameIcon.check,
  Tier.society => GameIcon.society,
  Tier.civilization => GameIcon.stage,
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
  final lived = outcome == RunOutcome.eraEnd;
  return switch (r.tier) {
    Tier.extinct => l10n.summaryStoryExtinct(origin, end, _lastCause(context, r.lastLoss)),
    Tier.civilization =>
      lived
          ? l10n.summaryStoryCiv(origin, '${r.civilizationEpoch ?? end}')
          : l10n.summaryStoryCivEnded(origin, '${r.civilizationEpoch ?? end}', end),
    Tier.society => lived ? l10n.summaryStorySociety(origin) : l10n.summaryStoryClosed(end, origin),
    Tier.survivor => lived ? l10n.summaryStorySurvivor(origin) : l10n.summaryStoryClosed(end, origin),
  };
}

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
    CauseKind.globalClimate when ref.isNotEmpty => l10n.summaryCauseEvent(names.event(EventId(ref))),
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
