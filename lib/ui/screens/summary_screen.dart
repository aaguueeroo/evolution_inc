// Run summary (05 §5.14): how the era ended and why, its score with the
// three parts stage first (OI-02), a timeline of the era, and what next. The
// same view opens read-only from Best eras.

import 'package:flutter/material.dart';

import '../../app/best_eras.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/screen_header.dart';
import '../widgets/species_bits.dart';

/// The era that just ended (RunStore.lastEra), with its rank once written.
final class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<(EraRecord, int?)?>(
    valueListenable: context.services.runs.lastEra,
    builder: (context, last, _) => last == null ? const Scaffold(body: SizedBox.expand()) : SummaryView(record: last.$1, rank: last.$2),
  );
}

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

final class SummaryView extends StatelessWidget {
  const SummaryView({super.key, required this.record, this.rank, this.readOnly = false});

  final EraRecord record;

  /// Its place in Best eras, for the note; null when it didn't make the list
  /// or isn't known yet.
  final int? rank;

  /// Opened from Best eras: a way back, no next steps.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final b = context.services.content.balance;
    final r = record;
    final stagePoints = (b.wStage[r.maxStage] ?? 0).round();
    final epochPoints = (b.wEpoch * r.epochsSurvived).round();
    final peakPoints = (r.score - stagePoints - epochPoints).clamp(0, r.score);
    final extinct = r.tier == Tier.extinct;
    final origin = names.origin(r.origin);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (readOnly) ScreenHeader(title: tierName(context, r.tier)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.xl),
                children: [
                  if (!readOnly) const SizedBox(height: AppSpace.xxl),
                  if (!readOnly) ...[
                    Center(child: GameIconView(tierIcon(r.tier), color: extinct ? AppColors.danger : AppColors.accent, size: 48)),
                    const SizedBox(height: AppSpace.m),
                    Semantics(
                      header: true,
                      child: Text(tierName(context, r.tier), textAlign: TextAlign.center, style: AppType.display),
                    ),
                    const SizedBox(height: AppSpace.s),
                  ],
                  Text(
                    eraStory(context, r),
                    textAlign: TextAlign.center,
                    style: AppType.body.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpace.l),
                  Container(
                    padding: const EdgeInsets.all(AppSpace.l),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.card)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.summaryScore, style: AppType.label.copyWith(color: AppColors.textSecondary)),
                        Text(f.whole(r.score), style: AppType.display.copyWith(fontFeatures: AppType.number.fontFeatures)),
                        const SizedBox(height: AppSpace.m),
                        _ScorePart(label: l10n.summaryPartStage, detail: f.stage(r.maxStage), points: f.whole(stagePoints)),
                        _ScorePart(label: l10n.summaryPartEpochs, detail: f.whole(r.epochsSurvived), points: f.whole(epochPoints)),
                        _ScorePart(label: l10n.summaryPartPeak, detail: f.population(r.peakPopulation), points: f.whole(peakPoints)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.l),
                  TimelineStrip(record: r, epochs: b.epochsPerEra),
                  const SizedBox(height: AppSpace.m),
                  Text(
                    r.genes == null ? l10n.summaryFactsShort(origin, '${r.seed}') : l10n.summaryFacts(origin, '${r.seed}', '${r.genes}'),
                    textAlign: TextAlign.center,
                    style: AppType.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  if (!readOnly && rank != null) ...[
                    const SizedBox(height: AppSpace.m),
                    Text(
                      rank == 1 ? l10n.summaryNewBest : l10n.summaryRank('$rank'),
                      textAlign: TextAlign.center,
                      style: AppType.bodyStrong.copyWith(color: AppColors.accent),
                    ),
                  ],
                  if (!readOnly) ...[
                    const SizedBox(height: AppSpace.xl),
                    PrimaryButton(label: l10n.summaryNewRun, onPressed: () => Routes.newRun(context)),
                    const SizedBox(height: AppSpace.s),
                    SecondaryButton(label: l10n.summaryLeaderboard, onPressed: () => Routes.leaderboard(context)),
                    const SizedBox(height: AppSpace.s),
                    Center(
                      child: AppTextButton(
                        label: l10n.summaryTitle,
                        onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _ScorePart extends StatelessWidget {
  const _ScorePart({required this.label, required this.detail, required this.points});

  final String label;
  final String detail;
  final String points;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: context.l10n.a11ySummaryPart(label, detail, points),
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: AppType.body.copyWith(color: AppColors.textPrimary),
                  ),
                  TextSpan(
                    text: ' · $detail',
                    style: AppType.body.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpace.m),
          Text(points, style: AppType.numberSmall.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    ),
  );
}

/// TimelineStrip (06 §8): one cell per epoch, lived ones filled, and above
/// them the era's markers: stages, world-wide events, rival arrivals,
/// extinction. Read aloud as one list.
final class TimelineStrip extends StatelessWidget {
  const TimelineStrip({super.key, required this.record, required this.epochs});

  final EraRecord record;
  final int epochs;

  static const _priority = [EraMarkerKind.extinct, EraMarkerKind.stage, EraMarkerKind.climate, EraMarkerKind.rival];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final end = record.endEpoch ?? record.epochsSurvived;
    final extinct = record.tier == Tier.extinct;
    String what(EraMarker m) => switch (m.kind) {
      EraMarkerKind.stage => names.formats.stage(Stage.fromId(m.ref!)),
      EraMarkerKind.climate => names.event(EventId(m.ref!)),
      EraMarkerKind.rival => l10n.summaryMarkerArrival(names.rival(RivalId(m.ref!))),
      EraMarkerKind.extinct => l10n.summaryMarkerExtinct,
    };
    final shown = <int, EraMarker>{};
    for (final kind in _priority.reversed) {
      for (final m in record.markers.where((m) => m.kind == kind)) {
        shown[m.epoch] = m;
      }
    }
    Widget marker(EraMarker? m) => switch (m) {
      null => const SizedBox.shrink(),
      EraMarker(kind: EraMarkerKind.extinct) => const GameIconView(GameIcon.close, color: AppColors.danger, size: 14),
      EraMarker(kind: EraMarkerKind.stage) => const GameIconView(GameIcon.stage, color: AppColors.accent, size: 14),
      EraMarker(kind: EraMarkerKind.climate, :final ref) =>
        iconForId(ref!) == null ? const SizedBox.shrink() : GameIconView(iconForId(ref)!, color: AppColors.warning, size: 14),
      EraMarker(kind: EraMarkerKind.rival, :final ref) => SpeciesMark(species: SpeciesId(ref!), size: 10),
    };
    final items = [for (final m in record.markers) l10n.a11ySummaryMarker(what(m), '${m.epoch}')];
    return Semantics(
      container: true,
      label: l10n.a11ySummaryTimeline(items.join('; ')),
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              for (var e = 1; e <= epochs; e++)
                Expanded(
                  child: SizedBox(height: 16, child: Center(child: marker(shown[e]))),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Row(
            children: [
              for (var e = 1; e <= epochs; e++)
                Expanded(
                  child: Container(
                    height: 10,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: e > end ? AppColors.surfaceRaised : (extinct && e == end ? AppColors.danger : AppColors.accent),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              Text('$epochs', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
