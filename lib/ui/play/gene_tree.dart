// A gene tree (08 §6.6): tiers are columns, left to right, and chains are
// rows, with their connectors, cross-tree chips and gene nodes.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../app/gene_advice.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/gene_layout.dart';
import '../widgets/labelled_button.dart';
import '../widgets/text_width.dart';
import 'gene_mark.dart';
import 'gene_texts.dart';

final class GeneTree extends StatefulWidget {
  const GeneTree({
    super.key,
    required this.tree,
    required this.snapshot,
    required this.picks,
    required this.selected,
    required this.onSelect,
  });

  final TreeId tree;
  final Snapshot snapshot;

  /// The good picks, of every tree.
  final List<GenePick> picks;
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
    final cells = geneCells(genes);
    bool shown(GeneDef g) => views[g.id]!.display != GeneDisplay.hidden;
    final (columns, rows) = geneTreeSize(cells);
    final frame = GameFrame.of(context);
    final left = frame.inset > 0 ? frame.inset : AppSpace.m;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - left - AppSpace.m;
        double share(int columns) => (width - GeneGrid.wideGap * (columns - 1)) / columns;
        // A fourth column that doesn't fit is reached by scrolling.
        final fits = share(columns) >= AppSize.geneNodeMinWidth;
        // Over the first row as between two: room for a good pick's disc.
        final gap = frame.tall ? AppSize.geneRowGapTall : AppSize.geneRowGap;
        final grid = GeneGrid(
          Size(math.min(share(fits ? columns : GeneGrid.columns), AppSize.geneNodeMaxWidth), GeneNode.heightOf(context)),
          gapY: gap,
        );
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
                padding: EdgeInsets.only(top: gap, bottom: math.max(gap, frame.bottom)),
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
    Map<GeneId, GeneCell> cells,
    Map<GeneId, GeneView> views,
    GeneGrid grid,
  ) {
    final texts = GeneTexts(context);
    final shown = [for (final g in genes) if (views[g.id]!.display != GeneDisplay.hidden) g];
    bool owned(GeneId id) => views[id]?.display == GeneDisplay.owned;
    final links = <GeneLink>[
      for (final g in shown)
        for (final p in g.requires)
          if (cells[p] case final from? when views[p]!.display != GeneDisplay.hidden)
            GeneLink(
              grid.of(from),
              grid.of(cells[g.id]!),
              lit: g.requires.every(owned),
              shared: g.requires.where(cells.containsKey).length > 1,
            ),
    ];
    final chips = {
      for (final g in shown) g.id: [for (final p in texts.foundParents(g, widget.snapshot)) if (!cells.containsKey(p)) p],
    };
    // Row by row for the screen reader.
    OrdinalSortKey order(GeneDef g) => OrdinalSortKey(cells[g.id]!.$2 * 10 + cells[g.id]!.$1);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: GeneConnectors(links))),
        for (final g in shown)
          Positioned.fromRect(
            rect: grid.of(cells[g.id]!),
            child: Semantics(
              sortKey: order(g),
              child: _InView(
                wanted: g.id == widget.selected,
                margin: grid.gapY,
                child: GeneNode(
                  gene: g,
                  view: views[g.id]!,
                  snapshot: widget.snapshot,
                  texts: texts,
                  pick: widget.picks.of(g.id),
                  under: chips[g.id]!.isEmpty ? 0 : _CrossParent.over(context, grid.gapY),
                  selected: g.id == widget.selected,
                  onTap: () => widget.onSelect(g.id),
                ),
              ),
            ),
          ),
        for (final g in shown)
          for (final p in chips[g.id]!)
            Positioned(
              left: grid.of(cells[g.id]!).left,
              top: grid.of(cells[g.id]!).top + _CrossParent.over(context, grid.gapY) - _CrossParent.heightOf(context),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: grid.node.width + _CrossParent.touch - (widget.picks.of(g.id) == null ? 0 : AppSize.adviceDisc),
                ),
                child: _CrossParent(name: texts.names.gene(p), onTap: () => widget.onSelect(p)),
              ),
            ),
      ],
    );
  }
}

