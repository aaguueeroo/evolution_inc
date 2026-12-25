// What the map shows beyond the snapshot (architecture §13.4): the selected
// region, any regions the screens want lit, and the camera (08 §3). The map
// sets the selection, the zoom and the layout, and reports the bonuses tapped;
// screens read them, set the highlight and the cover, and ask the camera to
// move. The map never submits commands.

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show EdgeInsets, Offset, Rect, Size;

import '../sim/sim.dart';

enum MapHighlightKind {
  /// Nothing lit.
  none,

  /// Start placement: these regions bright, each with its start tag; the rest
  /// dim.
  startRegions,

  /// Regions to point at (a warning card, a fit preview): these bright and
  /// outlined, the rest dim.
  regions,
}

@immutable
final class MapHighlight {
  const MapHighlight(this.kind, [this.regions = const {}, this.outlined = true]) : best = null;

  const MapHighlight.starts(this.regions, {this.best}) : kind = MapHighlightKind.startRegions, outlined = true;

  static const none = MapHighlight(MapHighlightKind.none);

  final MapHighlightKind kind;
  final Set<RegionId> regions;

  /// Whether [regions] also get the warning outline; an offer's lands are only
  /// left bright (08 §4.6).
  final bool outlined;

  /// Start placement: the one of [regions] advised for a first era.
  final RegionId? best;

  @override
  bool operator ==(Object other) =>
      other is MapHighlight &&
      other.kind == kind &&
      other.outlined == outlined &&
      other.best == best &&
      setEquals(other.regions, regions);

  @override
  int get hashCode => Object.hash(kind, outlined, best, Object.hashAllUnordered(regions));
}

/// What a screen asks of the camera (08 §3). The map carries it out with
/// `motionMedium`, or at once with reduce motion.
sealed class MapCameraRequest {
  const MapCameraRequest();
}

/// Back to zoom 1, the whole world centered in the free area.
final class ShowWholeWorld extends MapCameraRequest {
  const ShowWholeWorld();
}

/// The map view button at zoom 1: zoom to 2 on the selected region, or on the
/// player's largest population.
final class ZoomIn extends MapCameraRequest {
  const ZoomIn();
}

/// Bring [regions] fully into the free area (a card that points at them, a
/// coach mark, a log line): pan first; zoom out as far as [minZoom] only if
/// they don't fit at the current zoom. With [restore], the camera returns to
/// where it was when the next [ReleaseFrame] arrives, unless the player moved
/// the map meanwhile.
final class FrameRegions extends MapCameraRequest {
  const FrameRegions(this.regions, {this.minZoom = 1, this.restore = false});

  final Set<RegionId> regions;
  final double minZoom;
  final bool restore;
}

/// Ends a [FrameRegions] with `restore`.
final class ReleaseFrame extends MapCameraRequest {
  const ReleaseFrame();
}

/// Back to zoom 1 at once, forgetting any frame or panel ([MapController.reset]).
final class ResetCamera extends MapCameraRequest {
  const ResetCamera();
}

final class MapController {
  final ValueNotifier<RegionId?> selected = ValueNotifier(null);
  final ValueNotifier<MapHighlight> highlight = ValueNotifier(MapHighlight.none);

  /// Bumped each time a region is tapped, even the selected one again (so a
  /// screen can react to a repeated tap, like a shake on a dim region), or the
  /// sea (nothing is selected then).
  final ValueNotifier<int> taps = ValueNotifier(0);

  /// The bonus the player tapped, by its id: whoever runs the game collects it
  /// (`CollectPickup`). With a counter, so each tap is told.
  final ValueNotifier<(int, int)?> pickup = ValueNotifier(null);

  /// Whether a touch at a point of the screen is on a bonus. Installed by the
  /// map, for what passes over it to let those touches through (`MapFirst`).
  bool Function(Offset point)? pickupAt;

  /// A region to shake (a tap the screen refuses), with a counter so the same
  /// region can shake again.
  final ValueNotifier<(RegionId, int)?> shake = ValueNotifier(null);

  /// Where the map draws each region right now, in the map's own box (and
  /// that box's size): the bounds of each land at the current camera. Screens
  /// place things beside a region without knowing the map.
  final ValueNotifier<(Size, Map<RegionId, Rect>)?> layout = ValueNotifier(null);

  /// Where on the screen the second tap of a double tap may still come. What
  /// the first tap opened or moved there leaves that touch to the map
  /// (`MapFirst`). Null when none can. Set by the map.
  Offset? secondTapAt;

  /// The part of the map's box that the screen's chrome covers on each side
  /// (the strip, an open side panel, the safe-area insets). The map is drawn
  /// edge to edge; the camera frames the world, and keeps the selected region,
  /// inside what is left: the free map area of 08 §2. Set by the screen.
  final ValueNotifier<EdgeInsets> cover = ValueNotifier(EdgeInsets.zero);

  /// The camera's zoom (1 = whole world, up to 3). Set by the map.
  final ValueNotifier<double> zoom = ValueNotifier(1);

  /// The latest camera request with a counter, so the same request can be
  /// made twice in a row.
  final ValueNotifier<(MapCameraRequest, int)?> camera = ValueNotifier(null);

  /// Bumped each time the player drags or zooms the map with their own hands.
  final ValueNotifier<int> playerMoves = ValueNotifier(0);

  /// Where the map draws a region's name, its populations and its bonus (if it
  /// has one) right now, in the map's own box. Installed by the map; what it answers changes with
  /// [layout].
  ({Rect name, Rect life, Rect bonus})? Function(RegionId region)? standsOn;

  void moveCamera(MapCameraRequest request) => camera.value = (request, (camera.value?.$2 ?? 0) + 1);

  void shakeRegion(RegionId region) => shake.value = (region, (shake.value?.$2 ?? 0) + 1);

  void tap(RegionId region) {
    selected.value = region;
    taps.value++;
  }

  /// A tap on the sea: nothing is selected, and the region panel closes.
  void tapSea() {
    selected.value = null;
    taps.value++;
  }

  /// A tap on a bonus: it selects nothing and closes nothing.
  void tapPickup(int id) => pickup.value = (id, (pickup.value?.$2 ?? 0) + 1);

  /// The era ended: the whole world, with nothing picked or lit.
  void showEnded() {
    selected.value = null;
    highlight.value = MapHighlight.none;
    moveCamera(const ShowWholeWorld());
  }

  void reset() {
    selected.value = null;
    highlight.value = MapHighlight.none;
    shake.value = null;
    pickup.value = null;
    cover.value = EdgeInsets.zero;
    moveCamera(const ResetCamera());
    zoom.value = 1;
  }
}
