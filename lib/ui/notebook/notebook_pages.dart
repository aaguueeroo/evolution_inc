// The pages of the notebook (08 §6.15): the achievements, a gene tree and the
// world, each on the chart grid the world is drawn on. An entry is read by
// tapping it.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../app/achievements/achievement_defs.dart';
import '../../app/achievements/notebook_view.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/game_frame.dart';
import '../widgets/gene_layout.dart';
import '../widgets/notebook_marks.dart';
import '../widgets/segment_tabs.dart';
import 'notebook_pick.dart';
import 'notebook_texts.dart';

final _line = AppColors.outline.withValues(alpha: 0.13);

double _margin(GameFrame f) => f.wide ? math.max(f.inset, AppSpace.s) : AppSpace.xs;

/// The sea's chart behind a page: squares, or only the lines between
/// [columns].
final class _Chart extends CustomPainter {
  const _Chart({this.columns, this.left = 0});

  final int? columns;
  final double left;

  static const _square = 44.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _line;
    void down(double x) => canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    if (columns case final columns?) {
      for (var i = 0; i <= columns; i++) {
        down(left + i * (size.width - 2 * left) / columns);
      }
      return;
    }
    for (var x = 0.0; x < size.width; x += _square) {
      down(x);
    }
    for (var y = _square; y < size.height; y += _square) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_Chart old) => old.columns != columns || old.left != left;
}

/// Mark and name in a cell; the whole cell is the button.
final class NotebookCell extends StatelessWidget {
  const NotebookCell({
    super.key,
    required this.mark,
    required this.name,
    required this.noted,
    required this.isNew,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final Widget mark;

  /// Null: a hidden achievement.
  final String? name;
  final bool noted;
  final bool isNew;
  final bool selected;

  /// For a screen reader.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = GameFrame.of(context).wide ? AppType.cellNameWide : AppType.cellName;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          padding: const EdgeInsets.only(top: AppSpace.xs, bottom: 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceRaised : null,
            borderRadius: BorderRadius.circular(AppRadius.cell),
            border: selected
                ? Border.all(color: AppColors.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
                : null,
          ),
          child: Column(
            children: [
              NewDot(show: isNew, child: mark),
              const SizedBox(height: 3),
              if (name case final name?)
                // A long word shrinks before it breaks.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    evenLines(name),
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: noted
                        ? style.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)
                        : style.copyWith(color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of cells, as tall as the tallest and [height] at least; [columns]
/// wide even when it isn't full.
final class _CellRow extends StatelessWidget {
  const _CellRow({required this.cells, required this.columns, required this.height});

  final List<Widget> cells;
  final int columns;
  final double height;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in cells) Expanded(child: c),
              if (cells.length < columns) Spacer(flex: columns - cells.length),
            ],
          ),
        ),
      );
}

List<List<T>> _rowsOf<T>(List<T> all, int columns) =>
    [for (var i = 0; i < all.length; i += columns) all.sublist(i, math.min(i + columns, all.length))];

/// Above this the marks need more room: fewer in a row.
bool largePageText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > AppSize.notebookLargeText;

/// What every page shares: the chart behind, its scroll, and its count when
/// the tabs have no room for it.
final class _Page extends StatelessWidget {
  const _Page({required this.chart, this.count, required this.children});

  final _Chart chart;
  final PageCount? count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: chart,
        child: SingleChildScrollView(
          primary: false,
          padding: EdgeInsets.only(bottom: GameFrame.of(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (count case final count? when largePageText(context))
                Padding(
                  padding: EdgeInsets.fromLTRB(_margin(GameFrame.of(context)) + AppSpace.xs, AppSpace.s, 0, AppSpace.xs),
                  // The tab says it.
                  child: ExcludeSemantics(
                    child: Text(countText(count), style: AppType.numberSmall.copyWith(color: AppColors.textSecondary)),
                  ),
                ),
              ...children,
            ],
          ),
        ),
      );
}

final class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key, required this.view, required this.picked, required this.onPick});

  final NotebookView view;
  final NotebookPick? picked;
  final ValueChanged<NotebookPick> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GameFrame.of(context);
    final margin = _margin(f);
    final columns = largePageText(context) ? 4 : 6;
    final line = BorderSide(color: _line);
    Widget cell(int index, AchievementView a) {
      final pick = pickOf(NotebookEntryKind.achievement, index);
      final def = a.def;
      return NotebookCell(
        mark: AchievementMark(
          def,
          earned: a.earned != null,
          size: f.wide ? AppSize.notebookMarkWide : AppSize.notebookMark,
        ),
        name: def == null ? null : context.tr(def.name),
        noted: a.earned != null,
        isNew: a.isNew,
        selected: pick == picked,
        label: def == null
            ? l10n.notebookHidden
            : l10n.a11yAchievement(
                context.tr(def.name),
                '${a.earned != null}',
                '${a.isNew}',
                '${def.tier == AchievementTier.hard}',
              ),
        onTap: () => onPick(pick),
      );
    }

    return _Page(
      chart: _Chart(columns: columns, left: margin),
      count: view.achievementCount,
      children: [
        const SizedBox(height: AppSpace.xs - 1),
        for (final (r, row) in _rowsOf(view.achievements, columns).indexed)
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: r == 0 ? line : BorderSide.none, bottom: line)),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: _CellRow(
                columns: columns,
                height: f.wide ? AppSize.notebookRowWide : AppSize.notebookRow,
                cells: [for (final (i, a) in row.indexed) cell(r * columns + i, a)],
              ),
            ),
          ),
      ],
    );
  }
}

