// The names and chips on the lands (08 §4.3): widgets that keep their size
// and are placed when the map paints, so moving the camera neither rebuilds
// nor lays out anything.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/map_controller.dart';
import '../app/map_shapes.dart';
import '../l10n/formats.dart';
import '../sim/sim.dart';
import '../theme/icons.dart';
import '../theme/map_tokens.dart';
import '../theme/tokens.dart';
import 'land_spots.dart';
import 'map_fonts.dart';
import 'map_scene.dart';
import 'map_world.dart';
import 'start_tag.dart';
import 'world_map_game.dart';

/// The width a name may take: its land's at zoom 1 (or at the zoom where
/// names grow), up to the badge and the bonus beside it, and never less than
/// every shipped name needs.
double nameRoom(Land land, LabelScale scale) {
  final ptPerUnit = scale.fitScale * (scale.detail ? MapCameraSize.detailZoom : 1), geometry = land.geometry;
  // From the name's middle to the disc beside it, on a line of large text.
  double upTo(Offset disc, double radius) {
    final away = (disc - geometry.label) * ptPerUnit;
    final off = math.max<double>(0, away.dy.abs() - MapSize.nameLineHalf * AppSize.maxTextScaleHud);
    return off >= radius ? double.infinity : away.dx.abs() - math.sqrt(radius * radius - off * off);
  }

  final half = [
    land.nameRoom * ptPerUnit / 2,
    upTo(geometry.badge, MapSize.badge),
    upTo(geometry.pickup, MapSize.pickupRing),
  ].reduce(math.min);
  return math.max(MapSize.nameMinWidth, 2 * half);
}

/// Measures names once.
final class NameFits {
  NameFits(this.fonts, this.scaler, this.nameOf);

  final MapFonts fonts;
  final TextScaler scaler;
  final String Function(RegionId region) nameOf;
  final Map<(RegionId, LabelScale), NameFit> _fits = {};

  /// How a name stands: its lines, and the size they take.
  NameFit of(Land land, LabelScale scale) => _fits[(land.id, scale)] ??= _measure(land, scale);

  NameFit _measure(Land land, LabelScale scale) {
    final painter = TextPainter(
      text: TextSpan(text: nameOf(land.id), style: (scale.detail ? fonts.nameZoomed : fonts.name).text),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      textWidthBasis: TextWidthBasis.longestLine,
      maxLines: 2,
    )..layout(maxWidth: nameRoom(land, scale));
    final fit = (lines: painter.computeLineMetrics().length.clamp(1, 2), size: painter.size);
    painter.dispose();
    return fit;
  }
}

final class MapLabels extends StatelessWidget {
  const MapLabels({super.key, required this.game, required this.snapshot, required this.formats, required this.nameOf});

  final WorldMapGame game;
  final Snapshot snapshot;
  final Formats formats;
  final String Function(RegionId region) nameOf;

  @override
  Widget build(BuildContext context) {
    final scale = game.labelScale.value, fonts = game.look.fonts;
    final highlight = game.map.highlight.value, selected = game.map.selected.value;
    // Big text leaves the chip no room for its thermometer.
    final roomy = game.look.textScaler.scale(1) < 1.2;
    final labels = <(Land, _Spot, Widget)>[], tags = <(Land, _Spot, Widget)>[];
    for (final land in game.atlas.lands) {
      final region = snapshot.regions.firstWhere((r) => r.id == land.id), dials = region.dials;
      labels
        ..add((
          land,
          _Spot.name,
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: nameRoom(land, scale)),
            child: _HaloText(nameOf(land.id), scale.detail ? fonts.nameZoomed : fonts.name),
          ),
        ))
        ..add((
          land,
          _Spot.chip,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: MapSize.chipGap,
            children: [
              _MapChip(
                icon: roomy ? GameIcon.temperature : null,
                text: formats.temperature(dials.temperature),
                moved: (dials.temperature - dials.normalTemperature).sign,
                style: fonts.chip,
              ),
              if (scale.detail)
                _MapChip(
                  icon: GameIcon.terrain,
                  text: '${dials.terrain}',
                  moved: (dials.terrain - game.content.regionById[land.id]!.terrain).sign,
                  style: fonts.chip,
                ),
            ],
          ),
        ));
      final start = snapshot.startRegions.where((r) => r.region == land.id).firstOrNull;
      if (start != null && canStartAt(highlight, land.id) && selected != land.id) {
        tags.add((
          land,
          _Spot.start,
          StartTag(
            land: (start: start, food: dials.food),
            best: highlight.best == land.id,
            l10n: formats.l10n,
            style: fonts.startHere,
          ),
        ));
      }
    }
    // From the south up: under those is the edge of the world, so they choose first.
    labels.addAll(tags..sort((a, b) => b.$1.geometry.marks.dy.compareTo(a.$1.geometry.marks.dy)));
    return Flow(
      delegate: _LabelsDelegate(
        game,
        highlight,
        [for (final (land, spot, _) in labels) (land, spot)],
        [
          for (final route in snapshot.routes)
            if (!route.open) game.atlas.routeById[route.id]!.middle,
        ],
      ),
      children: [for (final (_, _, child) in labels) child],
    );
  }
}

