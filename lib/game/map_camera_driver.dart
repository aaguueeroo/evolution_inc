// The camera in time (08 §3): it moves with the player's hands, answers the
// requests of the screens, and makes room for their panels. Everything it
// publishes, it publishes from [update]: requests may come while the screens
// are building, when nothing may be notified.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show EdgeInsets, Offset, Rect, Size;

import '../app/map_controller.dart';
import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'map_camera.dart';
import 'map_world.dart';

final class MapCameraDriver {
  MapCameraDriver({
    required this.map,
    required this.world,
    required this.reduceMotion,
    required this.mainRegion,
    required this.wake,
  }) {
    map.cover.addListener(_onCover);
    map.selected.addListener(_makeRoom);
    map.camera.addListener(_onRequest);
  }

  final MapController map;
  final MapWorld world;
  final bool Function() reduceMotion;

  /// Where the player's largest population is.
  final RegionId? Function() mainRegion;

  /// Asks for [update] calls: something has to move or be published.
  final void Function() wake;

  final _Signal _moved = _Signal();

  /// Told on every frame in which the view changed.
  Listenable get moved => _moved;

  MapFrame? _frame;
  late MapPose _pose;

  /// Where the camera is going, or is.
  late MapPose _target;

  MapPose? _from;
  double _progress = 1;
  Duration _duration = AppMotion.medium;
  Offset _velocity = Offset.zero;

  bool _held = false;
  late MapPose _pulled;
  late MapPose _heldFrom;

  // Moves made for a panel, a selection or a card are visits: when nothing
  // asks for them any more, the camera goes back to where it was, unless the
  // player (or a request to stay) moved it meanwhile. A card can come and go
  // while a panel is open, so each keeps its own way back.
  bool _visiting = false;
  MapPose? _beforePanel;
  FrameRegions? _framing;
  MapPose? _beforeCard;

  /// A request came before the map had a size.
  bool _waiting = false;

  bool _changed = false;
  bool _settled = false;

  /// Null until the map has a size.
  MapFrame? get frame => _frame;
  MapPose get pose => _pose;

  /// The view of this frame.
  MapCamera get camera => _frame!.camera(_pose);

  void dispose() {
    map.cover.removeListener(_onCover);
    map.selected.removeListener(_makeRoom);
    map.camera.removeListener(_onRequest);
    _moved.dispose();
  }

  // ------------------------------------------------------------ the screens

  /// The map's box; the first one starts at the whole world.
  void resize(Size box) {
    if (_frame?.box == box) return;
    final first = _frame == null;
    _setFrame(box, map.cover.value);
    if (first) _pose = _target = _frame!.home;
    _makeRoom();
    if (_waiting) _onRequest();
    _jump(_target);
  }

  void _setFrame(Size box, EdgeInsets cover) {
    _frame = MapFrame(box: box, cover: cover, world: world.size, heartland: world.heartland);
    _touch();
  }

  void _onCover() {
    if (_frame == null) return;
    _setFrame(_frame!.box, map.cover.value);
    _makeRoom();
  }

  /// Brings what the screens point at into the free area, or takes the camera
  /// back when they no longer do. [from] is the view to start from, when it
  /// isn't where the camera is going.
  void _makeRoom([MapPose? from]) {
    final frame = _frame;
    if (frame == null) return;
    final selected = map.selected.value, framing = _framing;
    final visit = selected != null || framing != null || frame.panelOpen;
    final start = from ?? _target;
    if (!visit) {
      final back = _beforePanel ?? start;
      _visiting = false;
      _beforePanel = null;
      _go(frame.rest(back));
      return;
    }
    if (!_visiting) _beforePanel = _beforeCard ?? start;
    _visiting = true;
    final area = framing == null ? null : world.boundsOfAll(framing.regions);
    if (area != null) {
      _go(_framed(frame, start, area, framing!.minZoom));
    } else {
      _go(selected == null ? frame.rest(start) : _showing(selected, start));
    }
  }

  /// [area] in view, within the limits: a whole world left off its place by a
  /// panel that has closed goes back to it.
  MapPose _framed(MapFrame frame, MapPose from, Rect area, double minZoom) {
    final view = frame.framing(from, area, minZoom: minZoom);
    return view.zoom < 1 ? view : frame.clamp(view);
  }

  MapPose _showing(RegionId region, MapPose from) {
    final land = world.byId[region]!;
    return _frame!.rest(_frame!.intoView(from, land.bounds, label: land.geometry.label));
  }

  void _onRequest() {
    final request = map.camera.value?.$1, frame = _frame;
    _waiting = frame == null;
    if (request == null || frame == null) return;
    // What a screen asks for wins over a finger still on the map.
    if (request is! ReleaseFrame) _held = false;
    final selected = map.selected.value;
    switch (request) {
      case ShowWholeWorld():
        _showWholeWorld();
      case ZoomIn():
        final region = selected ?? mainRegion();
        final center = region == null ? frame.home.center : world.byId[region]!.bounds.center;
        _stay(frame.centeredOn(center, MapCameraSize.closeZoom));
      case FrameRegions(:final regions, :final minZoom, restore: false):
        final area = world.boundsOfAll(regions);
        if (area != null) {
          _stay(_framed(frame, _target, area, minZoom));
        }
      case FrameRegions():
        if (_framing == null) _beforeCard = _target;
        _framing = request;
        _makeRoom();
      case ReleaseFrame():
        if (_framing == null) return;
        final back = _beforeCard;
        _framing = _beforeCard = null;
        _makeRoom(back);
      case ResetCamera():
        _framing = null;
        _visiting = false;
        _beforePanel = _beforeCard = null;
        _jump(frame.home);
    }
  }

