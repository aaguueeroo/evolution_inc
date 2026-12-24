// How wide a text would be, to choose what fits before laying it out.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The width of [text] on one line.
double textWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// The width of the longest word of [text], which breaks in two in anything
/// narrower.
double longestWordWidth(BuildContext context, String text, TextStyle style) =>
    text.split(' ').fold(0, (a, word) => math.max(a, textWidth(context, word, style)));
