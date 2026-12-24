// The bottom edge of a scrolling part (08 §6.2): while there is more below,
// it fades out instead of ending in a cut line.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

final class ScrollFade extends StatefulWidget {
  const ScrollFade({super.key, required this.child});

  /// One vertical scrollable.
  final Widget child;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

final class _ScrollFadeState extends State<ScrollFade> {
  bool _more = false;

  bool _follow(ScrollMetrics metrics) {
    final more = metrics.extentAfter > 0;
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
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.canvas, _more ? AppColors.none : AppColors.canvas],
              stops: [1 - AppSize.scrollFade / rect.height, 1],
            ).createShader(rect),
            child: widget.child,
          ),
        ),
      );
}
