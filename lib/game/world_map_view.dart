// The world map as a widget: the Flame drawing, and above it the texts,
// chips, taps and screen-reader labels (05 §4, §8). Taps only set the
// selection; screens decide what a tap means.

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/map_controller.dart';
import '../app/settings.dart';
import '../l10n/app_localizations.dart';
import '../l10n/formats.dart';
import '../sim/sim.dart';
import '../theme/dial_chip.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import 'map_layout.dart';
import 'world_map_game.dart';

final class WorldMapView extends StatefulWidget {
  const WorldMapView({super.key, required this.services});

  final AppServices services;

  @override
  State<WorldMapView> createState() => _WorldMapViewState();
}

final class _WorldMapViewState extends State<WorldMapView> {
  late final WorldMapGame _game;
  bool _reduceMotion = false;
  String _language = 'en';
  TextScaler _textScaler = TextScaler.noScaling;

  AppServices get s => widget.services;

  @override
  void initState() {
    super.initState();
    _game = WorldMapGame(
      content: s.content,
      snapshot: s.controller.snapshot,
      clock: s.controller.clock,
      map: s.map,
      colors: GameColors.standard,
      reduceMotion: () => _reduceMotion,
      origin: () => s.controller.origin ?? s.content.origins.first.id,
      regionName: (id) => s.content.regionById[id]!.name.inLanguage(_language),
      textScaler: () => _textScaler,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = resolveReduceMotion(
      s.settings.value,
      system: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
    );
    _language = Localizations.localeOf(context).languageCode;
    _textScaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppSize.maxTextScaleHud);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = Formats(l10n);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = MapLayout(constraints.biggest, s.content.regions);
          if (s.map.layout.value?.$1 != constraints.biggest) {
            WidgetsBinding.instance.addPostFrameCallback((_) => s.map.layout.value = (constraints.biggest, layout.rects));
          }
          return Semantics(
            container: true,
            label: l10n.a11yMap('${s.content.regions.length}'),
            explicitChildNodes: true,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(child: GameWidget(game: _game)),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([s.controller.snapshot, s.map.highlight, s.map.shake]),
                    builder: (context, _) {
                      final snap = s.controller.snapshot.value;
                      if (snap == null) return const SizedBox.shrink();
                      final highlight = s.map.highlight.value;
                      return Stack(
                        children: [
                          for (final r in snap.regions)
                            Positioned.fromRect(
                              rect: layout.rects[r.id]!,
                              child: _Shake(
                                trigger: s.map.shake.value?.$1 == r.id ? s.map.shake.value!.$2 : 0,
                                still: _reduceMotion,
                                child: Opacity(
                                  opacity:
                                      highlight.kind == MapHighlightKind.startRegions &&
                                          !highlight.regions.contains(r.id)
                                      ? 0.4
                                      : 1,
                                  child: _RegionOverlay(
                                    region: r,
                                    def: s.content.regionById[r.id]!,
                                    content: s.content,
                                    formats: f,
                                    startHere:
                                        highlight.kind == MapHighlightKind.startRegions &&
                                        highlight.regions.contains(r.id),
                                    warnedHere: snap.events.any(
                                      (e) => e.phase == EventPhase.warned && e.target.hits(r.id),
                                    ),
                                    onTap: () => s.map.tap(r.id),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

final class _RegionOverlay extends StatelessWidget {
  const _RegionOverlay({
    required this.region,
    required this.def,
    required this.content,
    required this.formats,
    required this.startHere,
    required this.warnedHere,
    required this.onTap,
  });

  final bool warnedHere;
  final RegionView region;
  final RegionDef def;
  final ContentCatalog content;
  final Formats formats;
  final bool startHere;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = formats.l10n;
    final lang = l10n.localeName;
    final name = def.name.inLanguage(lang);
    final d = region.dials;
    final tempMoved = (d.temperature - d.normalTemperature).sign;
    final terrainMoved = (d.terrain - def.terrain).sign;
    final mine = region.populations.where((p) => p.species == SpeciesId.player).firstOrNull;
    final rivals = region.populations.where((p) => p.species != SpeciesId.player).length;
    // The game draws a badge for a warned or active event: leave it room.
    final badge = region.activeEvents.isNotEmpty || warnedHere;
    final label = l10n.a11yRegion(
      name,
      formats.temperature(d.temperature),
      formats.terrain(d.terrain),
      '${d.food}',
      mine == null
          ? l10n.a11yRegionNoneYours
          : l10n.a11yRegionYours(formats.population(mine.size), formats.fedBand(mine.fedBand)),
      l10n.a11yRegionRivals(rivals),
    );
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              left: AppSpace.m,
              top: 6,
              width: nameWidth(badge: badge),
              child: Text(name, style: AppType.mapName.copyWith(color: AppColors.textPrimary), maxLines: 2),
            ),
            Positioned(
              left: AppSpace.xs,
              right: AppSpace.xs,
              bottom: MapGeometry.chipFromBottom - MapGeometry.chipHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: DialChip(text: formats.temperature(d.temperature), moved: tempMoved),
                  ),
                  const SizedBox(width: 2),
                  DialChip(icon: GameIcon.terrain, text: '${d.terrain}', moved: terrainMoved),
                ],
              ),
            ),
            if (startHere)
              Align(
                alignment: const Alignment(0, 0.05),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Text(l10n.placementStartHere, style: AppType.chip.copyWith(color: AppColors.onAccent)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shakes its child sideways when [trigger] changes (the same motion as the
/// region's shape in the game).
final class _Shake extends StatefulWidget {
  const _Shake({required this.trigger, required this.still, required this.child});

  final int trigger;
  final bool still;
  final Widget child;

  @override
  State<_Shake> createState() => _ShakeState();
}

final class _ShakeState extends State<_Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (shakeSeconds * 1000).round()),
  );

  @override
  void didUpdateWidget(_Shake old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.trigger != 0 && !widget.still) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(_c.isAnimating ? shakeOffset(_c.value * shakeSeconds) : 0, 0), child: child),
    child: widget.child,
  );
}
