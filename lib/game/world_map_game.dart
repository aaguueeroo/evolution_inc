// The world map's drawing (08 §4), from the latest snapshot and the camera.
// Flame draws the ground and who travels over it; the populations, badges,
// bonuses and hail go above the names, in a layer of their own ([MapMarks]). The
// Flutter layers above it (map_labels.dart, world_map_view.dart) hold the
// names and chips, the gestures and the screen-reader labels, so this never
// takes input or submits commands.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextScaler, TextStyle;
import 'package:flutter/scheduler.dart';

import '../app/game_controller.dart';
import '../app/map_controller.dart';
import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'land_painter.dart';
import 'land_spots.dart';
import 'land_textures.dart';
import 'map_camera.dart';
import 'map_camera_driver.dart';
import 'map_fonts.dart';
import 'map_scene.dart';
import 'map_world.dart';
import 'mark_painter.dart';
import 'pickup_marks.dart';
import 'route_painter.dart';
import 'sea_painter.dart';

/// What the map takes from the app's texts and settings, set by its widget.
final class MapLook {
  MapLook({
    MapFonts? fonts,
    this.reduceMotion = false,
    this.textScaler = TextScaler.noScaling,
    this.pixelRatio = 1,
    this.sizeText = _plain,
    this.nameFit = _unmeasured,
    this.pickups = const PickupLook(),
  }) : fonts = fonts ?? MapFonts(const TextStyle());

  final MapFonts fonts;

  final bool reduceMotion;
  final TextScaler textScaler;
  final double pixelRatio;

  /// A population's size as the screens write it.
  final String Function(double units) sizeText;

  /// What the name of a land takes: its chips and marks make room.
  final NameFit Function(Land land, LabelScale scale) nameFit;

  final PickupLook pickups;

  static String _plain(double units) => '$units';
  static NameFit _unmeasured(Land land, LabelScale scale) => (lines: 1, size: Size.zero);
}

final class WorldMapGame extends FlameGame {
  WorldMapGame({
    required this.atlas,
    required this.content,
    required this.snapshot,
    required this.clock,
    required this.map,
    required this.colors,
    required this.origin,
  }) {
    driver = MapCameraDriver(
      map: map,
      world: atlas,
      reduceMotion: () => look.reduceMotion,
      mainRegion: _mainRegion,
      wake: _wake,
    );
    map.standsOn = _standsOn;
  }

  final MapWorld atlas;
  final ContentCatalog content;
  final ValueListenable<Snapshot?> snapshot;
  final ValueListenable<ClockState> clock;
  final MapController map;
  final GameColors colors;

  /// The era's origin, for the glyph inside the player's circles.
  final OriginId Function() origin;

  late final MapCameraDriver driver;

  MapLook _look = MapLook();
  MapLook get look => _look;
  set look(MapLook value) {
    _look = value;
    unawaited(_makeTextures());
    _markPainter.fonts = value.fonts;
    _pickups.look = value.pickups;
    _redraw();
  }

  /// The land that shakes and how far it is now; the labels follow it.
  final ValueNotifier<(RegionId, double)?> shaken = ValueNotifier(null);

  /// What the labels' content depends on: whether the lands show their
  /// numbers, and the room names have.
  final ValueNotifier<LabelScale> labelScale = ValueNotifier((detail: false, fitScale: 1));

  // The scene, and what is on its way to it.
  MapScene? _scene;
  int? _shownTick;
  double _tickProgress = 1;
  double _appear = 1;
  final Map<RegionId, _BandChange> _bands = {};
  final Map<RouteId, double> _openness = {};

  // Two clocks: the game's, that stops with it (migration, pulses), and the
  // map's own (shakes, fades).
  double _gameTime = 0;
  double _time = 0;
  double? _shakeStart;
  double? _hailStart;

  // The ground (sea, lands and routes) only changes with the camera or the
  // scene: it is recorded once and replayed.
  Picture? _ground;
  final SeaPainter _seaPainter = SeaPainter();
  final RoutePainter _routePainter = RoutePainter();
  double? _texturesFor;
  late final LandPainter _landPainter = LandPainter(colors);
  late final MarkPainter _markPainter = MarkPainter(
    colors: colors,
    content: content,
    origin: origin,
    sizeText: (units) => look.sizeText(units),
  );

