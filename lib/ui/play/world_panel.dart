// World panel (08 §6.7): Stage · Society · Log beside the map.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/cross_fade.dart';
import '../widgets/segment_tabs.dart';
import '../widgets/side_panel.dart';
import 'log_tab.dart';
import 'society_tab.dart';
import 'stage_tab.dart';

enum WorldTab { stage, society, log }

final class WorldPanel extends StatelessWidget {
  const WorldPanel({
    super.key,
    required this.snapshot,
    required this.tab,
    required this.logUnseen,
    required this.onTab,
    required this.onTrait,
    required this.onRegion,
    required this.onClose,
  });

  final Snapshot snapshot;
  final WorldTab tab;

  /// A dot on the Log tab.
  final bool logUnseen;
  final ValueChanged<WorldTab> onTab;
  final ValueChanged<TraitId> onTrait;
  final ValueChanged<RegionId> onRegion;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SidePanel(
        header: SegmentTabs(
          tabs: [
            SegmentTab(WorldTab.stage, context.l10n.worldTabStage),
            SegmentTab(WorldTab.society, context.l10n.worldTabSociety),
            SegmentTab(
              WorldTab.log,
              context.l10n.worldTabLog,
              dot: logUnseen,
              semanticsLabel: logUnseen ? context.l10n.a11yWorldTabLogNew : null,
            ),
          ],
          selected: tab,
          onTab: onTab,
        ),
        onClose: onClose,
        child: AnimatedSwitcher(
          duration: AppMotion.fast,
          transitionBuilder: crossFade,
          child: KeyedSubtree(
            key: ValueKey(tab),
            child: switch (tab) {
              WorldTab.stage => StageTab(snapshot: snapshot, onTrait: onTrait),
              WorldTab.society => SocietyTab(snapshot: snapshot, onSeeStage: () => onTab(WorldTab.stage)),
              WorldTab.log => LogTab(log: visibleLog(snapshot.log, context.services.content), onRegion: onRegion),
            },
          ),
        ),
      );
}
