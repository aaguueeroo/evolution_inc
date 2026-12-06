// Design tokens (docs/design/06-design-system.md §2–§6). Widgets read colors,
// sizes and durations from here; nothing in lib/ui hard-codes them.

import 'package:flutter/material.dart';

/// §2.1 core colors.
abstract final class AppColors {
  static const canvas = Color(0xFF0E1020);
  static const surface = Color(0xFF171A2E);
  static const surfaceRaised = Color(0xFF20243D);
  static const outline = Color(0xFF646C9C);
  static const scrim = Color(0x99000000);
  static const textPrimary = Color(0xFFF2F3F8);
  static const textSecondary = Color(0xFFA9AEC8);
  static const textDisabled = Color(0xFF6B7090);
  static const accent = Color(0xFF3DDBB7);
  static const onAccent = Color(0xFF062A22);
  static const warning = Color(0xFFFFC857);
  static const danger = Color(0xFFFF6B78);

  /// Nothing: an unselected segment, a sheet's own background.
  static const none = Color(0x00000000);

  /// §4 elevation shadow (0, 8, 24, black 40%).
  static const shadow = Color(0x66000000);
}

/// §3 typography. Space Grotesk for display and numbers, the system font for
/// body text.
abstract final class AppType {
  static const _grotesk = 'Space Grotesk';
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(fontFamily: _grotesk, fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w600);
  static const title = TextStyle(fontFamily: _grotesk, fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w600);
  static const headline = TextStyle(fontFamily: _grotesk, fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600);
  static const body = TextStyle(fontSize: 15, height: 21 / 15, fontWeight: FontWeight.w400);
  static const bodyStrong = TextStyle(fontSize: 15, height: 21 / 15, fontWeight: FontWeight.w600);
  static const label = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w500);
  static const caption = TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400);
  static const number =
      TextStyle(fontFamily: _grotesk, fontSize: 20, height: 24 / 20, fontWeight: FontWeight.w600, fontFeatures: _tabular);
  static const numberSmall =
      TextStyle(fontFamily: _grotesk, fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w500, fontFeatures: _tabular);

  /// Gene node name (§8 `GeneNode`): headline at 13/16.
  static const nodeName = TextStyle(fontFamily: _grotesk, fontSize: 13, height: 16 / 13, fontWeight: FontWeight.w600);

  /// Gene node status: caption at 11/14.
  static const nodeStatus = TextStyle(fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w400);

  /// Map dial chips (mockup): 10 pt, semibold, a little tight so the longest
  /// Spanish band with its arrow fits.
  static const chip = TextStyle(fontSize: 10, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.2);

  /// Region names on the map (mockup): 12 pt, medium.
  static const mapName = TextStyle(fontSize: 12, height: 14 / 12, fontWeight: FontWeight.w500);

  /// Primary and secondary button labels: label bold at 15.
  static const button = TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600);
}

/// §4 space, size and shape.
abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  static const screenMargin = l;
  static const sectionGap = xl;
  static const insideGap = m;
}

abstract final class AppSize {
  static const touchTarget = 48.0;
  static const regionTouch = 64.0;
  static const hudHeight = 56.0;
  static const hudHeightSociety = 72.0;
  static const dockHeight = 64.0;
  static const geneNodeWidth = 108.0;
  static const geneNodeHeight = 88.0;
  static const buttonHeight = 52.0;
  static const textButtonHeight = 44.0;
  static const regionWidth = 106.0;
  static const regionHeight = 88.0;
  static const mapMargin = 14.0;
  static const maxContentWidth = 440.0;

  /// Text scaling: sheets and lists up to 200%, the HUD and map up to 130%
  /// (05 §2).
  static const maxTextScale = 2.0;
  static const maxTextScaleHud = 1.3;
}

/// §4 elevation: level 1 (sheets, dock) and level 2 (modal cards, the
/// selected region) share one soft shadow (0, 8, 24, black 40%).
abstract final class AppElevation {
  static const shadow = [BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8))];
}

/// The sheet grabber (05 §3).
abstract final class AppGrabber {
  static const width = 36.0;
  static const height = 4.0;
}

abstract final class AppRadius {
  static const chip = 8.0;
  static const card = 14.0;
  static const sheet = 20.0;
  static const region = 24.0;
  static const bar = 3.0;
}

/// §5 motion.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);
  static const medium = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 400);
  static const pulse = Duration(milliseconds: 1600);
  static const banner = Duration(seconds: 4);
  static const stageMoment = Duration(seconds: 3);

  /// From the end of a run to its summary (05 §5.4: extinct, 2 s).
  static const runEndPause = Duration(seconds: 2);

  /// One loop of the Title's background drift (05 §5.1).
  static const titleDrift = Duration(seconds: 60);

  static const fastCurve = Curves.easeOut;
  static const mediumCurve = Curves.easeOutCubic;
  static const slowCurve = Curves.easeInOut;
}

/// §2.2 and §2.3 game colors, as a theme extension so Flame components and
/// widgets read the same values.
@immutable
final class GameColors extends ThemeExtension<GameColors> {
  const GameColors({
    required this.player,
    required this.rivalDrifters,
    required this.rivalStalkers,
    required this.temperatures,
  });

  static const standard = GameColors(
    player: AppColors.accent,
    rivalDrifters: Color(0xFFB8A6FF),
    rivalStalkers: Color(0xFFFF7A9A),
    temperatures: [
      Color(0xFFDDEEFF), // −3 Glacial
      Color(0xFF9CCBFF), // −2 Frozen
      Color(0xFF5EA6F0), // −1 Cold
      Color(0xFF6CCB8E), // 0 Mild
      Color(0xFFF2B24C), // +1 Hot
      Color(0xFFF07A3E), // +2 Scorching
      Color(0xFFE0475A), // +3 Infernal
    ],
  );

  final Color player;
  final Color rivalDrifters;
  final Color rivalStalkers;

  /// Indexed by temperature + 3 (−3 … +3).
  final List<Color> temperatures;

  Color temperature(int t) => temperatures[(t + 3).clamp(0, 6)];

  /// Region fill: the temperature color at 40% over the canvas.
  Color regionFill(int t) => Color.alphaBlend(temperature(t).withValues(alpha: 0.4), AppColors.canvas);

  /// Region stroke: the temperature color at 85% over the canvas.
  Color regionStroke(int t) => Color.alphaBlend(temperature(t).withValues(alpha: 0.85), AppColors.canvas);

  /// Texture lines: the temperature color at 60%.
  Color texture(int t) => temperature(t).withValues(alpha: 0.6);

  @override
  GameColors copyWith({Color? player, Color? rivalDrifters, Color? rivalStalkers, List<Color>? temperatures}) => GameColors(
        player: player ?? this.player,
        rivalDrifters: rivalDrifters ?? this.rivalDrifters,
        rivalStalkers: rivalStalkers ?? this.rivalStalkers,
        temperatures: temperatures ?? this.temperatures,
      );

  @override
  GameColors lerp(GameColors? other, double t) => this; // one theme only (UX-13)
}
