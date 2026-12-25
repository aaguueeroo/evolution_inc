// The shape of a gene tree, shared by Genes (08 §6.6) and the notebook
// (§6.15), so a gene is in the same place in both: tiers are columns, left to
// right, and chains are rows, with their connectors and the frame of a node.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/advice_mark.dart';
import '../../theme/tokens.dart';
import 'dashes.dart';
import 'text_width.dart';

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
typedef GeneCell = (int, double);

/// The measures of a tree's grid.
final class GeneGrid {
  const GeneGrid(this.node, {this.gapX = wideGap, this.gapY = 8});

  /// The size of a node.
  final Size node;
  final double gapX;
  final double gapY;

  static const wideGap = 18.0;

  /// The fewest columns the width is shared between.
  static const columns = 3;

  Rect of(GeneCell c) => Offset(c.$1 * (node.width + gapX), c.$2 * (node.height + gapY)) & node;

  Size size(int columns, int rows) => Size(columns * (node.width + gapX) - gapX, rows * (node.height + gapY) - gapY);
}

/// Where each of a tree's [genes] goes.
Map<GeneId, GeneCell> geneCells(List<GeneDef> genes) {
  final cells = <GeneId, GeneCell>{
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

/// (columns, rows) that [cells] take.
(int, int) geneTreeSize(Map<GeneId, GeneCell> cells) => cells.values.fold(
  (GeneGrid.columns, 1),
  (a, c) => (c.$1 + 1 > a.$1 ? c.$1 + 1 : a.$1, c.$2.ceil() + 1 > a.$2 ? c.$2.ceil() + 1 : a.$2),
);

/// From a parent's right edge to a child's left one. A link to another row
/// turns in the gap before the child, a little off the straight one's place.
@immutable
final class GeneLink {
  const GeneLink(this.from, this.to, {required this.lit, required this.shared, this.gap = GeneGrid.wideGap});

  final Rect from;
  final Rect to;

  /// In `accent`: the way to the child is open.
  final bool lit;

  /// The child has another parent in this tree.
  final bool shared;

  /// Between the columns.
  final double gap;

  static const _off = 8.0;

  List<Offset> get points {
    final a = from.centerRight, b = to.centerLeft;
    if (a.dy == b.dy) return [a, b];
    final down = b.dy > a.dy ? 1.0 : -1.0;
    final startY = a.dy + down * _off, endY = b.dy - (shared ? down * _off : 0), x = b.dx - gap / 2;
    return [Offset(a.dx, startY), Offset(x, startY), Offset(x, endY), Offset(b.dx, endY)];
  }

  @override
  bool operator ==(Object other) =>
      other is GeneLink &&
      other.from == from &&
      other.to == to &&
      other.lit == lit &&
      other.shared == shared &&
      other.gap == gap;

  @override
  int get hashCode => Object.hash(from, to, lit, shared, gap);
}

final class GeneConnectors extends CustomPainter {
  const GeneConnectors(this.links);

  final List<GeneLink> links;

  @override
  void paint(Canvas canvas, Size size) {
    // The lit ones over the others where they share a stretch.
    for (final lit in [false, true]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = lit ? AppColors.accent : AppColors.outline;
      for (final l in links.where((l) => l.lit == lit)) {
        canvas.drawPath(Path()..addPolygon(l.points, false), paint);
      }
    }
  }

  @override
  bool shouldRepaint(GeneConnectors old) => !listEquals(old.links, links);
}

/// The box of a gene: dashed while unknown, `accent` once developed, a double
/// border for a combination, a ring when selected; for a good pick, an
/// `accent` border and the bookmark on its corner.
final class GeneNodeFrame extends StatelessWidget {
  const GeneNodeFrame({
    super.key,
    required this.known,
    required this.developed,
    required this.combination,
    required this.selected,
    required this.child,
    this.advised = false,
    this.fill = AppColors.surfaceRaised,
    this.paddingY = lowPadding,
  });

  final bool known;
  final bool developed;
  final bool combination;
  final bool selected;

  /// Of a gene known and not developed.
  final Color fill;

  /// A good pick now.
  final bool advised;

  /// Above and below [child].
  final double paddingY;
  final Widget child;

  static const lowPadding = 5.0;
  static const _border = 1.5;

  /// How far the bookmark's disc goes past the corner.
  static const _discOut = 4.0;

  /// What the frame takes of a node's height.
  static double heightWith(double paddingY) => 2 * (paddingY + _border);

  @override
  Widget build(BuildContext context) {
    final border = developed || advised ? AppColors.accent : AppColors.outline;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        if (combination) const _Outline(gap: _border, width: _border, color: AppColors.outline),
        if (selected) _Outline(gap: combination ? 4.5 : 2, width: 2, color: AppColors.accent),
        CustomPaint(
          foregroundPainter: known ? null : const _DashedBorder(),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: paddingY),
            decoration: BoxDecoration(
              color: !known
                  ? AppColors.canvas
                  : (developed ? Color.alphaBlend(AppColors.accent.withValues(alpha: 0.2), AppColors.canvas) : fill),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: known ? Border.all(color: border, width: _border) : null,
            ),
            child: known ? child : Center(child: Text('?', style: AppType.title.copyWith(color: AppColors.textSecondary))),
          ),
        ),
        if (advised) const Positioned(top: -_discOut, right: -_discOut, child: AdviceMark.disc()),
      ],
    );
  }
}