/// Scrolls until [child] is whole in view, with [margin] around it, when it
/// becomes [wanted]: it may be chosen from outside the tree.
final class _InView extends StatefulWidget {
  const _InView({required this.wanted, required this.margin, required this.child});

  final bool wanted;
  final double margin;
  final Widget child;

  @override
  State<_InView> createState() => _InViewState();
}

final class _InViewState extends State<_InView> {
  @override
  void initState() {
    super.initState();
    if (widget.wanted) _show(animated: false);
  }

  @override
  void didUpdateWidget(_InView old) {
    super.didUpdateWidget(old);
    if (widget.wanted && !old.wanted) _show(animated: !context.reduceMotion);
  }

  void _show({required bool animated}) => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final box = context.findRenderObject()! as RenderBox;
        box.showOnScreen(
          rect: (Offset.zero & box.size).inflate(widget.margin),
          duration: animated ? AppMotion.medium : Duration.zero,
          curve: Curves.easeOut,
        );
      });

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The chip of a parent in another tree, over the node's top edge and no wider
/// than it, nor up to a good pick's disc: a longer name is cut short, and is
/// whole in the pane. Neither it nor its touch area reaches the card above.
final class _CrossParent extends StatelessWidget {
  const _CrossParent({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  static final _style = AppType.nodeStatus.copyWith(height: 12 / 11, color: AppColors.textPrimary);
  static const _border = 1.0;

  /// What it leaves free under the card above.
  static const _clear = 2.0;

  static double heightOf(BuildContext context) => GeneNode._line(context, _style) + 2 * _border;

  /// How much of the node it covers, [gap] being what there is between rows.
  static double over(BuildContext context, double gap) => heightOf(context) + _clear - gap;

  /// How far its touch area goes on at its sides and below it.
  static const touch = AppSpace.s;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppSize.maxTextScaleHud,
        // The node's own label says what it needs.
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: context.withSound(onTap),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(touch, 0, touch, touch),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs + 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(color: AppColors.outline, width: _border),
                ),
                child: Text(context.l10n.geneCrossParent(name), maxLines: 1, overflow: TextOverflow.ellipsis, style: _style),
              ),
            ),
          ),
        ),
      );
}

/// GeneNode (08 §6.6): the name on top; what it would do now, if the player
/// could get it; its status and the level it gives below. One look per display
/// state.
final class GeneNode extends StatelessWidget {
  const GeneNode({
    super.key,
    required this.gene,
    required this.view,
    required this.snapshot,
    required this.texts,
    required this.pick,
    this.under = 0,
    required this.selected,
    required this.onTap,
  });

  final GeneDef gene;
  final GeneView view;
  final Snapshot snapshot;
  final GeneTexts texts;

  /// If it is one of the good picks.
  final GenePick? pick;

  /// How much of its top a chip covers.
  final double under;
  final bool selected;
  final VoidCallback onTap;

  static const _ring = 22.0;
  static const _icon = 14.0;

  /// What a name leaves free at its right for a good pick's disc.
  static const _clearOfDisc = 10.0;

