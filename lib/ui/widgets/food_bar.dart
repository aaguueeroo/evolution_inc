// FoodBar in sheets (06 §8): a 6 pt bar at full width with «Food {pct}».

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

final class SheetFoodBar extends StatelessWidget {
  const SheetFoodBar({super.key, required this.share});

  /// Stock ÷ capacity.
  final double share;

  @override
  Widget build(BuildContext context) {
    final f = Formats(context.l10n);
    final text = context.l10n.regionFoodLevel(f.percent(share));
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpace.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.bar),
            child: LinearProgressIndicator(
              value: share.clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppColors.surfaceRaised,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
