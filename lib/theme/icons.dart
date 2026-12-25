// The game's icon set (06 §7): one family, 24 pt grid, 2 pt rounded strokes,
// drawn for this game. Shared by the Flame map and the widgets, so it lives
// outside both.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum GameIcon {
  // Origins
  originAir,
  originFire,
  originEarth,
  originWater,
  // Traits
  heatResistance,
  coldResistance,
  mobility,
  efficiency,
  strength,
  intelligence,
  cooperation,
  communication,
  // Dials
  temperature,
  terrain,
  food,
  // Fed bands
  starving,
  // Events
  longWinter,
  warmPulse,
  landBridge,
  greatFlood,
  drought,
  mineralBloom,
  eruption,
  blight,
  uplift,
  burningHail,
  // Interface
  genes,
  log,
  pause,
  play,
  close,
  back,
  chevron,
  lock,
  check,
  why,
  spiral,
  timer,
  stage,
  society,
  leaderboard,
  notebook,
  settings,
  world,
  menu,
  zoomIn,
  wholeWorld,
  warning,
  bookmark,
  // Achievements
  achComplexLife,
  achAfterTheWinter,
  achGrownTogether,
  achFirstSociety,
  achWholeEra,
  achLighterAgain,
  achFirstCivilization,
  achCarriedByWind,
  achEmbersInTheSnow,
  achSetInStone,
  achTwoSeasons,
  achFourBeginnings,
  achEveryRegion,
  achWhiteNight,
  achStillHere,
  achBackFromLittle,
  achQuietCorner,
  achFarVoices,
  achFewAndEnough,
  achBeforeTheHeat,
  achFullNotebook,
  achStubbornLife,
  achInSpiteOfItAll,
  achTwiceOver,
}

/// The icon for a content id: origins, traits and events.
GameIcon? iconForId(String id) => const {
      'air': GameIcon.originAir,
      'fire': GameIcon.originFire,
      'earth': GameIcon.originEarth,
      'water': GameIcon.originWater,
      'heat_resistance': GameIcon.heatResistance,
      'cold_resistance': GameIcon.coldResistance,
      'mobility': GameIcon.mobility,
      'efficiency': GameIcon.efficiency,
      'strength': GameIcon.strength,
      'intelligence': GameIcon.intelligence,
      'cooperation': GameIcon.cooperation,
      'communication': GameIcon.communication,
      'long_winter': GameIcon.longWinter,
      'warm_pulse': GameIcon.warmPulse,
      'land_bridge': GameIcon.landBridge,
      'great_flood': GameIcon.greatFlood,
      'drought': GameIcon.drought,
      'mineral_bloom': GameIcon.mineralBloom,
      'eruption': GameIcon.eruption,
      'blight': GameIcon.blight,
      'uplift': GameIcon.uplift,
      'burning_hail': GameIcon.burningHail,
    }[id];

/// The mark of an achievement. Apart from [iconForId]: an achievement's id can
/// equal another content id.
GameIcon? achievementIcon(String id) => const {
      'complex_life': GameIcon.achComplexLife,
      'after_the_winter': GameIcon.achAfterTheWinter,
      'grown_together': GameIcon.achGrownTogether,
      'first_society': GameIcon.achFirstSociety,
      'whole_era': GameIcon.achWholeEra,
      'lighter_again': GameIcon.achLighterAgain,
      'first_civilization': GameIcon.achFirstCivilization,
      'carried_by_wind': GameIcon.achCarriedByWind,
      'embers_in_the_snow': GameIcon.achEmbersInTheSnow,
      'set_in_stone': GameIcon.achSetInStone,
      'two_seasons': GameIcon.achTwoSeasons,
      'four_beginnings': GameIcon.achFourBeginnings,
      'every_region': GameIcon.achEveryRegion,
      'white_night': GameIcon.achWhiteNight,
      'still_here': GameIcon.achStillHere,
      'back_from_little': GameIcon.achBackFromLittle,
      'quiet_corner': GameIcon.achQuietCorner,
      'far_voices': GameIcon.achFarVoices,
      'few_and_enough': GameIcon.achFewAndEnough,
      'before_the_heat': GameIcon.achBeforeTheHeat,
      'full_notebook': GameIcon.achFullNotebook,
      'stubborn_life': GameIcon.achStubbornLife,
      'in_spite_of_it_all': GameIcon.achInSpiteOfItAll,
      'twice_over': GameIcon.achTwiceOver,
    }[id];

