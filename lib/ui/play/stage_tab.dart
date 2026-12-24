// The World panel's Stage tab (05 §5.11, 08 §6.7): the current stage and
// what it opened, and what the next one needs against what the player has, from the snapshot's
// stageProgress.

import 'package:flutter/material.dart';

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
              met: knowledge.met,
            ),
          if (cohesion != null)
            _CheckRow(
              text: l10n.stageCheckCohesion(f.twoDecimals(cohesion.required), f.twoDecimals(cohesion.current)),
              met: cohesion.met,
            ),
        ],
      ],
    );
  }
}

final class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.text, required this.met, this.onTap});

  final String text;
  final bool met;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LabelledButton(
        label: met ? '$text, ${context.l10n.stageCheckDone}' : text,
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
                Expanded(child: Text(text, style: AppType.body)),
                if (onTap != null) const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
              ],
            ),
          ),
        ),
      );
}
