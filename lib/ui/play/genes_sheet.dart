// Genes (05 §5.6): EP, slots and «Your species»; Survival, Body and Mind as
// three-column grids of gene nodes with connectors and cross-tree chips.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/app_sheet.dart';
import 'gene_sheet.dart';
import 'gene_texts.dart';

/// True when the player asked for their species instead.
Future<bool?> showGenesSheet(BuildContext context, {TreeId? tree}) => showAppSheet<bool>(
      context,
      builder: (context, scroll) => _GenesSheet(scroll: scroll, initialTree: tree),
    );

/// Where each gene sits in its tree (05 §5.6): (row, column); a column of 0.5
/// sits between the first two. Unlisted genes take the next free cell.
const Map<String, (int, double)> _place = {
  // Survival: Heat · Cold · Efficiency; Tempered Hide under Heat and Cold.
  'ember_skin': (0, 0), 'heat_vents': (1, 0), 'furnace_core': (2, 0),
  'frost_lattice': (0, 1), 'ice_mantle': (1, 1), 'glacier_core': (2, 1),
  'slow_burn': (0, 2), 'thrift_cells': (1, 2), 'quiet_metabolism': (2, 2),
  'tempered_hide': (3, 0.5),
  // Body: Mobility · Strength; Trail Song in the third column.
  'rowing_cilia': (0, 0), 'stride_frame': (1, 0), 'cliff_grip': (2, 0),
  'stone_sinew': (0, 1), 'basalt_bulk': (1, 1), 'crag_plates': (2, 1),
  'trail_song': (2, 2),
  // Mind: Spark Nodes on top, then Intelligence · Cooperation · Communication.
  'spark_nodes': (0, 1),
  'echo_loops': (1, 0), 'thought_web': (2, 0), 'far_mind': (3, 0),
  'kin_bonds': (1, 1), 'rooted_kin': (2, 1), 'common_larder': (3, 1),
  'signal_glow': (1, 2), 'chorus': (3, 2),
};

abstract final class _Grid {
  static const gapX = 8.0;
  static const gapY = 24.0;
  static const width = 3 * AppSize.geneNodeWidth + 2 * gapX;

  static Offset of((int, double) p) =>
      Offset(p.$2 * (AppSize.geneNodeWidth + gapX), p.$1 * (AppSize.geneNodeHeight + gapY) + gapY / 2);
}

final class _GenesSheet extends StatefulWidget {
  const _GenesSheet({required this.scroll, this.initialTree});

  final ScrollController scroll;
  final TreeId? initialTree;

  @override
  State<_GenesSheet> createState() => _GenesSheetState();
}

final class _GenesSheetState extends State<_GenesSheet> {
  late int _tab;
  final Map<int, double> _offsets = {};
  bool _legend = false;

  @override
  void initState() {
    super.initState();
    final trees = context.readServices.content.trees;
    final i = trees.indexWhere((t) => t.id == widget.initialTree);
    _tab = i < 0 ? 0 : i;
  }

  void _select(int i) {
    // Tabs keep their scroll position (05 §5.6).
    _offsets[_tab] = widget.scroll.hasClients ? widget.scroll.offset : 0;
    setState(() => _tab = i);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.scroll.hasClients) widget.scroll.jumpTo(_offsets[i] ?? 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.services;
    return ValueListenableBuilder<Snapshot?>(
      valueListenable: s.controller.snapshot,
      builder: (context, snap, _) {
        if (snap == null) return const SizedBox.shrink();
        final l10n = context.l10n;
        final texts = GeneTexts(context);
        final f = texts.names.formats;
        final trees = s.content.trees;
        final tree = trees[_tab];
        final used = snap.species.first.developing.where((d) => !d.drop && d.source == ProgressSource.bought).length;
        final slots = s.content.balance.devSlots;
        final affordable = snap.genes.any((g) => g.affordable);
        double? next;
        if (!affordable && snap.epIncome.perTick > 0) {
          for (final g in snap.genes.where((g) => g.blockedBy == RejectionReason.notEnoughEp && g.cost != null)) {
            final epochs = (g.cost! - snap.ep) / snap.epIncome.perTick / snap.ticksPerEpoch;
            if (next == null || epochs < next) next = epochs;
          }
        }
        return ListView(
          controller: widget.scroll,
          padding: EdgeInsets.zero,
          children: [
            SheetHeader(title: l10n.genesTitle),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.m,
                    runSpacing: AppSpace.xs,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: f.whole(snap.ep), style: AppType.number),
                          TextSpan(text: ' ${l10n.hudEp('').trim()}', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                        ]),
                      ),
                      Semantics(
                        label: l10n.genesSlots('$used', '$slots'),
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < slots; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: AppSpace.xs),
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i < used ? AppColors.accent : AppColors.none,
                                    border: Border.all(color: AppColors.accent, width: 1.5),
                                  ),
                                ),
                              ),
                            const SizedBox(width: AppSpace.xs),
                            Text(l10n.genesSlots('$used', '$slots'), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text('${l10n.genesYourSpecies} ›'),
                      ),
                    ],
                  ),
                  if (used >= slots)
                    Text(l10n.genesSlotsBusy, style: AppType.caption.copyWith(color: AppColors.textSecondary))
                  else if (next != null)
                    Text(l10n.genesNextAffordable(f.epochs(next)), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: AppSpace.m),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (var i = 0; i < trees.length; i++)
                        ButtonSegment(value: i, label: Text(context.tr(trees[i].name), maxLines: 1)),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (v) => _select(v.first),
                  ),
                  const SizedBox(height: AppSpace.m),
                  Center(child: _Tree(tree: tree, snapshot: snap, texts: texts, onJump: (t) => _select(trees.indexWhere((x) => x.id == t)))),
                  const SizedBox(height: AppSpace.m),
                  TextButton(
                    onPressed: () => setState(() => _legend = !_legend),
                    child: Text(l10n.genesLegend),
                  ),
                  if (_legend)
                    for (final line in [l10n.legendUnknown, l10n.legendLock, l10n.legendRing, l10n.legendCheck, l10n.legendDouble])
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.xs),
                        child: Text(line, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                      ),
                  const SizedBox(height: AppSpace.xxl),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

