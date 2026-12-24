// Shared paints: a canvas copies a paint when it draws, so the map sets and
// reuses two instead of making hundreds a frame.

import 'dart:ui';

final Paint _fill = Paint();
final Paint _stroke = Paint()..style = PaintingStyle.stroke;

Paint fill(Color color) => _fill..color = color;

Paint stroke(Color color, double width, {StrokeCap cap = StrokeCap.butt, StrokeJoin join = StrokeJoin.round}) => _stroke
  ..color = color
  ..strokeWidth = width
  ..strokeCap = cap
  ..strokeJoin = join;

extension Fade on Color {
  /// This color with its opacity multiplied by [opacity].
  Color faded(double opacity) => opacity == 1 ? this : withValues(alpha: a * opacity);
}

/// Draws [path] in dashes, [on] and [off] long.
void drawDashed(Canvas canvas, Path path, double on, double off, Paint paint) {
  final dashes = Path();
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += on + off) {
      dashes.addPath(metric.extractPath(d, d + on), Offset.zero);
    }
  }
  canvas.drawPath(dashes, paint);
}
