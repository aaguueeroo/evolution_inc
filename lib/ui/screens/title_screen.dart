// Title (05 §5.1): wordmark, tagline, the saved era with Continue, New era,
// Best eras, Settings.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/run_store.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_card.dart';

final class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

final class _TitleScreenState extends State<TitleScreen> {
  final _stack = GlobalKey();
  final _text = GlobalKey();
  final _actions = GlobalKey();

  /// Where the wordmark, tagline and buttons are, so the drift keeps out
  /// of them whatever the screen and the save card.
  final _avoid = ValueNotifier<List<Rect>>(const []);

  void _measure() {
    if (!mounted) return;
    final stack = _stack.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null || !stack.hasSize) return;
    final rects = [
      for (final key in [_text, _actions])
        if (key.currentContext?.findRenderObject() case final RenderBox box when box.hasSize)
          MatrixUtils.transformRect(box.getTransformTo(stack), Offset.zero & box.size),
    ];
    if (!listEquals(rects, _avoid.value)) _avoid.value = rects;
  }

  @override
  void dispose() {
    _avoid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Again whenever the screen turns or resizes.
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return Scaffold(
      body: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
          return false;
        },
        child: Stack(
          key: _stack,
          children: [
            Positioned.fill(
              child: _Drift(still: context.reduceMotion, avoid: _avoid),
            ),
            _Column(
                  children: [
                    const Spacer(flex: 3),
                    Column(
                      key: _text,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(onLongPress: kDebugMode ? () => _debugPreview(context) : null, child: const Wordmark()),
                        const SizedBox(height: AppSpace.m),
                        Text(
                          l10n.titleTagline,
                          textAlign: TextAlign.center,
                          style: AppType.body.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const Spacer(flex: 4),
                    SizeChangedLayoutNotifier(
                      child: Column(
                        key: _actions,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<SavedRun?>(
                            valueListenable: context.services.runs.saved,
                            builder: (context, saved, _) => Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (saved is ReadySave) ...[
                                  SaveCard(save: saved),
                                  const SizedBox(height: AppSpace.m),
                                  PrimaryButton(label: l10n.titleContinue, onPressed: () => _continue(context)),
                                  const SizedBox(height: AppSpace.s),
                                  SecondaryButton(label: l10n.titleNewRun, onPressed: () => _newEra(context, saved)),
                                ] else ...[
                                  if (saved is UnreadableSave || saved is IncompatibleSave)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: AppSpace.m),
                                      child: Text(
                                        saved is UnreadableSave ? l10n.titleSaveError : l10n.titleSaveIncompatible,
                                        textAlign: TextAlign.center,
                                        style: AppType.body.copyWith(color: AppColors.warning),
                                      ),
                                    ),
                                  PrimaryButton(label: l10n.titleNewRun, onPressed: () => _newEra(context, saved)),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppTextButton(label: l10n.titleLeaderboard, onPressed: () => Routes.leaderboard(context)),
                              const SizedBox(width: AppSpace.l),
                              AppTextButton(label: l10n.titleSettings, onPressed: () => Routes.settings(context)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s),
                  ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The phone's column, centered, that scrolls when the screen is too low for
/// it (until the Title gets its landscape layout, 08 §6.1).
final class _Column extends StatelessWidget {
  const _Column({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight, maxWidth: AppSize.maxContentWidth),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.screenMargin),
                    child: Column(children: children),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Continue: the saved run, paused (UX-14).
void _continue(BuildContext context) {
  context.readServices.runs.resumeSaved();
  Routes.game(context);
}

/// New era: a saved run ends and is scored first, after asking
/// (`dialog.replaceSave`); an unreadable or incompatible save makes way.
Future<void> _newEra(BuildContext context, SavedRun? saved) async {
  final runs = context.readServices.runs;
  if (saved is ReadySave && !await confirmReplaceSave(context)) return;
  if (saved != null && saved is! NoSave) await runs.replaceSaved();
  if (context.mounted) await Routes.newRun(context);
}

Future<bool> confirmReplaceSave(BuildContext context) async {
  final l10n = context.l10n;
  final yes = await showConfirmCard(
    context,
    title: l10n.dialogReplaceSaveTitle,
    body: l10n.dialogReplaceSaveBody,
    keep: l10n.dialogReplaceSaveCancel,
    confirm: l10n.dialogReplaceSaveConfirm,
  );
  return yes ?? false;
}

/// The saved era (05 §5.1): its origin's glyph and «Saved era · Fire ·
/// Epoch 12 of 24 · Complex life», read as one element.
final class SaveCard extends StatelessWidget {
  const SaveCard({super.key, required this.save});

  final ReadySave save;

  @override
  Widget build(BuildContext context) {
    final names = Names(context);
    final s = save.snapshot;
    final text = context.l10n.titleSaveCard(
      names.origin(save.origin),
      '${(s.epoch + 1).clamp(1, s.epochsPerEra)}',
      '${s.epochsPerEra}',
      names.formats.stage(s.stage),
    );
    return Semantics(
      label: text.replaceAll(' · ', ', '),
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.m),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
        child: Row(
          children: [
            if (iconForId(save.origin.value) case final icon?) ...[
              GameIconView(icon, color: AppColors.accent, size: 32),
              const SizedBox(width: AppSpace.m),
            ],
            Expanded(
              child: Text(text, style: AppType.body.copyWith(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Debug builds only: a sample run 15 epochs in that took the society path,
/// to look at a lived-in game without playing up to it.
void _debugPreview(BuildContext context) {
  final s = context.readServices;
  final c = s.controller..newRun(const OriginId('water'), Difficulty.gentle, seed: 7);
  s.achievements.stop(); // A sample run earns nothing.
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
            TextSpan(
              text: '.',
              style: TextStyle(color: AppColors.accent),
            ),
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
  const _Drift({required this.still, required this.avoid});

  final bool still;
  final ValueListenable<List<Rect>> avoid;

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
          animation: Listenable.merge([_c, widget.avoid]),
          builder: (context, _) => CustomPaint(painter: _DriftPainter(_c.value, colors, widget.avoid.value)),
        ),
      ),
    );
  }
}

final class _DriftPainter extends CustomPainter {
  _DriftPainter(this.t, this.colors, this.avoid);

  final double t;
  final GameColors colors;

  /// The text and buttons: a shape whose whole path would touch one is left
  /// out, so it never moves behind them.
  final List<Rect> avoid;

  /// Behind the title the regions are faint, so text stays readable.
  static const _faint = 0.35;

  // Region-like shapes: (x, y) share of the screen, temperature, phase.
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
      final path = Rect.fromCenter(center: Offset(x * size.width, y * size.height), width: w, height: h).inflate(AppSpace.m + AppSpace.s);
      if (avoid.any(path.overlaps)) continue;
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
  bool shouldRepaint(_DriftPainter old) => old.t != t || !listEquals(old.avoid, avoid);
}
