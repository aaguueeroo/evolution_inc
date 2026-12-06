// How to play (05 §5.17): six short sections matching the tutorial's
// beats, each with a small picture; a sheet in the game, a screen from
// Settings.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/app_sheet.dart';
import '../widgets/screen_header.dart';
import '../widgets/species_bits.dart';

Future<void> showHowToPlaySheet(BuildContext context) => showAppSheet<void>(
      context,
      initial: SheetHeight.full,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.zero,
        children: [
          SheetHeader(title: context.l10n.howtoTitle),
          const HowToPlay(),
        ],
      ),
    );

final class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: context.l10n.howtoTitle),
              const Expanded(child: SingleChildScrollView(child: HowToPlay())),
            ],
          ),
        ),
      );
}

final class HowToPlay extends StatelessWidget {
  const HowToPlay({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = <(Widget, String)>[
      (const SpeciesMark(species: SpeciesId.player, size: 24), l10n.howto1),
      (const GameIconView(GameIcon.genes, color: AppColors.accent, size: 24), l10n.howto2),
      (const GameIconView(GameIcon.temperature, color: AppColors.warning, size: 24), l10n.howto3),
      (const GameIconView(GameIcon.why, color: AppColors.accent, size: 24), l10n.howto4),
      (const GameIconView(GameIcon.society, color: AppColors.accent, size: 24), l10n.howto5),
      (const GameIconView(GameIcon.timer, color: AppColors.accent, size: 24), l10n.howto6),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, AppSpace.s, AppSpace.screenMargin, AppSpace.xxl),
      child: Column(
        children: [
          for (final (picture, text) in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.l),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: AppSize.touchTarget,
                      height: AppSize.touchTarget,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
                      child: picture,
                    ),
                  ),
                  const SizedBox(width: AppSpace.m),
                  Expanded(child: Text.rich(leadIn(text))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// «**Place life.** Your species…»: the bold lead-in, then the rest.
TextSpan leadIn(String text) {
  final m = RegExp(r'^\*\*(.+?)\*\*\s*(.*)$', dotAll: true).firstMatch(text);
  final body = AppType.body.copyWith(color: AppColors.textSecondary);
  if (m == null) return TextSpan(text: text, style: body);
  return TextSpan(
    children: [
      TextSpan(text: '${m[1]} ', style: AppType.bodyStrong.copyWith(color: AppColors.textPrimary)),
      TextSpan(text: m[2], style: body),
    ],
  );
}
