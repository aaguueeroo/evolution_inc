// The marks of the notebook (08 §6.15, §8): an achievement in its hexagon, and
// an origin, rival or event, met or still to come. What is there is filled;
// what is missing is an outline.

import 'package:flutter/material.dart';

import '../../app/achievements/achievement_defs.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import 'dashes.dart';
import 'species_bits.dart';

/// An achievement's hexagon. Decoration: whoever shows it says its name.
final class AchievementMark extends StatelessWidget {
  const AchievementMark(this.def, {super.key, required this.earned, required this.size});

  /// Null: a hidden one, a dashed frame with «?».
  final AchievementDef? def;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: _HexagonPainter(
            icon: switch (def) {
              final def? => achievementIcon(def.id),
              null => null,
            },
            earned: earned,
            hidden: def == null,
            hard: def?.tier == AchievementTier.hard,
          ),
        ),
      );
}

/// On the 48 grid of `docs/design/ux/notebook/icons/`.
final class _HexagonPainter extends CustomPainter {
  const _HexagonPainter({required this.icon, required this.earned, required this.hidden, required this.hard});

  final GameIcon? icon;
  final bool earned;
  final bool hidden;
  final bool hard;

  static const _grid = 48.0;
  static final _frame = Path()
    ..moveTo(20.54, 6)
    ..quadraticBezierTo(24, 4, 27.46, 6)
    ..lineTo(37.86, 12)
    ..quadraticBezierTo(41.32, 14, 41.32, 18)
    ..lineTo(41.32, 30)
    ..quadraticBezierTo(41.32, 34, 37.86, 36)
    ..lineTo(27.46, 42)
    ..quadraticBezierTo(24, 44, 20.54, 42)
    ..lineTo(10.14, 36)
    ..quadraticBezierTo(6.68, 34, 6.68, 30)
    ..lineTo(6.68, 18)
    ..quadraticBezierTo(6.68, 14, 10.14, 12)
    ..close();
  static final _dashedFrame = dashed(_frame, on: 4, off: 4);
  static const _rays = [
    (Offset(24, 2.4), Offset(24, 1)),
    (Offset(42.71, 13.2), Offset(43.92, 12.5)),
    (Offset(42.71, 34.8), Offset(43.92, 35.5)),
    (Offset(24, 45.6), Offset(24, 47)),
    (Offset(5.29, 34.8), Offset(4.08, 35.5)),
    (Offset(5.29, 13.2), Offset(4.08, 12.5)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final color = earned ? AppColors.accent : AppColors.outline;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas
      ..save()
      ..scale(size.width / _grid)
      ..drawPath(_frame, Paint()..color = earned ? AppColors.accent : AppColors.canvas)
      ..drawPath(hidden ? _dashedFrame : _frame, stroke..strokeWidth = earned ? 2 : 1.5);
    if (hard) {
      for (final (from, to) in _rays) {
        canvas.drawLine(from, to, stroke..strokeWidth = 2);
      }
    }
    if (hidden) _paintUnknown(canvas, const Offset(_grid / 2, _grid / 2), 19);
    if (icon case final icon?) {
      paintGameIcon(canvas, icon, const Rect.fromLTWH(12, 12, 24, 24), earned ? AppColors.onAccent : AppColors.textSecondary);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HexagonPainter old) =>
      old.icon != icon || old.earned != earned || old.hidden != hidden || old.hard != hard;
}

void _paintUnknown(Canvas canvas, Offset center, double size) {
  final text = TextPainter(
    text: TextSpan(text: '?', style: AppType.headline.copyWith(fontSize: size, height: 1, color: AppColors.textSecondary)),
    textDirection: TextDirection.ltr,
  )..layout();
  text
    ..paint(canvas, center - text.size.center(Offset.zero))
    ..dispose();
}

/// An origin, rival or event in the notebook. Decoration, like the other.
final class SpecimenMark extends StatelessWidget {
  /// An origin always shows its glyph: origin pick names all of them.
  const SpecimenMark.origin(OriginId this._origin, {super.key, required this.met, required this.size})
      : _rival = null,
        _event = null,
        _triangle = false;

  /// Null: one that hasn't come yet.
  const SpecimenMark.rival(this._rival, {super.key, required this.size})
      : met = _rival != null,
        _origin = null,
        _event = null,
        _triangle = true;

  /// Null: one that hasn't struck yet.
  const SpecimenMark.event(this._event, {super.key, required this.size})
      : met = _event != null,
        _origin = null,
        _rival = null,
        _triangle = false;

  final OriginId? _origin;
  final RivalId? _rival;
  final EventId? _event;
  final bool _triangle;
  final bool met;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (_rival case final rival?) {
      return SizedBox.square(
        dimension: size,
        child: Center(child: SpeciesMark(species: SpeciesId(rival.value), size: size * _triangleShare)),
      );
    }
    final id = _origin?.value ?? _event?.value;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _SpecimenPainter(
          icon: id == null ? null : iconForId(id),
          triangle: _triangle,
          fill: switch ((met, _origin)) {
            (true, _?) => AppColors.accent,
            (true, null) => AppColors.surfaceRaised,
            _ => AppColors.canvas,
          },
          ring: switch ((met, _origin)) {
            (true, _?) => AppColors.accent,
            (true, null) => AppColors.textSecondary,
            _ => AppColors.outline,
          },
          ink: switch ((met, _origin)) {
            (true, _?) => AppColors.onAccent,
            (true, null) => AppColors.textPrimary,
            _ => AppColors.textSecondary,
          },
        ),
      ),
    );
  }
}

