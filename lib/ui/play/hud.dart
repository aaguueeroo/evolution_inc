// HUD (05 §5.4): era bar, epoch, stage chip, population with trend, EP; from
// Society a second row with the society meter. At most five live numbers.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

enum Trend { up, down, flat }

/// The population's direction over the last tick (a display reading of the
/// snapshot's sizes, not a rule).
Trend populationTrend(Snapshot s) {
  var now = 0.0, before = 0.0;
  for (final r in s.regions) {
    for (final p in r.populations) {
      if (p.species != SpeciesId.player) continue;
      now += p.size;
      before += p.sizeLastTick;
    }
  }
  if (before <= 0) return Trend.flat;
  final change = (now - before) / before;
  return change > 0.001 ? Trend.up : (change < -0.001 ? Trend.down : Trend.flat);
}

final class Hud extends StatelessWidget {
  const Hud({
    super.key,
    required this.snapshot,
    required this.paused,
    required this.onStage,
    required this.onSpecies,
    required this.onSociety,
    this.stageKey,
    this.societyKey,
  });

  final Snapshot snapshot;
  final bool paused;
  final VoidCallback onStage;
  final VoidCallback onSpecies;
  final VoidCallback onSociety;

  /// Where the tutorial's coach marks point (05 §7).
  final GlobalKey? stageKey;
  final GlobalKey? societyKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final s = snapshot;
    final epoch = (s.epoch + 1).clamp(1, s.epochsPerEra);
    final trend = populationTrend(s);
    final society = s.society;
    final rate = s.epIncome.perTick / context.services.content.balance.tickSeconds;
    final trendText = switch (trend) {
      Trend.up => l10n.a11yTrendUp,
      Trend.down => l10n.a11yTrendDown,
      Trend.flat => l10n.a11yTrendFlat,
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: Container(
        color: AppColors.surface,
        height: society == null ? AppSize.hudHeight : AppSize.hudHeightSociety,
        child: Column(
          children: [
            EraBar(snapshot: s),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                child: Row(
                  children: [
                    // While paused the chip takes the epoch's place (05 §5.4);
                    // the era bar still shows the time, and readers still
                    // hear the epoch.
                    Semantics(
                      sortKey: const OrdinalSortKey(1),
                      label: paused
                          ? '${l10n.hudPaused}, ${l10n.a11yHudEpoch('$epoch', '${s.epochsPerEra}')}'
                          : l10n.a11yHudEpoch('$epoch', '${s.epochsPerEra}'),
                      excludeSemantics: true,
                      child: paused ? _PausedChip(text: l10n.hudPaused) : _Number(text: '$epoch', small: '/${s.epochsPerEra}'),
                    ),
                    const SizedBox(width: AppSpace.s),
                    // The stage chip ellipsizes and the numbers scale down
                    // before anything overflows (375 pt at 130% text).
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          sortKey: const OrdinalSortKey(2),
                          button: true,
                          child: KeyedSubtree(key: stageKey, child: StageChip(text: f.stage(s.stage), onTap: onStage)),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s),
                    Flexible(
                      flex: 3,
                      child: Semantics(
                        sortKey: const OrdinalSortKey(4),
                        button: true,
                        label: l10n.a11yHudPopulation(f.population(s.playerTotal), trendText),
                        excludeSemantics: true,
                        child: _Tappable(
                          onTap: onSpecies,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _Number(text: f.population(s.playerTotal)),
                                const SizedBox(width: 2),
                                _TrendArrow(trend: trend),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s),
                    Flexible(
                      flex: 3,
                      child: Semantics(
                        sortKey: const OrdinalSortKey(3),
                        button: true,
                        label: l10n.a11yHudEp(f.whole(s.ep), f.oneDecimal(rate)),
                        excludeSemantics: true,
                        child: _Tappable(
                          onTap: onSpecies,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _Number(text: f.whole(s.ep), small: l10n.hudEp('').trim()),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (society != null)
              Semantics(
                sortKey: const OrdinalSortKey(5),
                button: true,
                label: l10n.a11yHudSociety(
                  society.cohesion >= society.cohesionNeeded ? l10n.a11yCohesionOk : l10n.a11yCohesionLow,
                  f.percent(society.knowledge / society.knowledgeMax),
                ),
                excludeSemantics: true,
                // The meter's row keeps its 16 pt; it is tappable across the
                // whole HUD width.
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSociety,
                  child: SizedBox(
                    height: AppSize.hudHeightSociety - AppSize.hudHeight,
                    width: double.infinity,
                    child: KeyedSubtree(key: societyKey, child: SocietyMeter(view: society)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// EraBar (06 §8): elapsed epochs in accent across the HUD's top, with ticks
/// for warned climate events.
final class EraBar extends StatelessWidget {
  const EraBar({super.key, required this.snapshot});

  final Snapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    final done = s.tick / (s.ticksPerEpoch * s.epochsPerEra);
    final ticks = [
      for (final e in s.events)
        if (e.phase == EventPhase.warned && e.target.region == null && e.target.route == null) e.startEpoch / s.epochsPerEra,
    ];
    return Semantics(
      label: context.l10n.a11yEraBar('${s.epoch}', '${s.epochsPerEra}'),
      excludeSemantics: true,
      child: SizedBox(height: 2, width: double.infinity, child: CustomPaint(painter: _EraPainter(done.clamp(0, 1), ticks))),
    );
  }
}

final class _EraPainter extends CustomPainter {
  _EraPainter(this.done, this.ticks);

  final double done;
  final List<double> ticks;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.outline);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * done, size.height), Paint()..color = AppColors.accent);
    for (final t in ticks) {
      canvas.drawRect(Rect.fromLTWH(size.width * t - 1, 0, 2, size.height), Paint()..color = AppColors.warning);
    }
  }

  @override
  bool shouldRepaint(_EraPainter old) => old.done != done || old.ticks.length != ticks.length;
}

final class _Number extends StatelessWidget {
  const _Number({required this.text, this.small});

  final String text;
  final String? small;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text),
            if (small != null && small!.isNotEmpty)
              TextSpan(text: ' $small', style: AppType.caption.copyWith(color: AppColors.textSecondary)),
          ],
        ),
        style: AppType.number.copyWith(color: AppColors.textPrimary),
        maxLines: 1,
      );
}

final class _TrendArrow extends StatelessWidget {
  const _TrendArrow({required this.trend});

  final Trend trend;

  @override
  Widget build(BuildContext context) => switch (trend) {
        Trend.up => Text('▲', style: AppType.caption.copyWith(color: AppColors.accent)),
        Trend.down => Text('▼', style: AppType.caption.copyWith(color: AppColors.danger)),
        Trend.flat => const SizedBox.shrink(),
      };
}

final class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs), child: Center(child: child)),
        ),
      );
}

