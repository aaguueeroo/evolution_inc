// AppSheet (06 §8, 05 §3): bottom sheets with three heights (30%, 55%, 92%)
// that scroll inside; back closes the top one.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

abstract final class SheetHeight {
  static const peek = 0.30;
  static const half = 0.55;
  static const full = 0.92;
}

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, ScrollController scroll) builder,
  double initial = SheetHeight.half,
}) =>
    showModalBottomSheet<T>(
      context: context,
      // Reduce motion: the sheet appears in place (05 §6).
      sheetAnimationStyle: context.reduceMotion ? AnimationStyle.noAnimation : null,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: AppColors.none,
      barrierColor: AppColors.scrim.withValues(alpha: 0.3),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        snap: true,
        initialChildSize: initial,
        minChildSize: SheetHeight.peek,
        maxChildSize: SheetHeight.full,
        snapSizes: const [SheetHeight.peek, SheetHeight.half, SheetHeight.full],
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

/// A sheet whose feature isn't built yet: its title only.
Future<void> showPendingSheet(BuildContext context, String title) => showAppSheet<void>(
      context,
      initial: SheetHeight.peek,
      builder: (context, scroll) => ListView(controller: scroll, children: [SheetHeader(title: title)]),
    );
