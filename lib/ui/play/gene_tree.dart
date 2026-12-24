// A gene tree (08 §6.6): tiers are columns, left to right, and chains are
// rows, with their connectors, cross-tree chips and gene nodes.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/labelled_button.dart';
import '../widgets/text_width.dart';
import 'gene_texts.dart';

/// The row of each gene; its column is its tier. A row of 1.5 is centered
/// between two. Genes not listed take the next free row of their column.
const Map<String, double> _rows = {
  // Survival: Tempered Hide between Heat and Cold, which it joins.
  'ember_skin': 0, 'heat_vents': 0, 'furnace_core': 0,
  'tempered_hide': 1,
  'frost_lattice': 2, 'ice_mantle': 2, 'glacier_core': 2,
  'slow_burn': 3, 'thrift_cells': 3, 'quiet_metabolism': 3,
  // Body.
  'rowing_cilia': 0, 'stride_frame': 0, 'cliff_grip': 0,
  'trail_song': 1,
  'stone_sinew': 2, 'basalt_bulk': 2, 'crag_plates': 2,
  // Mind: Spark Nodes centered over the chains it starts.
  'spark_nodes': 1.5,
  'echo_loops': 0, 'thought_web': 0, 'far_mind': 0,
  'kin_bonds': 1, 'rooted_kin': 1,
  'common_larder': 2,
  'signal_glow': 3, 'chorus': 3,
};

/// (column, row).
typedef _Cell = (int, double);

/// The measures of a tree's grid.
final class _Grid {
  const _Grid(this.node);

  /// The size of a node.
  final Size node;

  static const gapX = 18.0;
  static const gapY = 8.0;

  /// The fewest columns the width is shared between.
  static const columns = 3;

  Rect of(_Cell c) => Offset(c.$1 * (node.width + gapX), c.$2 * (node.height + gapY)) & node;

  Size size(int columns, int rows) =>
      Size(columns * (node.width + gapX) - gapX, rows * (node.height + gapY) - gapY);
}

final class GeneTree extends StatefulWidget {
  const GeneTree({super.key, required this.tree, required this.snapshot, required this.selected, required this.onSelect});

  final TreeId tree;
  final Snapshot snapshot;
  final GeneId? selected;

  /// A gene tapped, here or its chip on a gene of this tree that needs it;
  /// null for a tap on the empty tree.
  final ValueChanged<GeneId?> onSelect;

  @override
  State<GeneTree> createState() => _GeneTreeState();
}

final class _GeneTreeState extends State<GeneTree> {
  ScrollController? _sideways;

  /// Whether the tree goes on past the left and the right edge.
  final _cut = ValueNotifier((false, false));

  static const _fade = 16.0;
  static const _top = AppSpace.s;

