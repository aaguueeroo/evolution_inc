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
    return LandSpots._(
      name: name,
      chip: chip,
      marks: Offset(marksAnchor.dx, math.max(marksAnchor.dy, beside ? underName : underChip)),
      food: camera.toScreen(land.food),
      badge: camera.toScreen(land.badge),
    );
  }

  const LandSpots._({
    required this.name,
    required this.chip,
    required this.marks,
    required this.food,
    required this.badge,
  });

  final Offset name, chip, marks, food, badge;

  /// The place of a start tag of size [tag]: where the first circle will be,
  /// under the land's [name] if it clears the chips there, or under its
  /// [chips]. With large text that can reach the next land's labels or the
  /// edge of the world: then it steps aside, the least it can, so that it is
  /// [within] the world and covers none of [labels]. It never leaves the
  /// circle's place: a tag far from its land would tell nothing.
  Rect startTag(
    Size tag, {
    required Rect name,
    required Rect chips,
    required Iterable<Rect> labels,
    required Rect within,
  }) {
    const gap = MapSize.chipGap;
    final center = marks.dx - tag.width / 2;
    Rect place(double left, Rect under) => Offset(left, math.max(marks.dy - tag.height / 2, under.bottom + gap)) & tag;
    // Less than the whole gap: sums of doubles are not exact.
    final nearChips = chips.inflate(gap * 0.9);
    bool fits(Rect at) =>
        at.bottom <= within.bottom &&
        at.left >= within.left &&
        at.right <= within.right &&
        !at.overlaps(nearChips) &&
        !labels.any(at.overlaps);

    final lefts = [
      center,
      for (final label in labels) ...[label.left - gap - tag.width, label.right + gap],
    ].where((left) => (left - center).abs() <= tag.width / 2).toList()
      ..sort((a, b) => (a - center).abs().compareTo((b - center).abs()));
    final places = [
      for (final left in lefts) ...[place(left, name), place(left, chips)],
    ];
    return places.firstWhere(fits, orElse: () => place(center, chips));
  }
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
