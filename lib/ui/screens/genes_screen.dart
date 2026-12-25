// Genes (08 §6.6): the whole screen, with the gene trees at the left and a
// pane at the right for the gene to decide on. The game is paused under it
// (LX-01).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/gene_advice.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../play/gene_pane.dart';
import '../play/gene_texts.dart';
import '../play/gene_tree.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/reading_pane.dart';
import '../widgets/segment_tabs.dart';
import '../widgets/text_width.dart';

final class GenesScreen extends StatefulWidget {
  const GenesScreen({super.key, this.tree, this.gene});

  /// The tree and the gene it opens on; the first tree, and none, if null.
  final TreeId? tree;
  final GeneId? gene;

  @override
  State<GenesScreen> createState() => _GenesScreenState();
}

final class _GenesScreenState extends State<GenesScreen> {
  late TreeId _tree;
  late GeneId? _gene = widget.gene;
  bool _legend = false;

  ContentCatalog get _content => context.readServices.content;

  @override
  void initState() {
    super.initState();
    _tree = _content.geneById[_gene]?.tree ?? widget.tree ?? _content.trees.first.id;
  }

  void _openTree(TreeId tree) => setState(() {
        if (tree != _tree) _gene = null;
        _tree = tree;
        _legend = false;
      });

  /// Null, or the gene already beside the tree: none, back to the player's
  /// species.
  void _select(GeneId? gene) {
    // The nodes tap; the empty part of the tree only closes what is beside it.
    if (gene == null && (_gene != null || _legend)) context.readServices.sound.ui(SoundCue.close);
    setState(() {
      _gene = gene == _gene && !_legend ? null : gene;
      _legend = false;
      if (gene != null) _tree = _content.geneById[gene]!.tree;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ValueListenableBuilder<Snapshot?>(
          valueListenable: context.services.controller.snapshot,
          builder: (context, snap, _) {
            if (snap == null) return const SizedBox.shrink();
            // A gene of another tree may still be hidden.
            final gene = snap.genes.where((g) => g.id == _gene && g.display != GeneDisplay.hidden).firstOrNull?.id;
            final decline = context.services.controller.decline.current;
            final picks = bestPicks(snap, _content, decline: decline);
            return Column(
              children: [
                _Strip(
                  snapshot: snap,
                  picks: picks,
                  tree: _tree,
                  onTree: _openTree,
                  legend: _legend,
                  onLegend: () => setState(() => _legend = !_legend),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRect(
                          child: GeneTree(
                            key: ValueKey(_tree),
                            tree: _tree,
                            snapshot: snap,
                            picks: picks,
                            selected: gene,
                            onSelect: _select,
                          ),
                        ),
                      ),
                      ReadingPaneSlot(
                        pane: _legend
                            ? GenesLegendPane(key: const ValueKey(true), onClose: () => setState(() => _legend = false))
                            : (gene == null
                                ? GenesSpeciesPane(
                                    key: const ValueKey(false),
                                    snapshot: snap,
                                    picks: picks,
                                    noPick: picks.isEmpty ? noPick(snap, decline: decline) : null,
                                    onGene: _select,
                                  )
                                : GenePane(
                                    key: ValueKey(gene),
                                    id: gene,
                                    snapshot: snap,
                                    pick: picks.of(gene),
                                    onClose: () => setState(() => _gene = null),
                                  )),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
}

/// Back and title, the development slots, the trees, what the marks mean and
/// the EP.
final class _Strip extends StatelessWidget {
  const _Strip({
    required this.snapshot,
    required this.picks,
    required this.tree,
    required this.onTree,
    required this.legend,
    required this.onLegend,
  });

  final Snapshot snapshot;
  final List<GenePick> picks;
  final TreeId tree;
  final ValueChanged<TreeId> onTree;
  final bool legend;
  final VoidCallback onLegend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GeneTexts(context).names.formats;
    final content = context.services.content;
    final frame = GameFrame.of(context);
    final gap = frame.wide ? AppSpace.m : AppSpace.s;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.outline.withValues(alpha: 0.4), width: AppSize.eraLine)),
        ),
        height: frame.stripBottom,
        padding: EdgeInsets.fromLTRB(frame.side, frame.padding.top, math.max(frame.inset, AppSpace.m), 0),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.a11yBack,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const GameIconView(GameIcon.back, color: AppColors.textPrimary),
            ),
            Semantics(header: true, child: Text(l10n.genesTitle, style: AppType.title)),
            SizedBox(width: gap),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _Slots(used: GeneTexts.slotsUsed(snapshot), total: content.balance.devSlots),
              ),
            ),
            SizedBox(width: gap),
            SegmentTabs(
              padding: frame.wide ? AppSpace.xl : AppSpace.m,
              tabs: [
                for (final t in content.trees)
                  if (picks.where((p) => content.geneById[p.gene.id]!.tree == t.id).length case final n)
                    SegmentTab(
                      t.id,
                      context.tr(t.name),
                      advised: n > 0,
                      semanticsLabel: l10n.a11yGenesTree(context.tr(t.name), n),
                    ),
              ],
              selected: tree,
              onTab: onTree,
            ),
            IconButton(
              tooltip: l10n.genesLegend,
              isSelected: legend,
              onPressed: context.withSound(onLegend, legend ? SoundCue.close : SoundCue.tap),
              icon: GameIconView(GameIcon.why, color: legend ? AppColors.accent : AppColors.textSecondary, size: 20),
            ),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: f.whole(snapshot.ep), style: AppType.number),
                TextSpan(text: ' ${l10n.hudEp('').trim()}', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Developing: 1 of 2»; one dot per slot where the words don't fit.
final class _Slots extends StatelessWidget {
  const _Slots({required this.used, required this.total});

  final int used;
  final int total;

  static const _dot = 12.0;

  @override
  Widget build(BuildContext context) {
    final text = context.l10n.genesSlots('$used', '$total');
    final style = AppType.caption.copyWith(color: AppColors.textSecondary);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          if (textWidth(context, text, style) <= box.maxWidth) return Text(text, style: style, maxLines: 1);
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < total; i++)
                  Container(
                    width: _dot,
                    height: _dot,
                    margin: const EdgeInsets.only(left: AppSpace.xs),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < used ? AppColors.accent : AppColors.none,
                      border: Border.all(color: AppColors.accent, width: 1.5),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
