// The routes (08 §4.5): the line with its ports, the disc that says it is
// closed or about to change, the flooded border and the land bridge.

import 'dart:ui';

import '../theme/icons.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'brush.dart';
import 'map_camera.dart';
import 'map_scene.dart';
import 'map_world.dart';
import 'sea_painter.dart';

/// How a route looks this frame.
final class RouteLook {
  const RouteLook({required this.touchesSelected, required this.pointedAt, required this.opacity});

  final bool touchesSelected;

  /// A card about this route is open.
  final bool pointedAt;
  final double opacity;
}

final class RoutePainter {
  /// The land bridge, under both lands: [risen] 0..1.
  void paintBridge(Canvas canvas, MapCamera camera, RoutePath route, double risen) {
    final bridge = route.bridge;
    if (bridge == null || risen == 0) return;
    final center = bridge.getBounds().center, size = 0.5 + 0.5 * risen;
    canvas
      ..save()
      ..translate(camera.offset.dx, camera.offset.dy)
      ..scale(camera.scale)
      ..translate(center.dx, center.dy)
      ..scale(size)
      ..translate(-center.dx, -center.dy)
      ..drawPath(bridge, fill(MapColors.bridge.faded(risen)))
      ..drawPath(bridge, stroke(AppColors.outline.faded(risen), MapSize.coast / camera.scale))
      ..restore();
  }

  /// Water over a closed border, so the lands come apart: [open] 0..1.
  void paintFlood(Canvas canvas, MapCamera camera, RoutePath route, double open) {
    final seam = route.seam;
    if (seam == null || open == 1) return;
    canvas
      ..save()
      ..translate(camera.offset.dx, camera.offset.dy)
      ..scale(camera.scale)
      ..drawPath(
        seam,
        stroke(MapColors.sea, MapSize.flood * groundGrowth(camera.scale) * (1 - open) / camera.scale, cap: StrokeCap.round),
      )
      ..restore();
  }

  void paint(Canvas canvas, MapCamera camera, RouteScene route, RouteLook look, {double pulse = 1}) {
    final pt = 1 / camera.scale, warned = route.change != RouteChange.none;
    final opacity = look.opacity * (warned ? pulse : 1);
    final color = (warned
            ? AppColors.warning
            : !route.open
            ? AppColors.outline
            : look.touchesSelected
            ? AppColors.textPrimary
            : MapColors.routeOpen)
        .faded(opacity);
    final width = (look.touchesSelected && route.open ? MapSize.routeOfSelected : MapSize.route) * pt;
    final path = route.path.path;
    canvas
      ..save()
      ..translate(camera.offset.dx, camera.offset.dy)
      ..scale(camera.scale)
      ..drawPath(path, stroke(AppColors.canvas.faded(0.75 * look.opacity), MapSize.routeCasing * pt, cap: StrokeCap.round));
    if (route.open) {
      canvas.drawPath(path, stroke(color, width, cap: StrokeCap.round));
    } else {
      final (on, off) = MapSize.routeDash;
      drawDashed(canvas, path, on * pt, off * pt, stroke(color, width, cap: StrokeCap.round));
    }
    canvas.restore();
    for (final end in [route.path.geometry.path.first, route.path.geometry.path.last]) {
      final port = camera.toScreen(end);
      canvas
        ..drawCircle(port, MapSize.port, fill(AppColors.canvas.faded(look.opacity)))
        ..drawCircle(port, MapSize.port, stroke(color, 2));
    }
  }

  /// The disc at the middle of a route that is closed (a cross) or about to
  /// change (a clock, whichever way: a cross would say it closes); over
  /// whoever travels it, so a short route still says its state.
  void paintDisc(Canvas canvas, MapCamera camera, RouteScene route, RouteLook look, {double pulse = 1}) {
    final warned = route.change != RouteChange.none;
    if (route.open && !warned) return;
    final center = camera.toScreen(route.path.middle);
    final sign = (warned ? AppColors.warning : AppColors.danger).faded(look.opacity * (warned ? pulse : 1));
    if (look.pointedAt) {
      canvas
        ..drawCircle(center, MapSize.routePointer, fill(AppColors.canvas))
        ..drawCircle(center, MapSize.routePointer, stroke(AppColors.canvas, MapSize.selectionCasing))
        ..drawCircle(center, MapSize.routePointer, stroke(AppColors.warning, MapSize.warnedOutline));
    }
    canvas
      ..drawCircle(center, MapSize.routeDisc, fill(AppColors.canvas.faded(look.opacity)))
      ..drawCircle(center, MapSize.routeDisc, stroke(sign, 1.5));
    if (warned) {
      paintGameIcon(canvas, GameIcon.timer, Rect.fromCircle(center: center, radius: 6), sign);
      return;
    }
    const d = 3.0;
    final line = stroke(sign, 2, cap: StrokeCap.round);
    canvas
      ..drawLine(center + const Offset(-d, -d), center + const Offset(d, d), line)
      ..drawLine(center + const Offset(d, -d), center + const Offset(-d, d), line);
  }
}