  late final PickupMarks _pickups = PickupMarks(colors: colors);

  // While paused and still, nothing animates: the engine sleeps after a short
  // idle.
  double _idle = 0;
  static const _idleBeforeSleep = 0.6;

  @override
  Color backgroundColor() => AppColors.canvas;

  @override
  Future<void> onLoad() async {
    snapshot.addListener(_onSnapshot);
    clock.addListener(_wake);
    map.selected.addListener(_redraw);
    map.highlight.addListener(_redraw);
    map.shake.addListener(_onShake);
    driver.moved.addListener(_redraw);
    _onSnapshot();
  }

  @override
  void onRemove() {
    snapshot.removeListener(_onSnapshot);
    clock.removeListener(_wake);
    map.selected.removeListener(_redraw);
    map.highlight.removeListener(_redraw);
    map.shake.removeListener(_onShake);
    driver.moved.removeListener(_redraw);
    driver.dispose();
    _landPainter.textures?.dispose();
    _landPainter.textures = null;
    _texturesFor = null;
    _markPainter.dispose();
    _pickups.dispose();
    _ground?.dispose();
    _ground = null;
    super.onRemove();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    driver.resize(Size(size.x, size.y));
    // Layout is no time to notify: the screens hear of it after the frame.
    SchedulerBinding.instance.addPostFrameCallback((_) => driver.publishLayout());
    _redraw();
  }

  /// The land a tap at [point] (pt, in the map's box) means.
  RegionId? landAt(Offset point) {
    if (driver.frame == null) return null;
    final camera = driver.camera;
    return atlas.landAt(camera.toWorld(point), margin: MapCameraSize.touchMargin / camera.scale);
  }

  /// The bonus a tap at [point] means: its touch area wins over its land's.
  int? pickupAt(Offset point) {
    int? nearest;
    var least = double.infinity;
    for (final p in snapshot.value?.pickups ?? const <PickupView>[]) {
      final away = (point - pickupSpot(p.region)).distance;
      if (!_onPickup(point, p.region) || away >= least) continue;
      least = away;
      nearest = p.id;
    }
    return nearest;
  }

  /// Whether a bonus that is fading away is under [point].
  bool pickupFadesAt(Offset point) => _pickups.justLeft(_time).any((region) => _onPickup(point, region));

  bool _onPickup(Offset point, RegionId region) =>
      Rect.fromCircle(center: pickupSpot(region), radius: MapSize.pickupTouch / 2).contains(point);

  /// Where the bonus of [region] stands now.
  Offset pickupSpot(RegionId region) => driver.camera.toScreen(atlas.lands.firstWhere((l) => l.id == region).geometry.pickup);

  /// A bonus was collected, or its time was up: the snapshot no longer has it.
  void pickupLeft(PickupEvent event) {
    _pickups.leave(event, _time);
    _wake();
  }

  /// Where things stand on [land] now.
  LandSpots spotsOf(Land land) => LandSpots(
    land.geometry,
    driver.camera,
    nameLines: look.nameFit(land, labelScale.value).lines,
    textScale: look.textScaler.scale(1),
  );

  ({Rect name, Rect life, Rect bonus})? _standsOn(RegionId region) {
    if (driver.frame == null) return null;
    final land = atlas.byId[region]!, spots = spotsOf(land), name = look.nameFit(land, labelScale.value).size;
    final count = snapshot.value?.regions.where((r) => r.id == region).firstOrNull?.populations.length ?? 0;
    return (
      name: Rect.fromCenter(center: spots.name, width: name.width, height: name.height),
      life: marksRoom(spots.marks, count, driver.pose.zoom, textScale: look.textScaler.scale(1)),
      bonus: Rect.fromCircle(center: pickupSpot(region), radius: MapSize.pickupRing),
    );
  }

  /// The Burning Hail falls (its event is over in one tick, so no snapshot
  /// shows it).
  void hail() {
    _hailStart = _time;
    _wake();
  }

  RegionId? _mainRegion() {
    RegionId? best;
    var most = 0.0;
    for (final region in snapshot.value?.regions ?? const <RegionView>[]) {
      for (final p in region.populations) {
        if (p.species == SpeciesId.player && p.size > most) {
          most = p.size;
          best = region.id;
        }
      }
    }
    return best;
  }