/// The frame of an unknown gene, or of a combination, small enough to stand
/// beside a text (08 §6.6, legend).
final class GeneFrameMark extends StatelessWidget {
  const GeneFrameMark.unknown({super.key}) : _known = false;
  const GeneFrameMark.combination({super.key}) : _known = true;

  final bool _known;

  static const _size = Size(20, 16);
  static const _radius = 3.0;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
        size: _size,
        child: _known
            ? Padding(
                padding: const EdgeInsets.all(2 * GeneNodeFrame._border),
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    const _Outline(gap: GeneNodeFrame._border, width: GeneNodeFrame._border, color: AppColors.outline, radius: _radius),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_radius),
                        border: Border.all(color: AppColors.outline, width: GeneNodeFrame._border),
                      ),
                    ),
                  ],
                ),
              )
            : CustomPaint(
                foregroundPainter: const _DashedBorder(radius: _radius, on: 3, off: 2.5),
                child: Center(
                  child: Text(
                    '?',
                    textScaler: TextScaler.noScaling,
                    style: AppType.nodeStatus.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
      );
}

/// A second border round a node, [gap] away from it.
final class _Outline extends StatelessWidget {
  const _Outline({required this.gap, required this.width, required this.color, this.radius = AppRadius.card});

  final double gap;
  final double width;
  final Color color;

  /// Of the node.
  final double radius;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        left: -gap - width,
        top: -gap - width,
        right: -gap - width,
        bottom: -gap - width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius + gap + width),
            border: Border.all(color: color, width: width),
          ),
        ),
      );
}

final class _DashedBorder extends CustomPainter {
  const _DashedBorder({this.radius = AppRadius.card, this.on = 5, this.off = 4});

  final double radius;
  final double on;
  final double off;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        dashed(
          Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius))),
          on: on,
          off: off,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.outline,
      );

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}

/// A gene's name in its node; it shrinks rather than break a word that is
/// wider than the node, or lose its end.
final class GeneName extends StatelessWidget {
  const GeneName(this.text, {super.key, required this.style, this.maxLines = 2});

  final String text;
  final TextStyle style;
  final int maxLines;

  /// Smaller than this it couldn't be read.
  static const _least = 0.7;
  static const _step = 0.03;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          // Text doesn't shrink quite evenly: a point to spare.
          var scale = math.min(1.0, (box.maxWidth - 1) / longestWordWidth(context, text, style));
          TextStyle at(double scale) => style.copyWith(fontSize: style.fontSize! * scale);
          while (scale > _least && !textFits(context, text, at(scale), box, maxLines: maxLines)) {
            scale -= _step;
          }
          return Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: at(scale));
        },
      );
}
