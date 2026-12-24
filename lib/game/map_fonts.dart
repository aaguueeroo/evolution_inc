// The map's texts in the app's font: the canvas and the widgets use the same
// styles, and a halo has exactly the letters of its text.

import 'package:flutter/painting.dart';

import '../theme/map_tokens.dart';
import '../theme/tokens.dart';

final class MapFonts {
  /// [app] is the app's default text style: its font family is the map's.
  factory MapFonts(TextStyle app) {
    TextStyle of(TextStyle style) => style.copyWith(
      inherit: false,
      fontFamily: app.fontFamily,
      fontFamilyFallback: app.fontFamilyFallback,
      letterSpacing: 0,
      textBaseline: TextBaseline.alphabetic,
    );
    return MapFonts._(
      name: HaloStyle(of(MapType.name)),
      nameZoomed: HaloStyle(of(MapType.nameZoomed)),
      size: HaloStyle(of(MapType.chip)),
      chip: of(MapType.chip),
      startHere: of(MapType.startHere),
      badgeCount: of(MapType.badgeCount),
      pickupTip: of(MapType.pickupTip),
    );
  }

  const MapFonts._({
    required this.name,
    required this.nameZoomed,
    required this.size,
    required this.chip,
    required this.startHere,
    required this.badgeCount,
    required this.pickupTip,
  });

  final HaloStyle name, nameZoomed;

  /// Under a population when zoomed in.
  final HaloStyle size;
  final TextStyle chip, startHere, badgeCount, pickupTip;

  /// «+5 EP»: the strip's «+5» in the map.
  static final TextStyle pickupGain = AppType.numberSmall.copyWith(
    inherit: false,
    letterSpacing: 0,
    textBaseline: TextBaseline.alphabetic,
    color: AppColors.canvas,
  );
}

/// A style and its halo: the outline of the letters in the canvas color, so
/// they read over any texture.
final class HaloStyle {
  HaloStyle(this.text)
    : halo = text.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = MapSize.nameHalo
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.canvas.withValues(alpha: 0.55),
      );

  final TextStyle text, halo;
}