/// The part of a name's [box] where its letters are: over them, its first line
/// is empty.
Rect nameLetters(Rect box, TextScaler scaler) =>
    Rect.fromLTRB(box.left, box.top + scaler.scale(MapSize.nameBlank), box.right, box.bottom);

enum _Spot { name, chip, start }

final class _LabelsDelegate extends FlowDelegate {
  _LabelsDelegate(this.game, this.highlight, this.labels, this.closed)
      : super(repaint: Listenable.merge([game.driver.moved, game.shaken]));

  final WorldMapGame game;
  final MapHighlight highlight;

  /// The start tags last: they find their place among the rest.
  final List<(Land, _Spot)> labels;

  /// Where the signs of the closed routes are, in map units.
  final List<Offset> closed;

  @override
  Size getSize(BoxConstraints constraints) => constraints.biggest;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) => const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    if (game.driver.frame == null) return;
    final camera = game.driver.camera;
    // What the start tags leave readable: the signs and, as they get a place, the labels.
    final marked = <KeptArea>[
      for (final sign in closed)
        (area: Rect.fromCircle(center: camera.toScreen(sign), radius: MapSize.routeDisc + 1), cost: MapSize.tagCovers),
    ];
    for (final (i, (land, spot)) in labels.indexed) {
      final spots = game.spotsOf(land), size = context.getChildSize(i)!;
      Rect around(Offset center) => Rect.fromCenter(center: center, width: size.width, height: size.height);
      final place = switch (spot) {
        _Spot.name => around(spots.name),
        _Spot.chip => around(spots.chip),
        _Spot.start => spots.startTag(
            size,
            marked: marked,
            // To the edge of what shows with the whole world in view.
            within: camera.rectToScreen(Offset.zero & game.atlas.size).inflate(AppSpace.s),
            onLand: (at) => shareInside(land.outline, camera.rectToWorld(at)),
          ),
      };
      final roomy = place.inflate(MapSize.chipGap);
      marked.addAll(switch (spot) {
        _Spot.name => [(area: nameLetters(place, game.look.textScaler), cost: MapSize.tagCovers)],
        _Spot.chip => [(area: place, cost: MapSize.tagCovers), (area: roomy, cost: MapSize.tagCrowds)],
        _Spot.start => [(area: roomy, cost: MapSize.tagCovers)],
      });
      // Whole pixels are not needed: the map moves smoothly under the texts.
      final at = place.shift(Offset(game.shiftOf(land.id), 0));
      if (!at.overlaps(Offset.zero & context.size)) continue;
      context.paintChild(i, transform: Matrix4.translationValues(at.left, at.top, 0), opacity: landOpacity(highlight, land.id));
    }
  }

  @override
  bool shouldRepaint(_LabelsDelegate old) => true;

  @override
  bool shouldRelayout(_LabelsDelegate old) => false;
}

/// A text over its halo.
final class _HaloText extends StatelessWidget {
  const _HaloText(this.text, this.style);

  final String text;
  final HaloStyle style;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      RichText(
        text: TextSpan(text: text, style: style.halo),
        textAlign: TextAlign.center,
        textScaler: MediaQuery.textScalerOf(context),
        textWidthBasis: TextWidthBasis.longestLine,
        maxLines: 2,
      ),
      Text(text, style: style.text, textAlign: TextAlign.center, textWidthBasis: TextWidthBasis.longestLine, maxLines: 2),
    ],
  );
}

/// A dial on the map: icon, value, and an arrow when it moved from normal.
/// The panels' `DialChip` is larger and stands on a surface; this one lets a
/// little of the land through.
final class _MapChip extends StatelessWidget {
  const _MapChip({required this.icon, required this.text, required this.moved, required this.style});

  final GameIcon? icon;
  final String text;

  /// −1 below normal, +1 above, 0 normal.
  final int moved;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.textScalerOf(context).scale(MapSize.chipHeight);
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(height / 2),
        border: moved == 0 ? null : Border.all(color: AppColors.warning, width: 1.25),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[GameIconView(icon!, color: AppColors.textPrimary, size: 12), const SizedBox(width: 2)],
          Text(text, style: style),
          if (moved != 0) ...[
            const SizedBox(width: 3),
            CustomPaint(size: const Size(8, 7), painter: _Arrow(up: moved > 0)),
          ],
        ],
      ),
    );
  }
}

final class _Arrow extends CustomPainter {
  const _Arrow({required this.up});

  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = up ? 0.0 : size.height, base = size.height - tip;
    canvas.drawPath(
      Path()..addPolygon([Offset(size.width / 2, tip), Offset(size.width, base), Offset(0, base)], true),
      Paint()..color = AppColors.warning,
    );
  }

  @override
  bool shouldRepaint(_Arrow old) => old.up != up;
}