  static TextScaler _scaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppSize.maxTextScaleHud);

  static double _paddingY(BuildContext context) => GameFrame.of(context).tall ? AppSpace.s - 2 : GeneNodeFrame.lowPadding;

  static double _line(BuildContext context, TextStyle style) => _scaler(context).scale(style.fontSize!) * style.height!;

  /// How much lower its name starts, to clear the chip.
  double _belowChip(BuildContext context) => math.max(0, under - GeneNodeFrame.heightWith(_paddingY(context)) / 2);

  /// Two lines of name over the mark and the status, however large the text.
  static double heightOf(BuildContext context) => math.max(
        GameFrame.of(context).tall ? AppSize.geneNodeHeightTall : AppSize.geneNodeHeight,
        (GeneNodeFrame.heightWith(_paddingY(context)) + 2 * _line(context, AppType.nodeName) + 2 * _line(context, AppType.nodeStatus))
            .ceilToDouble(),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = view;
    final owned = v.display == GeneDisplay.owned;
    final unknown = v.display == GeneDisplay.unknown;
    final blocked = v.display == GeneDisplay.revealed && !v.affordable && v.blockedBy != RejectionReason.notEnoughEp;
    final running = v.display == GeneDisplay.developing || v.display == GeneDisplay.dropping;
    final secondary = AppType.nodeStatus.copyWith(color: AppColors.textSecondary);
    final mark = geneMark(v, snapshot);
    final advised = pick != null;
    final (String status, GameIcon? icon, TextStyle style) = switch (v.display) {
      GeneDisplay.owned => (l10n.geneOwned, GameIcon.check, secondary),
      GeneDisplay.developing => (l10n.geneReadyInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)), null, secondary),
      GeneDisplay.dropping => (
          l10n.geneDropsInNode(texts.epochs(v.ticksLeft ?? 0, snapshot)),
          null,
          secondary.copyWith(color: AppColors.warning),
        ),
      _ when v.blockedBy == RejectionReason.noFreeSlot => (l10n.blockedSlotsNode, GameIcon.lock, secondary),
      _ when blocked => (l10n.geneLockedNode, GameIcon.lock, secondary),
      _ => (
          l10n.geneCost(texts.names.formats.whole(v.cost ?? 0)),
          null,
          GeneTexts.priceStyle(AppType.nodeStatus, payable: v.affordable),
        ),
    };
    final trait = gene.trait;
    final level = texts.levelGiven(gene);
    return LabelledButton(
      selected: selected,
      label: _label(context, status, mark),
      onTap: onTap,
      builder: (onTap) => GestureDetector(
        onTap: onTap,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: _scaler(context)),
          child: GeneNodeFrame(
            known: !unknown,
            developed: owned,
            combination: gene.combination,
            selected: selected,
            advised: advised,
            paddingY: _paddingY(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: _belowChip(context)),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: advised ? _clearOfDisc : 0),
                    child: GeneName(
                      context.tr(gene.name),
                      style: AppType.nodeName.copyWith(color: blocked ? AppColors.textSecondary : AppColors.textPrimary),
                    ),
                  ),
                ),
                if (mark != null) GeneMarkView.fitted(mark, texts: texts),
                SizedBox(
                  height: math.max(running ? _ring : 0, _line(context, AppType.nodeStatus)),
                  child: Row(
                    children: [
                      Expanded(child: _Status(text: status, mark: icon, style: style)),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// «Thrift Cells, Efficiency level 2, good pick now, helps 3 of your
  /// populations, 92 EP, you can develop it, needs Slow Burn»; a gene that
  /// can't be developed says why. Only the parents already found are named.
  String _label(BuildContext context, String status, GeneMark? mark) {
    final l10n = context.l10n;
    final trait = gene.trait;
    final reason = view.display == GeneDisplay.revealed ? texts.blocked(gene, view, snapshot) : null;
    final parents = [for (final p in texts.foundParents(gene, snapshot)) texts.names.gene(p)];
    final needs = [if (parents.isNotEmpty) l10n.geneNeeds(texts.names.formats.list(parents))];
    if (view.display == GeneDisplay.unknown) return [l10n.geneUnknown, ...needs].join(', ');
    final state = [
      if (pick case final pick?) texts.pickSpoken(pick),
      if (mark != null) texts.markSpoken(mark),
      if (view.affordable) l10n.a11yGeneAffordable(texts.names.formats.whole(view.cost ?? 0)) else reason ?? status,
      if (view.blockedBy != RejectionReason.needsParent) ...needs,
    ].join(', ');
    final name = context.tr(gene.name);
    return trait == null ? '$name, $state' : l10n.a11yGeneNode(name, texts.names.trait(trait), '${texts.levelGiven(gene)}', state);
  }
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