  @override
  void dispose() {
    _sideways?.dispose();
    _cut.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetrics m) {
    if (m.axis == Axis.horizontal) _cut.value = (m.pixels > m.minScrollExtent, m.pixels < m.maxScrollExtent);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final genes = [for (final g in context.services.content.genes) if (g.tree == widget.tree) g];
    final views = {for (final v in widget.snapshot.genes) v.id: v};
    final cells = _cells(genes);
    bool shown(GeneDef g) => views[g.id]!.display != GeneDisplay.hidden;
    final columns = genes.fold(_Grid.columns, (a, g) => math.max(a, g.tier));
    final rows = cells.values.fold(1, (a, c) => math.max(a, c.$2.ceil() + 1));
    final frame = GameFrame.of(context);
    final left = frame.inset > 0 ? frame.inset : AppSpace.m;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - left - AppSpace.m;
        double share(int columns) => (width - _Grid.gapX * (columns - 1)) / columns;
        // A fourth column that doesn't fit is reached by scrolling.
        final fits = share(columns) >= AppSize.geneNodeMinWidth;
        final grid = _Grid(Size(
          math.min(share(fits ? columns : _Grid.columns), AppSize.geneNodeMaxWidth),
          GeneNode.heightOf(context),
        ));
        final size = grid.size(columns, rows);
        final overflow = math.max(0.0, size.width - width);
        // It opens showing the last column found so far.
        final last = genes.where(shown).fold(1, (a, g) => math.max(a, g.tier));
        _sideways ??= ScrollController(
          initialScrollOffset: (grid.of((last - 1, 0)).right - width).clamp(0, overflow),
        );
        return Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () => widget.onSelect(null),
              child: SingleChildScrollView(
                key: PageStorageKey('${widget.tree.value} down'),
                padding: EdgeInsets.only(top: _top, bottom: math.max(_top, frame.bottom)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: double.infinity),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (n) => _onMetrics(n.metrics),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (n) => _onMetrics(n.metrics),
                        child: SingleChildScrollView(
                          key: PageStorageKey('${widget.tree.value} across'),
                          controller: _sideways,
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          padding: EdgeInsets.only(left: left, right: AppSpace.m),
                          child: SizedBox.fromSize(size: size, child: _nodes(context, genes, cells, views, grid)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final right in [false, true])
              Positioned(
                top: 0,
                bottom: 0,
                left: right ? null : 0,
                right: right ? 0 : null,
                width: _fade,
                child: IgnorePointer(
                  child: ValueListenableBuilder(
                    valueListenable: _cut,
                    builder: (context, cut, _) => (right ? cut.$2 : cut.$1)
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: right ? Alignment.centerRight : Alignment.centerLeft,
                                end: right ? Alignment.centerLeft : Alignment.centerRight,
                                colors: [AppColors.canvas, AppColors.canvas.withValues(alpha: 0)],
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _nodes(
    BuildContext context,
    List<GeneDef> genes,
    Map<GeneId, _Cell> cells,
    Map<GeneId, GeneView> views,
    _Grid grid,
  ) {
    final texts = GeneTexts(context);
    final shown = [for (final g in genes) if (views[g.id]!.display != GeneDisplay.hidden) g];
    bool owned(GeneId id) => views[id]?.display == GeneDisplay.owned;
    final links = <_Link>[
      for (final g in shown)
        for (final p in g.requires)
          if (cells[p] case final from? when views[p]!.display != GeneDisplay.hidden)
            _Link(
              grid.of(from),
              grid.of(cells[g.id]!),
              ready: g.requires.every(owned),
              shared: g.requires.where(cells.containsKey).length > 1,
            ),
    ];
    // Row by row for the screen reader.
    OrdinalSortKey order(GeneDef g) => OrdinalSortKey(cells[g.id]!.$2 * 10 + cells[g.id]!.$1);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: _Connectors(links))),
        for (final g in shown)
          Positioned.fromRect(
            rect: grid.of(cells[g.id]!),
            child: Semantics(
              sortKey: order(g),
              child: GeneNode(
                gene: g,
                view: views[g.id]!,
                snapshot: widget.snapshot,
                texts: texts,
                selected: g.id == widget.selected,
                onTap: () => widget.onSelect(g.id),
              ),
            ),
          ),
        for (final g in shown)
          for (final p in texts.foundParents(g, widget.snapshot))
            if (!cells.containsKey(p))
              Positioned(
                left: 0,
                right: 0,
                top: grid.of(cells[g.id]!).top - _CrossParent.above,
                child: Row(
                  children: [
                    // It starts with its node, or before when it would go past
                    // the tree's edge.
                    Flexible(child: SizedBox(width: grid.of(cells[g.id]!).left)),
                    _CrossParent(name: texts.names.gene(p), onTap: () => widget.onSelect(p)),
                  ],
                ),
              ),
      ],
    );
  }

  Map<GeneId, _Cell> _cells(List<GeneDef> genes) {
    final cells = <GeneId, _Cell>{
      for (final g in genes)
        if (_rows[g.id.value] case final row?) g.id: (g.tier - 1, row),
    };
    for (final g in genes.where((g) => !cells.containsKey(g.id))) {
      var row = 0.0;
      while (cells.containsValue((g.tier - 1, row))) {
        row++;
      }
      cells[g.id] = (g.tier - 1, row);
    }
    return cells;
  }
}

/// The chip of a parent in another tree, on the node's top edge.
final class _CrossParent extends StatelessWidget {
  const _CrossParent({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  /// How far over the node it starts; its touch area goes on round it.
  static const above = 16.0;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppSize.maxTextScaleHud,
        // The node's own label says what it needs.
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: context.withSound(onTap),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs + 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Text(context.l10n.geneCrossParent(name), style: AppType.nodeStatus.copyWith(color: AppColors.textPrimary)),
              ),
            ),
          ),
        ),
      );
}

/// From a parent's right edge to a child's left one. A link to another row
/// turns in the gap before the child, a little off the straight one's place.
@immutable
final class _Link {
  const _Link(this.from, this.to, {required this.ready, required this.shared});

  final Rect from;
  final Rect to;

  /// Everything the child needs is developed.
  final bool ready;

