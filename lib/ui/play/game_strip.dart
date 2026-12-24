// GameStrip (08 §2.1): epoch, stage (with the society meter inside its chip
// from Society on), population, EP; the speed control and the menu. At most
// five live numbers. And the era line under it.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../app/game_controller.dart';
import '../../app/tick_scheduler.dart' show gameSpeeds;
import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/labelled_button.dart';
import '../widgets/species_bits.dart';
import '../widgets/tap_ink.dart';
import '../widgets/text_width.dart';

/// The whole species' direction over the last tick.
Trend populationTrend(Snapshot s) {
  var now = 0.0, before = 0.0;
  for (final r in s.regions) {
    for (final p in r.populations) {
      if (p.species != SpeciesId.player) continue;
      now += p.size;
      before += p.sizeLastTick;
    }
  }
  return Trend.between(before, now);
}

final class GameStrip extends StatelessWidget {
  const GameStrip({
    super.key,
    required this.snapshot,
    required this.clock,
    required this.onStage,
    required this.onSpecies,
    required this.onPause,
    required this.onPlay,
    required this.onSpeed,
    required this.onMenu,
    this.epGain,
    this.stageKey,
  });

  final Snapshot snapshot;
  final ClockState clock;
  final VoidCallback onStage;
  final VoidCallback onSpecies;
  final VoidCallback onPause;
  final VoidCallback onPlay;
  final ValueChanged<int> onSpeed;
  final VoidCallback onMenu;

  /// EP that just arrived in one go, for a moment.
  final double? epGain;

  /// Where the tutorial's coach marks point (05 §7).
  final GlobalKey? stageKey;

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    // Large text on a small phone needs the strip's own margins too.
    final tight = !frame.wide && MediaQuery.textScalerOf(context).scale(1) > 1;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: Container(
        color: AppColors.surface,
        height: frame.padding.top + AppSize.stripHeight,
        padding: EdgeInsets.fromLTRB(
          frame.inset > 0 ? frame.inset : (tight ? AppSpace.s : AppSpace.m),
          frame.padding.top,
          tight ? frame.inset : frame.side,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Align(
                  alignment: Alignment.centerLeft,
                  child: _Readings(strip: this, room: c.maxWidth, normalGap: frame.wide ? _wideGap : _gap),
                ),
              ),
            ),
            const SizedBox(width: _tightGap),
            Semantics(
              container: true,
              explicitChildNodes: true,
              sortKey: const OrdinalSortKey(5),
              child: SpeedControl(clock: clock, onPause: onPause, onPlay: onPlay, onSpeed: onSpeed),
            ),
            SizedBox(width: frame.wide ? AppSpace.l : _tightGap - 2),
            Semantics(
              sortKey: const OrdinalSortKey(6),
              child: IconButton(
                tooltip: context.l10n.a11yMenu,
                onPressed: onMenu,
                constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
                icon: const GameIconView(GameIcon.menu, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _gap = 10.0;
const _wideGap = 18.0;
const _tightGap = 6.0;

/// The left group. When it doesn't fit, the stage chip drops its name, then
/// the gaps tighten; numbers are never cut nor covered (08 §2.1).
final class _Readings extends StatelessWidget {
  const _Readings({required this.strip, required this.room, required this.normalGap});

  final GameStrip strip;
  final double room;
  final double normalGap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final s = strip.snapshot;
    final society = s.society;
    final epoch = '${(s.epoch + 1).clamp(1, s.epochsPerEra)}';
    final stage = f.stage(s.stage);
    final population = f.population(s.playerTotal);
    final trend = populationTrend(s);
    final ep = f.whole(s.ep);
    final unit = l10n.hudEp('').trim();
    final rate = s.epIncome.perTick / context.services.content.balance.tickSeconds;
    final epWidth = textWidth(context, ep, AppType.number) + AppSpace.xs;
    final gain = strip.epGain == null ? null : '+${f.whole(strip.epGain!)}';
    final unitWidth = textWidth(context, unit, AppType.label);
    final gainWidth = gain == null ? 0.0 : textWidth(context, gain, AppType.numberSmall) + 2 * _GainTag.padding;
    final numbers = [
      textWidth(context, epoch, AppType.number) + textWidth(context, '/${s.epochsPerEra}', AppType.numberSmall),
      math.max(AppSize.touchTarget, textWidth(context, population, AppType.number) + AppSpace.xs + TrendArrow.size),
      math.max(AppSize.touchTarget, epWidth + unitWidth),
      // Points just arrived take the unit's place at least.
      math.max(0.0, gainWidth - unitWidth),
    ].fold(0.0, (a, w) => a + w);
    final icon = StageChip.widthFor(null, society != null);
    final named = StageChip.widthFor(textWidth(context, stage, AppType.label), society != null);
    final showName = numbers + named + 3 * normalGap <= room;
    final gap = showName || numbers + icon + 3 * normalGap <= room ? normalGap : _tightGap;
    final used = numbers + (showName ? named : icon) + 3 * gap;

    // Scaling down is the last resort, past what any real number needs.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            sortKey: const OrdinalSortKey(1),
            label: l10n.a11yHudEpoch(epoch, '${s.epochsPerEra}'),
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                text: epoch,
                children: [
                  TextSpan(text: '/${s.epochsPerEra}', style: AppType.numberSmall.copyWith(color: AppColors.textSecondary)),
                ],
              ),
              style: AppType.number.copyWith(color: AppColors.textPrimary),
              maxLines: 1,
            ),
          ),
          SizedBox(width: gap),
          Semantics(
            sortKey: const OrdinalSortKey(2),
            child: LabelledButton(
              label: society == null
                  ? l10n.a11yStage(stage)
                  : l10n.a11yStageSociety(
                      stage,
                      society.cohesion >= society.cohesionNeeded ? l10n.a11yCohesionOk : l10n.a11yCohesionLow,
                      f.percent(society.knowledge / society.knowledgeMax),
                    ),
              sound: SoundCue.open,
              onTap: strip.onStage,
              builder: (onTap) => StageChip(
                key: strip.stageKey,
                name: showName ? stage : null,
                society: society,
                onTap: onTap!,
              ),
            ),
          ),
          SizedBox(width: gap),
          Semantics(
            sortKey: const OrdinalSortKey(3),
            child: _Tappable(
              label: l10n.a11yHudPopulation(population, switch (trend) {
                Trend.up => l10n.a11yTrendUp,
                Trend.down => l10n.a11yTrendDown,
                Trend.flat => l10n.a11yTrendFlat,
              }),
              onTap: strip.onSpecies,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(population, style: AppType.number.copyWith(color: AppColors.textPrimary), maxLines: 1),
                  const SizedBox(width: AppSpace.xs),
                  TrendArrow(trend: trend),
                ],
              ),
            ),
          ),
          SizedBox(width: gap),
          Semantics(
            sortKey: const OrdinalSortKey(4),
            child: _Tappable(
              label: l10n.a11yHudEp(ep, f.oneDecimal(rate)),
              onTap: strip.onSpecies,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(ep, style: AppType.number.copyWith(color: AppColors.textPrimary), maxLines: 1),
                      const SizedBox(width: AppSpace.xs),
                      Text(unit, style: AppType.label.copyWith(color: AppColors.textSecondary), maxLines: 1),
                    ],
                  ),
                  // Right of «EP», over empty space, so nothing moves; over
                  // «EP» itself when there is no room beside it.
                  if (gain != null)
                    Positioned(left: epWidth + (room - used >= unitWidth + AppSpace.xs ? unitWidth + AppSpace.xs : 0), child: _GainTag(text: gain)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _GainTag extends StatelessWidget {
  const _GainTag({required this.text});

  final String text;

  static const padding = 6.0;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: padding, vertical: 1),
        decoration: BoxDecoration(color: AppColors.textPrimary, borderRadius: BorderRadius.circular(AppRadius.chip)),
        child: Text(text, style: AppType.numberSmall.copyWith(color: AppColors.canvas), maxLines: 1),
      );
}

