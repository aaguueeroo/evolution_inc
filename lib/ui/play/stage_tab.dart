// The World panel's Stage tab (05 §5.11, 08 §6.7): the current stage and
// what it opened, what the next one needs against what the player has, and in
// short what the later ones will ask for, from the snapshot's stageProgress.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../sounds.dart';
import '../widgets/labelled_button.dart';
import '../widgets/side_panel.dart';
import '../widgets/tap_ink.dart';
import 'society_tab.dart';

final class StageTab extends StatelessWidget {
  const StageTab({super.key, required this.snapshot, required this.onTrait});

  final Snapshot snapshot;

  /// A trait the next stage needs was tapped: to its genes.
  final ValueChanged<TraitId> onTrait;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final p = snapshot.stageProgress;
    final next = p.next;
    StageCheck? check(StageCheckKind kind) => p.checks.where((c) => c.kind == kind).firstOrNull;
    final population = check(StageCheckKind.population);
    final regions = check(StageCheckKind.settledRegions);
    final knowledge = check(StageCheckKind.knowledge);
    final cohesion = check(StageCheckKind.cohesion);
    // What the current stage opened; the first one opened nothing.
    final unlocked = switch (snapshot.stage) {
      Stage.complexLife => l10n.stageComplexUnlocks,
      Stage.society => l10n.stageSocietyUnlocks,
      _ => null,
    };
    return ListView(
      padding: SidePanel.contentPadding(context),
      children: [
        Row(
          children: [
            const GameIconView(GameIcon.stage, color: AppColors.accent),
            const SizedBox(width: AppSpace.m),
            Expanded(child: Semantics(header: true, child: Text(f.stage(snapshot.stage), style: AppType.headline))),
          ],
        ),
        if (unlocked != null) ...[
          const SizedBox(height: AppSpace.s),
          Text(unlocked, style: AppType.body.copyWith(color: AppColors.textSecondary)),
        ],
        if (next == null) ...[
          const SizedBox(height: AppSpace.s),
          Text(l10n.stageCivSince('${civilizationEpoch(snapshot) ?? snapshot.epoch + 1}'), style: AppType.body),
        ] else ...[
          PanelHeading(l10n.stageSheetNext(f.stage(next))),
          if (population != null && regions != null)
            _CheckRow(
              text: l10n.stageCheckPopulation(
                f.population(population.required),
                '${regions.required.round()}',
                f.population(population.current),
                '${regions.current.round()}',
              ),
              detail: regions.met ? null : (text: l10n.stageSpreadTip, well: true),
              met: population.met && regions.met,
            ),
          for (final c in p.checks.where((c) => c.kind == StageCheckKind.trait))
            _CheckRow(
              text: l10n.stageCheckTrait(names.trait(c.trait!), '${c.required.round()}', '${c.current.round()}'),
              met: c.met,
              onTap: () => onTrait(c.trait!),
            ),
          if (knowledge != null)
            _CheckRow(
              // Rounded down, so it never says 100% too early.
              text: l10n.stageCheckKnowledge(f.percent(1), f.percent((knowledge.current / knowledge.required * 100).floor() / 100)),
              detail: _pace(l10n, snapshot),
              met: knowledge.met,
            ),
          if (cohesion != null)
            _CheckRow(
              text: l10n.stageCheckCohesion(f.twoDecimals(cohesion.required), f.twoDecimals(cohesion.current)),
              met: cohesion.met,
            ),
          for (final l in p.later) _LaterStage(stage: l.stage, checks: l.checks, onTrait: onTrait),
        ],
      ],
    );
  }
}

/// When knowledge will be full at today's pace, or what keeps it from it.
({String text, bool well})? _pace(AppLocalizations l10n, Snapshot s) {
  final v = s.society;
  if (v == null) return null;
  final left = v.knowledgeTicksLeft;
  return (
    text: left == null
        ? knowledgeStopped(l10n, v)
        : (v.knowledgeInTime ? l10n.knowledgeFullIn((left / s.ticksPerEpoch).ceil()) : l10n.knowledgeTooSlow),
    well: v.knowledgeInTime,
  );
}

/// A stage after the next one, in short: what it will ask for.
final class _LaterStage extends StatelessWidget {
  const _LaterStage({required this.stage, required this.checks, required this.onTrait});

  final Stage stage;
  final List<StageCheck> checks;
  final ValueChanged<TraitId> onTrait;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeading(l10n.stageSheetThen(names.formats.stage(stage))),
        Wrap(
          spacing: AppSpace.s,
          children: [
            for (final c in checks.where((c) => c.kind == StageCheckKind.trait))
              () {
                final need = l10n.summaryNeed(names.trait(c.trait!), '${c.required.round()}');
                return LabelledButton(
                  label: c.met ? '$need, ${l10n.stageCheckDone}' : need,
                  onTap: () => onTrait(c.trait!),
                  sound: SoundCue.open,
                  builder: (onTap) => TapInk(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
                      child: Align(
                        widthFactor: 1,
                        heightFactor: 1,
                        // Under the touch's own ink.
                        child: Ink(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
                          decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.chip)),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: AppSize.traitChipHeight),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GameIconView(
                                  c.met ? GameIcon.check : iconForId(c.trait!.value)!,
                                  color: c.met ? AppColors.accent : AppColors.textSecondary,
                                  size: 16,
                                ),
                                const SizedBox(width: AppSpace.xs),
                                Flexible(child: Text(need, style: AppType.label.copyWith(color: AppColors.textPrimary))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }(),
          ],
        ),
        if (checks.any((c) => c.kind == StageCheckKind.knowledge)) 
          Text(l10n.stageNeedKnowledge, style: AppType.label.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}

final class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.text, required this.met, this.detail, this.onTap});

  final String text;

  /// Under [text]: how it goes, and whether that is good enough.
  final ({String text, bool well})? detail;
  final bool met;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LabelledButton(
        label: [text, if (met) context.l10n.stageCheckDone, ?detail?.text].join(', '),
        onTap: onTap,
        sound: SoundCue.open,
        builder: (onTap) => TapInk(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: met
                      ? const GameIconView(GameIcon.check, color: AppColors.accent, size: 20)
                      : Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.outline, width: 2),
                          ),
                        ),
                ),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text, style: AppType.body),
                      if (detail case final d?)
                        Text(d.text, style: AppType.caption.copyWith(color: d.well ? AppColors.textSecondary : AppColors.warning)),
                    ],
                  ),
                ),
                if (onTap != null) const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
              ],
            ),
          ),
        ),
      );
}
