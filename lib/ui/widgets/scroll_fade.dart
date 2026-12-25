// The bottom edge of a scrolling part (08 §6.2), and the top one of some: while
// there is more past it, it fades out instead of ending in a cut line.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

final class ScrollFade extends StatefulWidget {
  const ScrollFade({super.key, this.above = false, required this.child});

  /// Whether the top edge fades too, while there is more over it: for what may
  /// open already scrolled.
  final bool above;

  /// One vertical scrollable.
  final Widget child;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

final class _ScrollFadeState extends State<ScrollFade> {
  /// Whether there is more over the top edge, and under the bottom one.
  (bool, bool) _more = (false, false);

  bool _follow(ScrollMetrics metrics) {
    final more = (widget.above && metrics.extentBefore > 0, metrics.extentAfter > 0);
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _follow(n.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) => _follow(n.metrics),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) {
              final fade = math.min(AppSize.scrollFade / rect.height, 0.5);
              final (over, under) = _more;
              return LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  over ? AppColors.none : AppColors.canvas,
                  AppColors.canvas,
                  AppColors.canvas,
                  under ? AppColors.none : AppColors.canvas,
                ],
                stops: [0, fade, 1 - fade, 1],
              ).createShader(rect);
            },
            child: widget.child,
          ),
        ),
      );
}
