// Gene sheet (05 §5.7): decide whether to develop (or drop) one gene now.

import 'package:flutter/material.dart';

import '../../app/map_controller.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../haptics.dart';
import '../widgets/app_sheet.dart';
import '../widgets/buttons.dart';
import 'gene_texts.dart';

Future<void> showGeneSheet(BuildContext context, GeneId id) {
  final map = context.readServices.map;
  return showAppSheet<void>(
    context,
    builder: (context, scroll) => ValueListenableBuilder<Snapshot?>(
      valueListenable: context.services.controller.snapshot,
      builder: (context, snap, _) => snap == null ? const SizedBox.shrink() : _GeneSheet(id: id, snapshot: snap, scroll: scroll),
    ),
  ).whenComplete(() {
    if (map.highlight.value.kind == MapHighlightKind.regions) map.highlight.value = MapHighlight.none;
  });
}

final class _GeneSheet extends StatelessWidget {
  const _GeneSheet({required this.id, required this.snapshot, required this.scroll});

  final GeneId id;
  final Snapshot snapshot;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final texts = GeneTexts(context);
    final names = texts.names;
    final f = names.formats;
    final gene = s.content.geneById[id]!;
    final v = snapshot.genes.firstWhere((g) => g.id == id);
    final tree = s.content.treeById[gene.tree]!;
    final p = v.preview;
    // The event line is for world-wide warnings (the Long Winter, the Warm
    // Pulse), not a regional event elsewhere.
    final warned = snapshot.events
        .where((e) => e.phase == EventPhase.warned && e.target.region == null && e.target.route == null && !e.target.allRegions)
        .firstOrNull;
    final parents = [for (final r in gene.requires) names.gene(r)];
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpace.l, bottom: AppSpace.xs),
          child: Text(text, style: AppType.label.copyWith(color: AppColors.textSecondary)),
        );
    final secondary = AppType.body.copyWith(color: AppColors.textSecondary);
    Widget? action;
    switch (v.display) {
      case GeneDisplay.revealed:
        final reason = texts.blocked(gene, v, snapshot, short: false);
        action = PrimaryButton(
          label: reason ?? l10n.geneDevelop(f.whole(v.cost ?? 0)),
          onPressed: reason != null
              ? null
              : () {
                  final r = s.controller.submit(BuyGene(id));
                  if (r.events.any((e) => e is GeneDevelopmentStarted)) haptic(context, Haptic.light);
                  Navigator.of(context).pop();
                },
        );
      case GeneDisplay.owned when v.canDrop:
        action = SecondaryButton(label: l10n.geneDrop, onPressed: () => _drop(context, gene, v));
      default:
        action = null;
    }
    return ListView(
      controller: scroll,
      padding: EdgeInsets.zero,
      children: [
        SheetHeader(title: context.tr(gene.name)),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${context.tr(tree.name)} · ${gene.tier}', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: AppSpace.xs),
              Text(context.tr(gene.flavor), style: AppType.caption.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
              const SizedBox(height: AppSpace.m),
              for (final (icon: _, text: line) in texts.effects(gene))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: Row(
                    children: [
                      const GameIconView(GameIcon.chevron, color: AppColors.accent, size: 14),
                      const SizedBox(width: AppSpace.s),
                      Expanded(child: Text(line, style: AppType.bodyStrong)),
                    ],
                  ),
                ),
              if (p != null) ...[
                const SizedBox(height: AppSpace.s),
                Semantics(
                  label: l10n.a11yGenePreview(p.helped, '${p.hurt}'),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    // Tapping lights the regions it helps on the map (06 §8).
                    onTap: () => s.map.highlight.value = MapHighlight(MapHighlightKind.regions, {...p.helpedRegions}),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: l10n.genePreview('${p.helped}', '${p.unchanged}', '${p.hurt}')),
                        ]),
                        style: AppType.body.copyWith(color: p.hurt > 0 ? AppColors.warning : AppColors.accent),
                      ),
                    ),
                  ),
                ),
              ],
              if (warned != null && v.devTicks != null) ...[
                const SizedBox(height: AppSpace.xs),
                Builder(builder: (context) {
                  final until = warned.startEpoch * snapshot.ticksPerEpoch - snapshot.tick;
                  final before = v.devTicks! <= until;
                  final event = names.event(warned.event);
                  return Text(
                    before ? l10n.geneEventBefore(event) : l10n.geneEventAfter(event),
                    style: AppType.body.copyWith(color: before ? AppColors.accent : AppColors.warning),
                  );
                }),
              ],
              label(l10n.geneGoodWhen),
              Text(context.tr(gene.goodWhen), style: AppType.body),
              label(l10n.geneBadWhen),
              Text(context.tr(gene.badWhen), style: AppType.body),
              if (gene.combination && parents.length >= 2) ...[
                const SizedBox(height: AppSpace.m),
                Text(
                  v.display == GeneDisplay.owned
                      ? l10n.genePermanentOwned(parents[0], parents[1])
                      : l10n.genePermanent(parents[0], parents[1]),
                  style: AppType.body.copyWith(color: AppColors.warning),
                ),
              ],
              if (v.requiredBy != null) ...[
                const SizedBox(height: AppSpace.m),
                Text(l10n.geneRequiredBy(names.gene(v.requiredBy!)), style: secondary),
              ],
              const SizedBox(height: AppSpace.m),
              switch (v.display) {
                GeneDisplay.developing => Text(l10n.geneReadyIn(texts.epochs(v.ticksLeft ?? 0, snapshot)), style: AppType.bodyStrong),
                GeneDisplay.dropping => Text(l10n.geneDropsIn(texts.epochs(v.ticksLeft ?? 0, snapshot)), style: AppType.bodyStrong),
                GeneDisplay.revealed when v.devTicks != null =>
                  Text(l10n.geneDevelopsIn(texts.epochs(v.devTicks!, snapshot)), style: secondary),
                _ => const SizedBox.shrink(),
              },
              if (action != null) ...[const Divider(height: AppSpace.xl), action],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _drop(BuildContext context, GeneDef gene, GeneView v) async {
    final l10n = context.l10n;
    final texts = GeneTexts(context);
    final name = context.tr(gene.name);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.dialogDropTitle(name)),
        content: Text(l10n.dialogDropBody(texts.epochs(v.dropTicks ?? 0, snapshot))),
        actionsOverflowDirection: VerticalDirection.down,
        actions: [
          AppTextButton(label: l10n.dialogDropConfirm, destructive: true, onPressed: () => Navigator.of(context).pop(true)),
          AppTextButton(label: l10n.dialogDropCancel, onPressed: () => Navigator.of(context).pop(false)),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    context.readServices.controller.submit(DropGene(gene.trait!));
    haptic(context, Haptic.light);
    Navigator.of(context).pop();
  }
}
