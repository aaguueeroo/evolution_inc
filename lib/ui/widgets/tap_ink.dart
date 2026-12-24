import 'package:flutter/material.dart';

import '../sounds.dart';

/// An [InkWell] without the click Android adds to a touch, but for a screen
/// reader (`readerOn`). Buttons say the same in the theme.
final class TapInk extends StatelessWidget {
  const TapInk({super.key, required this.onTap, this.borderRadius, this.highlightColor, this.child});

  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? highlightColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) => InkWell(
        enableFeedback: context.readerOn,
        onTap: onTap,
        borderRadius: borderRadius,
        highlightColor: highlightColor,
        child: child,
      );
}
