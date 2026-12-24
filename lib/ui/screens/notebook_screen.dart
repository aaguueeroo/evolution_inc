// The field notebook (08 §6.15): what the player's species have done and met.
// Three sections; the page at the left, the entry picked read at the right.

import 'package:flutter/material.dart';

import '../../app/achievements/notebook_view.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../notebook/notebook_pages.dart';
import '../notebook/notebook_pane.dart';
import '../notebook/notebook_pick.dart';
import '../notebook/notebook_texts.dart';
import '../sounds.dart';
import '../widgets/page_strip.dart';
import '../widgets/reading_pane.dart';
import '../widgets/segment_tabs.dart';

final class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key, required this.view, this.opening = const OpenOnNews()});

  /// As it was when the player opened it: what's new stays so all the visit.
  final NotebookView view;
  final NotebookOpening opening;

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

final class _NotebookScreenState extends State<NotebookScreen> {
  late NotebookPageKey _page;

  /// What is read on each page opened so far, in the order they were.
  final Map<NotebookPageKey, NotebookPick?> _picks = {};
  late bool _recovered = widget.view.recovered;
  bool _tapped = false;

  NotebookPick? get _pick => _picks[_page];

  @override
  void initState() {
    super.initState();
    final pick = widget.view.openingPick(widget.opening);
    _page = pick == null ? sectionPage(NotebookSection.achievements) : widget.view.pageOf(pick);
    _picks[_page] = pick;
  }

  void _open(NotebookPageKey page) => setState(() {
        _page = page;
        _picks.putIfAbsent(page, () => widget.view.firstPick(page));
        _tapped = false;
      });

  /// The tree the genes open on: the last one read, else the one with the
  /// newest gene.
  void _openSection(NotebookSection section) {
    if (section == _page.section) return;
    final tree = section == NotebookSection.genes ? _picks.keys.where((p) => p.section == section).lastOrNull?.tree : null;
    _open(sectionPage(section, tree: tree ?? (section == NotebookSection.genes ? widget.view.newestTree : 0)));
  }

  void _onPick(NotebookPick pick) => setState(() {
        _picks[_page] = pick;
        _tapped = true;
      });

  bool _fresh(NotebookSection section) =>
      widget.view.hasNew(section) && !_picks.keys.any((p) => p.section == section);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = widget.view;
    SegmentTab<NotebookSection> tab(NotebookSection section, String name, PageCount count) => SegmentTab(
          section,
          name,
          count: largePageText(context) ? null : countText(count),
          dot: _fresh(section),
          semanticsLabel: l10n.a11yNotebookTab(
            name,
            '${count.written}',
            '${count.total}',
            '${_fresh(section)}',
            '${section == _page.section}',
          ),
        );
    return Scaffold(
      body: Column(
        children: [
          PageStrip(
            title: l10n.titleNotebook,
            trailing: SegmentTabs<NotebookSection>(
              padding: AppSpace.m,
              tabs: [
                tab(NotebookSection.achievements, l10n.notebookAchievements, view.achievementCount),
                tab(NotebookSection.genes, l10n.notebookGenes, view.geneCount),
                tab(NotebookSection.world, l10n.notebookWorld, view.worldCount),
              ],
              selected: _page.section,
              onTab: _openSection,
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: AppSize.maxTextScaleHud,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_recovered) _RecoveredBanner(onClose: () => setState(() => _recovered = false)),
                        Expanded(
                          child: KeyedSubtree(
                            // Each page scrolls on its own.
                            key: ValueKey(_page),
                            child: switch (_page.section) {
                              NotebookSection.achievements =>
                                AchievementsPage(view: view, picked: _pick, onPick: _onPick),
                              NotebookSection.genes => GenesPage(
                                  view: view,
                                  tree: _page.tree,
                                  picked: _pick,
                                  freshTrees: {
                                    for (var t = 0; t < view.trees.length; t++)
                                      if (view.hasNew(NotebookSection.genes, tree: t) &&
                                          !_picks.containsKey(sectionPage(NotebookSection.genes, tree: t)))
                                        t,
                                  },
                                  onTree: (t) => _open(sectionPage(NotebookSection.genes, tree: t)),
                                  onPick: _onPick,
                                ),
                              NotebookSection.world => WorldPage(view: view, picked: _pick, onPick: _onPick),
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ReadingPaneSlot(
                  pane: NotebookPane(key: ValueKey((_pick, _tapped)), view: view, pick: _pick, takeFocus: _tapped),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The notebook's file couldn't be read: said once, until closed.
final class _RecoveredBanner extends StatelessWidget {
  const _RecoveredBanner({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          margin: const EdgeInsets.fromLTRB(AppSpace.xs, AppSpace.xs, AppSpace.xs, 2),
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
          foregroundDecoration:
              const BoxDecoration(border: Border(left: BorderSide(color: AppColors.warning, width: 4))),
          padding: const EdgeInsets.only(left: AppSpace.m),
          child: Row(
            children: [
              const GameIconView(GameIcon.warning, color: AppColors.warning, size: 20),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                  child: Text(
                    context.l10n.notebookRecovered,
                    style: AppType.label.copyWith(color: AppColors.textPrimary),
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.a11yClose,
                onPressed: context.withSound(onClose, SoundCue.close),
                constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
                icon: const GameIconView(GameIcon.close, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      );
}
