import 'package:flutter/widgets.dart';

/// The fade of an [AnimatedSwitcher], without the key its default gives each
/// child: going back to a child still on its way out (A, B, A) would put the
/// same key twice in the stack, which breaks the screen.
Widget crossFade(Widget child, Animation<double> animation) => FadeTransition(opacity: animation, child: child);
