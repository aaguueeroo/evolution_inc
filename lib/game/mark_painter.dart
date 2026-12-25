// What stands on the lands and along the routes (08 §4.3–§4.5, §4.7):
// populations with their fed ring, sizes and food when zoomed in, migrating
// shapes, event badges, and the Burning Hail.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextScaler, TextStyle;

import '../sim/sim.dart';
import '../theme/icons.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'brush.dart';
import 'land_spots.dart';
import 'map_camera.dart';
import 'map_fonts.dart';
import 'map_scene.dart';
import 'text_cache.dart';

final class MarkPainter {
  MarkPainter({required this.colors, required this.content, required this.origin, required this.sizeText});

  final GameColors colors;
  final ContentCatalog content;

  /// The era's origin, for the glyph inside the player's circles.
  final OriginId Function() origin;

  /// A population's size as the screens write it.
  final String Function(double units) sizeText;

  MapFonts fonts = MapFonts(const TextStyle());

  final TextCache _texts = TextCache();

  void dispose() => _texts.clear();

  /// Before the first mark of a frame: texts laid out from here on last until
  /// the next one.
  void startFrame() => _texts.trim();

  /// Populations in a row round their anchor; [growth] scales them while the
  /// first one appears. When [detail] shows, their sizes too; with [food], the
  /// land's food bar.
  void paintLand(
    Canvas canvas,
    LandScene land,
    LandSpots spots, {
    required double progress,
    required double zoom,
    required bool detail,
    required bool food,
    required TextScaler textScaler,
    double growth = 1,
  }) {
    final marks = land.marks;
    final scale = crowdScale([for (final m in marks) m.presence(progress)]);
    final radii = [for (final m in marks) markRadius(m.size(progress), zoom) * growth * scale];
    final sizes = [for (final m in marks) detail && m.to > 0 ? _texts.of(sizeText(m.to), fonts.size.text, textScaler) : null];
    // A size may be wider than its mark.
    final centers = markCenters(spots.marks.dx, [
      for (final (i, r) in radii.indexed) math.max(r, (sizes[i]?.width ?? 0) / 2),
    ], gap: MapSize.markGap * scale);
    var bottom = spots.marks.dy;
    for (final (i, mark) in marks.indexed) {
      final center = Offset(centers[i], spots.marks.dy), radius = radii[i];
      _shape(canvas, mark.species, center, radius, MapSize.markHalo);
      if (mark.species == SpeciesId.player) _player(canvas, center, radius, mark.fedBand);
      if (sizes[i] case final size?) {
        final at = center + Offset(0, radius + MapSize.markToSize);
        paintCentered(canvas, _texts.of(sizeText(mark.to), fonts.size.halo, textScaler), at);
        paintCentered(canvas, size, at);
        bottom = math.max(bottom, at.dy + size.height / 2);
      }
    }
    if (food) _food(canvas, land, Offset(spots.food.dx, math.max(spots.food.dy + MapSize.foodDrop, bottom + MapSize.foodPlate / 2 + MapSize.foodGap / 2)));
  }

  /// Circle: the player. Triangle up: the peaceful rival; down: the predator
  /// (UX-02).
  void _shape(Canvas canvas, SpeciesId species, Offset c, double r, double halo) {
    final color = _colorOf(species);
    if (species == SpeciesId.player) {
      canvas
        ..drawCircle(c, r + halo / 2, fill(AppColors.canvas))
        ..drawCircle(c, r, fill(color));
      return;
    }
    final up = _isPredator(species) ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(c.dx, c.dy - up * r * 1.15)
      ..lineTo(c.dx + r * 1.1, c.dy + up * r * 0.8)
      ..lineTo(c.dx - r * 1.1, c.dy + up * r * 0.8)
      ..close();
    canvas
      ..drawPath(path, stroke(AppColors.canvas, halo))
      ..drawPath(path, fill(color));
  }

  bool _isPredator(SpeciesId rival) => content.rivalById[RivalId(rival.value)]!.predator;

  Color _colorOf(SpeciesId species) => species == SpeciesId.player
      ? colors.player
      : _isPredator(species)
      ? colors.rivalStalkers
      : colors.rivalDrifters;

  /// The origin's glyph, and the fed ring: its length says how fed they are.
  void _player(Canvas canvas, Offset c, double r, FedBand band) {
    final glyph = iconForId(origin().value);
    if (glyph != null) paintGameIcon(canvas, glyph, Rect.fromCircle(center: c, radius: r * 0.6), AppColors.onAccent);
    final share = switch (band) {
      FedBand.thriving => 1.0,
      FedBand.atCapacity => 0.75,
      FedBand.starving => 0.25,
    };
    final ring = Rect.fromCircle(center: c, radius: r + MapSize.ringGap);
    canvas
      ..drawCircle(c, r + MapSize.ringGap, stroke(AppColors.canvas, 2 * MapSize.ringWidth))
      ..drawArc(
        ring,
        -math.pi / 2,
        2 * math.pi * share,
        false,
        stroke(band == FedBand.starving ? AppColors.danger : AppColors.textPrimary, MapSize.ringWidth),
      );
  }

