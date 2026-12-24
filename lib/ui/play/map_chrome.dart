// What floats over the map's corners (08 §2): Genes and World, the map view
// button, the world condition chip and the «Paused» chip.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';

/// Map chrome follows the system's text size up to 130% (08 §7.2).
Widget _chrome(Widget child) => MediaQuery.withClampedTextScaling(maxScaleFactor: AppSize.maxTextScaleHud, child: child);

/// CornerButton (08 §2.2): an icon and a label, with a [badge] and what goes
/// under the label ([below]).
final class CornerButton extends StatelessWidget {
  const CornerButton({
    super.key,
    required this.icon,
    required this.label,
    required this.semantics,
    required this.onTap,
    this.iconColor = AppColors.textPrimary,
    this.badge,
    this.below,
  });

  final GameIcon icon;
  final Color iconColor;
  final String label;
  final String semantics;
  final VoidCallback onTap;

  /// Its text; empty for a dot without a number; null for no badge.
  final String? badge;
  final Widget? below;

  /// Its width at the current text size.
  static double widthOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) >= AppSize.maxTextScaleHud ? AppSize.cornerButtonWidthLarge : AppSize.cornerButtonWidth;

  static const _badge = 22.0;
  static const _dot = 12.0;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: _chrome(
          SizedBox(
            width: widthOf(context),
            height: AppSize.cornerButtonHeight,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.corner), boxShadow: AppElevation.shadow),
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.corner),
                      side: const BorderSide(color: AppColors.outline, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onTap,
                      highlightColor: AppColors.surfaceRaised,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GameIconView(icon, color: iconColor, size: 26),
                          const SizedBox(width: AppSpace.m),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                style: AppType.label.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600, height: 1.2),
                              ),
                              if (below != null) ...[const SizedBox(height: 6), below!],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (badge case final text?)
                  Positioned(
                    top: text.isEmpty ? -_dot / 2 : -AppSpace.s,
                    right: text.isEmpty ? -_dot / 2 : -AppSpace.s,
                    child: IgnorePointer(
                      child: Container(
                        height: text.isEmpty ? _dot : _badge,
                        constraints: BoxConstraints(minWidth: text.isEmpty ? _dot : _badge),
                        padding: EdgeInsets.symmetric(horizontal: text.isEmpty ? 0 : 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(_badge / 2),
                          border: Border.all(color: AppColors.canvas, width: 1.5),
                        ),
                        child: text.isEmpty
                            ? null
                            : Text(
                                text,
                                textScaler: TextScaler.noScaling,
                                style: AppType.label.copyWith(color: AppColors.onAccent, fontWeight: FontWeight.w600, height: 1),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// Genes: its development slots, and how many genes became affordable since
/// it was last opened; a dot without a number while no slot is free.
final class GenesButton extends StatelessWidget {
  const GenesButton({super.key, required this.snapshot, required this.newGenes, required this.onTap});

  final Snapshot snapshot;
  final int newGenes;
  final VoidCallback onTap;

  /// The genes the player has the EP for, with or without a free slot.
  static Set<GeneId> withinReach(Snapshot s) => {
        for (final g in s.genes)
          if (g.affordable || (g.blockedBy == RejectionReason.noFreeSlot && (g.cost ?? double.infinity) <= s.ep)) g.id,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final slots = context.services.content.balance.devSlots;
    final running = [
      for (final d in snapshot.species.first.developing)
        if (!d.drop && d.source == ProgressSource.bought) snapshot.genes.firstWhere((g) => g.id.value == d.target),
    ];
    final free = running.length < slots;
    return CornerButton(
      icon: GameIcon.genes,
      iconColor: AppColors.accent,
      label: l10n.dockGenes,
      badge: newGenes == 0 ? null : (free ? badgeCount(newGenes) : ''),
      semantics: [
        l10n.a11yGenesBadge(free ? newGenes : 0),
        l10n.a11yGenesSlots(running.length, '$slots', f.list([for (final g in running) f.percent(g.progress)])),
      ].join(', '),
      onTap: onTap,
      below: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < slots; i++)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpace.xs),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  width: 22,
                  height: 4,
                  child: LinearProgressIndicator(
                    value: i < running.length ? running[i].progress : 0,
                    color: AppColors.accent,
                    backgroundColor: AppColors.canvas,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String badgeCount(int n) => n > 9 ? '9+' : '$n';

/// MapViewButton (08 §3): zooms in from the whole world, and back to it.
final class MapViewButton extends StatelessWidget {
  const MapViewButton({super.key, required this.zoomedIn, required this.onTap});

  final bool zoomedIn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: zoomedIn ? context.l10n.a11yWholeWorld : context.l10n.a11yZoomIn,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppElevation.shadow),
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: const BorderSide(color: AppColors.outline, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              highlightColor: AppColors.surfaceRaised,
              child: SizedBox.square(
                dimension: AppSize.touchTarget,
                child: Center(child: GameIconView(zoomedIn ? GameIcon.wholeWorld : GameIcon.zoomIn, color: AppColors.textPrimary)),
              ),
            ),
          ),
        ),
      );
}

/// WorldConditionChip (08 §2.4): an active world-wide event. Tap: the Log.
final class WorldConditionChip extends StatelessWidget {
  const WorldConditionChip({super.key, required this.event, required this.onTap});

  final EventId event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = Names(context).event(event);
    return Semantics(
      button: true,
      label: context.l10n.a11yWorldCondition(name),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget, minWidth: AppSize.touchTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: _Chip(text: name, icon: iconForId(event.value) ?? GameIcon.timer, border: AppColors.warning),
          ),
        ),
      ),
    );
  }
}

