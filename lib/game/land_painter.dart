// One land (08 §4.2, §4.6, §4.7): fill, texture, what an event does to it,
// peaks, coast, and the outlines that point at it.

import 'dart:ui';

import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'brush.dart';
import 'land_textures.dart';
import 'map_camera.dart';
import 'map_scene.dart';
import 'map_world.dart';
import 'sea_painter.dart';

/// How a land looks this frame.
final class LandLook {
  const LandLook({
    required this.temperature,
    required this.temperatureBefore,
    required this.change,
    required this.terrain,
    required this.effects,
    required this.selected,
    required this.canStart,
    required this.pointedAt,
    required this.opacity,
    required this.shift,
  });

  final int temperature;

  /// The band it comes from, [change] (0..1) of the way.
  final int temperatureBefore;
  final double change;
  final int terrain;
  final Set<LandEffect> effects;
  final bool selected, canStart, pointedAt;
  final double opacity;

  /// Sideways, while it shakes.
  final double shift;
}

final class LandPainter {
  LandPainter(this.colors);

  final GameColors colors;

  /// Null until they are made, a few frames after the map opens.
  LandTextures? textures;

  static final Paint _lift = Paint()..color = AppColors.shadow;

  static final Paint _glow = Paint()
    ..shader = Gradient.radial(
      Offset.zero,
      1,
      [
        MapColors.eruption.withValues(alpha: 0.85),
        GameColors.standard.temperature(3).withValues(alpha: 0.45),
        GameColors.standard.temperature(3).withValues(alpha: 0.1),
      ],
      const [0, 0.55, 1],
    );

  void paint(Canvas canvas, MapCamera camera, Land land, LandLook look) {
    final pt = 1 / camera.scale;
    // Dimmed lands stay opaque: the shallows and the grid never show through.
    Color solid(Color now, Color before) =>
        Color.lerp(MapColors.sea, Color.lerp(before, now, look.change), look.opacity)!;
    final ground = solid(colors.regionFill(look.temperature), colors.regionFill(look.temperatureBefore));

    canvas
      ..save()
      ..translate(camera.offset.dx + look.shift, camera.offset.dy)
      ..scale(camera.scale);
    if (look.selected) {
      _lift.maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * pt);
      canvas
        ..save()
        ..translate(0, 8 * pt)
        ..drawPath(land.path, _lift)
        ..restore();
    }
    canvas.drawPath(land.path, fill(ground));
    _cover(canvas, camera, land, look);
    _peaks(canvas, camera, land, look, ground);
    canvas.drawPath(
      land.path,
      stroke(solid(colors.regionStroke(look.temperature), colors.regionStroke(look.temperatureBefore)), MapSize.coast * pt),
    );
    if (look.canStart && !look.selected) {
      final (on, off) = MapSize.startDash;
      drawDashed(canvas, land.path, on * pt, off * pt, stroke(AppColors.accent, MapSize.startOutline * pt));
    }
    if (look.selected || look.pointedAt) {
      canvas
        ..drawPath(land.path, stroke(AppColors.canvas.faded(look.opacity), MapSize.selectionCasing * pt))
        ..drawPath(
          land.path,
          look.pointedAt
              ? stroke(AppColors.warning, MapSize.warnedOutline * pt)
              : stroke(AppColors.accent.faded(look.opacity), MapSize.selection * pt),
        );
    }
    canvas.restore();
  }

  /// Texture and event effect, in pt round the land's center (so they travel
  /// with it and keep their size), clipped to the land.
  void _cover(Canvas canvas, MapCamera camera, Land land, LandLook look) {
    final now = textures?.ofTemperature(look.temperature);
    final before = look.change < 1 ? textures?.ofTemperature(look.temperatureBefore) : null;
    if (now == null && before == null && look.effects.isEmpty) return;
    final size = land.bounds.size * camera.scale;
    final area = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    void tile(Paint? paint, double opacity) {
      if (paint != null) canvas.drawRect(area, paint..color = const Color(0xFF000000).withValues(alpha: opacity * look.opacity));
    }

    canvas
      ..save()
      ..clipPath(land.path)
      ..translate(land.bounds.center.dx, land.bounds.center.dy)
      ..scale(1 / camera.scale);
    tile(before, mapTexture * (1 - look.change));
    tile(now, mapTexture * look.change);
    for (final effect in look.effects) {
      switch (effect) {
        case LandEffect.drought:
          canvas.drawRect(area, fill(MapColors.drought.withValues(alpha: 0.55 * look.opacity)));
          tile(textures?.cracks, 1);
        case LandEffect.bloom:
          tile(textures?.sparkles, 1);
        case LandEffect.blight:
          tile(textures?.rings, 1);
        case LandEffect.eruption:
          canvas
            ..save()
            ..scale(size.width / 2, size.height / 2)
            ..drawRect(const Rect.fromLTRB(-1, -1, 1, 1), _glow..color = const Color(0xFF000000).withValues(alpha: look.opacity))
            ..restore();
      }
    }
    canvas.restore();
  }

  /// As many peaks at each spot as the Terrain dial says.
  void _peaks(Canvas canvas, MapCamera camera, Land land, LandLook look, Color ground) {
    if (look.terrain <= 0) return;
    final pt = 1 / camera.scale, k = groundGrowth(camera.scale).clamp(0.9, MapSize.maxGrowth) * pt;
    for (final spot in land.geometry.relief) {
      for (var i = 0; i < look.terrain; i++) {
        final x = spot.dx + (i - (look.terrain - 1) / 2) * 9 * k, y = spot.dy + (i.isOdd ? 3 : 0) * k;
        final peak = Path()
          ..moveTo(x - 6 * k, y + 4 * k)
          ..lineTo(x, y - 5 * k)
          ..lineTo(x + 6 * k, y + 4 * k);
        canvas
          ..drawPath(peak, fill(ground))
          ..drawPath(peak, stroke(AppColors.textPrimary.withValues(alpha: 0.5 * look.opacity), 1.5 * pt, cap: StrokeCap.round));
      }
    }
  }
}
