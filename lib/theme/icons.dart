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
