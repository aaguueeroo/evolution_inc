// The world map as a widget: the Flame drawing, the names and chips over it,
// the player's hands on it, and its screen-reader list of regions (08 §3,
// §7.3). A tap only sets the selection; screens decide what it means.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../app/app_scope.dart';
import '../app/map_controller.dart';
import '../app/map_geometry.dart';
import '../app/settings.dart';
import '../app/start_advice.dart';
import '../l10n/app_localizations.dart';
import '../l10n/formats.dart';
import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'map_fonts.dart';
import 'map_labels.dart';
import 'map_marks.dart';
import 'map_scene.dart';
import 'map_world.dart';
import 'pickup_marks.dart';
import 'quiet_game.dart';
import 'start_tag.dart';
import 'world_map_game.dart';

final class WorldMapView extends StatefulWidget {
  const WorldMapView({super.key, required this.services});

  final AppServices services;

  @override
  State<WorldMapView> createState() => _WorldMapViewState();
}

final class _WorldMapViewState extends State<WorldMapView> {
  /// Null only until the geometry is loaded; the app loads it at start.
  WorldMapGame? _game;
  Future<void>? _loading;
  late final StreamSubscription<SimEvent> _events;

  /// What a screen reader is told now, where the platform takes no
  /// announcements (Android); for a moment, or it would be told again when the
  /// map comes back from under another screen.
  final ValueNotifier<List<String>> _said = ValueNotifier(const []);
  Timer? _hush;

  static const _tipSeen = 'pickup';

  AppServices get s => widget.services;

  @override
  void initState() {
    super.initState();
    _events = s.controller.events.listen(_onEvent);
    s.settings.addListener(_dress);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loading ??= loadMapGeometry(DefaultAssetBundle.of(context)).then(_build);
    _dress();
  }

  void _build(MapGeometry geometry) {
    if (!mounted) return;
    setState(() {
      _game = WorldMapGame(
        atlas: MapWorld(geometry, s.content),
        content: s.content,
        snapshot: s.controller.snapshot,
        clock: s.controller.clock,
        map: s.map,
        colors: GameColors.standard,
        origin: () => s.controller.origin ?? s.content.origins.first.id,
      );
      _dress();
    });
    s.map.pickupAt = _pickupAt;
  }

  bool _pickupAt(Offset point) {
    final box = context.findRenderObject();
    return _game!.driver.frame != null && box is RenderBox && _game!.pickupAt(box.globalToLocal(point)) != null;
  }

