// What stands beside a text, in the middle of its first line whatever the size
// of the letters: an icon, usually.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';

final class FirstLineIcon extends StatelessWidget {
  const FirstLineIcon(this.icon, {super.key, required this.style, required this.color, required this.size});

  final GameIcon icon;

  /// The text's.
  final TextStyle style;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => OnFirstLine(style: style, child: GameIconView(icon, color: color, size: size));
}

final class OnFirstLine extends StatelessWidget {
  const OnFirstLine({super.key, required this.style, required this.child});

  /// The text's.
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!,
        child: Center(widthFactor: 1, child: child),
      );
}
