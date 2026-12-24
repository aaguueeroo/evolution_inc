// TitleTile (08 §6.1): a way out of the Title that isn't an era, an icon over
// its name.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import 'notebook_marks.dart';
import 'tap_ink.dart';

/// Equal tiles that grow together with their names: side by side, or one under
/// another when the text is too large for a word to fit in a third.
final class TitleTiles extends StatelessWidget {
  const TitleTiles({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    if (context.largeText) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s, children: tiles);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s,
        children: [for (final tile in tiles) Expanded(child: tile)],
      ),
    );
  }
}

final class TitleTile extends StatelessWidget {
  const TitleTile({super.key, required this.icon, required this.label, this.isNew = false, this.semanticsLabel, required this.onPressed});

  final GameIcon icon;
  final String label;

  /// Something in there hasn't been seen yet.
  final bool isNew;

  /// What a screen reader says in place of [label].
  final String? semanticsLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: AppColors.surfaceOverMap,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: TapInk(
            onTap: context.withSound(onPressed),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.titleTileHeight),
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    NewDot(
                      show: isNew,
                      // The dot beside the small icon, not over it.
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: GameIconView(icon, color: AppColors.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      semanticsLabel: semanticsLabel,
                      textAlign: TextAlign.center,
                      style: AppType.label.copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
