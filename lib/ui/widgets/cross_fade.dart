import 'package:flutter/widgets.dart';

/// The fade of an [AnimatedSwitcher], without the key its default gives each
/// child: going back and forth faster than the fade (A, B, A, B) would put two
/// of A on their way out, with the same key, which breaks the screen.
Widget crossFade(Widget child, Animation<double> animation) => FadeTransition(opacity: animation, child: child);
