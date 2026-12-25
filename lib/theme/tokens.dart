// Design tokens (docs/design/06-design-system.md §2–§6). Widgets read colors,
// sizes and durations from here; nothing in lib/ui hard-codes them.

import 'package:flutter/material.dart';

/// §2.1 core colors.
abstract final class AppColors {
  static const canvas = Color(0xFF0E1020);
  static const surface = Color(0xFF171A2E);
  static const surfaceRaised = Color(0xFF20243D);
  static const outline = Color(0xFF646C9C);

  /// The part of the era line still to come, and the line under a page's strip:
  /// `outline` at 40%.
  static const eraTrack = Color(0x66646C9C);

  static const scrim = Color(0x99000000);
  static const textPrimary = Color(0xFFF2F3F8);
  static const textSecondary = Color(0xFFA9AEC8);
  static const textDisabled = Color(0xFF6B7090);
  static const accent = Color(0xFF3DDBB7);
  static const onAccent = Color(0xFF062A22);

  /// `surface` at 80%: a tile over the Title's map.
  static const surfaceOverMap = Color(0xCC171A2E);

  /// `accent` at 10% over `surface`: a chosen card or row.
  static const accentFill = Color(0xFF1B2D3C);

  /// `outline` at 80%: what is left of a bar on a surface.
  static const barTrack = Color(0xCC646C9C);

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

  /// The score on the summary (08 §8).
  static const score =
      TextStyle(fontFamily: _grotesk, fontSize: 48, height: 54 / 48, fontWeight: FontWeight.w600, fontFeatures: _tabular);
  static const display = TextStyle(fontFamily: _grotesk, fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w600);
  static const displaySmall = TextStyle(fontFamily: _grotesk, fontSize: 28, height: 36 / 28, fontWeight: FontWeight.w600);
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

  /// A name under its mark in the notebook (08 §6.15), and from 740 wide.
  static const cellName = TextStyle(fontSize: 11, height: 13 / 11, fontWeight: FontWeight.w500);
  static const cellNameWide = TextStyle(fontSize: 12, height: 14 / 12, fontWeight: FontWeight.w500);

  /// Gene node status: caption at 11/14.
  static const nodeStatus = TextStyle(fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w400);

  /// Small dial chips: 10 pt, semibold, a little tight so the longest
  /// Spanish band with its arrow fits.
  static const chip = TextStyle(fontSize: 10, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.2);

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

  /// A side panel's and a pointing card's padding (08 §6.5, §6.8).
  static const panel = 14.0;

  static const screenMargin = l;
  static const sectionGap = xl;
  static const insideGap = m;
}

abstract final class AppSize {
  static const touchTarget = 48.0;

  // The landscape frame (08 §2, §8). Its widths by screen are in GameFrame.
  static const stripHeight = 48.0;
  static const eraLine = 3.0;
  static const cornerButtonWidth = 116.0;
  static const cornerButtonWidthLarge = 132.0;
  static const cornerButtonHeight = 56.0;
  static const speedSegmentHeight = 40.0;
  static const chipHeight = 28.0;
  static const traitChipHeight = 32.0;
  static const stageChipHeight = 36.0;
  static const newsHeight = 36.0;
  static const newsMaxWidth = 420.0;

  /// With less room, a line of news goes over the corner buttons.
  static const newsMinWidth = 240.0;
  static const panelWidth = 300.0;
  static const panelWidthWide = 340.0;
  static const panelWidthTablet = 380.0;
  static const cardWidth = 290.0;
  static const cardWidthWide = 330.0;
  static const centeredCardWidth = 420.0;
  static const confirmCardWidth = 360.0;
  static const menuWidth = 520.0;
  static const menuWidthWide = 560.0;
  static const stageMomentWidth = 400.0;
  static const stageMomentWidthWide = 440.0;
  static const coachMarkWidth = 270.0;
  static const coachMarkMinWidth = 228.0;
  static const settingsWidth = 640.0;
  static const settingsRowHeight = 56.0;

  /// From this width on, panels, cards and gaps take their wider sizes.
  static const wideScreen = 740.0;

  /// A tablet by its shortest side.
  static const tabletShortestSide = 600.0;

  /// The Genes screen (08 §6.6). Its nodes share the width of the tree.
  static const geneNodeMinWidth = 104.0;
  static const geneNodeMaxWidth = 144.0;
  static const geneNodeHeight = 73.0;
  static const geneNodeHeightTall = 80.0;
  static const geneRowGap = 6.0;
  static const geneRowGapTall = 8.0;
  static const tallScreen = 400.0;
  static const genePaneWidth = 264.0;
  static const genePaneWidthWide = 300.0;
  static const buttonHeight = 48.0;
  static const textButtonHeight = 48.0;

