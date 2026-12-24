// Where the coach mark about a land goes (08 §6.13): beside the population it
// speaks of, off it and off the land's name, over as little of the land as
// there is room for.

import 'dart:math' as math;

import 'package:flutter/widgets.dart' show AxisDirection, Rect;

import '../../theme/tokens.dart';
import 'coach_mark.dart';

/// The best place there is, or null when none points at [life] without
/// covering it or [name]. At the right is best, then at the left, then above:
/// the first that shows its text and covers nothing, else the one that covers
/// least.
CoachMarkPlace? coachMarkByLand({
  required Rect land,
  required Rect name,
  required Rect life,

  /// What else to keep off: the other populations, and the land's bonus.
  required List<Rect> others,

  /// From where to where it may stand, across the screen: the first choices
  /// first.
  required Iterable<(double, double)> ranges,

  /// The height there is between two points across the screen.
  required Rect Function(double from, double to) column,

  /// The card's, the best first.
  required Iterable<double> widths,

  /// The height a card so wide needs for its text to be read, and to show all
  /// of it.
  required ({double least, double whole}) Function(double width) heights,

  /// Its text is so large that scrolling it is better than covering the land.
  required bool mayScroll,
}) {
  const depth = CoachMarkPointer.depth, gap = AppSpace.s;
  const corner = AppRadius.card + CoachMarkPointer.breadth / 2;
  final keepOff = life.inflate(gap), target = life.center;
  CoachMarkPlace? best;
  var bestCost = (0, 0, 0.0);

  // What it costs, the worst first: how much else it covers, a text that
  // has to be scrolled and shouldn't, and how much of the land it covers.
  void consider(CoachMarkPlace place, ({double least, double whole}) heights) {
    if (place.room.height < heights.least) return;
    final card = place.card(heights.whole);
    if (card.overlaps(name) || card.overlaps(keepOff)) return;
    final over = card.overlaps(land) ? card.intersect(land) : Rect.zero;
    final scrolls = heights.whole > place.room.height;
    final cost = (others.where(card.overlaps).length, scrolls && !mayScroll ? 1 : 0, over.width * over.height);
    final less = switch ((cost, bestCost)) {
      ((final now, _, _), (final was, _, _)) when now != was => now < was,
      ((_, final now, _), (_, final was, _)) when now != was => now < was,
      ((_, _, final now), (_, _, final was)) => now < was,
    };
    if (best != null && !less) return;
    best = place;
    bestCost = cost;
  }

  void beside(double from, double width, ({double least, double whole}) heights, AxisDirection pointer) {
    final to = from + width + depth;
    if (pointer == AxisDirection.left ? target.dx > from : target.dx < to) return; // on the other side
    var area = column(from, to);
    // Partly under the name: from there down.
    if (from < name.right && to > name.left) area = Rect.fromLTRB(from, math.max(area.top, name.bottom + 1), to, area.bottom);
    if (target.dy < area.top + corner || target.dy > area.bottom - corner) return;
    consider(CoachMarkPlace(area, pointer: pointer, target: target), heights);
  }

  // [over] is where along the card the target is.
  void above(double from, double to, double width, double over, ({double least, double whole}) heights) {
    final left = (target.dx - over).clamp(from, to - width), room = column(left, left + width);
    if (target.dx < left + corner || target.dx > left + width - corner) return;
    // Off the land, or as far over it as the whole text takes.
    final lowest = [room.bottom, name.top - 1, keepOff.top - 1].reduce(math.min);
    final bottom = math.min(lowest, math.max(land.top, room.top + heights.whole + depth));
    consider(CoachMarkPlace(Rect.fromLTRB(left, room.top, left + width, bottom), pointer: AxisDirection.down, target: target), heights);
  }

  for (final width in widths) {
    final need = width + depth, tall = heights(width);
    for (final (from, to) in ranges) {
      if (to - from < need) continue;
      // Off the land, or as little over it as the screen allows; then up to
      // each side of anything else that may be in the way.
      final clear = [for (final o in others) ...[o.right + 1, o.left - 1 - need]];
      final start = math.min(math.max(land.right, keepOff.right), to - need);
      for (final at in [start, ...clear]) {
        if (at >= from && at + need <= to) beside(at, width, tall, AxisDirection.left);
      }
      final end = math.max(math.min(land.left, keepOff.left), from + need);
      for (final at in [end - need, ...clear]) {
        if (at >= from && at + need <= to) beside(at, width, tall, AxisDirection.right);
      }
      // In the middle, or to a side of what it would cover there.
      for (final over in [width / 2, corner, width - corner]) {
        above(from, to, width, over, tall);
      }
    }
  }
  // As narrow as the room beside the name, when that is less.
  for (final (from, to) in ranges) {
    final start = math.max(keepOff.right, name.right + 1), end = math.min(keepOff.left, name.left - 1);
    final right = math.min(to - start - depth, widths.first), left = math.min(end - from - depth, widths.first);
    if (right >= AppSize.coachMarkMinWidth) beside(start, right, heights(right), AxisDirection.left);
    if (left >= AppSize.coachMarkMinWidth) beside(end - depth - left, left, heights(left), AxisDirection.right);
  }
  return best;
}