  /// The track is the Food dial, the fill what is left of it. On a plate, as the
  /// temperature: it reads on every climate's color.
  void _food(Canvas canvas, LandScene land, Offset center) {
    final width = land.region.dials.food * MapSize.foodPerStep;
    if (width <= 0) return;
    const height = MapSize.foodHeight;
    const icon = MapSize.foodIcon, gap = MapSize.foodGap;
    final plate = Rect.fromCenter(center: center, width: icon + width + 3 * gap, height: MapSize.foodPlate);
    final track = Rect.fromLTWH(plate.right - gap - width, center.dy - height / 2, width, height);
    canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(MapSize.foodPlate / 2)), fill(AppColors.surface.withValues(alpha: 0.92)));
    paintGameIcon(canvas, GameIcon.food, Rect.fromCircle(center: Offset(plate.left + gap + icon / 2, center.dy), radius: icon / 2), AppColors.textSecondary);
    paintFoodBar(canvas, track, land.stockShare);
  }

  /// Three shapes travel the route in the direction of the flow; [trip] 0..1.
  void paintFlow(Canvas canvas, MapCamera camera, FlowScene flow, double trip) {
    for (var i = 0; i < 3; i++) {
      final t = (trip + i / 3) % 1;
      _shape(canvas, flow.species, camera.toScreen(flow.path.at(flow.forward ? t : 1 - t)), MapSize.migrant, MapSize.migrantHalo);
    }
  }

  /// With reduce motion: one still arrowhead at the middle of the route.
  void paintStillFlow(Canvas canvas, MapCamera camera, FlowScene flow) {
    const step = 0.02;
    final way = flow.path.at(0.5 + step) - flow.path.at(0.5 - step);
    final ahead = (flow.forward ? way : -way) / way.distance, side = Offset(-ahead.dy, ahead.dx);
    final center = camera.toScreen(flow.path.middle);
    final head = Path()
      ..addPolygon([center + ahead * 7, center - ahead * 5 + side * 6, center - ahead * 5 - side * 6], true);
    canvas
      ..drawPath(head, stroke(AppColors.canvas, 2 * MapSize.migrantHalo))
      ..drawPath(head, fill(_colorOf(flow.species)));
  }

  /// Warned: filled and pulsing. Now: a ring with the icon, still.
  void paintBadge(Canvas canvas, Offset center, BadgeScene badge, TextScaler textScaler, {double pulse = 1}) {
    final warned = badge.warned;
    canvas
      ..drawCircle(center, MapSize.badge + 1, fill(AppColors.canvas))
      ..drawCircle(center, MapSize.badge - 1, fill(warned ? AppColors.warning.faded(pulse) : AppColors.surface));
    if (!warned) canvas.drawCircle(center, MapSize.badge - 1, stroke(AppColors.warning, 2));
    final icon = iconForId(badge.event.value);
    if (icon != null) {
      paintGameIcon(
        canvas,
        icon,
        Rect.fromCircle(center: center, radius: MapSize.badgeIcon / 2),
        warned ? AppColors.onAccent : AppColors.warning,
      );
    }
    if (badge.count < 2) return;
    final corner = center + const Offset(10, -10);
    canvas
      ..drawCircle(corner, 8, fill(AppColors.canvas))
      ..drawCircle(corner, 6.5, fill(AppColors.warning));
    paintCentered(canvas, _texts.of('${badge.count}', fonts.badgeCount, textScaler), corner);
  }

  /// Burning stones fall over the whole map, [t] (0..1) into the fall.
  void paintHail(Canvas canvas, Size size, double t) {
    const fallFor = 0.45;
    for (final (x, y, start) in _stones) {
      final fallen = (t - start * (1 - fallFor)) / fallFor;
      if (fallen <= 0 || fallen >= 1) continue;
      final head = Offset(x * size.width, y * size.height) + const Offset(-80, 210) * (fallen - 1);
      final opacity = math.sin(math.pi * fallen);
      canvas
        ..drawLine(
          head,
          head + const Offset(12, -32),
          stroke(MapColors.eruption.withValues(alpha: 0.7 * opacity), 2.5, cap: StrokeCap.round),
        )
        ..drawCircle(head, 2.2, fill(AppColors.warning.withValues(alpha: opacity)));
    }
  }

  /// Where each stone lands, as a share of the box, and when it starts.
  static final List<(double, double, double)> _stones = () {
    final random = math.Random(7);
    return [for (var i = 0; i < 48; i++) (random.nextDouble(), random.nextDouble(), random.nextDouble())];
  }();
}

/// The map's food bar: [track] is what there can be, [share] (0..1) of it is
/// filled.
void paintFoodBar(Canvas canvas, Rect track, double share) {
  final radius = Radius.circular(track.height / 2);
  canvas
    ..drawRRect(RRect.fromRectAndRadius(track, radius), fill(AppColors.outline))
    ..drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(track.left, track.top, track.width * share, track.height), radius),
      fill(AppColors.textPrimary),
    );
}
