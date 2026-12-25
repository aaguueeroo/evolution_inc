// The world map's tokens (08 §3, §4, §8): its own colors and its sizes in pt.
// The rest (temperatures, species, accent, warning) comes from tokens.dart.

import 'package:flutter/painting.dart';

import 'tokens.dart';

abstract final class MapColors {
  /// The center of the sea (its edges are `canvas`), and a flooded border.
  static const sea = Color(0xFF151A33);

  /// The rings of shallow water round every coast.
  static const shallows = Color(0xFF7F8CD0);

  /// Open routes and their ports.
  static const routeOpen = Color(0xFFC3C8E4);

  /// The bonuses on the lands and the tags they turn into.
  static const pickup = AppColors.textPrimary;

  /// Drought takes the color out of a land.
  static const drought = Color(0xFF3A3A48);

  /// The heart of an eruption (its edge is Infernal).
  static const eruption = Color(0xFFFF6B3E);

  static final islet = Color.alphaBlend(AppColors.outline.withValues(alpha: 0.28), AppColors.canvas);
  static final isletCoast = Color.alphaBlend(AppColors.outline.withValues(alpha: 0.6), AppColors.canvas);
  static final bridge = Color.alphaBlend(AppColors.outline.withValues(alpha: 0.55), AppColors.canvas);
}

/// Texts on the map: they keep their size at every zoom.
abstract final class MapType {
  static const name = TextStyle(fontSize: 12, height: 14 / 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const nameZoomed = TextStyle(fontSize: 14, height: 17 / 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const chip = TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const startHere = TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const pickupTip = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w600, color: AppColors.canvas);
  static const badgeCount = TextStyle(fontSize: 9, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.onAccent);
}

/// The camera (08 §3). Lengths in pt unless they say units.
abstract final class MapCameraSize {
  static const maxZoom = 3.0;

  /// The map view button and a double tap zoom to this.
  static const closeZoom = 2.0;

  /// A double tap above this goes back to the whole world.
  static const wholeWorldUpTo = 1.2;

  /// From this zoom on, a land shows its numbers (§4.3).
  static const detailZoom = 1.5;

  /// Two taps are a double tap when they are this near; further apart they
  /// choose two lands.
  static const doubleTapReach = 40.0;

  /// Tablets: the largest pt per map unit at zoom 1.
  static const maxFitScale = 1.4;

  /// Units of sea the player can see past the world's edge.
  static const seaMargin = 80.0;

  /// And never more than this share of the view on each side, so at least half
  /// of the view shows the world in a corner too: 1 − √½.
  static const seaShare = 0.29;

  /// How far the world gives when pulled at zoom 1.
  static const give = 24.0;

  /// Room round a land the camera brings into view.
  static const landMargin = 16.0;

  /// A land's touch area is its outline grown by this.
  static const touchMargin = 8.0;
}

/// The world as scenery behind the Title (08 §6.1).
abstract final class MapBackdrop {
  /// Against zoom 1 in the game.
  static const zoom = 1.15;

  /// Where the world begins, as a share of the screen's width: its lands show
  /// beside the Title's column.
  static const start = 0.28;

  /// How far it drifts to each side, in units.
  static const drift = 40.0;
}

/// What stands on the map, in pt.
abstract final class MapSize {
  /// The scale (pt per unit) at zoom 1 on the smallest phone, 667 × 375: what
  /// grows with the map (rings, peaks, floods) is measured there.
  static const referenceScale = 0.65;
  static const maxGrowth = 1.5;

  static const gridStep = 100.0; // units
  static const gridLine = 1.0;
  static const shallows = [(20.0, 0.10), (11.0, 0.16)]; // width, opacity
  static const isletCoast = 1.0;

  static const coast = 1.5;
  static const selection = 3.0;
  static const selectionCasing = 7.0;
  static const startOutline = 2.5;
  static const startDash = (7.0, 5.0);
  static const warnedOutline = 3.0;

  static const nameMinWidth = 116.0;
  static const nameHalo = 3.0;

  /// Over the letters of a name, its line is empty.
  static const nameBlank = 2.0;

