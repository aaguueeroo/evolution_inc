// The strip of a full page (08 §7.1): back and the title at the left, the
// page's own thing at the right. The same height, line and margins as the
// game's strip, so nothing jumps from one to the other.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import 'game_frame.dart';

final class PageStrip extends StatelessWidget {
  const PageStrip({super.key, required this.title, this.trailing, this.onBack});

  /// None while [trailing] needs the whole strip.
  final String? title;
  final Widget? trailing;

  /// Leaves the page by default.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.maxTextScaleHud,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: AppColors.surface,
            height: frame.padding.top + AppSize.stripHeight,
            padding: EdgeInsets.fromLTRB(frame.side, frame.padding.top, frame.pageMargin, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: context.l10n.a11yBack,
                  onPressed: context.withSound(onBack ?? () => Navigator.of(context).maybePop()),
                  constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
                  icon: const GameIconView(GameIcon.back, color: AppColors.textPrimary),
                ),
                // The title keeps its line; what is at the right makes room.
                if (title case final title?)
                  Semantics(
                    header: true,
                    child: Text(title, style: AppType.title, maxLines: 1),
                  ),
                const SizedBox(width: AppSpace.l),
                Expanded(
                  child: Align(alignment: Alignment.centerRight, child: trailing),
                ),
              ],
            ),
          ),
          // Where the game has its era line.
          Container(height: AppSize.eraLine, color: AppColors.eraTrack),
        ],
      ),
    );
  }
}