final class _Tappable extends StatelessWidget {
  const _Tappable({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: LabelledButton(
          label: label,
          sound: SoundCue.open,
          onTap: onTap,
          builder: (onTap) => TapInk(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touchTarget, minWidth: AppSize.touchTarget),
              child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: child),
            ),
          ),
        ),
      );
}

/// StageChip (06 §8, 08 §2.1): stage icon and name; from Society on, the
/// society meter under the name. 36 high in a 48 target.
final class StageChip extends StatelessWidget {
  const StageChip({super.key, required this.name, required this.society, required this.onTap});

  /// Null when the strip has no room for it.
  final String? name;
  final SocietyView? society;
  final VoidCallback onTap;

  static const _icon = 18.0;
  static const _padding = AppSpace.m;

  /// Without its name it is short of room: everything closer.
  static const _tightPadding = AppSpace.s;
  static const _tightIconGap = 6.0;

  /// Its width with a name [nameWidth] wide (null: without it).
  static double widthFor(double? nameWidth, bool society) {
    if (nameWidth == null) {
      return math.max(AppSize.touchTarget, 2 * _tightPadding + _icon + (society ? _tightIconGap + SocietyMeter.width : 0));
    }
    return 2 * _padding + _icon + AppSpace.s + math.max(nameWidth, society ? SocietyMeter.width : 0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: AppSize.touchTarget,
          child: Center(
            widthFactor: 1,
            child: Material(
              color: AppColors.surfaceRaised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.chip),
                side: const BorderSide(color: AppColors.outline),
              ),
              child: TapInk(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                child: Container(
                  height: AppSize.stageChipHeight,
                  constraints: const BoxConstraints(minWidth: AppSize.touchTarget),
                  padding: EdgeInsets.symmetric(horizontal: name == null ? _tightPadding : _padding),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GameIconView(society == null ? GameIcon.stage : GameIcon.society, color: AppColors.textPrimary, size: _icon),
                      if (name != null || society != null) ...[
                        SizedBox(width: name == null ? _tightIconGap : AppSpace.s),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (name != null)
                              Text(name!, style: AppType.label.copyWith(color: AppColors.textPrimary, height: 1.2), maxLines: 1),
                            if (name != null && society != null) const SizedBox(height: 3),
                            if (society != null) SocietyMeter(view: society!),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// SpeedControl (06 §8, 08 §2.1): pause or play · 1× · 2× · 4×. Pause only
/// pauses; then the segment is Play, filled, and resumes at the last speed.
final class SpeedControl extends StatelessWidget {
  const SpeedControl({super.key, required this.clock, required this.onPause, required this.onPlay, required this.onSpeed});

  final ClockState clock;
  final VoidCallback onPause;
  final VoidCallback onPlay;
  final ValueChanged<int> onSpeed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget segment({required bool selected, required String label, required VoidCallback onTap, required Widget child}) =>
        LabelledButton(
          selected: selected,
          label: label,
          onTap: onTap,
          builder: (onTap) => TapInk(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: SizedBox.square(
              dimension: AppSize.touchTarget,
              child: Center(
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  height: AppSize.speedSegmentHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : AppColors.none,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
    Color on(bool selected) => selected ? AppColors.onAccent : AppColors.textSecondary;
    // The track is 40 high; the segments, 48 to the touch.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: Container(
                height: AppSize.speedSegmentHeight,
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
                ),
              ),
            ),
          ),
          Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          segment(
            selected: clock.paused,
            label: clock.paused ? l10n.speedPlay : l10n.speedPause,
            onTap: clock.paused ? onPlay : onPause,
            child: GameIconView(clock.paused ? GameIcon.play : GameIcon.pause, color: on(clock.paused), size: 20),
          ),
          for (final speed in gameSpeeds)
            segment(
              selected: !clock.paused && clock.speed == speed,
              label: l10n.a11ySpeed('$speed×', (!clock.paused && clock.speed == speed).toString()),
              onTap: () => onSpeed(speed),
              child: Text('$speed×', style: AppType.label.copyWith(color: on(!clock.paused && clock.speed == speed))),
            ),
            ],
          ),
        ],
      ),
    );
  }
}

