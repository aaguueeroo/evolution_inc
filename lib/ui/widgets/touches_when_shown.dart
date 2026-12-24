// A page that takes no touches while it comes in: the second tap of a double
// tap belongs to the button that opened it, not to what lands under the finger.

import 'package:flutter/material.dart';

final class TouchesWhenShown extends StatelessWidget {
  const TouchesWhenShown({super.key, required this.child});

  /// A whole page.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final arriving = ModalRoute.of(context)!.animation!;
    return AnimatedBuilder(
      animation: arriving,
      builder: (context, page) => AbsorbPointer(absorbing: !arriving.isCompleted, child: page),
      child: child,
    );
  }
}
