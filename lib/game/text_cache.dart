// The texts painted on the map's canvas.

import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextScaler, TextSpan, TextStyle;

/// Texts laid out once: they change once a tick, not once a frame.
final class TextCache {
  final Map<(String, TextStyle, double), TextPainter> _texts = {};

  TextPainter of(String text, TextStyle style, TextScaler scaler) {
    return _texts[(text, style, scaler.scale(1))] ??= TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
  }

  /// Drops the old texts once there are many. Never while painting: whoever
  /// paints may still hold some.
  void trim() {
    if (_texts.length > 200) clear();
  }

  void clear() {
    for (final t in _texts.values) {
      t.dispose();
    }
    _texts.clear();
  }
}

void paintCentered(Canvas canvas, TextPainter text, Offset center) =>
    text.paint(canvas, center - Offset(text.width, text.height) / 2);
