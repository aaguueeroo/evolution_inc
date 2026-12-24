// PickupMark (08 §4.8): the bonuses on the lands. A light diamond in a ring
// that empties as its time runs out; collected, it turns into a «+5 EP» tag.
// The snapshot says which there are; the events, how each one went.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/painting.dart' show TextPainter, TextScaler, TextStyle;

import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'brush.dart';
import 'map_fonts.dart';
import 'text_cache.dart';

/// What the bonuses take from the app's texts and settings.
final class PickupLook {
  const PickupLook({this.gainText = _plain, this.tip, this.tipStyle = const TextStyle()});

  /// «+5 EP».
  final String Function(double ep) gainText;

  /// Under the first bonus ever, until it is gone.
  final String? tip;
  final TextStyle tipStyle;

  static String _plain(double ep) => '+$ep';
}

final class PickupMarks {
  PickupMarks({required this.colors});

  final GameColors colors;
  PickupLook look = const PickupLook();
  final TextCache _texts = TextCache();

  List<PickupView> _here = const [];

  /// When each one that came while the map was open appeared.
  final Map<int, double> _since = {};
  final List<_Leaving> _leaving = [];

  void dispose() => _texts.clear();

  void startFrame() => _texts.trim();

  /// The bonuses of a new snapshot. When [arriving], those not seen before
  /// have just appeared; otherwise (the map opens, a saved run) they were
  /// already there.
  void show(List<PickupView> pickups, double now, {required bool arriving}) {
    final known = {for (final p in _here) p.id};
    _here = pickups;
    _since.removeWhere((id, _) => pickups.every((p) => p.id != id));
    if (!arriving) return;
    for (final p in pickups) {
      if (!known.contains(p.id)) _since[p.id] = now;
    }
  }

  /// One was collected, or its time was up.
  void leave(PickupEvent event, double now) => _leaving.add(_Leaving(event, now));

  /// Forgets what is over. True while anything moves.
  bool settle(double now, {required bool still}) {
    _since.removeWhere((_, since) => now - since >= _seconds(AppMotion.slow));
    _leaving.removeWhere((l) => now - l.since >= _seconds(l.collected ? (still ? MapMotion.pickupStill : MapMotion.pickup) : AppMotion.slow));
    return _since.isNotEmpty || _leaving.isNotEmpty;
  }

  /// Whether anything is drawn on [region].
  bool on(RegionId region) => _here.any((p) => p.region == region) || _leaving.any((l) => l.event.region == region);

  /// The regions whose bonus went away a moment ago and still fades: a touch
  /// there was meant for it.
  Iterable<RegionId> justLeft(double now) =>
      _leaving.where((l) => now - l.since < _seconds(AppMotion.slow)).map((l) => l.event.region);

  /// What is on [region], at [center]. [progress] is how much of the current
  /// tick is over; tags keep inside [room].
  void paint(
    Canvas canvas,
    RegionId region,
    Offset center, {
    required double now,
    required double progress,
    required bool still,
    required Rect room,
    required TextScaler textScaler,
  }) {
    for (final p in _here) {
      if (p.region != region) continue;
      // The ring reaches the snapshot's time at the end of its tick.
      final left = math.min(p.ticksLeft + 1 - progress, p.ttlTicks.toDouble());
      final fading = (p.ttlTicks / 4 + 1 - left).clamp(0.0, 1.0);
      final since = _since[p.id], age = since == null ? double.infinity : now - since;
      final appeared = (age / _seconds(AppMotion.medium)).clamp(0.0, 1.0);
      if (!still) _spread(canvas, center, age / _seconds(AppMotion.slow));
      _mark(
        canvas,
        center,
        p.kind,
        left: left / p.ttlTicks,
        scale: _lateSize(fading) * (still ? 1 : _pop(appeared)),
        opacity: _lateOpacity(fading) * (still ? appeared : 1),
      );
      if (look.tip != null && p == _here.first) _tip(canvas, center, room, textScaler);
    }
    for (final l in _leaving) {
      if (l.event.region != region) continue;
      final age = now - l.since;
      l.collected
          ? _collect(canvas, center, l.event, age, still: still, room: room, textScaler: textScaler)
          : _mark(
              canvas,
              center,
              l.event.kind,
              left: 0,
              scale: pickupLateSize,
              opacity: pickupLateOpacity * (1 - (age / _seconds(AppMotion.slow)).clamp(0.0, 1.0)),
            );
    }
  }

  /// 0.6, past its size, and back to it.
  static double _pop(double t) => t < 0.7 ? lerpDouble(0.6, 1.08, t / 0.7)! : lerpDouble(1.08, 1, (t - 0.7) / 0.3)!;

  static double _lateSize(double t) => lerpDouble(1, pickupLateSize, t)!;
  static double _lateOpacity(double t) => lerpDouble(1, pickupLateOpacity, t)!;