/// Of the mark's square.
const _discShare = 0.82;
const _triangleShare = 0.86;

final class _SpecimenPainter extends CustomPainter {
  const _SpecimenPainter({
    required this.icon,
    required this.triangle,
    required this.fill,
    required this.ring,
    required this.ink,
  });

  /// Null: «?» in a dashed line.
  final GameIcon? icon;
  final bool triangle;
  final Color fill;
  final Color ring;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final Path shape;
    if (triangle) {
      final r = size.width * _triangleShare / 2;
      shape = Path()
        ..addPolygon([Offset(c.dx, c.dy - r), Offset(c.dx + r, c.dy + r * 0.75), Offset(c.dx - r, c.dy + r * 0.75)], true);
    } else {
      shape = Path()..addOval(Rect.fromCircle(center: c, radius: size.width * _discShare / 2));
    }
    canvas
      ..drawPath(shape, Paint()..color = fill)
      ..drawPath(
        icon == null ? dashed(shape, on: 4, off: 4) : shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = ring,
      );
    if (icon case final icon?) {
      paintGameIcon(canvas, icon, Rect.fromCenter(center: c, width: size.width / 2, height: size.width / 2), ink);
    } else {
      _paintUnknown(canvas, triangle ? c.translate(0, size.width * 0.08) : c, size.width * 0.38);
    }
  }

  @override
  bool shouldRepaint(_SpecimenPainter old) =>
      old.icon != icon || old.triangle != triangle || old.fill != fill || old.ring != ring || old.ink != ink;
}

/// The dot of something new, on the top right corner of [child].
final class NewDot extends StatelessWidget {
  const NewDot({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  static const _size = 10.0;
  static const _ring = 2.5;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          if (show)
            Positioned(
              top: -_ring,
              right: -_ring,
              child: Container(
                width: _size + 2 * _ring,
                height: _size + 2 * _ring,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.canvas, width: _ring),
                ),
              ),
            ),
        ],
      );
}

/// ✓ for what is noted, an empty ring for what isn't.
final class NotedTick extends StatelessWidget {
  const NotedTick({super.key, required this.noted, this.size = 14});

  final bool noted;
  final double size;

  @override
  Widget build(BuildContext context) => noted
      ? GameIconView(GameIcon.check, color: AppColors.accent, size: size)
      : Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.textSecondary, width: 1.5),
            ),
          ),
        );
}
