// Dock (05 §5.4): the speed control (pause or play, 1×, 2×, 4×), Genes and
// Log with their badges.

import 'package:flutter/material.dart';

import '../../app/game_controller.dart';
import '../../app/tick_scheduler.dart' show gameSpeeds;
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

final class Dock extends StatelessWidget {
  const Dock({
    super.key,
    required this.clock,
    required this.onPause,
    required this.onPlay,
    required this.onSpeed,
    required this.onGenes,
    required this.onLog,
    required this.genesBadge,
    required this.logBadge,
    this.genesKey,
  });

  final ClockState clock;
  final VoidCallback onPause;
  final VoidCallback onPlay;
  final ValueChanged<int> onSpeed;
  final VoidCallback onGenes;
  final VoidCallback onLog;
  final int genesBadge;
  final int logBadge;

  /// Where the tutorial's second beat points (05 §7).
  final GlobalKey? genesKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      // The dock runs under the home indicator (64 pt + the inset, 05 §5.4).
      child: Container(
        height: AppSize.dockHeight + MediaQuery.paddingOf(context).bottom,
        color: AppColors.surface,
        padding: EdgeInsets.fromLTRB(AppSpace.m, 0, AppSpace.m, MediaQuery.paddingOf(context).bottom),
        child: Row(
          children: [
            SpeedControl(clock: clock, onPause: onPause, onPlay: onPlay, onSpeed: onSpeed),
            const Spacer(),
            DockButton(
              key: genesKey,
              icon: GameIcon.genes,
              label: l10n.dockGenes,
              badge: genesBadge,
              semantics: l10n.a11yGenesBadge(genesBadge),
              onTap: onGenes,
            ),
            const SizedBox(width: AppSpace.s),
            DockButton(
              icon: GameIcon.log,
              label: l10n.dockLog,
              badge: logBadge,
              semantics: l10n.a11yLogBadge(logBadge),
              onTap: onLog,
            ),
          ],
        ),
      ),
    );
  }
}

/// SpeedControl (06 §8): a segmented pause/play · 1× · 2× · 4×.
final class SpeedControl extends StatelessWidget {
  const SpeedControl({super.key, required this.clock, required this.onPause, required this.onPlay, required this.onSpeed});

  final ClockState clock;
  final VoidCallback onPause;
  final VoidCallback onPlay;
  final ValueChanged<int> onSpeed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget segment({required bool selected, required String label, required VoidCallback onTap, required Widget child}) =>
        Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              width: AppSize.touchTarget,
              height: AppSize.touchTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.accent : AppColors.none,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: child,
            ),
          ),
        );
    Color on(bool selected) => selected ? AppColors.onAccent : AppColors.textPrimary;
    return Container(
      decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.chip)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          segment(
            selected: false,
            label: clock.paused ? l10n.speedPlay : l10n.speedPause,
            onTap: clock.paused ? onPlay : onPause,
            child: GameIconView(clock.paused ? GameIcon.play : GameIcon.pause, color: AppColors.textPrimary, size: 20),
          ),
          for (final speed in gameSpeeds)
            segment(
              selected: !clock.paused && clock.speed == speed,
              label: l10n.a11ySpeed('$speed×', (!clock.paused && clock.speed == speed).toString()),
              onTap: () => onSpeed(speed),
              child: Text('$speed×', style: AppType.label.copyWith(color: on(!clock.paused && clock.speed == speed))),
            ),
        ],
      ),
    );
  }
}

/// DockButton (06 §8): an icon with its label and an optional count badge.
final class DockButton extends StatelessWidget {
  const DockButton({
    super.key,
    required this.icon,
    required this.label,
    required this.badge,
    required this.semantics,
    required this.onTap,
  });

  final GameIcon icon;
  final String label;
  final int badge;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: SizedBox(
            width: AppSize.dockHeight,
            height: AppSize.dockHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: badge > 0,
                  backgroundColor: AppColors.accent,
                  textColor: AppColors.onAccent,
                  label: Text(badge > 9 ? '9+' : '$badge'),
                  child: GameIconView(icon, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(label, style: AppType.caption.copyWith(color: AppColors.textSecondary), maxLines: 1),
              ],
            ),
          ),
        ),
      );
}