final class _Tree extends StatelessWidget {
  const _Tree({required this.tree, required this.snapshot, required this.texts, required this.onJump});

  final GeneTreeDef tree;
  final Snapshot snapshot;
  final GeneTexts texts;
  final ValueChanged<TreeId> onJump;

  @override
  Widget build(BuildContext context) {
    final content = texts.content;
    final genes = [for (final g in content.genes) if (g.tree == tree.id) g];
    final places = <GeneId, (int, double)>{};
    final taken = <(int, double)>{};
    for (final g in genes) {
      final p = _place[g.id.value];
      if (p != null) {
        places[g.id] = p;
        taken.add(p);
      }
    }
    for (final g in genes.where((g) => !places.containsKey(g.id))) {
      var cell = (g.tier - 1, 0.0);
      while (taken.contains(cell)) {
        cell = cell.$2 < 2 ? (cell.$1, cell.$2 + 1) : (cell.$1 + 1, 0);
      }
      places[g.id] = cell;
      taken.add(cell);
    }
    final views = {for (final v in snapshot.genes) v.id: v};
    // Only rows with a visible node take space (05 §5.6: a beginning, not a wall).
    final rows = [
      for (final g in genes)
        if (views[g.id]!.display != GeneDisplay.hidden) places[g.id]!.$1 + 1,
    ].fold(1, (a, r) => r > a ? r : a);
    final height = rows * (AppSize.geneNodeHeight + _Grid.gapY);
    final links = <(Path, bool)>[];
    bool shown(GeneId id) => views[id] != null && views[id]!.display != GeneDisplay.hidden;
    for (final g in genes) {
      if (!shown(g.id)) continue;
      for (final parent in g.requires) {
        final from = places[parent];
        if (from == null || !shown(parent)) continue; // cross-tree parents show as a chip
        final to = places[g.id]!;
        final owned = views[parent]?.display == GeneDisplay.owned && views[g.id]?.display == GeneDisplay.owned;
        links.add((_link(from, to), owned));
      }
    }
    return SizedBox(
      width: _Grid.width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _Connectors(links))),
          for (final g in genes)
            if (views[g.id]!.display != GeneDisplay.hidden)
              Positioned(
                left: _Grid.of(places[g.id]!).dx,
                top: _Grid.of(places[g.id]!).dy,
                child: GeneNode(
                  gene: g,
                  view: views[g.id]!,
                  snapshot: snapshot,
                  texts: texts,
                  crossParents: [for (final p in g.requires) if (!places.containsKey(p)) content.geneById[p]!],
                  onJump: onJump,
                ),
              ),
        ],
      ),
    );
  }
}

/// A connector from a parent's bottom to a child's top. A link that skips a
/// row runs down the gap between columns, so it never passes behind a node.
Path _link((int, double) from, (int, double) to) {
  final a = _Grid.of(from) + const Offset(AppSize.geneNodeWidth / 2, AppSize.geneNodeHeight);
  final b = _Grid.of(to) + const Offset(AppSize.geneNodeWidth / 2, 0);
  if (to.$1 - from.$1 <= 1) {
    final midY = (a.dy + b.dy) / 2;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
  }
  final left = _Grid.of(from).dx;
  final gapX = b.dx >= a.dx ? left + AppSize.geneNodeWidth + _Grid.gapX / 2 : left - _Grid.gapX / 2;
  final topY = a.dy + _Grid.gapY / 2, bottomY = b.dy - _Grid.gapY / 2;
  return Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(a.dx, topY)
    ..lineTo(gapX, topY)
    ..lineTo(gapX, bottomY)
    ..lineTo(b.dx, bottomY)
    ..lineTo(b.dx, b.dy);
}

final class _Connectors extends CustomPainter {
  _Connectors(this.links);

