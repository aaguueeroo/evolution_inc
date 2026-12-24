// How to play (08 §6.12, 07 §17.13): eight cards in a grid, the goal first;
// from the game's menu and from Settings.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/game_frame.dart';
import '../widgets/page_strip.dart';
import '../widgets/species_bits.dart';

final class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final frame = GameFrame.of(context);
    Widget icon(GameIcon icon, [Color color = AppColors.accent]) => GameIconView(icon, color: color, size: 24);
    final cards = [
      _Card(picture: icon(GameIcon.stage), text: l10n.howto1),
      _Card(picture: const SpeciesMark(species: SpeciesId.player, size: 24), text: l10n.howto2),
      _Card(picture: icon(GameIcon.zoomIn), text: l10n.howto3),
      _Card(picture: icon(GameIcon.spiral), text: l10n.howto4),
      _Card(picture: icon(GameIcon.genes), text: l10n.howto5),
      _Card(picture: icon(GameIcon.temperature, AppColors.warning), text: l10n.howto6),
      _Card(picture: icon(GameIcon.society), text: l10n.howto7),
      _Card(picture: icon(GameIcon.intelligence), text: l10n.howto8),
    ];
    // Full rows of cards, and lines long enough to read.
    final columns = frame.wide && MediaQuery.textScalerOf(context).scale(1) <= AppSize.maxTextScaleHud ? 4 : 2;
    return Scaffold(
      body: Column(
        children: [
          PageStrip(title: l10n.howtoTitle),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(frame.pageMargin, AppSpace.m, frame.pageMargin, AppSpace.m + frame.bottom),
              child: Column(
                children: [
                  for (var i = 0; i < cards.length; i += columns) ...[
                    if (i > 0) const SizedBox(height: AppSpace.m),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var j = i; j < i + columns; j++) ...[
                            if (j > i) const SizedBox(width: AppSpace.m),
                            Expanded(child: cards[j]),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A tile with its picture beside the bold lead-in, and the text under them.
final class _Card extends StatelessWidget {
  const _Card({required this.picture, required this.text});

  final Widget picture;

  /// «**The map.** Drag it and…»: a title, which needs no full stop, and its text.
  final String text;

  static const _tile = 40.0;

  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^\*\*(.+?)\.?\*\*\s*(.*)$', dotAll: true).firstMatch(text)!;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.m),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: _tile,
                    height: _tile,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.chip)),
                    child: picture,
                  ),
                ),
                const SizedBox(width: AppSpace.m),
                Expanded(child: Text(m[1]!, style: AppType.bodyStrong.copyWith(color: AppColors.textPrimary))),
              ],
            ),
            const SizedBox(height: AppSpace.s),
            Text(m[2]!, style: AppType.body.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