  void _onShake() {
    // With no region left to shake, the next update puts the land back.
    if (map.shake.value != null && look.reduceMotion) return;
    _shakeStart = _time;
    _wake();
  }

  void _wake() {
    _idle = 0;
    if (paused) resumeEngine();
  }

  void _redraw() {
    _ground?.dispose();
    _ground = null;
    _wake();
  }

  /// Textures for the screen's pixel ratio; the old ones stay meanwhile.
  Future<void> _makeTextures() async {
    final ratio = look.pixelRatio;
    if (ratio == _texturesFor) return;
    _texturesFor = ratio;
    final LandTextures made;
    try {
      made = await LandTextures.make(colors, ratio);
    } on Exception catch (e, stack) {
      // The map reads without them; the next snapshot tries again.
      if (ratio == _texturesFor) _texturesFor = null;
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'world map'));
      return;
    }
    // The map closed, or moved to another screen, while they were made.
    if (ratio != _texturesFor) return made.dispose();
    _landPainter.textures?.dispose();
    _landPainter.textures = made;
    _redraw();
  }

  void _onSnapshot() {
    final s = snapshot.value;
    if (s == null) return;
    final before = _scene;
    // A new era, or the same tick again (a command): no easing.
    final nextTick = _shownTick != null && s.tick > _shownTick!;
    final scene = MapScene.of(s, atlas, content, before: nextTick ? before : null, progress: _tickProgress.clamp(0, 1));
    _tickProgress = nextTick ? 0 : 1;
    // Placement and the era share one map: life is new when the last scene had none.
    final hadLife = before?.lands.any((l) => l.marks.any((m) => m.species == SpeciesId.player)) ?? false;
    if (!hadLife && s.tick == 0 && !look.reduceMotion) _appear = 0;
    _pickups.show(s.pickups, _time, arriving: nextTick);
    _shownTick = s.tick;
    _scene = scene;
    for (final land in scene.lands) {
      final t = land.region.dials.temperature, band = _bands[land.id];
      if (band == null || look.reduceMotion) {
        _bands[land.id] = _BandChange(t, t, 1);
      } else if (band.to != t) {
        _bands[land.id] = _BandChange(band.to, t, 0);
      }
    }
    for (final route in scene.routes) {
      if (look.reduceMotion) {
        _openness[route.path.id] = route.open ? 1 : 0;
      } else {
        _openness.putIfAbsent(route.path.id, () => route.open ? 1 : 0);
      }
    }
    unawaited(_makeTextures());
    _redraw();
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Flame also updates by 0 while it builds its widget, when nothing may be
    // notified.
    if (dt == 0) return;
    _time += dt;
    final c = clock.value, running = !c.paused;
    if (running) _gameTime += dt;
    if (running && !look.reduceMotion) {
      _tickProgress += dt / (content.balance.tickSeconds / c.speed);
    } else {
      _tickProgress = 1;
    }
    final moving = driver.update(dt);
    if (driver.frame case final frame?) {
      labelScale.value = (detail: showsDetail(driver.pose.zoom), fitScale: frame.fitScale);
    }
    final fading = _fade(dt);
    _shake();
    if (_hailStart != null && _time - _hailStart! > _hailSeconds) _hailStart = null;
    final popping = _pickups.settle(_time, still: look.reduceMotion);
    if (running || moving || fading || popping || shaken.value != null || _hailStart != null) {
      _idle = 0;
    } else if ((_idle += dt) > _idleBeforeSleep) {
      pauseEngine();
    }
    _frames.value++;
  }

  /// Told once a frame, when everything is up to date.
  Listenable get frames => _frames;
  final ValueNotifier<int> _frames = ValueNotifier(0);

  double get _hailSeconds => (look.reduceMotion ? MapMotion.hailBadges : MapMotion.hail).inMilliseconds / 1000;

  /// Bands, routes and a first population on their way. True while any is.
  bool _fade(double dt) {
    final step = dt / (AppMotion.slow.inMilliseconds / 1000);
    var ground = false;
    for (final band in _bands.values) {
      if (band.progress == 1) continue;
      band.progress = math.min(1, band.progress + step);
      ground = true;
    }
    for (final route in _scene?.routes ?? const <RouteScene>[]) {
      final now = _openness[route.path.id]!, to = route.open ? 1.0 : 0.0;
      if (now == to) continue;
      _openness[route.path.id] = (now + (to > now ? step : -step)).clamp(0.0, 1.0);
      ground = true;
    }
    if (ground) _redraw();
    final appearing = _appear < 1;
    if (appearing) _appear = math.min(1, _appear + step);
    return ground || appearing;
  }

  void _shake() {
    final start = _shakeStart, region = map.shake.value?.$1;
    if (start == null) return;
    final t = _time - start, over = region == null || t * 1000 >= MapMotion.shake.inMilliseconds;
    if (over) _shakeStart = null;
    shaken.value = over ? null : (region, shakeOffset(t));
    _redraw();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final scene = _scene;
    if (scene == null || driver.frame == null) return;
    final size = driver.frame!.box, camera = driver.camera;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawPicture(_ground ??= _recordGround(scene, size, camera));
    final pulse = _pulse;
    for (final route in scene.routes) {
      if (route.change != RouteChange.none) _routePainter.paint(canvas, camera, route, _routeLook(route), pulse: pulse);
    }
    _brightThenDimmed(canvas, size, ({required dimmed}) => _flows(canvas, scene, camera, dimmed: dimmed));
    for (final route in scene.routes) {
      _routePainter.paintDisc(canvas, camera, route, _routeLook(route), pulse: pulse);
    }
    canvas.restore();
  }

  /// What stands above the names and chips: populations, badges,
  /// bonuses and the hail.
  void renderMarks(Canvas canvas) {
    final scene = _scene;
    if (scene == null || driver.frame == null) return;
    final size = driver.frame!.box, pulse = _pulse;
    _markPainter.startFrame();
    _pickups.startFrame();
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _brightThenDimmed(canvas, size, ({required dimmed}) {
      _marks(canvas, scene, size, dimmed: dimmed, pulse: pulse);
      _paintPickups(canvas, scene, size, dimmed: dimmed);
    });
    final hail = _hailStart;
    if (hail != null && !look.reduceMotion) _markPainter.paintHail(canvas, size, (_time - hail) / _hailSeconds);
    canvas.restore();
  }

  /// Nothing pulses with reduce motion, nor while the game is paused.
  double get _pulse => look.reduceMotion || clock.value.paused
      ? 1
      : 0.7 + 0.3 * math.cos(2 * math.pi * _gameTime / (AppMotion.pulse.inMilliseconds / 1000));

  /// What a card or placement leaves in the background fades as one, not shape
  /// by shape.
  void _brightThenDimmed(Canvas canvas, Size size, void Function({required bool dimmed}) draw) {
    draw(dimmed: false);
    if (map.highlight.value.regions.isEmpty) return;
    canvas.saveLayer(Offset.zero & size, Paint()..color = const Color(0xFF000000).withValues(alpha: mapDimmed));
    draw(dimmed: true);
    canvas.restore();
  }

  Picture _recordGround(MapScene scene, Size size, MapCamera camera) {
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    _seaPainter.paint(canvas, size, camera, atlas);
    for (final route in scene.routes) {
      _routePainter.paintBridge(canvas, camera, route.path, _openness[route.path.id]!);
    }
    // The selected land lies over its neighbors.
    final selected = map.selected.value;
    for (final onTop in [false, true]) {
      for (final (i, land) in atlas.lands.indexed) {
        if ((land.id == selected) == onTop) _landPainter.paint(canvas, camera, land, _landLook(scene.lands[i]));
      }
    }
    for (final route in scene.routes) {
      _routePainter.paintFlood(canvas, camera, route.path, _openness[route.path.id]!);
    }
    for (final route in scene.routes) {
      if (route.change == RouteChange.none) _routePainter.paint(canvas, camera, route, _routeLook(route));
    }
    return recorder.endRecording();
  }

  LandLook _landLook(LandScene land) {
    final highlight = map.highlight.value, band = _bands[land.id]!;
    return LandLook(
      temperature: band.to,
      temperatureBefore: band.from,
      change: AppMotion.slowCurve.transform(band.progress),
      terrain: land.region.dials.terrain,
      effects: land.effects,
      selected: map.selected.value == land.id,
      canStart: canStartAt(highlight, land.id),
      pointedAt: isPointedAt(highlight, land.id),
      opacity: landOpacity(highlight, land.id),
      shift: shiftOf(land.id),
    );
  }

  /// How far [region] is pushed sideways by a shake.
  double shiftOf(RegionId region) => shaken.value?.$1 == region ? shaken.value!.$2 : 0;

  RouteLook _routeLook(RouteScene route) {
    final highlight = map.highlight.value, def = route.path.def, selected = map.selected.value;
    return RouteLook(
      touchesSelected: def.a == selected || def.b == selected,
      pointedAt: route.change != RouteChange.none && isPointedAt(highlight, def.a) && isPointedAt(highlight, def.b),
      opacity: routeOpacity(highlight, def),
    );
  }

  /// Who travels along the routes that are, or aren't, [dimmed].
  void _flows(Canvas canvas, MapScene scene, MapCamera camera, {required bool dimmed}) {
    final trip = _gameTime / (MapMotion.trip.inMilliseconds / 1000) % 1;
    for (final flow in scene.flows) {
      if ((routeOpacity(map.highlight.value, flow.path.def) < 1) != dimmed) continue;
      if (look.reduceMotion) {
        _markPainter.paintStillFlow(canvas, camera, flow);
      } else {
        _markPainter.paintFlow(canvas, camera, flow, trip);
      }
    }
  }

  /// The populations and the badge of every land that is, or isn't, [dimmed].
  void _marks(Canvas canvas, MapScene scene, Size size, {required bool dimmed, required double pulse}) {
    final highlight = map.highlight.value, view = (Offset.zero & size).inflate(MapSize.nameMinWidth);
    final hailBadges = _hailStart != null && look.reduceMotion, detail = labelScale.value.detail;
    for (final (i, land) in scene.lands.indexed) {
      if ((landOpacity(highlight, land.id) < 1) != dimmed) continue;
      final spots = spotsOf(atlas.lands[i]);
      canvas
        ..save()
        ..translate(shiftOf(land.id), 0);
      if (view.contains(spots.marks)) {
        _markPainter.paintLand(
          canvas,
          land,
          spots,
          progress: _tickProgress.clamp(0, 1),
          zoom: driver.pose.zoom,
          detail: detail,
          // Where life can start, the start tag or the panel tells the food, as far as it reaches.
          food: detail && !canStartAt(highlight, land.id),
          textScaler: look.textScaler,
          growth: AppMotion.slowCurve.transform(_appear),
        );
      }
      final badge = hailBadges ? const BadgeScene(burningHail, warned: false) : land.badge;
      if (badge != null) _markPainter.paintBadge(canvas, spots.badge, badge, look.textScaler, pulse: pulse);
      canvas.restore();
    }
  }

  /// The bonuses of the lands that are, or aren't, [dimmed].
  void _paintPickups(Canvas canvas, MapScene scene, Size size, {required bool dimmed}) {
    final box = Offset.zero & size, room = map.cover.value.deflateRect(box);
    for (final land in scene.lands) {
      if ((landOpacity(map.highlight.value, land.id) < 1) != dimmed || !_pickups.on(land.id)) continue;
      final spot = pickupSpot(land.id) + Offset(shiftOf(land.id), 0);
      // Nothing points at one that is out of sight.
      if (!box.inflate(MapSize.pickupSpread).contains(spot)) continue;
      _pickups.paint(
        canvas,
        land.id,
        spot,
        now: _time,
        progress: _tickProgress.clamp(0, 1),
        still: look.reduceMotion,
        room: room,
        textScaler: look.textScaler,
      );
    }
  }
}

/// Whether lands show their numbers, and the pt per map unit at zoom 1.
typedef LabelScale = ({bool detail, double fitScale});

/// The event that falls over the whole map (08 §4.7).
const EventId burningHail = EventId('burning_hail');

/// A land's temperature band changing color, [progress] 0..1 of the way.
final class _BandChange {
  _BandChange(this.from, this.to, this.progress);

  final int from, to;
  double progress;
}
