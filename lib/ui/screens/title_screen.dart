// Title (05 §5.1): wordmark, tagline, New era, Best eras, Settings. The
// Continue card and save states come with save-and-resume.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../sim/sim.dart';

import '../context_ext.dart';
import '../routes.dart';
import '../../theme/tokens.dart';
import '../widgets/buttons.dart';

final class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _Drift(still: context.reduceMotion)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.screenMargin),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  GestureDetector(
                    onLongPress: kDebugMode ? () => _debugPreview(context) : null,
                    child: const Wordmark(),
                  ),
                  const SizedBox(height: AppSpace.m),
                  Text(
                    l10n.titleTagline,
                    textAlign: TextAlign.center,
                    style: AppType.body.copyWith(color: AppColors.textSecondary),
                  ),
                  const Spacer(flex: 4),
                  PrimaryButton(label: l10n.titleNewRun, onPressed: () => Routes.newRun(context)),
                  const SizedBox(height: AppSpace.s),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppTextButton(label: l10n.titleLeaderboard, onPressed: () => Routes.leaderboard(context)),
                      const SizedBox(width: AppSpace.l),
                      AppTextButton(label: l10n.titleSettings, onPressed: () => Routes.settings(context)),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug builds only: a sample run 15 epochs in that took the society path,
/// to look at a lived-in game without playing up to it.
void _debugPreview(BuildContext context) {
  final s = context.readServices;
  final c = s.controller..newRun(const OriginId('water'), seed: 7);
  c.submit(const PlaceLife(RegionId('brimming_basin')));
  // Cold resistance first, so the Long Winter doesn't end the sample.
  const path = ['frost_lattice', 'ice_mantle', 'spark_nodes', 'kin_bonds', 'signal_glow', 'echo_loops', 'thought_web'];
  final ticks = 15 * s.content.balance.ticksPerEpoch;
  for (var t = 0; t < ticks; t += 10) {
    for (final g in path) {
      if (c.snapshot.value!.genes.firstWhere((v) => v.id == GeneId(g)).affordable) {
        c.submit(BuyGene(GeneId(g)));
        break; // one at a time
      }
    }
    c.advance(10);
  }
  Routes.game(context);
}

/// «Evolution Inc.» with the dot in accent teal (06 §1).
final class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        label: 'Evolution Inc.',
        child: ExcludeSemantics(
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Evolution Inc'),
                TextSpan(text: '.', style: TextStyle(color: AppColors.accent)),
              ],
            ),
            textAlign: TextAlign.center,
            style: AppType.display.copyWith(color: AppColors.textPrimary),
          ),
        ),
      );
}

/// A slow drift of abstract regions behind the title; still with reduce
/// motion.
final class _Drift extends StatefulWidget {
  const _Drift({required this.still});

  final bool still;

  @override
  State<_Drift> createState() => _DriftState();
}

final class _DriftState extends State<_Drift> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AppMotion.titleDrift);

  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void didUpdateWidget(_Drift old) {
    super.didUpdateWidget(old);
    if (widget.still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<GameColors>()!;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(painter: _DriftPainter(_c.value, colors)),
        ),
      ),
    );
  }
}

final class _DriftPainter extends CustomPainter {
  _DriftPainter(this.t, this.colors);

  final double t;
  final GameColors colors;

  /// Behind the title the regions are faint, so text stays readable.
  static const _faint = 0.35;

  // Region-like shapes: (x, y) share of the screen, temperature, phase.
  // None sits behind the wordmark and tagline (y 0.34–0.50) or the buttons
  // (below 0.82).
  static const _shapes = [
    (0.12, 0.10, -2, 0.0),
    (0.70, 0.16, -1, 0.3),
    (0.38, 0.26, 0, 0.6),
    (0.90, 0.58, 1, 0.1),
    (0.08, 0.60, 0, 0.8),
    (0.50, 0.70, 2, 0.45),
    (0.16, 0.77, 1, 0.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const w = AppSize.regionWidth, h = AppSize.regionHeight;
    for (final (x, y, temp, phase) in _shapes) {
      final a = 2 * math.pi * (t + phase);
      final center = Offset(x * size.width + AppSpace.m * math.cos(a), y * size.height + AppSpace.m * math.sin(a));
      final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: w, height: h), const Radius.circular(AppRadius.region));
      canvas.drawRRect(rect, Paint()..color = colors.regionFill(temp).withValues(alpha: _faint));
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colors.regionStroke(temp).withValues(alpha: _faint),
      );
    }
  }

  @override
  bool shouldRepaint(_DriftPainter old) => old.t != t;
}
