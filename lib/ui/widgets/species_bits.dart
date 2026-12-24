// Small species pieces (06 §8): the species mark, the trend arrow,
// FedBandLine and CauseList.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';

/// A species' shape: the player's circle, Drifters' up triangle, Stalkers'
/// down triangle (UX-02).
final class SpeciesMark extends StatelessWidget {
  const SpeciesMark({super.key, required this.species, this.size = 18});

  final SpeciesId species;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<GameColors>()!;
    final rival = species == SpeciesId.player ? null : context.services.content.rivalById[RivalId(species.value)];
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MarkPainter(
            rival == null ? colors.player : (rival.predator ? colors.rivalStalkers : colors.rivalDrifters),
            shape: rival == null ? 0 : (rival.predator ? -1 : 1),
          ),
        ),
      ),
    );
  }
}

final class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color, {required this.shape});

  final Color color;

  /// 0 circle, 1 triangle up, −1 triangle down.
  final int shape;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final paint = Paint()..color = color;
    if (shape == 0) {
      canvas.drawCircle(c, r * 0.85, paint);
      return;
    }
    final d = shape.toDouble();
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - d * r)
        ..lineTo(c.dx + r, c.dy + d * r * 0.75)
        ..lineTo(c.dx - r, c.dy + d * r * 0.75)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color || old.shape != shape;
}

enum Trend {
  up,
  down,
  flat;

  /// The direction from one tick to the next (a display reading of the
  /// snapshot's sizes, not a rule); under 0.1% it is steady.
  factory Trend.between(double before, double now) {
    if (before <= 0) return flat;
    final change = (now - before) / before;
    return change > 0.001 ? up : (change < -0.001 ? down : flat);
  }
}

/// A small triangle up or down; nothing when steady, keeping its place so
/// the numbers beside it don't move.
final class TrendArrow extends StatelessWidget {
  const TrendArrow({super.key, required this.trend});

  final Trend trend;

  static const size = 12.0;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: switch (trend) {
          Trend.up => const CustomPaint(painter: _MarkPainter(AppColors.accent, shape: 1)),
          Trend.down => const CustomPaint(painter: _MarkPainter(AppColors.danger, shape: -1)),
          Trend.flat => null,
        },
      );
}

/// FedBandLine (06 §8's FedBandChip, 08 §6.5): a ring and the band's name; thriving accent, at capacity
/// neutral, starving danger.
final class FedBandLine extends StatelessWidget {
  const FedBandLine({super.key, required this.band});

  final FedBand band;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final color = switch (band) {
      FedBand.thriving => AppColors.accent,
      FedBand.atCapacity => AppColors.textSecondary,
      FedBand.starving => AppColors.danger,
    };
    final share = switch (band) {
      FedBand.thriving => 1.0,
      FedBand.atCapacity => 0.75,
      FedBand.starving => 0.25,
    };
    return Semantics(
      label: band == FedBand.atCapacity ? l10n.a11yFedAtCapacity : f.fedBand(band),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(dimension: 16, child: CustomPaint(painter: _RingPainter(share, color))),
          const SizedBox(width: AppSpace.s - 2),
          Flexible(child: Text(f.fedBand(band), style: AppType.label.copyWith(color: color))),
        ],
      ),
    );
  }
}

final class _RingPainter extends CustomPainter {
  _RingPainter(this.share, this.color);

  final double share;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(1.5),
      -math.pi / 2,
      2 * math.pi * share,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.share != share || old.color != color;
}

/// CauseList (06 §8): signed rows that add up to the change; gains in accent,
/// losses in danger.
final class CauseList extends StatelessWidget {
  const CauseList({super.key, required this.causes});

  final List<Cause> causes;

  @override
  Widget build(BuildContext context) {
    final names = Names(context);
    final f = names.formats;
    final l10n = context.l10n;
    final rows = [...causes]..sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));
    return Column(
      children: [
        for (final c in rows)
          if (c.amount != 0)
            Semantics(
              label: l10n.a11yCause(names.cause(c), c.amount > 0 ? 'plus' : 'minus', f.population(c.amount.abs())),
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(child: Text(names.cause(c), style: AppType.body)),
                    Text(
                      '${c.amount > 0 ? '+' : '−'}${f.population(c.amount.abs())}',
                      style: AppType.numberSmall.copyWith(color: c.amount > 0 ? AppColors.accent : AppColors.danger),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