  /// The diamond pops and its tag rises and fades; the tag alone, [still].
  void _collect(
    Canvas canvas,
    Offset center,
    PickupEvent event,
    double age, {
    required bool still,
    required Rect room,
    required TextScaler textScaler,
  }) {
    final gain = _texts.of(look.gainText(event.value), MapFonts.pickupGain, textScaler);
    if (still) return _tag(canvas, center, gain, room);
    final pop = age / _seconds(AppMotion.fast), t = (age / _seconds(MapMotion.pickup)).clamp(0.0, 1.0);
    _spread(canvas, center, age / _seconds(AppMotion.slow));
    if (pop < 1) _mark(canvas, center, event.kind, left: 0, scale: 1 + 0.25 * pop, opacity: 1 - pop);
    final rise = MapSize.pickupTagRise * Curves.easeOut.transform(t);
    _tag(canvas, center - Offset(0, rise), gain, room, opacity: math.min(pop, (1 - t) / 0.35).clamp(0.0, 1.0));
  }

  void _tip(Canvas canvas, Offset center, Rect room, TextScaler textScaler) {
    final tip = _texts.of(look.tip!, look.tipStyle, textScaler);
    final away = MapSize.pickupRing + MapSize.pickupTipGap + tip.height / 2 + MapSize.pickupTagPadding.$2;
    final below = center.dy + away + tip.height / 2 + MapSize.pickupTagPadding.$2 <= room.bottom;
    _tag(canvas, center + Offset(0, below ? away : -away), tip, room);
  }

  void _tag(Canvas canvas, Offset center, TextPainter text, Rect room, {double opacity = 1}) {
    if (opacity <= 0) return;
    final (padX, padY) = MapSize.pickupTagPadding;
    final size = Size(text.width + 2 * padX, text.height + 2 * padY);
    // In the free part of the map, whole; with its bonus under a panel, so is
    // it: at the edge it would seem to be another land's.
    final reach = room.width / 2 - size.width / 2;
    final x = reach <= 0 || !room.contains(center) ? center.dx : center.dx.clamp(room.center.dx - reach, room.center.dx + reach);
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, center.dy), width: size.width, height: size.height),
      const Radius.circular(AppRadius.chip),
    );
    _faded(canvas, box.outerRect.inflate(2), opacity, () {
      canvas
        ..drawRRect(box.inflate(1.5), fill(AppColors.canvas.withValues(alpha: 0.6)))
        ..drawRRect(box, fill(MapColors.pickup));
      paintCentered(canvas, text, box.center);
    });
  }

  /// A soft ring that spreads once, [t] of the way.
  void _spread(Canvas canvas, Offset center, double t) {
    if (t >= 1) return;
    final radius = lerpDouble(MapSize.pickupRing, MapSize.pickupSpread, Curves.easeOut.transform(t))!;
    canvas.drawCircle(center, radius, stroke(MapColors.pickup.withValues(alpha: 0.5 * (1 - t)), MapSize.pickupRingWidth));
  }

  void _mark(
    Canvas canvas,
    Offset center,
    PickupKind kind, {
    required double left,
    required double scale,
    required double opacity,
  }) {
    if (opacity <= 0) return;
    const ring = MapSize.pickupRing, width = MapSize.pickupRingWidth;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale);
    _faded(canvas, Rect.fromCircle(center: Offset.zero, radius: ring + width), opacity, () {
      canvas
        ..drawCircle(Offset.zero, ring, fill(AppColors.canvas.withValues(alpha: 0.6)))
        ..drawCircle(Offset.zero, ring, stroke(MapColors.pickup.withValues(alpha: 0.25), width))
        // What is left ends at the top: it empties clockwise.
        ..drawArc(
          Rect.fromCircle(center: Offset.zero, radius: ring),
          -math.pi / 2 - 2 * math.pi * left,
          2 * math.pi * left,
          false,
          stroke(MapColors.pickup, width),
        )
        ..save()
        ..rotate(math.pi / 4)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: Offset.zero, radius: MapSize.pickupDiamond / 2),
            const Radius.circular(1.5),
          ),
          fill(MapColors.pickup),
        )
        ..restore();
      switch (kind) {
        case PickupKind.naturalSelection:
          const arm = MapSize.pickupSign;
          final pen = stroke(AppColors.canvas, 2.5, cap: StrokeCap.round);
          canvas
            ..drawLine(const Offset(0, -arm), const Offset(0, arm), pen)
            ..drawLine(const Offset(-arm, 0), const Offset(arm, 0), pen);
        case PickupKind.newRegion:
          canvas
            ..drawCircle(Offset.zero, MapSize.pickupSettledSign + 1, fill(AppColors.canvas))
            ..drawCircle(Offset.zero, MapSize.pickupSettledSign - 1, fill(colors.player));
      }
    });
    canvas.restore();
  }

  /// Draws as one: a faded sign must not let its diamond through.
  static void _faded(Canvas canvas, Rect bounds, double opacity, void Function() draw) {
    if (opacity >= 1) return draw();
    canvas.saveLayer(bounds, Paint()..color = const Color(0xFF000000).withValues(alpha: opacity));
    draw();
    canvas.restore();
  }

  static double _seconds(Duration d) => d.inMilliseconds / 1000;
}

/// A bonus on its way out.
final class _Leaving {
  const _Leaving(this.event, this.since);

  final PickupEvent event;
  final double since;

  bool get collected => event is PickupCollected;
}
