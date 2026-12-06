// Where things go on the map (05 §4): regions on the three-column grid of
// their `layout` values inside the map area, population marks inside them.

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../sim/sim.dart';
import '../theme/tokens.dart';

final class MapLayout {
  MapLayout(this.size, Iterable<RegionDef> regions)
      : rects = {
          for (final r in regions)
            r.id: Rect.fromCenter(
              center: Offset(
                AppSize.mapMargin + AppSize.regionWidth / 2 + r.layoutX * (size.width - 2 * AppSize.mapMargin - AppSize.regionWidth),
                AppSize.mapMargin + AppSize.regionHeight / 2 + r.layoutY * (size.height - 2 * AppSize.mapMargin - AppSize.regionHeight),
              ),
              width: AppSize.regionWidth,
              height: AppSize.regionHeight,
            ),
        };

  final Size size;
  final Map<RegionId, Rect> rects;

  /// The region at [point], if any (whole region is the touch area).
  RegionId? regionAt(Offset point) {
    for (final e in rects.entries) {
      if (e.value.contains(point)) return e.key;
    }
    return null;
  }
}

/// The space a region's name may use: the badge's corner stays free when a
/// badge shows.
double nameWidth({required bool badge}) =>
    AppSize.regionWidth - AppSpace.m - (badge ? 2 * MapGeometry.badgeInset : AppSpace.s);

/// Lines a region's name takes on the map (1 or 2): the marks sit lower under
/// a two-line name.
int nameLines(String name, TextScaler scaler, {required bool badge}) {
  final painter = TextPainter(
    text: TextSpan(text: name, style: AppType.mapName),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 2,
  )..layout(maxWidth: nameWidth(badge: badge));
  final lines = painter.computeLineMetrics().length;
  painter.dispose();
  return lines.clamp(1, 2);
}

/// The marks' center line in a region with a name of [lines] lines.
double markCenterY(int lines) => lines > 1 ? MapGeometry.markCenterYTwoLines : MapGeometry.markCenterY;

/// Mark radius for a population of [units] (the approved mockup: 4 + 4.5 ·
/// log₁₀(1 + size)), capped so the largest marks stay inside the region.
double markRadius(double units) => math.min(MapGeometry.maxMarkRadius, 4 + 4.5 * math.log(1 + units) / math.ln10);

/// A refused tap shakes the region sideways for [shakeSeconds].
const double shakeSeconds = 0.35;

/// The sideways offset of a shake [t] seconds in (0 after it ends).
double shakeOffset(double t) =>
    t < 0 || t >= shakeSeconds ? 0 : 6 * math.sin(t * 40) * (1 - t / shakeSeconds);

/// Fixed geometry inside a region (06 §8, mockup).
abstract final class MapGeometry {
  static const maxMarkRadius = 11.5;
  static const markCenterY = 40.0;
  static const markCenterYTwoLines = 47.0;
  static const markGap = 4.0;
  static const ringGap = 4.5;
  static const ringWidth = 1.5;
  static const halo = 2.0;
  static const foodBarInset = 10.0;
  static const foodBarFromBottom = 31.0;
  static const foodBarHeight = 3.0;
  static const chipHeight = 18.0;
  static const chipFromBottom = 24.0;
  static const badgeRadius = 9.0;
  static const badgeInset = 13.0;
  static const routeWidth = 3.0;
  static const selectionInset = 4.0;
  static const selectionWidth = 3.0;
  static const textureGap = 8.0;
  static const denseTextureGap = 5.0;
  static const triangleScale = 1.25;
}

/// The horizontal centers of [radii] marks, centered in [region].
List<double> markCenters(Rect region, List<double> radii) {
  final widths = [for (final r in radii) 2 * (r + MapGeometry.ringGap)];
  final total = widths.fold(0.0, (a, w) => a + w) + MapGeometry.markGap * math.max(0, radii.length - 1);
  var x = region.center.dx - total / 2;
  return [
    for (final w in widths)
      () {
        final c = x + w / 2;
        x += w + MapGeometry.markGap;
        return c;
      }(),
  ];
}
