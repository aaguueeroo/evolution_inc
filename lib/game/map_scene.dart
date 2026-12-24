// What the map shows of a snapshot (08 §4), worked out once per snapshot and
// not once per frame: each land's look, its populations, its badge, the state
// of each route and who travels along it.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import '../app/map_controller.dart';
import '../sim/sim.dart';
import '../theme/map_tokens.dart';
import 'map_world.dart';

/// A flow shows as moving marks when this many units arrive in one tick.
const double visibleFlowUnits = 0.2;

/// The events that change how a whole land looks while they last.
enum LandEffect {
  drought('drought'),
  bloom('mineral_bloom'),
  eruption('eruption'),
  blight('blight');

  const LandEffect(this.event);

  final String event;
}

/// The event of the badge on a land: the newest of [count].
final class BadgeScene {
  const BadgeScene(this.event, {required this.warned, this.count = 1});

  final EventId event;

  /// Coming next epoch; otherwise happening now.
  final bool warned;
  final int count;
}

final class MarkScene {
  MarkScene(this.species, {required this.from, required this.to, this.fedBand = FedBand.thriving});

  final SpeciesId species;

  /// The size shown when this snapshot came, and the snapshot's.
  final double from, to;
  final FedBand fedBand;

  double size(double progress) => lerpDouble(from, to, progress)!;

  /// How much of a mark it is, 0..1: less while its population comes or goes.
  double presence(double progress) => lerpDouble(from > 0 ? 1 : 0, to > 0 ? 1 : 0, progress)!;
}

final class LandScene {
  LandScene({
    required this.region,
    required this.effects,
    required this.badge,
    required this.marks,
  });

  final RegionView region;
  final Set<LandEffect> effects;
  final BadgeScene? badge;

  /// The player first, then the rivals in content order.
  final List<MarkScene> marks;

  RegionId get id => region.id;
  double get stockShare => region.capacity <= 0 ? 0 : (region.stock / region.capacity).clamp(0.0, 1.0);
}

/// What a warned event will do to a route next epoch.
enum RouteChange { none, opens, closes }

final class RouteScene {
  const RouteScene(this.path, {required this.open, required this.change});

  final RoutePath path;
  final bool open;
  final RouteChange change;
}

/// A species moving along a route.
final class FlowScene {
  const FlowScene(this.path, this.species, {required this.forward});

  final RoutePath path;
  final SpeciesId species;

  /// From the route's land a to its land b.
  final bool forward;
}

final class MapScene {
  MapScene._({required this.lands, required this.routes, required this.flows});

  /// The scene of [snapshot]. Populations start at the size [before] showed at
  /// [progress], and grow from there.
  factory MapScene.of(Snapshot snapshot, MapWorld world, ContentCatalog content, {MapScene? before, double progress = 1}) {
    final species = [SpeciesId.player, for (final r in content.rivals) SpeciesId(r.id.value)];
    final byRegion = {for (final r in snapshot.regions) r.id: r};
    return MapScene._(
      lands: [
        for (final (i, land) in world.lands.indexed)
          _land(byRegion[land.id]!, snapshot, species, before?.lands[i].marks ?? const [], progress),
      ],
      routes: [
        for (final r in snapshot.routes)
          RouteScene(world.routeById[r.id]!, open: r.open, change: _change(snapshot, r)),
      ],
      flows: [
        for (final r in snapshot.regions)
          for (final p in r.populations)
            for (final cause in p.lastTick)
              if (cause.kind == CauseKind.migrationIn && cause.amount >= visibleFlowUnits && cause.ref != null)
                if (world.routeBetween(RegionId(cause.ref!), r.id) case final path?)
                  FlowScene(path, p.species, forward: path.def.b == r.id),
      ],
    );
  }

  /// In content order, like [routes].
  final List<LandScene> lands;
  final List<RouteScene> routes;
  final List<FlowScene> flows;

  static LandScene _land(RegionView r, Snapshot s, List<SpeciesId> species, List<MarkScene> before, double progress) {
    double shown(SpeciesId sp) => before.where((m) => m.species == sp).firstOrNull?.size(progress) ?? 0;
    final populations = {for (final p in r.populations) p.species: p};
    return LandScene(
      region: r,
      effects: {
        for (final e in LandEffect.values)
          if (r.activeEvents.any((id) => id.value == e.event)) e,
      },
      badge: _badge(s, r.id),
      marks: [
        for (final sp in species)
          if (populations[sp] case final p?)
            MarkScene(sp, from: shown(sp), to: p.size, fedBand: p.fedBand)
          else if (shown(sp) > 0)
            MarkScene(sp, from: shown(sp), to: 0),
      ],
    );
  }

  static BadgeScene? _badge(Snapshot s, RegionId region) {
    EventView? newest;
    var count = 0;
    for (final e in s.events) {
      if (!e.target.hits(region)) continue;
      count++;
      if (newest == null || e.instance > newest.instance) newest = e;
    }
    return newest == null ? null : BadgeScene(newest.event, warned: newest.phase == EventPhase.warned, count: count);
  }

  static RouteChange _change(Snapshot s, RouteView route) {
    final warned = s.events.any((e) => e.phase == EventPhase.warned && e.target.route == route.id);
    if (!warned) return RouteChange.none;
    return route.open ? RouteChange.closes : RouteChange.opens;
  }
}

/// How bright [region] is under [highlight]: what a card or placement doesn't
/// point at stays in the background (§4.6).
double landOpacity(MapHighlight highlight, RegionId region) =>
    highlight.regions.isEmpty || highlight.regions.contains(region) ? 1 : mapDimmed;

/// A route is as bright as the dimmer of its two lands.
double routeOpacity(MapHighlight highlight, RouteDef route) =>
    math.min(landOpacity(highlight, route.a), landOpacity(highlight, route.b));

bool canStartAt(MapHighlight highlight, RegionId region) =>
    highlight.kind == MapHighlightKind.startRegions && highlight.regions.contains(region);

bool isPointedAt(MapHighlight highlight, RegionId region) =>
    highlight.kind == MapHighlightKind.regions && highlight.outlined && highlight.regions.contains(region);