/// EraBar (06 §8, 08 §6.4): elapsed epochs in accent under the strip, with
/// ticks for warned climate events that reach past the line.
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
      child: SizedBox(height: AppSize.eraLine, width: double.infinity, child: CustomPaint(painter: _EraPainter(done.clamp(0, 1), ticks))),
    );
  }
}

final class _EraPainter extends CustomPainter {
  _EraPainter(this.done, this.ticks);

  final double done;
  final List<double> ticks;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.outline.withValues(alpha: 0.4));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * done, size.height), Paint()..color = AppColors.accent);
    for (final t in ticks) {
      canvas.drawRect(Rect.fromCenter(center: Offset(size.width * t, size.height / 2), width: 3, height: 9), Paint()..color = AppColors.warning);
    }
  }

  @override
  bool shouldRepaint(_EraPainter old) => old.done != done || !listEquals(old.ticks, ticks);
}

/// SocietyMeter (06 §8): cohesion and knowledge bars inside the stage chip,
/// with the C_MIN tick; cohesion turns warning-yellow below it.
final class SocietyMeter extends StatelessWidget {
  const SocietyMeter({super.key, required this.view});

  final SocietyView view;

  static const width = 2 * _MeterBar.width + AppSpace.xs;

  @override
  Widget build(BuildContext context) {
    final low = view.cohesion < view.cohesionNeeded;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MeterBar(value: view.cohesion, mark: view.cohesionNeeded, color: low ? AppColors.warning : AppColors.accent),
        const SizedBox(width: AppSpace.xs),
        _MeterBar(value: view.knowledge / view.knowledgeMax, color: AppColors.textPrimary),
      ],
    );
  }
}

final class _MeterBar extends StatelessWidget {
  const _MeterBar({required this.value, required this.color, this.mark});

  final double value;
  final double? mark;
  final Color color;

  static const width = 34.0, height = 4.0;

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
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = AppColors.canvas);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width * value, size.height), r), Paint()..color = color);
    if (mark != null) {
      canvas.drawRect(Rect.fromLTWH(size.width * mark! - 1, -2, 2, size.height + 4), Paint()..color = AppColors.textPrimary);
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) => old.value != value || old.mark != mark || old.color != color;
}
