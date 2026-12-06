// The world map's drawing (05 §4, 06 §8): routes, regions, population marks,
// migration and event marks, from the latest snapshot. Flame draws; the
// Flutter layer above it (world_map_view.dart) holds the texts, taps and
// screen-reader labels, so this never takes input or submits commands.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextScaler;

import '../app/game_controller.dart';
import '../app/map_controller.dart';
import '../sim/sim.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import 'map_layout.dart';

/// A flow shows as moving dots when this many units arrive in one tick.
const double visibleFlowUnits = 0.2;

final class WorldMapGame extends FlameGame {
  WorldMapGame({
    required this.content,
    required this.snapshot,
    required this.clock,
    required this.map,
    required this.colors,
    required this.reduceMotion,
    required this.origin,
    required this.regionName,
    required this.textScaler,
  });

  /// Region names in the app's language, and the map's text scale: the
  /// marks make room for a two-line name.
  final String Function(RegionId) regionName;
  final TextScaler Function() textScaler;
  final Map<String, int> _lines = {};

  final ContentCatalog content;
  final ValueListenable<Snapshot?> snapshot;
  final ValueListenable<ClockState> clock;
  final MapController map;
  final GameColors colors;

  /// Read each frame: the setting can change while the map is open.
  final bool Function() reduceMotion;

  /// The run's origin, for the glyph inside the player's circles.
  final OriginId Function() origin;

  MapLayout? _layout;
  double _time = 0;

  // Population sizes eased between ticks (architecture §9).
  final Map<String, double> _from = {}, _to = {};
  double _progress = 1;
  int? _shownTick;

  // While paused, nothing animates: the engine sleeps after a short idle.
  double _idle = 0;
  static const _idleBeforeSleep = 0.6;

  @override
  Color backgroundColor() => AppColors.canvas;

  @override
  Future<void> onLoad() async {
    snapshot.addListener(_onSnapshot);
    clock.addListener(_wake);
    map.selected.addListener(_wake);
    map.highlight.addListener(_wake);
    map.shake.addListener(_onShake);
    _onSnapshot();
  }

  @override
  void onRemove() {
    snapshot.removeListener(_onSnapshot);
    clock.removeListener(_wake);
    map.selected.removeListener(_wake);
    map.highlight.removeListener(_wake);
    map.shake.removeListener(_onShake);
    super.onRemove();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layout = MapLayout(Size(size.x, size.y), content.regions);
    _wake();
  }

  RegionId? _shaking;
  double _shakeStart = 0;

  void _onShake() {
    final v = map.shake.value;
    if (v == null || reduceMotion()) return;
    _shaking = v.$1;
    _shakeStart = _time;
    _wake();
  }

  void _wake() {
    _idle = 0;
    if (paused) resumeEngine();
  }

  void _onSnapshot() {
    final s = snapshot.value;
    if (s == null) return;
    final shown = _displayed();
    _from
      ..clear()
      ..addAll(shown);
    _to.clear();
    for (final r in s.regions) {
      for (final p in r.populations) {
        _to[_key(r.id, p.species)] = p.size;
      }
    }
    // A new run, or the same tick again (a command): no easing.
    final sameRun = _shownTick != null && s.tick == _shownTick! + 1;
    _progress = sameRun ? 0 : 1;
    _shownTick = s.tick;
    _wake();
  }

  static String _key(RegionId r, SpeciesId s) => '${r.value}|${s.value}';