  /// The chip's center is at least this far under the name's, and the marks'
  /// this far under the chip's.
  static const nameToChip = 17.0;
  static const chipToMarks = 28.0;

  /// A second name line moves the chip and the marks down by this: the name
  /// stays centered on its anchor, so half a line.
  static const nameLineHalf = 7.0;

  /// Anchors this many units apart are side by side, not one under another.
  static const sideBySide = 40.0;
  static const chipHeight = 18.0;
  static const chipGap = 4.0;

  /// A start tag: its padding, its line of text (which grows with it), and
  /// where texts and bars begin, after an icon. The food's line is little
  /// higher than its bar: its icon goes a little into the padding.
  static const tagRadius = 10.0;
  static const tagPadding = EdgeInsets.fromLTRB(8, 4, 8, 5);
  static const tagLine = 16.0;
  static const tagIcon = 12.0;
  static const tagText = 16.0;
  static const tagFoodPerStep = 14.0;
  static const tagFoodLine = 7.0;
  static const tagFoodGap = 1.0;

  /// What moves a start tag, each as the pt it would rather step aside: to
  /// cover 1 pt² of a label or a sign, to stand on 1 pt² of the room round a
  /// chip, and to have 1 pt of its length over the coast.
  static const tagCovers = 10.0;
  static const tagCrowds = 1.0;
  static const tagHangs = 2.0;

  static const maxMarkRadius = 13.0;
  static const markZoomed = 1.25;
  static const markGap = 9.0;

  /// The size of three marks in one land.
  static const crowdedMarks = 0.8;
  static const markHalo = 3.0;
  static const ringGap = 3.5;
  static const ringWidth = 2.0;
  static const markToSize = 13.0;

  static const foodPerStep = 16.0;
  static const foodHeight = 5.0;
  static const foodPlate = 16.0;
  static const foodIcon = 11.0;
  static const foodGap = 5.0;
  static const foodDrop = 10.0;

  static const route = 2.5;
  static const routeOfSelected = 3.0;
  static const routeCasing = 6.0;
  static const routeDash = (3.0, 5.0);
  static const port = 3.5;
  static const routeDisc = 8.0;
  static const routePointer = 16.0;
  static const flood = 14.0;

  static const migrant = 4.5;
  static const migrantHalo = 2.0;

  static const badge = 13.0;
  static const badgeIcon = 16.0;

  /// A bonus: the ring of the time left (its radius), and the diamond in it, a
  /// rounded square on its corner.
  static const pickupRing = 17.0;
  static const pickupRingWidth = 2.0;
  static const pickupDiamond = 20.0;
  static const pickupSign = 5.0;
  static const pickupSettledSign = 4.5;

  /// How far the soft ring spreads when one appears or is collected.
  static const pickupSpread = 28.0;

  /// Its touch area, over its land's own.
  static const pickupTouch = AppSize.touchTarget;

  /// «+5 EP», and how far it rises.
  static const pickupTagPadding = (8.0, 2.0);
  static const pickupTagRise = 24.0;
  static const pickupTipGap = 5.0;
}

abstract final class MapMotion {
  /// One trip of the migrating shapes along a route.
  static const trip = Duration(milliseconds: 1600);

  /// A refused tap shakes the land.
  static const shake = Duration(milliseconds: 350);
  static const shakeBy = 6.0;

  /// The tag of a collected bonus; still, with reduce motion, for longer.
  static const pickup = Duration(milliseconds: 900);
  static const pickupStill = Duration(milliseconds: 1200);

  /// Burning Hail falls over the whole map; with reduce motion, badges on
  /// every land say it instead.
  static const hail = Duration(milliseconds: 1200);
  static const hailBadges = Duration(seconds: 4);
}

/// A land's texture over its fill: `GameColors.texture` at this opacity, as
/// quiet as in the approved mockups, so names read over the densest hatching.
const double mapTexture = 0.65;

/// A bonus in the last quarter of its time: smaller and fainter (§4.8).
const double pickupLateSize = 0.85;
const double pickupLateOpacity = 0.55;

/// Opacity of what a card or placement leaves in the background (§4.6).
const double mapDimmed = 0.4;