final class _PausedChip extends StatelessWidget {
  const _PausedChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 2),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.chip)),
        child: Text(text, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
      );
}

/// StageChip (06 §8): stage icon, name and chevron.
final class StageChip extends StatelessWidget {
  const StageChip({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s - 2, vertical: AppSpace.xs + 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GameIconView(GameIcon.stage, color: AppColors.accent, size: 14),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(text, style: AppType.label.copyWith(color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 14),
              ],
            ),
          ),
        ),
      );
}

/// SocietyMeter (06 §8): cohesion and knowledge bars with the C_MIN tick;
/// cohesion turns warning-yellow below it.
final class SocietyMeter extends StatelessWidget {
  const SocietyMeter({super.key, required this.view});

  final SocietyView view;

  @override
  Widget build(BuildContext context) {
    final low = view.cohesion < view.cohesionNeeded;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      child: Row(
        children: [
          const GameIconView(GameIcon.society, color: AppColors.textSecondary, size: 14),
          const SizedBox(width: AppSpace.s),
          _MeterBar(value: view.cohesion, mark: view.cohesionNeeded, color: low ? AppColors.warning : AppColors.accent),
          const SizedBox(width: AppSpace.s),
          _MeterBar(value: view.knowledge / view.knowledgeMax, color: AppColors.accent),
        ],
      ),
    );
  }
}

final class _MeterBar extends StatelessWidget {
  const _MeterBar({required this.value, required this.color, this.mark});

  final double value;
  final double? mark;
  final Color color;

  static const width = 40.0, height = 6.0;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _MeterPainter(value.clamp(0, 1), mark, color)),
      );
}

final class _MeterPainter extends CustomPainter {
  _MeterPainter(this.value, this.mark, this.color);

  final double value;
  final double? mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = AppColors.surfaceRaised);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width * value, size.height), r), Paint()..color = color);
    if (mark != null) {
      canvas.drawRect(Rect.fromLTWH(size.width * mark! - 1, -2, 2, size.height + 4), Paint()..color = AppColors.textPrimary);
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) => old.value != value || old.mark != mark || old.color != color;
}
