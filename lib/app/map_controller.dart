// What the map shows beyond the snapshot (architecture §13.4): the selected
// region and any regions the screens want lit. The map sets the selection;
// screens read it and set the highlight. The map never submits commands.

import 'dart:ui' show Rect, Size;

import 'package:flutter/foundation.dart';

import '../sim/sim.dart';

enum MapHighlightKind {
  /// Nothing lit.
  none,

  /// Start placement: these regions bright with «Start here», the rest dim.
  startRegions,

  /// Regions to point at (a warning card, a fit preview): these outlined.
  regions,
}

@immutable
final class MapHighlight {
  const MapHighlight(this.kind, [this.regions = const {}]);

  static const none = MapHighlight(MapHighlightKind.none);

  final MapHighlightKind kind;
  final Set<RegionId> regions;

  @override
  bool operator ==(Object other) =>
      other is MapHighlight && other.kind == kind && setEquals(other.regions, regions);

  @override
  int get hashCode => Object.hash(kind, Object.hashAllUnordered(regions));
}

final class MapController {
  final ValueNotifier<RegionId?> selected = ValueNotifier(null);
  final ValueNotifier<MapHighlight> highlight = ValueNotifier(MapHighlight.none);

  /// Bumped each time a region is tapped, even the selected one again (so a
  /// screen can react to a repeated tap, like a shake on a dim region).
  final ValueNotifier<int> taps = ValueNotifier(0);

  /// A region to shake (a tap the screen refuses), with a counter so the same
  /// region can shake again.
  final ValueNotifier<(RegionId, int)?> shake = ValueNotifier(null);

  /// Where the map draws each region, in the map's own box (and that box's
  /// size): screens place things beside a region without knowing the map.
  final ValueNotifier<(Size, Map<RegionId, Rect>)?> layout = ValueNotifier(null);

  void shakeRegion(RegionId region) => shake.value = (region, (shake.value?.$2 ?? 0) + 1);

  void tap(RegionId region) {
    selected.value = region;
    taps.value++;
  }

  void reset() {
    selected.value = null;
    highlight.value = MapHighlight.none;
    shake.value = null;
  }
}
