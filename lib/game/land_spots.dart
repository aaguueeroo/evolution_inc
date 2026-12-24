// Where a land's name, chips and populations go on the screen (08 §4.3): only
// the anchors move with the map; texts and marks keep their size.

import 'dart:math' as math;
import 'dart:ui';

import '../app/map_geometry.dart';
import '../theme/map_tokens.dart';
import 'map_camera.dart';

/// Whether lands show their numbers: Terrain, sizes and food.
bool showsDetail(double zoom) => zoom >= MapCameraSize.detailZoom;

/// Centers, in pt, of what stands on one land.
final class LandSpots {
  factory LandSpots(LandGeometry land, MapCamera camera, {int nameLines = 1, double textScale = 1}) {
    final name = camera.toScreen(land.label), chipAnchor = camera.toScreen(land.chip), marksAnchor = camera.toScreen(land.marks);
    final push = (nameLines - 1) * MapSize.nameLineHalf * textScale;
    final chip = Offset(chipAnchor.dx, math.max(chipAnchor.dy, name.dy + MapSize.nameToChip * textScale) + push);
    final beside = (land.marks.dx - land.chip.dx).abs() >= MapSize.sideBySide;
    // Beside its chip, a row of marks still stands under the name.
    final underName = name.dy + nameLines * MapSize.nameLineHalf * textScale + MapSize.maxMarkRadius + MapSize.ringGap;
    final underChip = chip.dy + MapSize.chipToMarks + (textScale - 1) * MapSize.chipHeight / 2;
    // «Start here» may be wide enough to reach a chip at its side, so it stays under it.
    final start = camera.toScreen(land.food - const Offset(0, MapSize.startChipLift));
    final clearOfChip = chip.dy + (MapSize.chipHeight + MapSize.startChipHeight) / 2 * textScale + MapSize.chipGap;
    return LandSpots._(
      name: name,
      chip: chip,
      marks: Offset(marksAnchor.dx, math.max(marksAnchor.dy, beside ? underName : underChip)),
      food: camera.toScreen(land.food),
      start: Offset(start.dx, math.max(start.dy, clearOfChip)),
      badge: camera.toScreen(land.badge),
    );
  }

  const LandSpots._({
    required this.name,
    required this.chip,
    required this.marks,
    required this.food,
    required this.start,
    required this.badge,
  });

  final Offset name, chip, marks, food, start, badge;
}

/// The lines a land's name takes, and their size.
typedef NameFit = ({int lines, Size size});

/// The radius of a population of [units] at [zoom].
double markRadius(double units, double zoom) =>
    math.min(MapSize.maxMarkRadius, 4 + 3.7 * math.log(1 + units) / math.ln10) * zoom.clamp(1.0, MapSize.markZoomed);

/// Three species in one land draw smaller, so the row leaves room for the
/// badge and the bonus. [presences] says how much of each is there (0..1): the
/// size changes little by little as the third comes or goes.
double crowdScale(List<double> presences) {
  final crowd = (presences.fold(0.0, (sum, p) => sum + p) - 2).clamp(0.0, 1.0);
  return 1 - (1 - MapSize.crowdedMarks) * crowd;
}

/// The horizontal centers of a row of marks around [center], each taking
/// twice its half of [halves].
List<double> markCenters(double center, List<double> halves, {double gap = MapSize.markGap}) {
  final total = halves.fold(0.0, (sum, h) => sum + 2 * h) + gap * (halves.length - 1);
  var left = center - total / 2;
  final centers = <double>[];
  for (final h in halves) {
    centers.add(left + h);
    left += 2 * h + gap;
  }
  return centers;
}

/// The room [count] populations take around [center] at [zoom], however large
/// they are: with the player's ring and, zoomed in, their sizes under them.
Rect marksRoom(Offset center, int count, double zoom, {double textScale = 1}) {
  const ring = MapSize.ringGap + MapSize.ringWidth;
  final scale = crowdScale(List.filled(count, 1)), radius = markRadius(double.maxFinite, zoom) * scale;
  final width = math.max(1, count) * 2 * radius + math.max(0, count - 1) * MapSize.markGap;
  final under = showsDetail(zoom) ? MapSize.markToSize + MapSize.chipHeight * textScale / 2 : ring;
  return Rect.fromLTRB(center.dx - width / 2 - ring, center.dy - radius - ring, center.dx + width / 2 + ring, center.dy + radius + under);
}

/// The sideways offset of a refused land, [seconds] into its shake.
double shakeOffset(double seconds) {
  final length = MapMotion.shake.inMilliseconds / 1000;
  if (seconds < 0 || seconds >= length) return 0;
  return MapMotion.shakeBy * math.sin(seconds * 40) * (1 - seconds / length);
}