  // The way into an era (08 §6.1, §6.2).
  static const titleColumnWidth = 292.0;
  static const titleColumnWidthWide = 320.0;
  static const titleTileHeight = 52.0;
  static const originGlyph = 40.0;
  static const originGlyphWide = 48.0;

  /// Beside the name, with large text.
  static const originGlyphSmall = 28.0;
  static const chooseButtonWidth = 180.0;
  static const chooseButtonWidthWide = 220.0;
  static const difficultyCardWidth = 320.0;
  static const difficultyRowHeight = 60.0;

  // The game's advice (08 §8, AdviceMark): beside a text, and on a node's disc.
  static const adviceMark = 14.0;
  static const adviceDisc = 20.0;
  static const adviceOnDisc = 13.0;
  static const adviceDiscRing = 2.0;

  /// What fades at the edge of a list that goes on.
  static const scrollFade = 16.0;

  // The notebook and the summary (08 §6.10, §6.15, §8). A mark is a square
  // that holds its frame.
  static const notebookRow = 80.0;
  static const notebookRowWide = 88.0;
  static const notebookSpecimenRow = 74.0;
  static const notebookSpecimenRowWide = 84.0;

  /// Above this text size the page has fewer entries in a row; from it on, the
  /// origins' cards are laid out for large text.
  static const notebookLargeText = 1.15;
  static const notebookMark = 42.0;
  static const notebookMarkWide = 46.0;
  static const notebookGeneHeight = 59.0;
  static const notebookGeneHeightWide = 68.0;
  static const notebookStageRow = 28.0;
  static const specimenRow = 22.0;
  static const markPane = 56.0;
  static const markSummary = 40.0;
  static const markNudge = 36.0;
  static const markNews = 28.0;
  static const nudgeHeight = 52.0;
  static const summaryCardWidth = 318.0;
  static const summaryCardWidthWide = 420.0;

  /// A page's content on a tablet.
  static const pageMaxWidth = 900.0;

  /// Text scaling: panels, cards and lists up to 200%, the strip, the corner
  /// buttons and the map up to 130% (08 §7.2).
  static const maxTextScale = 2.0;
  static const maxTextScaleHud = 1.3;
}

/// §4 elevation: level 1 (sheets, corner buttons) and level 2 (modal cards, the
/// selected region) share one soft shadow (0, 8, 24, black 40%).
abstract final class AppElevation {
  static const shadow = [BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8))];
}

abstract final class AppRadius {
  static const chip = 8.0;
  static const cell = 12.0;
  static const card = 14.0;
  static const corner = 16.0;
  static const sheet = 20.0;
  static const bar = 3.0;
}

/// §5 motion.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);
  static const medium = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 400);
  static const pulse = Duration(milliseconds: 1600);
  static const banner = Duration(seconds: 4);

  /// News above 130% text, and news that must not be missed (08 §2.3, §6.14).
  static const bannerLong = Duration(seconds: 8);

  /// A card that opens takes no touches for this long (08 §6.8): a double tap
  /// on the one before it must not answer it. Longer than a double tap
  /// (`kDoubleTapTimeout`), whatever the motion setting.
  static const cardHold = Duration(milliseconds: 350);

  /// The «+5» beside the EP (08 §2.1).
  static const epGain = Duration(milliseconds: 1600);
  static const stageMoment = Duration(seconds: 3);

  /// The era record and the score, at the end of an era (08 §6.10).
  static const eraReplay = Duration(milliseconds: 1200);

  /// From the end of a run to its summary (05 §5.4: extinct, 2 s).
  static const runEndPause = Duration(seconds: 2);

  /// One loop of the Title's background drift (05 §5.1).
  static const titleDrift = Duration(seconds: 60);

  static const fastCurve = Curves.easeOut;
  static const mediumCurve = Curves.easeOutCubic;
  static const slowCurve = Curves.easeInOut;
}

/// When each part of the summary comes in, in ms (08 §6.10).
abstract final class SummaryMotion {
  static const record = 400;
  static const notes = 1600;
  static const card = 1800;
  static const markEvery = 120;

  /// A new mark turns green.
  static const mark = Duration(milliseconds: _mark);
  static const _mark = 160;

  /// The rest are filled from the start.
  static const marks = 4;
  static const nudge = card + (marks - 1) * markEvery + _mark;
  static final whole = AppMotion.medium + const Duration(milliseconds: nudge);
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