  /// Gives the game the app's texts and settings.
  void _dress() {
    if (_game == null) return;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppSize.maxTextScaleHud);
    final fonts = MapFonts(DefaultTextStyle.of(context).style);
    final l10n = AppLocalizations.of(context), formats = Formats(l10n);
    _game!.look = MapLook(
      reduceMotion: resolveReduceMotion(
        s.settings.value,
        system: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      ),
      textScaler: scaler,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      fonts: fonts,
      sizeText: formats.population,
      nameFit: NameFits(fonts, scaler, _nameOf).of,
      pickups: PickupLook(
        gainText: (ep) => l10n.pickupGain(formats.whole(ep)),
        tip: s.settings.value.hintsSeen.contains(_tipSeen) ? null : l10n.pickupFirstTip,
        tipStyle: fonts.pickupTip,
      ),
    );
  }

  String _nameOf(RegionId region) =>
      s.content.regionById[region]!.name.inLanguage(Localizations.localeOf(context).languageCode);

  /// What no snapshot shows: the hail is over in one tick, and how a bonus
  /// went away.
  void _onEvent(SimEvent e) {
    switch (e) {
      case EventStarted(event: burningHail):
        _game?.hail();
      case PickupCollected():
        _pickupLeft(e);
        _say(AppLocalizations.of(context).a11yPickupCollected(e.value.round()));
      case PickupAppeared():
        _say(_RegionList.pickupLabel(Formats(AppLocalizations.of(context)), _nameOf, e.kind, e.region, e.value));
      case PickupExpired():
        _pickupLeft(e);
      default:
        break;
    }
  }

  /// Tells a screen reader once.
  void _say(String text) {
    if (MediaQuery.supportsAnnounceOf(context)) {
      unawaited(SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context)));
      return;
    }
    _said.value = [..._said.value, text];
    _hush?.cancel();
    _hush = Timer(MapMotion.pickupStill, () => _said.value = const []);
  }

  void _pickupLeft(PickupEvent e) {
    _game?.pickupLeft(e);
    // Its tip shows under the first one ever, until that one is gone.
    if (_game == null || s.settings.value.hintsSeen.contains(_tipSeen)) return;
    s.settings.update((v) => v.copyWith(hintsSeen: {...v.hintsSeen, _tipSeen}));
  }

  @override
  void dispose() {
    _events.cancel();
    _hush?.cancel();
    _said.dispose();
    s.settings.removeListener(_dress);
    if (s.map.pickupAt == _pickupAt) s.map.pickupAt = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) return const ColoredBox(color: AppColors.canvas, child: SizedBox.expand());
    final l10n = AppLocalizations.of(context), formats = Formats(l10n);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: Semantics(
        container: true,
        label: l10n.a11yMap('${s.content.regions.length}'),
        explicitChildNodes: true,
        child: _Hands(
          game: game,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(child: QuietGame(game: game)),
              ExcludeSemantics(
                child: RepaintBoundary(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      s.controller.snapshot,
                      s.map.highlight,
                      s.map.selected,
                      game.labelScale,
                    ]),
                    builder: (context, _) => switch (s.controller.snapshot.value) {
                      null => const SizedBox.shrink(),
                      final snapshot => MapLabels(game: game, snapshot: snapshot, formats: formats, nameOf: _nameOf),
                    },
                  ),
                ),
              ),
              IgnorePointer(child: ExcludeSemantics(child: MapMarks(game: game))),
              ListenableBuilder(
                listenable: Listenable.merge([s.controller.snapshot, s.map.highlight, s.map.layout]),
                builder: (context, _) => _RegionList(services: s, game: game, formats: formats, nameOf: _nameOf),
              ),
              Positioned(
                left: 0,
                top: 0,
                width: 1,
                height: 1,
                child: ValueListenableBuilder(
                  valueListenable: _said,
                  builder: (context, said, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final text in said) Semantics(liveRegion: true, label: text, child: const SizedBox.expand()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The player's hands: drag, pinch, tap, double tap and the mouse wheel.
final class _Hands extends StatefulWidget {
  const _Hands({required this.game, required this.child});

  final WorldMapGame game;
  final Widget child;

  @override
  State<_Hands> createState() => _HandsState();
}

final class _HandsState extends State<_Hands> {
  WorldMapGame get _game => widget.game;

  // A tap selects at once; a second one soon after, and near, zooms. (A
  // double-tap recognizer would hold every tap back until it is sure.) What
  // a tap means is settled when its finger lands.
  _Tap? _first;
  _Meaning _meaning = const _OnMap();

  /// When the last finger left.
  Duration _up = Duration.zero;

  /// Closes the wait for a second tap in what is over the map. Whether a tap
  /// is one, only the times of the touches say.
  Timer? _noSecondTap;

  int _fingers = 0;

  /// Whether two fingers have been down since the first one landed. They never
  /// leave at the same instant, so what the last one does isn't a drag; nor a
  /// tap.
  bool _pinched = false;

  @override
  void dispose() {
    _awaitSecondTap(null);
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    _fingers++;
    _pinched = _fingers > 1;
    _game.driver.stop();
    if (!_pinched) _meaning = _meaningOf(event);
    _first = null;
    _awaitSecondTap(null);
  }

  void _onUp(PointerEvent event) {
    _fingers--;
    _up = event.timeStamp;
  }

  _Meaning _meaningOf(PointerDownEvent event) {
    if (_game.driver.frame == null) return const _OnNothing();
    final at = event.localPosition;
    final pickup = _game.pickupAt(at);
    if (pickup != null) return _OnPickup(pickup);
    final first = _first;
    final second =
        first != null && event.timeStamp - first.up <= kDoubleTapTimeout && (at - first.at).distance < MapCameraSize.doubleTapReach;
    // More taps on a bonus just taken mean nothing: not its land, not a zoom.
    if (_game.pickupFadesAt(at) || (second && first.on == null)) return const _OnNothing();
    return second ? _SecondTap(first.on!) : const _OnMap();
  }

  void _onTap(TapUpDetails details) {
    if (_pinched) return;
    final at = details.localPosition;
    switch (_meaning) {
      case _SecondTap(:final on):
        _game.driver.doubleTap(on);
      case _OnPickup(:final id):
        _first = _Tap(_up, at, null);
        _game.map.tapPickup(id);
      case _OnNothing():
        _first = _Tap(_up, at, null);
      case _OnMap():
        _first = _Tap(_up, at, _game.driver.camera.toWorld(at));
        _awaitSecondTap(details.globalPosition);
        final region = startTagAt(context, details.globalPosition) ?? _game.landAt(at);
        region == null ? _game.map.tapSea() : _game.map.tap(region);
    }
  }

  void _awaitSecondTap(Offset? at) {
    _noSecondTap?.cancel();
    _game.map.secondTapAt = at;
    if (at != null) _noSecondTap = Timer(kDoubleTapTimeout, () => _game.map.secondTapAt = null);
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (e) => _game.driver.wheel(e.localPosition, (e as PointerScrollEvent).scrollDelta.dy),
    );
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _onDown,
    onPointerUp: _onUp,
    onPointerCancel: _onUp,
    onPointerSignal: _onSignal,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: _onTap,
      onScaleStart: (_) => _game.driver.hold(),
      onScaleUpdate: (d) => _game.driver.pull(d.localFocalPoint, d.focalPointDelta, d.scale),
      onScaleEnd: (d) => _game.driver.release(_pinched ? Offset.zero : d.velocity.pixelsPerSecond),
      child: widget.child,
    ),
  );
}

/// A tap that a second one may follow: when its finger left, and where.
final class _Tap {
  const _Tap(this.up, this.at, this.on);

  final Duration up;
  final Offset at;

  /// The place of the map under it, which may move the camera; null when it
  /// was for a bonus.
  final Offset? on;
}

/// What a touch is for, if it ends as a tap.
sealed class _Meaning {
  const _Meaning();
}

/// The land, or the sea, under it.
final class _OnMap extends _Meaning {
  const _OnMap();
}

/// A bonus, still there or not when the finger leaves.
final class _OnPickup extends _Meaning {
  const _OnPickup(this.id);

  final int id;
}

/// The second of a double tap that began [on] this point of the map.
final class _SecondTap extends _Meaning {
  const _SecondTap(this.on);

  final Offset on;
}

/// A bonus that has just gone.
final class _OnNothing extends _Meaning {
  const _OnNothing();
}

/// The regions as buttons for a screen reader, in content order. A land out of
/// sight stays in the list, at the map's edge: choosing it brings it into view.
/// Its bonus, if any, follows it.
final class _RegionList extends StatelessWidget {
  const _RegionList({required this.services, required this.game, required this.formats, required this.nameOf});

  final AppServices services;
  final WorldMapGame game;
  final Formats formats;
  final String Function(RegionId region) nameOf;

  @override
  Widget build(BuildContext context) {
    final snapshot = services.controller.snapshot.value, layout = services.map.layout.value;
    // The layout may still be another map's, which this one replaces.
    if (snapshot == null || layout == null || game.driver.frame == null) return const SizedBox.shrink();
    final (box, lands) = layout;
    final highlight = services.map.highlight.value;
    final placing = highlight.kind == MapHighlightKind.startRegions;
    return Stack(
      children: [
        for (final (i, region) in snapshot.regions.indexed)
          Positioned.fromRect(
            rect: _inside(box, lands[region.id]!),
            child: Semantics(
              button: true,
              enabled: placing ? canStartAt(highlight, region.id) : null,
              // While placing life, where it can start comes first.
              sortKey: OrdinalSortKey((placing && !canStartAt(highlight, region.id) ? snapshot.regions.length : 0) + i.toDouble()),
              label: placing ? _startLabel(region, snapshot.startRegions, best: highlight.best == region.id) : _label(region),
              onTap: () => services.map.tap(region.id),
              child: const SizedBox.expand(),
            ),
          ),
        for (final pickup in snapshot.pickups)
          Positioned.fromRect(
            key: ValueKey(pickup.id),
            rect: _inside(box, Rect.fromCircle(center: game.pickupSpot(pickup.region), radius: MapSize.pickupTouch / 2)),
            child: Semantics(
              button: true,
              sortKey: OrdinalSortKey(snapshot.regions.indexWhere((r) => r.id == pickup.region) + 0.5),
              label: pickupLabel(formats, nameOf, pickup.kind, pickup.region, pickup.value),
              onTap: () => services.map.tapPickup(pickup.id),
              child: const SizedBox.expand(),
            ),
          ),
      ],
    );
  }

  static Rect _inside(Size box, Rect land) {
    const least = AppSize.touchTarget;
    final left = land.left.clamp(0.0, math.max<double>(0, box.width - least));
    final top = land.top.clamp(0.0, math.max<double>(0, box.height - least));
    return Rect.fromLTRB(
      left,
      top,
      math.max(left + least, math.min(land.right, box.width)),
      math.max(top + least, math.min(land.bottom, box.height)),
    );
  }

  /// A bonus, as a screen reader says it.
  static String pickupLabel(Formats f, String Function(RegionId) nameOf, PickupKind kind, RegionId region, double value) {
    final label = switch (kind) {
      PickupKind.naturalSelection => f.l10n.a11yPickup,
      PickupKind.newRegion => f.l10n.a11yPickupSettled,
    };
    return label(nameOf(region), value.round());
  }

  String _startLabel(RegionView region, List<StartRegionView> starts, {required bool best}) {
    final l10n = formats.l10n, start = starts.where((r) => r.region == region.id).firstOrNull;
    if (start == null) return l10n.a11yRegionNotStart(nameOf(region.id));
    return l10n.a11yRegionStart(
      nameOf(region.id),
      '$best',
      formats.temperature(region.dials.temperature),
      formats.terrain(region.dials.terrain),
      switch (start.startFit) {
        StartFit.good => l10n.a11yFitGood,
        StartFit.hot => l10n.a11yFitHot,
        StartFit.cold => l10n.a11yFitCold,
      },
      '${region.dials.food}',
      formats.percent(start.reach),
    );
  }

  String _label(RegionView region) {
    final l10n = formats.l10n;
    final mine = region.populations.where((p) => p.species == SpeciesId.player).firstOrNull;
    return l10n.a11yRegion(
      nameOf(region.id),
      formats.temperature(region.dials.temperature),
      formats.terrain(region.dials.terrain),
      '${region.dials.food}',
      mine == null
          ? l10n.a11yRegionNoneYours
          : l10n.a11yRegionYours(formats.population(mine.size), formats.fedBand(mine.fedBand)),
      l10n.a11yRegionRivals(region.populations.where((p) => p.species != SpeciesId.player).length),
    );
  }
}