/// The chips under the strip: the world condition at the left, and «Paused»
/// centered, or beside it when the center is taken.
final class TopChips extends StatelessWidget {
  const TopChips({super.key, required this.side, required this.condition, required this.paused});

  /// The free space at each side.
  final double side;
  final Widget? condition;
  final bool paused;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: AppSize.touchTarget,
        child: CustomMultiChildLayout(
          delegate: _TopChipsLayout(side),
          children: [
            if (condition != null) LayoutId(id: _TopChip.condition, child: condition!),
            if (paused) LayoutId(id: _TopChip.paused, child: const IgnorePointer(child: PausedChip())),
          ],
        ),
      );
}

enum _TopChip { condition, paused }

final class _TopChipsLayout extends MultiChildLayoutDelegate {
  _TopChipsLayout(this.side);

  final double side;

  @override
  void performLayout(Size size) {
    var left = side;
    if (hasChild(_TopChip.condition)) {
      final chip = layoutChild(_TopChip.condition, BoxConstraints.loose(size));
      positionChild(_TopChip.condition, Offset(side, (size.height - chip.height) / 2));
      left += chip.width + AppSpace.s;
    }
    if (hasChild(_TopChip.paused)) {
      final chip = layoutChild(_TopChip.paused, BoxConstraints.loose(size));
      positionChild(_TopChip.paused, Offset(math.max(left, (size.width - chip.width) / 2), (size.height - chip.height) / 2));
    }
  }

  @override
  bool shouldRelayout(_TopChipsLayout old) => old.side != side;
}

/// «Paused», while the player holds the game (08 §6.4).
final class PausedChip extends StatelessWidget {
  const PausedChip({super.key});

  @override
  Widget build(BuildContext context) => _Chip(text: context.l10n.hudPaused, border: AppColors.outline);
}

final class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.border, this.icon});

  final String text;
  final GameIcon? icon;
  final Color border;

  @override
  Widget build(BuildContext context) => _chrome(
        Container(
          constraints: const BoxConstraints(minHeight: AppSize.chipHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSize.chipHeight / 2),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[GameIconView(icon!, color: AppColors.warning, size: 16), const SizedBox(width: AppSpace.s - 2)],
              Text(text, style: AppType.label.copyWith(color: AppColors.textPrimary), maxLines: 1),
            ],
          ),
        ),
      );
}