  /// The child has another parent in this tree.
  final bool shared;

  static const _off = 8.0;

  List<Offset> get points {
    final a = from.centerRight, b = to.centerLeft;
    if (a.dy == b.dy) return [a, b];
    final down = b.dy > a.dy ? 1.0 : -1.0;
    final startY = a.dy + down * _off, endY = b.dy - (shared ? down * _off : 0), x = b.dx - _Grid.gapX / 2;
    return [Offset(a.dx, startY), Offset(x, startY), Offset(x, endY), Offset(b.dx, endY)];
  }

  @override
  bool operator ==(Object other) =>
      other is _Link && other.from == from && other.to == to && other.ready == ready && other.shared == shared;

  @override
  int get hashCode => Object.hash(from, to, ready, shared);
}

final class _Connectors extends CustomPainter {
  _Connectors(this.links);

  final List<_Link> links;

  @override
  void paint(Canvas canvas, Size size) {
    // The ready ones over the others where they share a stretch.
    for (final ready in [false, true]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ready ? AppColors.accent : AppColors.outline;
      for (final l in links.where((l) => l.ready == ready)) {
        canvas.drawPath(Path()..addPolygon(l.points, false), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Connectors old) => !listEquals(old.links, links);
}

/// GeneNode (08 §6.6): the name on top; its status and the level it gives
/// below. One look per display state.
final class GeneNode extends StatelessWidget {
  const GeneNode({
    super.key,
    required this.gene,
    required this.view,
    required this.snapshot,
    required this.texts,
    required this.selected,
    required this.onTap,
  });

  final GeneDef gene;
  final GeneView view;
  final Snapshot snapshot;
  final GeneTexts texts;
  final bool selected;
  final VoidCallback onTap;

  static const _padding = AppSpace.s;
  static const _ring = 22.0;
  static const _icon = 14.0;

  static TextScaler _scaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppSize.maxTextScaleHud);

  /// Two lines of name over the status, however large the text.
  static double heightOf(BuildContext context) {
    final text = _scaler(context);
    final name = 2 * text.scale(AppType.nodeName.fontSize!) * AppType.nodeName.height!;
    return math.max(
      MediaQuery.sizeOf(context).height >= AppSize.tallScreen ? AppSize.geneNodeHeightTall : AppSize.geneNodeHeight,
      (2 * _padding + name + math.max(_ring, text.scale(AppType.nodeStatus.fontSize!) * AppType.nodeStatus.height!)).ceilToDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = view;
    final owned = v.display == GeneDisplay.owned;
    final unknown = v.display == GeneDisplay.unknown;
    final blocked = v.display == GeneDisplay.revealed && !v.affordable && v.blockedBy != RejectionReason.notEnoughEp;
    final running = v.display == GeneDisplay.developing || v.display == GeneDisplay.dropping;
    final secondary = AppType.nodeStatus.copyWith(color: AppColors.textSecondary);
    final (String status, GameIcon? mark, TextStyle style) = switch (v.display) {
      GeneDisplay.owned => (l10n.geneOwned, GameIcon.check, secondary),
      GeneDisplay.developing => (l10n.geneReadyInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)), null, secondary),
      GeneDisplay.dropping => (
          l10n.geneDropsInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)),
          null,
          secondary.copyWith(color: AppColors.warning),
        ),
      _ when blocked => (l10n.geneLockedNode, GameIcon.lock, secondary),
      _ => (
          l10n.geneCost(texts.names.formats.whole(v.cost ?? 0)),
          null,
          v.affordable ? secondary.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600) : secondary,
        ),
    };
    final trait = gene.trait;
    final level = texts.levelGiven(gene);
    final border = owned ? AppColors.accent : AppColors.outline;
    return LabelledButton(
      selected: selected,
      label: _label(context, status),
      onTap: onTap,
      builder: (onTap) => GestureDetector(
        onTap: onTap,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: _scaler(context)),
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              if (gene.combination && !selected) const _Outline(gap: 1.5, width: 1.5, color: AppColors.outline),
              if (selected) const _Outline(gap: 2, width: 2, color: AppColors.accent),
              CustomPaint(
                foregroundPainter: unknown ? const _DashedBorder() : null,
                child: Container(
                  padding: const EdgeInsets.all(_padding),
                  decoration: BoxDecoration(
                    color: unknown
                        ? AppColors.canvas
                        : (owned ? Color.alphaBlend(AppColors.accent.withValues(alpha: 0.2), AppColors.canvas) : AppColors.surfaceRaised),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: unknown ? null : Border.all(color: border, width: 1.5),
                  ),
                  child: unknown
                      ? Center(child: Text('?', style: AppType.title.copyWith(color: AppColors.textSecondary)))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _Name(
                                context.tr(gene.name),
                                color: blocked ? AppColors.textSecondary : AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(
                              height: _ring - 2 * 1.5, // the border takes its own
                              child: OverflowBox(
                                maxHeight: _ring,
                                child: Row(
                                  children: [
                                    Expanded(child: _Status(text: status, mark: mark, style: style)),
                                    const SizedBox(width: AppSpace.xs),
                                    if (trait != null || running)
                                      SizedBox.square(
                                        dimension: running ? _ring : _icon,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            if (running)
                                              Positioned.fill(
                                                child: CircularProgressIndicator(
                                                  value: v.display == GeneDisplay.dropping ? 1 - v.progress : v.progress,
                                                  strokeWidth: 2,
                                                  strokeAlign: BorderSide.strokeAlignInside,
                                                  color: v.display == GeneDisplay.dropping ? AppColors.warning : AppColors.accent,
                                                  backgroundColor: AppColors.outline,
                                                ),
                                              ),
                                            GameIconView(
                                              trait == null ? GameIcon.genes : iconForId(trait.value)!,
                                              color: blocked ? AppColors.textSecondary : AppColors.textPrimary,
                                              size: _icon,
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (level != null)
                                      Padding(
                                        padding: const EdgeInsets.only(left: AppSpace.xs),
                                        child: Text(
                                          '$level',
                                          style: AppType.nodeStatus.copyWith(
                                            color: blocked ? AppColors.textSecondary : AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// «Thrift Cells, Efficiency level 2, 92 EP, you can develop it, needs Slow
  /// Burn»; a gene that can't be developed says why. Only the parents already
  /// found are named.
  String _label(BuildContext context, String status) {
    final l10n = context.l10n;
    final trait = gene.trait;
    final reason = view.display == GeneDisplay.revealed ? texts.blocked(gene, view, snapshot) : null;
    final parents = [for (final p in texts.foundParents(gene, snapshot)) texts.names.gene(p)];
    final needs = [if (parents.isNotEmpty) l10n.geneNeeds(texts.names.formats.list(parents))];
    if (view.display == GeneDisplay.unknown) return [l10n.geneUnknown, ...needs].join(', ');
    final state = [
      if (view.affordable) l10n.a11yGeneAffordable(texts.names.formats.whole(view.cost ?? 0)) else reason ?? status,
      if (view.blockedBy != RejectionReason.needsParent) ...needs,
    ].join(', ');
    final name = context.tr(gene.name);
    return trait == null ? '$name, $state' : l10n.a11yGeneNode(name, texts.names.trait(trait), '${texts.levelGiven(gene)}', state);
  }
}

/// A gene's name, on two lines; it shrinks rather than break a word that is
/// wider than its node.
final class _Name extends StatelessWidget {
  const _Name(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          // Text doesn't shrink quite evenly: a point to spare.
          final fits = math.min(1.0, (box.maxWidth - 1) / longestWordWidth(context, text, AppType.nodeName));
          return Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.nodeName.copyWith(color: color, fontSize: AppType.nodeName.fontSize! * fits),
          );
        },
      );
}

/// A node's status. In a narrow node its mark gives way to the word, and the
/// longest Spanish ones at large text shrink a little rather than be cut.
final class _Status extends StatelessWidget {
  const _Status({required this.text, required this.mark, required this.style});

  final String text;
  final GameIcon? mark;
  final TextStyle style;

  static const _mark = 11.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final room = textWidth(context, text, style) + _mark + AppSpace.xs <= box.maxWidth;
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                if (mark != null && room) ...[
                  GameIconView(mark!, color: mark == GameIcon.check ? AppColors.accent : style.color!, size: _mark),
                  const SizedBox(width: AppSpace.xs),
                ],
                Text(text, style: style, maxLines: 1),
              ],
            ),
          );
        },
      );
}

/// A second border round a node, [gap] away from it.
final class _Outline extends StatelessWidget {
  const _Outline({required this.gap, required this.width, required this.color});

  final double gap;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        left: -gap - width,
        top: -gap - width,
        right: -gap - width,
        bottom: -gap - width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card + gap + width),
            border: Border.all(color: color, width: width),
          ),
        ),
      );
}

final class _DashedBorder extends CustomPainter {
  const _DashedBorder();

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
