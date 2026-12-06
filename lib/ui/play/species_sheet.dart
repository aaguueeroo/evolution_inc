// Species sheet (05 §5.8): origin and ability, traits, upkeep, income and
// what is developing.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/app_sheet.dart';
import 'gene_texts.dart';

Future<void> showSpeciesSheet(BuildContext context) => showAppSheet<void>(
      context,
      builder: (context, scroll) => ValueListenableBuilder<Snapshot?>(
        valueListenable: context.services.controller.snapshot,
        builder: (context, snap, _) => snap == null ? const SizedBox.shrink() : _SpeciesSheet(snapshot: snap, scroll: scroll),
      ),
    );

final class _SpeciesSheet extends StatelessWidget {
  const _SpeciesSheet({required this.snapshot, required this.scroll});

  final Snapshot snapshot;
  final ScrollController scroll;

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
    Widget section(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpace.sectionGap, bottom: AppSpace.s),
          child: Semantics(header: true, child: Text(text, style: AppType.headline)),
        );
    return ListView(
      controller: scroll,
      padding: EdgeInsets.zero,
      children: [
        SheetHeader(title: l10n.speciesTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              section(l10n.speciesTraits),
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
                section(l10n.speciesUpkeep),
                Text(l10n.speciesUpkeepLine(f.percent(upkeep)), style: AppType.body),
              ],
              section(l10n.speciesIncome),
              Text(
                l10n.speciesIncomeLine(
                  f.oneDecimal(snapshot.epIncome.perTick / tickSeconds),
                  f.oneDecimal(snapshot.epIncome.fromPopulation / tickSeconds),
                  f.oneDecimal(snapshot.epIncome.fromHarsh / tickSeconds),
                ),
                style: AppType.body,
              ),
              if (me.developing.isNotEmpty) ...[
                section(l10n.speciesDeveloping),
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
        ),
      ],
    );
  }
}