  final List<(Path, bool)> links;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (path, owned) in links) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round
          ..color = owned ? AppColors.accent : AppColors.outline,
      );
    }
  }

  @override
  bool shouldRepaint(_Connectors old) => old.links.length != links.length || old.links != links;
}

/// GeneNode (06 §8, 05 §5.6): trait icon with the level it gives, name, and a
/// status line; one look per display state.
final class GeneNode extends StatelessWidget {
  const GeneNode({
    super.key,
    required this.gene,
    required this.view,
    required this.snapshot,
    required this.texts,
    this.crossParents = const [],
    this.onJump,
  });

  final GeneDef gene;
  final GeneView view;
  final Snapshot snapshot;
  final GeneTexts texts;
  final List<GeneDef> crossParents;
  final ValueChanged<TreeId>? onJump;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = texts.names.formats;
    final v = view;
    final unknown = v.display == GeneDisplay.unknown;
    final blockedText = v.display == GeneDisplay.revealed && v.blockedBy != RejectionReason.notEnoughEp
        ? texts.blocked(gene, v, snapshot, short: true)
        : null;
    final blocked = blockedText != null;
    final (status, statusColor) = switch (v.display) {
      GeneDisplay.unknown => (l10n.geneUnknown, AppColors.textDisabled),
      GeneDisplay.owned => (l10n.geneOwned, AppColors.accent),
      GeneDisplay.developing => (l10n.geneReadyInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)), AppColors.textSecondary),
      GeneDisplay.dropping => (l10n.geneDropsInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)), AppColors.warning),
      _ when blocked => (blockedText, AppColors.textSecondary),
      _ => (l10n.geneCost(f.whole(v.cost ?? 0)), v.affordable ? AppColors.accent : AppColors.textSecondary),
    };
    final trait = gene.trait;
    final level = texts.levelGiven(gene);
    final name = unknown ? '?' : context.tr(gene.name);
    final label = l10n.a11yGeneNode(
      unknown ? l10n.geneUnknown : context.tr(gene.name),
      trait == null ? '' : texts.names.trait(trait),
      level == null ? '' : '$level',
      [
        status,
        if (gene.requires.isNotEmpty) l10n.geneNeeds(gene.requires.map(texts.names.gene).join(', ')),
      ].join(', '),
    );
    final ring = v.display == GeneDisplay.developing || v.display == GeneDisplay.dropping;
    final node = Opacity(
      opacity: blocked ? 0.5 : 1,
      child: Container(
        width: AppSize.geneNodeWidth,
        height: AppSize.geneNodeHeight,
        padding: const EdgeInsets.all(AppSpace.s),
        decoration: BoxDecoration(
          color: v.display == GeneDisplay.owned ? AppColors.accent.withValues(alpha: 0.2) : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: unknown
              ? null
              : Border.all(
                  color: v.display == GeneDisplay.owned || v.display == GeneDisplay.developing ? AppColors.accent : AppColors.outline,
                  width: 1.5,
                ),
          boxShadow: gene.combination
              ? const [BoxShadow(color: AppColors.surface, spreadRadius: 3), BoxShadow(color: AppColors.outline, spreadRadius: 4.5)]
              : null,
        ),
        child: unknown
            ? Stack(
                children: [
                  Center(child: Text('?', style: AppType.title.copyWith(color: AppColors.textDisabled))),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Text(status, style: AppType.nodeStatus.copyWith(color: statusColor), maxLines: 1),
                  ),
                ],
              )
            : Stack(
                children: [
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (blocked) const GameIconView(GameIcon.lock, color: AppColors.textSecondary, size: 14),
                        if (v.display == GeneDisplay.owned) const GameIconView(GameIcon.check, color: AppColors.accent, size: 14),
                        if (trait != null) ...[
                          SizedBox.square(
                            dimension: 20,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (ring)
                                  CircularProgressIndicator(
                                    value: v.display == GeneDisplay.dropping ? 1 - v.progress : v.progress,
                                    strokeWidth: 2,
                                    color: v.display == GeneDisplay.dropping ? AppColors.warning : AppColors.accent,
                                    backgroundColor: AppColors.outline,
                                  ),
                                GameIconView(iconForId(trait.value)!, color: AppColors.textSecondary, size: 14),
                              ],
                            ),
                          ),
                          Text(' $level', style: AppType.nodeStatus.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 18,
                    child: Text(name, style: AppType.nodeName.copyWith(color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Text(status, style: AppType.nodeStatus.copyWith(color: statusColor), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
    );
    final dashed = unknown ? CustomPaint(foregroundPainter: _DashedBorder(), child: node) : node;
    return Semantics(
      button: !unknown,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: unknown ? null : () => showGeneSheet(context, gene.id),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            dashed,
            for (final p in crossParents)
              Positioned(
                left: AppSpace.s,
                top: -AppSpace.m,
                child: GestureDetector(
                  onTap: () => onJump?.call(p.tree),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs + 2, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Text(l10n.geneCrossParent(context.tr(p.name)), style: AppType.nodeStatus.copyWith(color: AppColors.textPrimary)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.card)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.outline;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}
