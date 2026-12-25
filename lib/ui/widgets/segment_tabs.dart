// SegmentTabs (08 §6.6, §6.7): a few tabs in one track, 40 high in 48 to the
// touch, like the speed control.

import 'package:flutter/material.dart';

import '../../theme/advice_mark.dart';
import '../../theme/tokens.dart';
import 'game_frame.dart';
import 'labelled_button.dart';
import 'tap_ink.dart';

@immutable
final class SegmentTab<T> {
  const SegmentTab(this.value, this.label, {this.count, this.dot = false, this.advised = false, this.semanticsLabel});

  final T value;
  final String label;

  /// «9/24», after the name.
  final String? count;

  /// A dot after them: something new there.
  final bool dot;

  /// A bookmark hangs from its top edge, over its padding: the game's advice
  /// is there.
  final bool advised;

  /// Null: [label].
  final String? semanticsLabel;
}

final class SegmentTabs<T> extends StatelessWidget {
  const SegmentTabs({super.key, required this.tabs, required this.selected, required this.onTab, this.padding});

  final List<SegmentTab<T>> tabs;
  final T selected;
  final ValueChanged<T> onTab;

  /// Beside each name, for tabs as wide as their names. Null: they share the
  /// width there is.
  final double? padding;

  static const _height = 40.0;

  /// From a tab's right edge to its bookmark.
  static const _markIn = 5.0, _markInWide = 9.0;

  @override
  Widget build(BuildContext context) => Stack(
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
            mainAxisSize: padding == null ? MainAxisSize.max : MainAxisSize.min,
            children: [
              for (final t in tabs) padding == null ? Expanded(child: _tab(context, t)) : _tab(context, t),
            ],
          ),
        ],
      );

  Widget _tab(BuildContext context, SegmentTab<T> t) {
    final on = t.value == selected;
    return LabelledButton(
      selected: on,
      label: t.semanticsLabel ?? t.label,
      onTap: () => onTab(t.value),
      builder: (onTap) => Stack(
        children: [
          _face(t, on, onTap),
          if (t.advised)
            Positioned(
              top: (AppSize.touchTarget - _height) / 2,
              right: GameFrame.of(context).wide ? _markInWide : _markIn,
              child: const IgnorePointer(child: AdviceMark()),
            ),
        ],
      ),
    );
  }

  Widget _face(SegmentTab<T> t, bool on, VoidCallback? onTap) => TapInk(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Container(
          constraints: const BoxConstraints(minWidth: AppSize.touchTarget),
          height: AppSize.touchTarget,
          child: Center(
            widthFactor: padding == null ? null : 1,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              height: _height,
              alignment: padding == null ? Alignment.center : null,
              padding: EdgeInsets.symmetric(horizontal: padding ?? AppSpace.xs),
              decoration: BoxDecoration(
                color: on ? AppColors.surfaceRaised : AppColors.none,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: on ? AppColors.accent : AppColors.none, width: 1.5),
              ),
              // At 200% text a third of a panel is narrower than the longest
              // name.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.label,
                      maxLines: 1,
                      style: AppType.label.copyWith(
                        color: on ? AppColors.textPrimary : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (t.count case final count?) ...[
                      const SizedBox(width: AppSpace.s - 2),
                      Text(count, style: AppType.numberSmall.copyWith(fontSize: 13, color: AppColors.textSecondary)),
                    ],
                    if (t.dot)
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
      );
}
