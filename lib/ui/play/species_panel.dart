// Species panel (05 §5.8, 08 §6.7): origin and ability, traits, upkeep, income and
// what is developing.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/side_panel.dart';
import 'gene_texts.dart';

final class SpeciesPanel extends StatelessWidget {
  const SpeciesPanel({super.key, required this.snapshot, required this.onClose});

  final Snapshot snapshot;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final texts = GeneTexts(context);
    final names = texts.names;
    final f = names.formats;
    final origin = s.content.originById[s.controller.origin]!;
    final me = snapshot.species.first;
    final mine = [
      for (final r in snapshot.regions)
        for (final p in r.populations)
          if (p.species == SpeciesId.player) p,
    ];
    final upkeep = mine.isEmpty ? null : mine.first.upkeepPerCapita / s.content.balance.u0;
    final tickSeconds = s.content.balance.tickSeconds;
    return SidePanel.titled(
      title: l10n.speciesTitle,
      onClose: onClose,
      child: ListView(
        padding: SidePanel.contentPadding(context),
        children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameIconView(iconForId(origin.id.value)!, color: AppColors.accent, size: 40),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr(origin.name), style: AppType.headline),
                        Text(context.tr(origin.ability.name), style: AppType.bodyStrong),
                        Text(context.tr(origin.ability.description), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              PanelHeading(l10n.speciesTraits),
              for (final t in s.content.traits)
                Builder(builder: (context) {
                  final level = me.levels[t.id] ?? 0;
                  final developing = me.developing.any((d) => !d.drop && s.content.geneById[GeneId(d.target)]?.trait == t.id);
                  return Semantics(
                    label: l10n.a11yTraitRow(names.trait(t.id), '$level', '${t.maxLevel}'),
                    excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s),
                      child: Row(
                        children: [
                          GameIconView(iconForId(t.id.value)!, color: AppColors.textSecondary, size: 20),
                          const SizedBox(width: AppSpace.s),
                          Expanded(child: Text(names.trait(t.id), style: AppType.body)),
                          for (var i = 0; i < t.maxLevel; i++)
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(left: AppSpace.xs),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < level ? AppColors.accent : AppColors.none,
                                border: Border.all(color: i == level && developing ? AppColors.warning : AppColors.outline),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              if (upkeep != null) ...[
                PanelHeading(l10n.speciesUpkeep),
                Text(l10n.speciesUpkeepLine(f.percent(upkeep)), style: AppType.body),
              ],
              PanelHeading(l10n.speciesIncome),
              Text(
                l10n.speciesIncomeLine(
                  f.oneDecimal(snapshot.epIncome.perTick / tickSeconds),
                  f.oneDecimal(snapshot.epIncome.fromPopulation / tickSeconds),
                  f.oneDecimal(snapshot.epIncome.fromHarsh / tickSeconds),
                ),
                style: AppType.body,
              ),
              if (me.developing.isNotEmpty) ...[
                PanelHeading(l10n.speciesDeveloping),
                for (final d in me.developing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s),
                    child: Row(
                      children: [
                        Expanded(child: Text(names.gene(GeneId(d.target)), style: AppType.body)),
                        Text(
                          d.drop ? l10n.geneDropsIn(texts.epochs(d.ticksLeft, snapshot)) : l10n.geneReadyIn(texts.epochs(d.ticksLeft, snapshot)),
                          style: AppType.caption.copyWith(color: d.drop ? AppColors.warning : AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
              ],
        ],
      ),
    );
  }
}
