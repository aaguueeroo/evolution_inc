// AppSheet (06 §8): a sheet from the bottom that scrolls inside; back closes
// the top one. In the game it holds only Genes and How to play, until they
// get their landscape screens (08 §6.6, §6.12); every other panel is a
// SidePanel.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

/// Landscape height is scarce: a sheet always opens at its full height.
const _height = 0.92;

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, ScrollController scroll) builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      // Reduce motion: the sheet appears in place (05 §6).
      sheetAnimationStyle: context.reduceMotion ? AnimationStyle.noAnimation : null,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: AppSize.maxContentWidth),
      backgroundColor: AppColors.none,
      barrierColor: AppColors.scrim.withValues(alpha: 0.3),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: _height,
        maxChildSize: _height,
        builder: (context, scroll) => DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
            boxShadow: AppElevation.shadow,
          ),
          child: builder(context, scroll),
        ),
      ),
    );

/// Grabber, title and close: the top of every sheet.
final class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.leading});

  final String title;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, AppSpace.s, AppSpace.xs, 0),
        child: Column(
          children: [
            Container(
              width: AppGrabber.width,
              height: AppGrabber.height,
              decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(AppGrabber.height / 2)),
            ),
            Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: AppSpace.s)],
                Expanded(child: Semantics(header: true, child: Text(title, style: AppType.title))),
                IconButton(
                  tooltip: context.l10n.a11yClose,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const GameIconView(GameIcon.close, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      );
}
