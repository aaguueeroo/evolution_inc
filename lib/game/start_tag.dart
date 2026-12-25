// StartTag (08 §6.3): what tells the start lands apart before opening any. How
// the life fits there, and how much food it reaches. A plate that informs, not
// a button: a tap on it is a tap on its land.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app/start_advice.dart';
import '../l10n/app_localizations.dart';
import '../sim/sim.dart';
import '../theme/advice_mark.dart';
import '../theme/icons.dart';
import '../theme/map_tokens.dart';
import '../theme/start_fit_icon.dart';
import '../theme/tokens.dart';
import 'mark_painter.dart';

final class StartTag extends StatelessWidget {
  const StartTag({super.key, required this.land, required this.best, required this.l10n, required this.style});

  final StartLand land;

  /// The one advised for a first era.
  final bool best;
  final AppLocalizations l10n;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final fit = land.start.startFit;
    return MetaData(
      metaData: this,
      child: Container(
        padding: MapSize.tagPadding,
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(MapSize.tagRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (best) _line(context, const AdviceMark(size: MapSize.tagIcon), l10n.firstStart, AppColors.accent),
            // The advice says it fits, unless even the best land is hot or cold.
            if (!best || fit != StartFit.good)
              _line(
                context,
                StartFitIcon(fit, size: MapSize.tagIcon),
                switch (fit) {
                  StartFit.good => l10n.placementTagFits,
                  StartFit.hot => l10n.placementTagHot,
                  StartFit.cold => l10n.placementTagCold,
                },
                AppColors.textPrimary,
              ),
            const SizedBox(height: MapSize.tagFoodGap),
            CustomPaint(
              size: Size(MapSize.tagText + land.food * MapSize.tagFoodPerStep, MapSize.tagFoodLine),
              painter: _ReachPainter(land.start.reach),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(BuildContext context, Widget icon, String text, Color color) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(MapSize.tagLine),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: MapSize.tagIcon, child: Center(child: icon)),
            const SizedBox(width: MapSize.tagText - MapSize.tagIcon),
            Text(text, style: style.copyWith(color: color)),
          ],
        ),
      );
}

/// The food icon and the food bar: the land's Food, filled as far as this life
/// reaches it.
final class _ReachPainter extends CustomPainter {
  const _ReachPainter(this.reach);

  final double reach;

  @override
  void paint(Canvas canvas, Size size) {
    paintGameIcon(
      canvas,
      GameIcon.food,
      Rect.fromCircle(center: Offset(MapSize.tagIcon / 2, size.height / 2), radius: MapSize.foodIcon / 2),
      AppColors.textPrimary,
    );
    paintFoodBar(
      canvas,
      Rect.fromLTRB(MapSize.tagText, (size.height - MapSize.foodHeight) / 2, size.width, (size.height + MapSize.foodHeight) / 2),
      reach,
    );
  }

  @override
  bool shouldRepaint(_ReachPainter old) => old.reach != reach;
}

/// The land whose start tag is at [point] of the screen. A tag may hang over
/// the coast, and there too it means its land.
RegionId? startTagAt(BuildContext context, Offset point) {
  final hit = HitTestResult();
  WidgetsBinding.instance.hitTestInView(hit, point, View.of(context).viewId);
  for (final entry in hit.path) {
    if (entry.target case RenderMetaData(metaData: final StartTag tag)) return tag.land.start.region;
  }
  return null;
}
