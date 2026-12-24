// The world as scenery behind the Title (08 §6.1): the map of an era that
// hasn't begun, with no names and nobody on it, drifting slowly sideways. The
// map's own drawing, held still: only the finished picture moves.

import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Simulation;

import '../app/app_scope.dart';
import '../app/game_controller.dart';
import '../app/map_controller.dart';
import '../app/map_geometry.dart';
import '../app/settings.dart';
import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'map_camera.dart';
import 'map_world.dart';
import 'world_map_game.dart';

final class WorldBackdrop extends StatefulWidget {
  const WorldBackdrop({super.key, required this.services, required this.cover});

  final AppServices services;

  /// What the game's chrome covers of its map: it decides the size of zoom 1.
  final EdgeInsets cover;

  @override
  State<WorldBackdrop> createState() => _WorldBackdropState();
}

final class _WorldBackdropState extends State<WorldBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(vsync: this, duration: AppMotion.titleDrift);

  // Its own map and clock: what the game shows or does never reaches it.
  final MapController _map = MapController();
  final ValueNotifier<ClockState> _stopped = ValueNotifier(const ClockState());
  late final ValueNotifier<Snapshot?> _world = ValueNotifier(_untouched(widget.services.content));

  WorldMapGame? _game;
  Future<void>? _loading;
  late BackdropPlace _place;

  @override
  void initState() {
    super.initState();
    widget.services.settings.addListener(_dress);
  }

  static Snapshot _untouched(ContentCatalog content) =>
      Simulation.newRun(content, NewRunParams(origin: content.origins.first.id, seed: 0)).snapshot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loading ??= loadMapGeometry(DefaultAssetBundle.of(context)).then(_build);
    _dress();
  }

  @override
  void didUpdateWidget(WorldBackdrop old) {
    super.didUpdateWidget(old);
    _dress();
  }

  void _build(MapGeometry geometry) {
    if (!mounted) return;
    final content = widget.services.content;
    setState(() {
      _game = WorldMapGame(
        atlas: MapWorld(geometry, content),
        content: content,
        snapshot: _world,
        clock: _stopped,
        map: _map,
        colors: GameColors.standard,
        origin: () => content.origins.first.id,
      );
      _dress();
    });
  }

  /// Fits the world to the screen, and drifts unless it should keep still:
  /// with reduce motion, and beside text so large that its column scrolls.
  void _dress() {
    final still = resolveReduceMotion(
          widget.services.settings.value,
          system: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
        ) ||
        MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    if (still) {
      _drift.reset();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
    final game = _game;
    if (game == null) return;
    _place = BackdropPlace(screen: MediaQuery.sizeOf(context), cover: widget.cover, world: game.atlas.size);
    _map.cover.value = _place.cover;
    game.look = MapLook(reduceMotion: still, pixelRatio: MediaQuery.devicePixelRatioOf(context));
  }

  @override
  void dispose() {
    widget.services.settings.removeListener(_dress);
    _drift.dispose();
    _world.dispose();
    _stopped.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) return const ColoredBox(color: AppColors.canvas, child: SizedBox.expand());
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          children: [
            Positioned.fromRect(
              rect: _place.box,
              child: AnimatedBuilder(
                animation: _drift,
                builder: (context, map) => Transform.translate(
                  offset: Offset(_place.drift * math.sin(2 * math.pi * _drift.value), 0),
                  child: map,
                ),
                child: GameWidget(game: game),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the backdrop's map goes on a [screen]: a box wider than it, so its
/// edges never show while it drifts, with the world larger than in the game
/// and to the right.
final class BackdropPlace {
  factory BackdropPlace({required Size screen, required EdgeInsets cover, required Size world}) {
    final scale = MapFrame(box: screen, cover: cover, world: world).fitScale * MapBackdrop.zoom;
    final lands = world * scale, drift = MapBackdrop.drift * scale;
    final center = screen.width * MapBackdrop.start + lands.width / 2;
    final half = [center, screen.width - center, lands.width / 2].reduce(math.max) + drift;
    final height = math.max(screen.height, lands.height);
    return BackdropPlace._(
      box: Rect.fromCenter(center: Offset(center, screen.height / 2), width: 2 * half, height: height),
      cover: EdgeInsets.symmetric(horizontal: half - lands.width / 2, vertical: (height - lands.height) / 2),
      drift: drift,
    );
  }

  const BackdropPlace._({required this.box, required this.cover, required this.drift});

  final Rect box;

  /// Leaves the lands' own rectangle free in the middle of [box].
  final EdgeInsets cover;

  /// In pt, to each side.
  final double drift;
}