/// A gene tree as far as it is known, in the places of §6.6. Not the shop: no
/// price, no level, no lock.
final class GenesPage extends StatelessWidget {
  const GenesPage({
    super.key,
    required this.view,
    required this.tree,
    required this.picked,
    required this.freshTrees,
    required this.onTree,
    required this.onPick,
  });

  final NotebookView view;
  final int tree;
  final NotebookPick? picked;

  /// The trees with something new, not opened yet.
  final Set<int> freshTrees;
  final ValueChanged<int> onTree;
  final ValueChanged<NotebookPick> onPick;

  static const _narrowGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GameFrame.of(context);
    final notes = view.trees[tree];
    final content = context.services.content;
    final cells = geneCells([for (final g in content.genes) if (g.tree == notes.tree.id) g]);
    final (columns, rows) = geneTreeSize(cells);
    final margin = f.wide ? _margin(f) + AppSpace.xs : AppSpace.m;
    final large = largePageText(context);
    return _Page(
      chart: const _Chart(),
      count: view.geneCount,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margin, AppSpace.xs, AppSpace.s, AppSpace.s),
          child: SegmentTabs<int>(
            tabs: [
              for (final (i, t) in view.trees.indexed)
                SegmentTab(
                  i,
                  context.tr(t.tree.name),
                  count: large ? null : countText(t.count),
                  dot: freshTrees.contains(i),
                  semanticsLabel: l10n.a11yNotebookTab(
                    context.tr(t.tree.name),
                    '${t.count.written}',
                    '${t.count.total}',
                    '${freshTrees.contains(i)}',
                    '${i == tree}',
                  ),
                ),
            ],
            selected: tree,
            onTab: onTree,
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final gap = columns > GeneGrid.columns && !f.wide ? _narrowGap : GeneGrid.wideGap;
            final width = box.maxWidth - margin - AppSpace.s;
            final grid = GeneGrid(
              Size(
                math.min((width - gap * (columns - 1)) / columns, AppSize.geneNodeMaxWidth),
                _GeneNoteNode.heightOf(context),
              ),
              gapX: gap,
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(margin, 0, AppSpace.s, AppSpace.s),
              child: SizedBox(
                height: grid.size(columns, rows).height,
                child: _nodes(context, notes, cells, grid),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _nodes(BuildContext context, GeneTreeNotes notes, Map<GeneId, GeneCell> cells, GeneGrid grid) {
    final content = context.services.content;
    final listed = {for (final g in notes.genes) g.place: g};
    bool developed(GeneId id) => listed[id]?.state == GeneKnowledge.developed;
    final links = [
      for (final g in notes.genes)
        for (final p in content.geneById[g.place]!.requires)
          if (cells[p] case final from? when listed.containsKey(p))
            GeneLink(
              grid.of(from),
              grid.of(cells[g.place]!),
              lit: developed(p) && developed(g.place),
              shared: content.geneById[g.place]!.requires.where(cells.containsKey).length > 1,
              gap: grid.gapX,
            ),
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: GeneConnectors(links))),
        for (final (i, g) in notes.genes.indexed)
          Positioned.fromRect(
            rect: grid.of(cells[g.place]!),
            child: Semantics(
              // Row by row for the screen reader.
              sortKey: OrdinalSortKey(cells[g.place]!.$2 * 10 + cells[g.place]!.$1),
              child: _GeneNoteNode(
                gene: g,
                selected: picked == pickOf(NotebookEntryKind.gene, i, tree: tree),
                onTap: () => onPick(pickOf(NotebookEntryKind.gene, i, tree: tree)),
              ),
            ),
          ),
      ],
    );
  }
}

final class _GeneNoteNode extends StatelessWidget {
  const _GeneNoteNode({required this.gene, required this.selected, required this.onTap});

  final GeneNoteView gene;
  final bool selected;
  final VoidCallback onTap;

  static const _icon = 14.0;

  static TextStyle _style(BuildContext context) =>
      GameFrame.of(context).wide ? AppType.nodeName : AppType.nodeName.copyWith(fontSize: 12, height: 14 / 12);

  /// Of a name: the narrow nodes of Mind need one more for large text.
  static int _lines(BuildContext context) => largePageText(context) ? 3 : 2;