/// Draws [icon] into [rect] (any size; drawn on a 24-unit grid).
void paintGameIcon(Canvas canvas, GameIcon icon, Rect rect, Color color) {
  canvas.save();
  canvas.translate(rect.left, rect.top);
  final scale = rect.shortestSide / 24;
  canvas.scale(scale);
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final fill = Paint()..color = color;
  _draw(canvas, icon, stroke, fill);
  canvas.restore();
}

void _draw(Canvas c, GameIcon icon, Paint s, Paint f) {
  Path p() => Path();
  void line(double x1, double y1, double x2, double y2) => c.drawLine(Offset(x1, y1), Offset(x2, y2), s);
  void circle(double x, double y, double r, [Paint? paint]) => c.drawCircle(Offset(x, y), r, paint ?? s);
  void poly(List<double> xy, {bool close = false, Paint? paint}) {
    final path = p()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    if (close) path.close();
    c.drawPath(path, paint ?? s);
  }

  void snow(double cx, double cy, double r) {
    for (var k = 0; k < 3; k++) {
      final a = k * math.pi / 3;
      line(cx - r * math.cos(a), cy - r * math.sin(a), cx + r * math.cos(a), cy + r * math.sin(a));
    }
  }

  void shield() => poly([16, 13, 22, 15, 22, 19, 19, 22, 16, 19.5, 13, 22, 10, 19, 10, 15], close: true);
  void wave(double y, {double amp = 2}) {
    final path = p()..moveTo(3, y);
    for (var x = 3.0; x < 21; x += 6) {
      path.quadraticBezierTo(x + 1.5, y - amp, x + 3, y);
      path.quadraticBezierTo(x + 4.5, y + amp, x + 6, y);
    }
    c.drawPath(path, s);
  }

  switch (icon) {
    case GameIcon.originAir:
      for (final (y, w) in [(8.0, 14.0), (12.0, 18.0), (16.0, 12.0)]) {
        final path = p()
          ..moveTo(3, y)
          ..lineTo(3 + w - 3, y)
          ..arcToPoint(Offset(3 + w - 3, y - 3), radius: const Radius.circular(1.5), clockwise: false);
        c.drawPath(path, s);
      }
    case GameIcon.originFire:
      c.drawPath(
        p()
          ..moveTo(12, 3)
          ..cubicTo(16, 8, 19, 11, 19, 15)
          ..arcToPoint(const Offset(5, 15), radius: const Radius.circular(7))
          ..cubicTo(5, 12, 7, 10, 9, 8)
          ..cubicTo(9, 11, 10, 12, 11.5, 12.5)
          ..cubicTo(11, 9, 11, 6, 12, 3),
        s,
      );
    case GameIcon.originEarth:
      poly([12, 3, 20, 7.5, 20, 16.5, 12, 21, 4, 16.5, 4, 7.5], close: true);
      line(12, 12, 12, 21);
      line(4, 7.5, 12, 12);
      line(20, 7.5, 12, 12);
    case GameIcon.originWater:
      c.drawPath(
        p()
          ..moveTo(12, 3)
          ..cubicTo(15, 8, 19, 11, 19, 15)
          ..arcToPoint(const Offset(5, 15), radius: const Radius.circular(7))
          ..cubicTo(5, 11, 9, 8, 12, 3),
        s,
      );
    case GameIcon.heatResistance:
      circle(9, 9, 3.5);
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        line(9 + 5.5 * math.cos(a), 9 + 5.5 * math.sin(a), 9 + 7 * math.cos(a), 9 + 7 * math.sin(a));
      }
      shield();
    case GameIcon.coldResistance:
      snow(9, 9, 6.5);
      shield();
    case GameIcon.mobility:
      for (final x in [4.0, 10.0, 16.0]) {
        poly([x, 6, x + 5, 12, x, 18]);
      }
    case GameIcon.efficiency:
      c.drawPath(
        p()
          ..moveTo(12, 3)
          ..cubicTo(15, 8, 19, 11, 19, 15)
          ..arcToPoint(const Offset(5, 15), radius: const Radius.circular(7))
          ..cubicTo(5, 11, 9, 8, 12, 3),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(5.2, 15)
          ..lineTo(18.8, 15)
          ..arcToPoint(const Offset(5.2, 15), radius: const Radius.circular(6.8))
          ..close(),
        f,
      );
    case GameIcon.strength:
      for (final (x, y, w) in [(4.0, 16.0, 16.0), (6.0, 10.0, 12.0), (8.5, 4.5, 7.0)]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, 5), const Radius.circular(2)), s);
      }
    case GameIcon.intelligence:
      line(6, 17, 12, 6);
      line(12, 6, 18, 17);
      line(6, 17, 18, 17);
      for (final (x, y) in [(6.0, 17.0), (12.0, 6.0), (18.0, 17.0)]) {
        circle(x, y, 2.5, f);
      }
    case GameIcon.cooperation:
      circle(9, 12, 6);
      circle(15, 12, 6);
    case GameIcon.communication:
      circle(5, 12, 1.5, f);
      for (final r in [5.0, 9.0, 13.0]) {
        c.drawArc(Rect.fromCircle(center: const Offset(5, 12), radius: r), -math.pi / 4, math.pi / 2, false, s);
      }
    case GameIcon.temperature:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(9.5, 3, 5, 12), const Radius.circular(2.5)), s);
      circle(12, 17.5, 3.5);
      line(12, 9, 12, 16);
    case GameIcon.terrain:
      poly([2, 19, 9, 7, 13, 13, 16, 9, 22, 19], close: true);
    case GameIcon.food:
      for (final x in [7.0, 12.0, 17.0]) {
        c.drawOval(Rect.fromCenter(center: Offset(x, 10), width: 4, height: 7), s);
        line(x, 13.5, x, 20);
      }
    case GameIcon.starving:
      circle(12, 12, 8, Paint.from(s)..color = s.color.withValues(alpha: s.color.a * 0.4));
      c.drawArc(Rect.fromCircle(center: const Offset(12, 12), radius: 8), -math.pi / 2, math.pi / 2, false, s);
    case GameIcon.longWinter:
      snow(12, 12, 8);
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3;
        final (x, y) = (12 + 5.5 * math.cos(a), 12 + 5.5 * math.sin(a));
        line(x, y, x + 2 * math.cos(a + 0.9), y + 2 * math.sin(a + 0.9));
      }
    case GameIcon.warmPulse:
      circle(12, 12, 4);
      circle(12, 12, 8);
    case GameIcon.landBridge:
      c.drawArc(const Rect.fromLTWH(4, 8, 16, 16), math.pi, math.pi, false, s);
      line(2, 16, 4, 16);
      line(20, 16, 22, 16);
      line(2, 20, 22, 20);
    case GameIcon.greatFlood:
      wave(8);
      wave(13);
      wave(18);
    case GameIcon.drought:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 4, 18, 16), const Radius.circular(3)), s);
      poly([9, 4, 11, 10, 8, 14, 10, 20]);
      poly([11, 10, 16, 12, 21, 11]);
    case GameIcon.mineralBloom:
      poly([12, 3, 14, 10, 21, 12, 14, 14, 12, 21, 10, 14, 3, 12, 10, 10], close: true);
    case GameIcon.eruption:
      poly([3, 21, 9, 11, 15, 11, 21, 21]);
      line(12, 8, 12, 4);
      line(8.5, 8, 6.5, 5);
      line(15.5, 8, 17.5, 5);
    case GameIcon.blight:
      circle(12, 12, 8.5);
      for (final (x, y) in [(9.0, 9.0), (14.5, 10.0), (11.0, 14.5), (15.5, 15.0), (8.0, 13.5)]) {
        circle(x, y, 1.2, f);
      }
    case GameIcon.uplift:
      poly([3, 21, 9, 12, 13, 16, 16, 13, 21, 21]);
      line(12, 10, 12, 3);
      poly([9, 6, 12, 3, 15, 6]);
    case GameIcon.burningHail:
      for (final x in [6.0, 12.0, 18.0]) {
        line(x + 2, 3, x - 2, 15);
        circle(x - 2.5, 19, 2, f);
      }
    case GameIcon.genes:
      final a = p()..moveTo(7, 3);
      final b = p()..moveTo(17, 3);
      for (var y = 3.0; y < 21; y += 9) {
        a.cubicTo(7, y + 3, 17, y + 6, 17, y + 9);
        b.cubicTo(17, y + 3, 7, y + 6, 7, y + 9);
      }
      c.drawPath(a, s);
      c.drawPath(b, s);
      line(9, 7.5, 15, 7.5);
      line(9, 16.5, 15, 16.5);
    case GameIcon.log:
      for (final y in [6.0, 12.0, 18.0]) {
        circle(5, y, 1.3, f);
        line(9, y, 20, y);
      }
    case GameIcon.pause:
      line(9, 6, 9, 18);
      line(15, 6, 15, 18);
    case GameIcon.play:
      poly([8, 5, 19, 12, 8, 19], close: true, paint: f);
    case GameIcon.close:
      line(6, 6, 18, 18);
      line(18, 6, 6, 18);
    case GameIcon.back:
      poly([15, 5, 8, 12, 15, 19]);
    case GameIcon.chevron:
      poly([9, 5, 16, 12, 9, 19]);
    case GameIcon.lock:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(5, 11, 14, 10), const Radius.circular(2)), s);
      c.drawArc(const Rect.fromLTWH(8, 4, 8, 12), math.pi, math.pi, false, s);
    case GameIcon.check:
      poly([5, 12.5, 10, 17.5, 19, 7]);
    case GameIcon.why:
      circle(12, 12, 9);
      c.drawPath(
        p()
          ..moveTo(9.5, 9.5)
          ..arcToPoint(const Offset(14.5, 9.5), radius: const Radius.circular(2.5))
          ..cubicTo(14.5, 11.5, 12, 11.5, 12, 14),
        s,
      );
      circle(12, 17, 1, f);
    case GameIcon.spiral:
      final path = p()..moveTo(12, 12);
      for (var t = 0.0; t < 4 * math.pi; t += 0.2) {
        final r = 0.7 * t;
        path.lineTo(12 + r * math.cos(t), 12 + r * math.sin(t));
      }
      c.drawPath(path, s);
    case GameIcon.timer:
      circle(12, 13, 8);
      line(12, 13, 12, 8.5);
      line(10, 3, 14, 3);
    case GameIcon.stage:
      poly([3, 20, 9, 20, 9, 14, 15, 14, 15, 8, 21, 8]);
    case GameIcon.society:
      circle(12, 6.5, 3);
      circle(6.5, 16.5, 3);
      circle(17.5, 16.5, 3);
      line(10.5, 9, 8, 14);
      line(13.5, 9, 16, 14);
      line(9.5, 16.5, 14.5, 16.5);
    case GameIcon.leaderboard:
      poly([3, 21, 3, 13, 9, 13, 9, 21]);
      poly([9, 21, 9, 7, 15, 7, 15, 21]);
      poly([15, 21, 15, 16, 21, 16, 21, 21]);
    case GameIcon.notebook:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, 3, 16, 18), const Radius.circular(2.5)), s);
      line(8.5, 3, 8.5, 21);
      poly([14.25, 8.4, 17.4, 10.2, 17.4, 13.8, 14.25, 15.6, 11.1, 13.8, 11.1, 10.2], close: true);
    case GameIcon.settings:
      for (final (y, x) in [(6.0, 15.0), (12.0, 8.0), (18.0, 13.0)]) {
        line(3, y, 21, y);
        circle(x, y, 2.2, f);
      }
    case GameIcon.world:
      circle(12, 12, 9);
      for (final y in [9.0, 15.0]) {
        c.drawPath(
          p()
            ..moveTo(3.8, y)
            ..cubicTo(8, y - 3, 11, y + 3, 14, y)
            ..cubicTo(16.5, y - 2, 18.5, y - 1, 20.2, y),
          s,
        );
      }
    case GameIcon.menu:
      for (final y in [6.0, 12.0, 18.0]) {
        line(3, y, 21, y);
      }
    case GameIcon.zoomIn:
      circle(10, 10, 6.5);
      line(15, 15, 21, 21);
      line(7.2, 10, 12.8, 10);
      line(10, 7.2, 10, 12.8);
    case GameIcon.wholeWorld:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 5, 18, 14), const Radius.circular(3)), s);
      circle(12, 12, 2.5, f);
    case GameIcon.bookmark:
      poly([7, 3.5, 17, 3.5, 17, 20.5, 12, 16, 7, 20.5], close: true, paint: f);
    case GameIcon.warning:
      c.drawPath(
        Path()
          ..moveTo(12, 3.5)
          ..lineTo(21.5, 20.5)
          ..lineTo(2.5, 20.5)
          ..close(),
        s,
      );
      line(12, 10, 12, 14.5);
      circle(12, 17.4, 1, f);
    case GameIcon.achComplexLife:
      circle(7.8, 7.8, 4);
      circle(16.4, 7.8, 3.2, f);
      circle(7.8, 16.4, 4);
      circle(16.4, 16.4, 4);
    case GameIcon.achAfterTheWinter:
      line(12, 2.2, 12, 11.4);
      line(15.98, 4.5, 8.02, 9.1);
      line(15.98, 9.1, 8.02, 4.5);
      c.drawPath(
        p()
          ..moveTo(7, 20)
          ..arcToPoint(const Offset(17, 20), radius: const Radius.circular(5)),
        s,
      );
      line(3, 20, 21, 20);
    case GameIcon.achGrownTogether:
      circle(5.5, 6, 3);
      circle(18.5, 6, 3);
      c.drawPath(
        p()
          ..moveTo(5.5, 9)
          ..cubicTo(5.5, 13, 12, 12, 12, 16),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(18.5, 9)
          ..cubicTo(18.5, 13, 12, 12, 12, 16),
        s,
      );
      circle(12, 18.5, 3.4, f);
    case GameIcon.achFirstSociety:
      circle(12, 12, 9);
      circle(12, 7.8, 2.1, f);
      circle(8.2, 14.2, 2.1, f);
      circle(15.8, 14.2, 2.1, f);
    case GameIcon.achWholeEra:
      circle(4.6, 14, 2.4);
      line(7, 14, 17, 14);
      circle(19.2, 14, 3, f);
      line(4.6, 6, 4.6, 8);
      line(9.4, 6, 9.4, 8);
      line(14.2, 6, 14.2, 8);
      line(19.2, 6, 19.2, 8);
    case GameIcon.achLighterAgain:
      circle(12, 6.5, 3.6, f);
      line(4, 13.5, 20, 13.5);
      poly([8.5, 17, 12, 20.5, 15.5, 17]);
    case GameIcon.achFirstCivilization:
      line(12, 4.6, 4, 19);
      line(12, 4.6, 20, 19);
      line(4, 19, 20, 19);
      line(8, 11.8, 16, 11.8);
      line(8, 11.8, 12, 19);
      line(16, 11.8, 12, 19);
      circle(12, 4.6, 2.1, f);
      circle(8, 11.8, 2.1, f);
      circle(16, 11.8, 2.1, f);
      circle(4, 19, 2.1, f);
      circle(12, 19, 2.1, f);
      circle(20, 19, 2.1, f);
    case GameIcon.achCarriedByWind:
      c.drawPath(
        p()
          ..moveTo(3, 9.5)
          ..lineTo(11, 9.5)
          ..arcToPoint(const Offset(8, 6.5), radius: const Radius.circular(3), largeArc: true, clockwise: false),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(3, 14)
          ..lineTo(14.5, 14)
          ..arcToPoint(const Offset(11.5, 17), radius: const Radius.circular(3), largeArc: true),
        s,
      );
      circle(17.5, 6, 1.7, f);
      circle(20.3, 10.4, 1.7, f);
      circle(5, 18.6, 1.7, f);
    case GameIcon.achEmbersInTheSnow:
      c.drawPath(
        p()
          ..moveTo(12, 8)
          ..cubicTo(14.5, 11, 17, 13, 17, 16)
          ..arcToPoint(const Offset(7, 16), radius: const Radius.circular(5))
          ..cubicTo(7, 14, 8.3, 12.7, 9.6, 11.4)
          ..cubicTo(9.8, 13, 10.4, 13.6, 11.3, 14)
          ..cubicTo(11.1, 12, 11.3, 9.8, 12, 8),
        s,
      );
      line(5, 3.3, 5, 8.7);
      line(7.34, 4.65, 2.66, 7.35);
      line(7.34, 7.35, 2.66, 4.65);
      line(19, 3.3, 19, 8.7);
      line(21.34, 4.65, 16.66, 7.35);
      line(21.34, 7.35, 16.66, 4.65);
    case GameIcon.achSetInStone:
      poly([8, 4, 16, 4, 21.5, 20, 2.5, 20], close: true);
      circle(12, 14.2, 3.2, f);
    case GameIcon.achTwoSeasons:
      line(7.2, 2.8, 7.2, 12);
      line(11.18, 5.1, 3.22, 9.7);
      line(11.18, 9.7, 3.22, 5.1);
      circle(16.8, 16.6, 3.8);
      c.drawPath(
        p()
          ..moveTo(16.04, 4.41)
          ..arcToPoint(const Offset(20.59, 11.7), radius: const Radius.circular(8.6)),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(7.96, 19.59)
          ..arcToPoint(const Offset(3.41, 12.3), radius: const Radius.circular(8.6)),
        s,
      );
    case GameIcon.achFourBeginnings:
      circle(19.6, 12, 2.5);
      circle(12, 19.6, 2.5);
      circle(4.4, 12, 2.5);
      circle(12, 4.4, 2.5);
      line(12, 7, 12, 17);
      line(7, 12, 17, 12);
    case GameIcon.achEveryRegion:
      circle(12, 12, 2.4, f);
      circle(12, 4.6, 2.4, f);
      circle(18.41, 8.3, 2.4, f);
      circle(18.41, 15.7, 2.4, f);
      circle(12, 19.4, 2.4, f);
      circle(5.59, 15.7, 2.4, f);
      circle(5.59, 8.3, 2.4, f);
    case GameIcon.achWhiteNight:
      c.drawPath(
        p()
          ..moveTo(14.6, 3.3)
          ..arcToPoint(const Offset(20.7, 14.6), radius: const Radius.circular(9), largeArc: true, clockwise: false)
          ..arcToPoint(const Offset(14.6, 3.3), radius: const Radius.circular(7.6)),
        s,
      );
      line(18.6, 3.7, 18.6, 9.5);
      line(21.11, 5.15, 16.09, 8.05);
      line(21.11, 8.05, 16.09, 5.15);
    case GameIcon.achStillHere:
      circle(6, 18, 3.8, f);
      poly([11.3, 7.8, 9.5, 4.4, 13, 4.4]);
      poly([18, 4.4, 21.5, 4.4, 19.7, 7.8]);
      poly([13.7, 12.2, 15.5, 15.6, 17.3, 12.2]);
    case GameIcon.achBackFromLittle:
      circle(4.4, 16.8, 2.6);
      circle(9.9, 18.9, 1.5, f);
      circle(17.3, 14, 5.5);
    case GameIcon.achQuietCorner:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 3, 18, 18), const Radius.circular(4)), s);
      circle(8.4, 15.6, 2.5, f);
      circle(14.2, 16.2, 1.8, f);
    case GameIcon.achFarVoices:
      circle(3.6, 12, 2.2, f);
      circle(20.4, 12, 2.2, f);
      c.drawPath(
        p()
          ..moveTo(7.35, 7.84)
          ..arcToPoint(const Offset(7.35, 16.16), radius: const Radius.circular(5.6)),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(16.65, 16.16)
          ..arcToPoint(const Offset(16.65, 7.84), radius: const Radius.circular(5.6)),
        s,
      );
      line(12, 5, 12, 7);
      line(12, 11, 12, 13);
      line(12, 17, 12, 19);
    case GameIcon.achFewAndEnough:
      c.drawPath(
        p()
          ..moveTo(7, 3)
          ..cubicTo(7, 10, 17, 14, 17, 21),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(17, 3)
          ..cubicTo(17, 10, 7, 14, 7, 21),
        s,
      );
      line(8.4, 6.6, 15.6, 6.6);
      line(8.4, 17.4, 15.6, 17.4);
    case GameIcon.achBeforeTheHeat:
      circle(12, 6.4, 3.8, f);
      line(2.5, 13, 21.5, 13);
      c.drawPath(
        p()
          ..moveTo(6.15, 21.15)
          ..arcToPoint(const Offset(17.85, 21.15), radius: const Radius.circular(6)),
        s,
      );
      c.drawPath(
        p()
          ..moveTo(10.42, 22.22)
          ..arcToPoint(const Offset(13.58, 22.22), radius: const Radius.circular(1.6)),
        s,
      );
    case GameIcon.achFullNotebook:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, 3, 16, 18), const Radius.circular(2.5)), s);
      line(8.5, 3, 8.5, 21);
      circle(14.2, 7.5, 1.6, f);
      circle(14.2, 12, 1.6, f);
      circle(14.2, 16.5, 1.6, f);
    case GameIcon.achStubbornLife:
      circle(12, 18.4, 2.8, f);
      c.drawPath(
        p()
          ..moveTo(4.06, 18.63)
          ..arcToPoint(const Offset(19.94, 18.63), radius: const Radius.circular(8)),
        s,
      );
      line(6.8, 3, 5.8, 7);
      line(12, 3, 12, 7.6);
      line(17.2, 3, 18.2, 7);
    case GameIcon.achInSpiteOfItAll:
      line(12, 21, 12, 4);
      poly([8, 8, 12, 4, 16, 8]);
      line(3, 12.4, 8, 12.4);
      line(16, 12.4, 21, 12.4);
      line(3, 17.6, 8, 17.6);
      line(16, 17.6, 21, 17.6);
    case GameIcon.achTwiceOver:
      poly([2.5, 20, 8, 11, 12, 16.4, 16.4, 9.6, 21.5, 20]);
      circle(8, 6.2, 2.3, f);
      circle(16.4, 4.8, 2.3, f);
  }
}

/// A [GameIcon] as a widget. Decorative unless [semanticLabel] is given.
final class GameIconView extends StatelessWidget {
  const GameIconView(this.icon, {super.key, required this.color, this.size = 24, this.semanticLabel});

  final GameIcon icon;
  final Color color;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final painted = SizedBox.square(dimension: size, child: CustomPaint(painter: _IconPainter(icon, color)));
    return semanticLabel == null
        ? ExcludeSemantics(child: painted)
        : Semantics(label: semanticLabel, image: true, child: ExcludeSemantics(child: painted));
  }
}

final class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color);

  final GameIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintGameIcon(canvas, icon, Offset.zero & size, color);

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color;
}
