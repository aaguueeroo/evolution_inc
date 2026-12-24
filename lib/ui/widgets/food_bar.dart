// FoodBar in panels (06 §8, 08 §6.5): a 6 pt bar with «Food {pct}» beside it.

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

final class PanelFoodBar extends StatelessWidget {
  const PanelFoodBar({super.key, required this.share});

  /// Stock ÷ capacity.
  final double share;

  @override
  Widget build(BuildContext context) {
    final f = Formats(context.l10n);
    final text = context.l10n.regionFoodLevel(f.percent(share));
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.bar),
              child: LinearProgressIndicator(
                value: share.clamp(0, 1),
                minHeight: 6,
                backgroundColor: AppColors.barTrack,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.m),
          Text(text, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
