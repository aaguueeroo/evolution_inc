// World panel (08 §6.7): Stage · Society · Log beside the map.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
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
        header: _Tabs(tab: tab, logUnseen: logUnseen, onTab: onTab),
        onClose: onClose,
        child: AnimatedSwitcher(
          duration: AppMotion.fast,
          child: KeyedSubtree(
            key: ValueKey(tab),
            child: switch (tab) {
              WorldTab.stage => StageTab(snapshot: snapshot, onTrait: onTrait),
              WorldTab.society => SocietyTab(snapshot: snapshot, onSeeStage: () => onTab(WorldTab.stage)),
              WorldTab.log => LogTab(log: visibleLog(snapshot.log), onRegion: onRegion),
            },
          ),
        ),
      );
}

/// 40 high in 48 to the touch, like the speed control.
final class _Tabs extends StatelessWidget {
  const _Tabs({required this.tab, required this.logUnseen, required this.onTab});

  final WorldTab tab;
  final bool logUnseen;
  final ValueChanged<WorldTab> onTab;

  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Stack(
      children: [
        Positioned.fill(
          child: Center(
            child: Container(
              height: _height,
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (final (t, label) in [
              (WorldTab.stage, l10n.worldTabStage),
              (WorldTab.society, l10n.worldTabSociety),
              (WorldTab.log, l10n.worldTabLog),
            ])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: t == tab,
                  label: t == WorldTab.log && logUnseen ? l10n.a11yWorldTabLogNew : label,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onTab(t),
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    child: SizedBox(
                      height: AppSize.touchTarget,
                      child: Center(
                        child: AnimatedContainer(
                          duration: AppMotion.fast,
                          height: _height,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                          decoration: BoxDecoration(
                            color: t == tab ? AppColors.surfaceRaised : AppColors.none,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                            border: Border.all(color: t == tab ? AppColors.accent : AppColors.none, width: 1.5),
                          ),
                          // At 200% text a third of the panel is narrower
                          // than the longest name.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  label,
                                  maxLines: 1,
                                  style: AppType.label.copyWith(
                                    color: t == tab ? AppColors.textPrimary : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (t == WorldTab.log && logUnseen)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(left: AppSpace.s - 2),
                                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