  /// The name over the status, however large the text.
  static double heightOf(BuildContext context) {
    final style = _style(context);
    return math.max(
      GameFrame.of(context).wide ? AppSize.notebookGeneHeightWide : AppSize.notebookGeneHeight,
      (GeneNodeFrame.vertical + _lines(context) * MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! + _icon)
          .ceilToDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final def = gene.gene;
    final developed = gene.state == GeneKnowledge.developed;
    final color = developed ? AppColors.textPrimary : AppColors.textSecondary;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: def == null
          ? l10n.a11yNotebookUnknownGene
          : l10n.a11yNotebookGene(context.tr(def.name), geneKind(context, def), '$developed', '${gene.isNew}'),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: NewDot(
          show: gene.isNew,
          child: GeneNodeFrame(
            known: def != null,
            developed: developed,
            combination: gene.combination,
            selected: selected,
            fill: AppColors.canvas,
            tight: true,
            child: def == null
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(def.name),
                          maxLines: _lines(context),
                          overflow: TextOverflow.ellipsis,
                          style: _style(context).copyWith(color: color),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          NotedTick(noted: developed, size: _icon),
                          GameIconView(geneIcon(def), color: color, size: _icon),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Its trait's name, or that it joins two genes.
String geneKind(BuildContext context, GeneDef def) => switch (def.trait) {
      final trait? => context.tr(context.services.content.traitById[trait]!.name),
      null => context.l10n.notebookCombination,
    };

GameIcon geneIcon(GeneDef def) => iconForId(def.trait?.value ?? '') ?? GameIcon.genes;

/// Origins and rivals in one row, events under them.
final class WorldPage extends StatelessWidget {
  const WorldPage({super.key, required this.view, required this.picked, required this.onPick});

  final NotebookView view;
  final NotebookPick? picked;
  final ValueChanged<NotebookPick> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GameFrame.of(context);
    final size = f.wide ? AppSize.notebookMarkWide : AppSize.notebookMark;
    final height = f.wide ? AppSize.notebookSpecimenRowWide : AppSize.notebookSpecimenRow;
    Widget cell(NotebookEntryKind kind, int index, {required Widget mark, required String name, required bool noted, required bool isNew}) {
      final pick = pickOf(kind, index);
      return NotebookCell(
        mark: mark,
        name: name,
        noted: noted,
        isNew: isNew,
        selected: pick == picked,
        label: l10n.a11yNotebookEntry(name, '$noted', '$isNew'),
        onTap: () => onPick(pick),
      );
    }

    final eventColumns = largePageText(context) ? 4 : 5;
    final first = view.origins.length + view.rivals.length;
    final events = [
      for (final (i, e) in view.events.indexed)
        cell(
          NotebookEntryKind.event,
          i,
          mark: SpecimenMark.event(e.def?.id, size: size),
          name: e.def == null ? categoryText(l10n, e.category) : context.tr(e.def!.name),
          noted: e.def != null,
          isNew: e.isNew,
        ),
    ];
    return _Page(
      chart: const _Chart(),
      count: view.worldCount,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: _margin(f)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(flex: view.origins.length, child: _Heading(l10n.notebookOrigins, view.originCount)),
                  Expanded(flex: view.rivals.length, child: _Heading(l10n.notebookRivals, view.rivalCount)),
                ],
              ),
              _CellRow(
                columns: first,
                height: height,
                cells: [
                  for (final (i, o) in view.origins.indexed)
                    cell(
                      NotebookEntryKind.origin,
                      i,
                      mark: SpecimenMark.origin(o.origin.id, met: o.reached.isNotEmpty, size: size),
                      name: context.tr(o.origin.name),
                      noted: o.reached.isNotEmpty,
                      isNew: o.isNew,
                    ),
                  for (final (i, r) in view.rivals.indexed)
                    cell(
                      NotebookEntryKind.rival,
                      i,
                      mark: SpecimenMark.rival(r.def?.id, size: size),
                      name: r.def == null ? l10n.notebookRivalUnknown : context.tr(r.def!.name),
                      noted: r.def != null,
                      isNew: r.isNew,
                    ),
                ],
              ),
              _Heading(l10n.notebookEvents, view.eventCount),
              for (final row in _rowsOf(events, eventColumns)) ...[
                _CellRow(cells: row, columns: eventColumns, height: height),
                const SizedBox(height: AppSpace.xs),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

final class _Heading extends StatelessWidget {
  const _Heading(this.name, this.count);

  final String name;
  final PageCount count;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        container: true,
        label: context.l10n.a11yNotebookGroup(name, '${count.written}', '${count.total}'),
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.s - 2,
            GameFrame.of(context).wide ? AppSpace.m - 2 : AppSpace.s - 1,
            0,
            GameFrame.of(context).wide ? AppSpace.s : AppSpace.s - 3,
          ),
          child: Text.rich(
            TextSpan(
              text: '$name ',
              style: AppType.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              children: [TextSpan(text: countText(count), style: AppType.numberSmall.copyWith(fontSize: 12, height: 16 / 12))],
            ),
          ),
        ),
      );
}