  /// A move that isn't undone when a panel or a card closes.
  void _stay(MapPose pose, {Duration duration = AppMotion.medium}) {
    _beforePanel = _beforeCard = null;
    _go(pose, duration: duration);
  }

  void _showWholeWorld() {
    final selected = map.selected.value, home = _frame!.home;
    _stay(selected == null ? home : _showing(selected, home));
    // The whole world is where a panel's closing leaves the camera.
    if (_visiting) _beforePanel = home;
  }

  // -------------------------------------------------------------- the hands

  void hold() {
    if (_frame == null) return;
    _held = true;
    _beforePanel = _beforeCard = null;
    _from = null;
    _velocity = Offset.zero;
    _pulled = _target = _heldFrom = _pose;
  }

  /// The fingers moved by [by] and are round [focus]; [spread] is how far
  /// apart they are against the start.
  void pull(Offset focus, Offset by, double spread) {
    final frame = _frame;
    if (frame == null || !_held) return;
    final zoom = (_heldFrom.zoom * spread).clamp(math.min<double>(1, _heldFrom.zoom), MapCameraSize.maxZoom);
    final to = frame.zoomAround(frame.panBy(_pulled, by), focus, zoom);
    final shown = frame.pulled(to);
    // Only the give at zoom 1 remembers how far the finger went: at a limit,
    // turning back moves the map at once.
    _pulled = shown == frame.clamp(to) ? shown : to;
    _pose = _target = shown;
    _from = null;
    _touch();
  }

  /// A finger down stops the map where it is.
  void stop() => _velocity = Offset.zero;

  /// The fingers left with [velocity], in pt a second.
  /// Zero after a pinch: the fingers never leave at once, and the speed of
  /// the last one says nothing about the map.
  void release(Offset velocity) {
    final frame = _frame;
    if (frame == null || !_held) return;
    _held = false;
    final rest = frame.rest(_pose);
    // The give of a map that is all in view moves nothing.
    if (rest != _heldFrom) map.playerMoves.value++;
    if (rest != _pose) {
      _go(rest);
    } else if (!reduceMotion() && velocity.distance > _slowest) {
      _velocity = velocity;
    }
    _touch();
  }

  /// A mouse wheel turned by [delta] at [focus].
  void wheel(Offset focus, double delta) {
    final frame = _frame;
    if (frame == null || _held) return;
    map.playerMoves.value++;
    final zoom = (_target.zoom * math.exp(-delta * _wheelZoom)).clamp(1.0, MapCameraSize.maxZoom);
    _stay(frame.rest(frame.zoomAround(_target, focus, zoom)), duration: AppMotion.fast);
  }

  /// A double tap on [point] of the map (in its units). The first tap may have
  /// moved the camera, so the place on the screen says nothing: the point stays
  /// where the camera was taking it, inside the free area.
  void doubleTap(Offset point) {
    final frame = _frame;
    if (frame == null) return;
    map.playerMoves.value++;
    if (_target.zoom > MapCameraSize.wholeWorldUpTo) {
      _showWholeWorld();
    } else {
      _stay(frame.closeUp(_target, point));
    }
  }

  // ------------------------------------------------------------------- time

  static const _slowest = 40.0; // pt a second
  static const _friction = 4.5; // a second
  static const _wheelZoom = 0.003; // a pt of wheel

  void _touch() {
    _changed = true;
    _settled = false;
    wake();
  }

  void _jump(MapPose pose) {
    _pose = _target = pose;
    _from = null;
    _velocity = Offset.zero;
    _touch();
  }

  void _go(MapPose pose, {Duration duration = AppMotion.medium}) {
    if (reduceMotion()) return _jump(pose);
    if (pose == _target && _from != null) return; // On its way there.
    _velocity = Offset.zero;
    _target = pose;
    if (pose == _pose) {
      _from = null;
      return;
    }
    _from = _pose;
    _progress = 0;
    _duration = duration;
    _touch();
  }

  /// Moves the camera by [dt] seconds and publishes what changed. True while
  /// it still moves.
  bool update(double dt) {
    final frame = _frame;
    if (frame == null) return false;
    final from = _from;
    if (from != null) {
      _progress = math.min(1, _progress + dt / (_duration.inMicroseconds / Duration.microsecondsPerSecond));
      _pose = _progress == 1 ? _target : frame.lerp(from, _target, AppMotion.mediumCurve.transform(_progress));
      if (_progress == 1) _from = null;
      _changed = true;
    } else if (_velocity != Offset.zero) {
      final to = frame.clamp(frame.panBy(_pose, _velocity * dt));
      _velocity *= math.exp(-_friction * dt);
      if (dt > 0 && (to == _pose || _velocity.distance < _slowest)) _velocity = Offset.zero;
      _pose = _target = to;
      _changed = true;
    }
    final moving = _held || _from != null || _velocity != Offset.zero;
    if (_changed) {
      _changed = false;
      map.zoom.value = _pose.zoom;
      _moved.tell();
    }
    if (!moving && !_settled) {
      _settled = true;
      publishLayout();
    }
    return moving;
  }

  void publishLayout() {
    final frame = _frame;
    if (frame == null) return;
    map.layout.value = (frame.box, {for (final l in world.lands) l.id: _boundsOnScreen(l)});
  }

  Rect _boundsOnScreen(Land land) => camera.rectToScreen(land.bounds);
}

final class _Signal extends ChangeNotifier {
  void tell() => notifyListeners();
}
