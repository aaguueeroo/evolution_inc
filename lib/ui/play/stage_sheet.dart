// Stage sheet (05 §5.11): the current stage, and what the next one needs
// against what the player has, from the snapshot's stageProgress.

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/app_sheet.dart';

Future<void> showStageSheet(BuildContext context) => showAppSheet<void>(
      context,
      builder: (context, scroll) => ValueListenableBuilder<Snapshot?>(
        valueListenable: context.services.controller.snapshot,
        builder: (context, s, _) => s == null ? const SizedBox.shrink() : _StageSheet(snapshot: s, scroll: scroll),
      ),
    );

final class _StageSheet extends StatelessWidget {
  const _StageSheet({required this.snapshot, required this.scroll});

  final Snapshot snapshot;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final names = Names(context);
    final p = snapshot.stageProgress;
    final next = p.next;
    final lines = <(String, bool)>[];
    final checks = p.checks;
    final population = checks.where((c) => c.kind == StageCheckKind.population).firstOrNull;
    final regions = checks.where((c) => c.kind == StageCheckKind.settledRegions).firstOrNull;
    if (population != null && regions != null) {
      lines.add((
        l10n.stageCheckPopulation(
          f.population(population.required),
          '${regions.required.round()}',
          f.population(population.current),
          '${regions.current.round()}',
        ),
        population.met && regions.met,
      ));
    }
    for (final c in checks.where((c) => c.kind == StageCheckKind.trait)) {
      lines.add((l10n.stageCheckTrait(names.trait(c.trait!), '${c.required.round()}', '${c.current.round()}'), c.met));
    }
    final knowledge = checks.where((c) => c.kind == StageCheckKind.knowledge).firstOrNull;
    final cohesion = checks.where((c) => c.kind == StageCheckKind.cohesion).firstOrNull;
    if (knowledge != null) lines.add((l10n.stageCheckKnowledge, knowledge.met && (cohesion?.met ?? true)));
    final unlocks = switch (next) {
      Stage.complexLife => l10n.stageComplexUnlocks,
      Stage.society => l10n.stageSocietyUnlocks,
      _ => null,
    };
    final civEpoch = snapshot.log
        .map((l) => l.event)
        .whereType<CivilizationReached>()
        .map((e) => e.tick ~/ snapshot.ticksPerEpoch + 1)
        .firstOrNull;
    return ListView(
      controller: scroll,
      children: [
        SheetHeader(
          title: f.stage(snapshot.stage),
          leading: const GameIconView(GameIcon.stage, color: AppColors.accent),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (next == null)
                Text(l10n.stageCivSince('${civEpoch ?? snapshot.epoch + 1}'), style: AppType.body)
              else ...[
                Text(l10n.stageSheetNext(f.stage(next)), style: AppType.headline),
                const SizedBox(height: AppSpace.m),
                for (final (text, met) in lines)
                  Semantics(
                    label: met ? '$text, ${l10n.stageCheckDone}' : text,
                    excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameIconView(
                            met ? GameIcon.check : GameIcon.chevron,
                            color: met ? AppColors.accent : AppColors.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpace.s),
                          Expanded(child: Text(text, style: AppType.body)),
                        ],
                      ),
                    ),
                  ),
                if (unlocks != null) ...[
                  const SizedBox(height: AppSpace.s),
                  Text(unlocks, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ],
              const SizedBox(height: AppSpace.xl),
            ],
          ),
        ),
      ],
    );
  }
}
