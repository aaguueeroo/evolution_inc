// The sea and what lies in it (08 §4.1): the water, the chart's grid, the
// shallows round every coast, and the islets.

import 'dart:typed_data';
import 'dart:ui';

import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'brush.dart';
import 'map_camera.dart';
import 'map_world.dart';

/// How much what belongs to the ground (rings, peaks, floods) has grown at
/// [scale]: with the map, up to a limit.
double groundGrowth(double scale) => (scale / MapSize.referenceScale).clamp(0.0, MapSize.maxGrowth);

final class SeaPainter {
  Size? _size;
  final Paint _water = Paint();

  void paint(Canvas canvas, Size size, MapCamera camera, MapWorld world) {
    if (size != _size) _fillWater(size);
    canvas.drawRect(Offset.zero & size, _water);
    _grid(canvas, size, camera);
    canvas
      ..save()
      ..translate(camera.offset.dx, camera.offset.dy)
      ..scale(camera.scale);
    final growth = groundGrowth(camera.scale);
    for (final (width, opacity) in MapSize.shallows) {
      canvas.drawPath(world.coasts, stroke(MapColors.shallows.withValues(alpha: opacity), width * growth / camera.scale));
    }
    canvas
      ..drawPath(world.islets, fill(MapColors.islet))
      ..drawPath(world.islets, stroke(MapColors.isletCoast, MapSize.isletCoast / camera.scale))
      ..restore();
  }

  void _fillWater(Size size) {
    _size = size;
    // A circle of light stretched to the box's shape.
    final stretch = Float64List(16)
      ..[0] = size.width
      ..[5] = size.height
      ..[10] = 1
      ..[15] = 1;
    _water.shader = Gradient.radial(
      const Offset(0.5, 0.45),
      0.75,
      const [MapColors.sea, AppColors.canvas],
      null,
      TileMode.clamp,
      stretch,
    );
  }

  void _grid(Canvas canvas, Size size, MapCamera camera) {
    final paint = stroke(AppColors.outline.withValues(alpha: 0.13), MapSize.gridLine);
    const step = MapSize.gridStep;
    final view = camera.rectToWorld(Offset.zero & size);
    for (var u = (view.left / step).ceil() * step; u < view.right; u += step) {
      final x = camera.toScreen(Offset(u, 0)).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var v = (view.top / step).ceil() * step; v < view.bottom; v += step) {
      final y = camera.toScreen(Offset(0, v)).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
}