  Map<String, double> _displayed() {
    final t = _progress.clamp(0.0, 1.0);
    return {
      for (final k in {..._from.keys, ..._to.keys}) k: lerpDouble(_from[k] ?? 0, _to[k] ?? 0, t)!,
    };
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    final c = clock.value;
    if (!c.paused && !reduceMotion()) {
      _progress += dt / (content.balance.tickSeconds / c.speed);
    } else {
      _progress = 1;
    }
    if (c.paused) {
      _idle += dt;
      if (_idle > _idleBeforeSleep) pauseEngine();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final s = snapshot.value;
    final layout = _layout;
    if (s == null || layout == null) return;
    final highlight = map.highlight.value;
    final sizes = _displayed();
    // No pulse with reduce motion, nor while paused (the engine sleeps then).
    final still = reduceMotion() || clock.value.paused;
    final pulse = still ? 1.0 : 0.6 + 0.4 * math.sin(2 * math.pi * _time / (AppMotion.pulse.inMilliseconds / 1000));
    _routes(canvas, s, layout, pulse);
    for (final r in s.regions) {
      final dx = r.id == _shaking ? shakeOffset(_time - _shakeStart) : 0.0;
      final rect = layout.rects[r.id]!.shift(Offset(dx, 0));
      final dim = highlight.kind == MapHighlightKind.startRegions && !highlight.regions.contains(r.id);
      _region(canvas, s, r, rect, highlight, pulse);
      _marks(canvas, r, rect, sizes);
      if (dim) {
        // Dimmed to 40%, but still opaque: routes never show through.
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(AppRadius.region)),
          Paint()..color = AppColors.canvas.withValues(alpha: 0.6),
        );
      }
    }
    _migration(canvas, s, layout);
  }

  // ---------------------------------------------------------------- routes

  void _routes(Canvas canvas, Snapshot s, MapLayout layout, double pulse) {
    final warned = {
      for (final e in s.events)
        if (e.phase == EventPhase.warned && e.target.route != null) e.target.route!,
    };
    for (final route in s.routes) {
      final a = layout.rects[route.a]!.center, b = layout.rects[route.b]!.center;
      final paint = Paint()
        ..color = AppColors.outline.withValues(alpha: warned.contains(route.id) ? pulse : 1)
        ..strokeWidth = MapGeometry.routeWidth
        ..strokeCap = StrokeCap.round;
      if (route.open) {
        canvas.drawLine(a, b, paint);
      } else {
        _dashed(canvas, a, b, paint);
        final m = Offset.lerp(a, b, 0.5)!;
        final x = Paint()
          ..color = AppColors.danger
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        const d = 5.0;
        canvas
          ..drawLine(m + const Offset(-d, -d), m + const Offset(d, d), x)
          ..drawLine(m + const Offset(d, -d), m + const Offset(-d, d), x);
      }
    }
  }

  static void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 6.0;
    final total = (b - a).distance;
    final dir = (b - a) / total;
    for (var d = 0.0; d < total; d += 2 * dash) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, total), paint);
    }
  }

  // --------------------------------------------------------------- regions

  void _region(Canvas canvas, Snapshot s, RegionView r, Rect rect, MapHighlight highlight, double pulse) {
    final t = r.dials.temperature;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.region));
    final selected = map.selected.value == r.id;
    if (selected) {
      canvas.drawRRect(
        rrect.shift(const Offset(0, 8)),
        Paint()
          ..color = AppColors.shadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    if (r.activeEvents.any((e) => e.value == 'eruption')) {
      canvas.drawRRect(
        rrect.inflate(3),
        Paint()
          ..color = AppColors.danger.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawRRect(rrect, Paint()..color = colors.regionFill(t));
    canvas.save();
    canvas.clipRRect(rrect);
    _texture(canvas, rect, t);
    if (r.activeEvents.any((e) => e.value == 'drought')) {
      canvas.drawRect(rect, Paint()..color = AppColors.canvas.withValues(alpha: 0.35));
    }
    if (r.activeEvents.any((e) => e.value == 'blight')) _speckles(canvas, rect);
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = colors.regionStroke(t),
    );
    final inStart = highlight.kind == MapHighlightKind.startRegions && highlight.regions.contains(r.id);
    final pointedAt = highlight.kind == MapHighlightKind.regions && highlight.regions.contains(r.id);
    if (inStart || pointedAt) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.accent;
      inStart ? _dashedRRect(canvas, rrect, paint) : canvas.drawRRect(rrect, paint);
    }
    if (selected) {
      canvas.drawRRect(
        rrect.inflate(MapGeometry.selectionInset),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = MapGeometry.selectionWidth
          ..color = AppColors.accent,
      );
    }
    _foodBar(canvas, r, rect);
    _badges(canvas, s, r, rect, pulse);
  }

  void _texture(Canvas canvas, Rect rect, int t) {
    final paint = Paint()
      ..color = colors.texture(t)
      ..strokeWidth = 1;
    if (t < 0) {
      final gap = t <= -3 ? MapGeometry.denseTextureGap : MapGeometry.textureGap;
      final span = rect.width + rect.height;
      for (var d = -rect.height; d < span; d += gap) {
        canvas.drawLine(Offset(rect.left + d, rect.bottom), Offset(rect.left + d + rect.height, rect.top), paint);
        if (t <= -2) canvas.drawLine(Offset(rect.left + d, rect.top), Offset(rect.left + d + rect.height, rect.bottom), paint);
      }
    } else if (t > 0) {
      final gap = t >= 2 ? 6.0 : 10.0;
      paint.style = PaintingStyle.stroke;
      for (var y = rect.top + gap / 2; y < rect.bottom; y += gap) {
        final path = Path()..moveTo(rect.left, y);
        for (var x = rect.left; x < rect.right; x += 16) {
          path
            ..quadraticBezierTo(x + 4, y - 3, x + 8, y)
            ..quadraticBezierTo(x + 12, y + 3, x + 16, y);
        }
        canvas.drawPath(path, paint);
      }
      if (t >= 3) {
        final ember = Paint()..color = AppColors.warning.withValues(alpha: 0.7);
        for (var i = 0; i < 9; i++) {
          canvas.drawCircle(Offset(rect.left + 12 + (i * 37) % (rect.width - 20), rect.top + 10 + (i * 23) % (rect.height - 16)), 1.4, ember);
        }
      }
    }
  }

  static void _speckles(Canvas canvas, Rect rect) {
    final p = Paint()..color = AppColors.textPrimary.withValues(alpha: 0.35);
    for (var i = 0; i < 14; i++) {
      canvas.drawCircle(Offset(rect.left + 8 + (i * 29) % (rect.width - 14), rect.top + 8 + (i * 17) % (rect.height - 14)), 1.5, p);
    }
  }

  static void _dashedRRect(Canvas canvas, RRect rrect, Paint paint) {
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  void _foodBar(Canvas canvas, RegionView r, Rect rect) {
    final full = rect.width - 2 * MapGeometry.foodBarInset;
    final track = full * r.dials.food / 5;
    final top = rect.bottom - MapGeometry.foodBarFromBottom;
    final bar = Rect.fromLTWH(rect.left + MapGeometry.foodBarInset, top, track, MapGeometry.foodBarHeight);
    const radius = Radius.circular(MapGeometry.foodBarHeight / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, radius), Paint()..color = AppColors.canvas);
    final share = r.capacity <= 0 ? 0.0 : (r.stock / r.capacity).clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, track * share, bar.height), radius),
      Paint()..color = AppColors.accent,
    );
  }

  void _badges(Canvas canvas, Snapshot s, RegionView r, Rect rect, double pulse) {
    EventId? warned;
    for (final e in s.events) {
      if (e.phase == EventPhase.warned && e.target.hits(r.id)) warned = e.event;
    }
    final active = r.activeEvents.isEmpty ? null : r.activeEvents.last;
    final event = warned ?? active;
    if (event == null) return;
    final c = Offset(rect.right - MapGeometry.badgeInset, rect.top + MapGeometry.badgeInset);
    final alpha = warned != null ? pulse : 1.0;
    canvas.drawCircle(c, MapGeometry.badgeRadius + MapGeometry.halo, Paint()..color = AppColors.canvas);
    canvas.drawCircle(c, MapGeometry.badgeRadius, Paint()..color = AppColors.warning.withValues(alpha: alpha));
    final icon = iconForId(event.value);
    if (icon != null) {
      paintGameIcon(canvas, icon, Rect.fromCircle(center: c, radius: MapGeometry.badgeRadius * 0.7), AppColors.canvas);
    }
  }

  // ----------------------------------------------------------------- marks

  void _marks(Canvas canvas, RegionView r, Rect rect, Map<String, double> sizes) {
    final order = [
      for (final sp in [SpeciesId.player, for (final rival in content.rivals) SpeciesId(rival.id.value)])
        if ((sizes[_key(r.id, sp)] ?? 0) > 0) sp,
    ];
    if (order.isEmpty) return;
    final radii = [for (final sp in order) markRadius(sizes[_key(r.id, sp)]!)];
    final xs = markCenters(rect, radii);
    final badge = r.activeEvents.isNotEmpty ||
        (snapshot.value?.events.any((e) => e.phase == EventPhase.warned && e.target.hits(r.id)) ?? false);
    final name = regionName(r.id);
    final key = '$name|$badge|${textScaler().scale(1)}';
    final lines = _lines[key] ??= nameLines(name, textScaler(), badge: badge);
    final y = rect.top + markCenterY(lines);
    for (var i = 0; i < order.length; i++) {
      final center = Offset(xs[i], y);
      final sp = order[i];
      if (sp == SpeciesId.player) {
        final band = r.populations.where((p) => p.species == sp).firstOrNull?.fedBand ?? FedBand.thriving;
        _playerMark(canvas, center, radii[i], band);
      } else {
        _rivalMark(canvas, center, radii[i], content.rivalById[RivalId(sp.value)]!);
      }
    }
  }

  void _playerMark(Canvas canvas, Offset c, double radius, FedBand band) {
    canvas.drawCircle(c, radius + MapGeometry.halo, Paint()..color = AppColors.canvas);
    canvas.drawCircle(c, radius, Paint()..color = colors.player);
    final glyph = iconForId(origin().value);
    if (glyph != null && radius >= 7) {
      paintGameIcon(canvas, glyph, Rect.fromCircle(center: c, radius: radius * 0.62), AppColors.onAccent);
    }
    final share = switch (band) {
      FedBand.thriving => 1.0,
      FedBand.atCapacity => 0.75,
      FedBand.starving => 0.25,
    };
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: radius + MapGeometry.ringGap),
      -math.pi / 2,
      2 * math.pi * share,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = MapGeometry.ringWidth
        ..strokeCap = StrokeCap.round
        ..color = band == FedBand.starving ? AppColors.danger : AppColors.accent,
    );
  }

  void _rivalMark(Canvas canvas, Offset c, double radius, RivalDef rival) {
    final up = !rival.predator; // Drifters point up, Stalkers down (UX-02)
    final a = radius * MapGeometry.triangleScale;
    final dir = up ? 1.0 : -1.0;
    final path = Path()
      ..moveTo(c.dx, c.dy - dir * a)
      ..lineTo(c.dx + a, c.dy + dir * a * 0.75)
      ..lineTo(c.dx - a, c.dy + dir * a * 0.75)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * MapGeometry.halo
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.canvas,
    );
    canvas.drawPath(path, Paint()..color = up ? colors.rivalDrifters : colors.rivalStalkers);
  }

  // ------------------------------------------------------------- migration

  void _migration(Canvas canvas, Snapshot s, MapLayout layout) {
    for (final r in s.regions) {
      for (final p in r.populations) {
        for (final cause in p.lastTick) {
          if (cause.kind != CauseKind.migrationIn || cause.amount < visibleFlowUnits || cause.ref == null) continue;
          final from = layout.rects[RegionId(cause.ref!)];
          if (from == null) continue;
          final to = layout.rects[r.id]!;
          _flow(canvas, from.center, to.center, p.species);
        }
      }
    }
  }

  void _flow(Canvas canvas, Offset a, Offset b, SpeciesId species) {
    final color = species == SpeciesId.player
        ? colors.player
        : (content.rivalById[RivalId(species.value)]!.predator ? colors.rivalStalkers : colors.rivalDrifters);
    final paint = Paint()..color = color;
    if (reduceMotion()) {
      // An arrow head instead of moving dots.
      final tip = Offset.lerp(a, b, 0.62)!;
      final dir = (b - a) / (b - a).distance;
      final side = Offset(-dir.dy, dir.dx);
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo((tip - dir * 9 + side * 5).dx, (tip - dir * 9 + side * 5).dy)
        ..lineTo((tip - dir * 9 - side * 5).dx, (tip - dir * 9 - side * 5).dy)
        ..close();
      canvas.drawPath(path, paint);
      return;
    }
    for (var i = 0; i < 3; i++) {
      final t = ((_time / 1.5) + i / 3) % 1;
      final at = Offset.lerp(a, b, 0.2 + 0.6 * t)!;
      canvas.drawCircle(at, 3 + MapGeometry.halo, Paint()..color = AppColors.canvas);
      canvas.drawCircle(at, 3, paint);
    }
  }
}
