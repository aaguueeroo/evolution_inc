// DialChip (06 §8): a pill with a dial's icon and its band name or number;
// a dial moved from normal gets a warning outline and an arrow.

import 'package:flutter/material.dart';

import 'icons.dart';
import 'tokens.dart';

final class DialChip extends StatelessWidget {
  const DialChip({super.key, this.icon, required this.text, this.moved = 0, this.large = false});

  /// None on the map's temperature chip (the region's color and texture
  /// carry it; the mockup's chip is text only).
  final GameIcon? icon;
  final String text;

  /// −1 below normal, +1 above, 0 normal.
  final int moved;

  /// The region panel's larger chips.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final height = large ? 28.0 : 18.0;
    final style = (large ? AppType.label : AppType.chip).copyWith(color: AppColors.textPrimary);
    return Container(
      // On the map a fixed height; in a panel it grows with the text.
      height: large ? null : height,
      constraints: large ? BoxConstraints(minHeight: height) : null,
      padding: EdgeInsets.symmetric(horizontal: large ? AppSpace.s : AppSpace.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(height / 2),
        border: moved == 0 ? null : Border.all(color: AppColors.warning),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            GameIconView(icon!, color: AppColors.textPrimary, size: large ? 16 : 11),
            SizedBox(width: large ? AppSpace.xs : 3),
          ],
          Flexible(
            child: Text(
              moved == 0 ? text : '$text ${moved < 0 ? '▼' : '▲'}',
              style: style,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}
