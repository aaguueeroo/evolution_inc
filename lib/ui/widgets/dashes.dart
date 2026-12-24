// A dashed outline: what isn't known yet (08 §6.6, §6.15).

import 'package:flutter/widgets.dart';

/// [path] in strokes [on] long, [off] apart.
Path dashed(Path path, {required double on, required double off}) {
  final out = Path();
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      out.addPath(m.extractPath(d, d + on), Offset.zero);
    }
  }
  return out;
}
