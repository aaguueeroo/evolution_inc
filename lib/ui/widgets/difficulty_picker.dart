// DifficultyPicker (08 §6.2): a chip in the strip with the current level; it
// opens the three levels, each with what it changes, in a card under it.

import 'package:flutter/material.dart';

import '../../l10n/formats.dart';
import '../../sim/sim.dart' show Difficulty;
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import 'game_frame.dart';
import 'labelled_button.dart';
import 'pointing_card.dart';
import 'tap_ink.dart';

final class DifficultyChip extends StatelessWidget {
  const DifficultyChip({super.key, required this.level, required this.onPicked});

  final Difficulty level;
  final ValueChanged<Difficulty> onPicked;

  Future<void> _open(BuildContext context) async {
    final picked = await showGameCard<Difficulty>(
      context,
      scrim: true,
      dismissible: true,
      builder: (_) => _LevelsCard(current: level),
    );
    if (picked != null) {
      onPicked(picked);
    } else if (context.mounted) {
      context.readServices.sound.ui(SoundCue.tap); // a touch beside the card closed it
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = Formats(l10n).difficulty(level);
    return LabelledButton(
      label: l10n.a11yDifficulty(name),
      onTap: () => _open(context),
      builder: (onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // 36 high to see, 48 to touch.
        child: SizedBox(
          height: AppSize.touchTarget,
          child: Center(
            widthFactor: 1,
            child: Container(
              height: AppSize.stageChipHeight,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(l10n.difficultyLabel, maxLines: 1, style: AppType.label.copyWith(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(width: AppSpace.s - 2),
                  Text(name, maxLines: 1, style: AppType.label.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  const SizedBox(width: AppSpace.s - 2),
                  const RotatedBox(quarterTurns: 1, child: GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 14)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Closes with the level tapped, or with nothing.
final class _LevelsCard extends StatelessWidget {
  const _LevelsCard({required this.current});

  final Difficulty current;

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(frame.side, frame.padding.top + AppSize.stripHeight, frame.pageMargin, frame.bottom + AppSpace.s),
      child: Align(
        alignment: Alignment.topRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSize.difficultyCardWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: context.l10n.difficultyLabel,
            child: Material(
              color: AppColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: const BorderSide(color: AppColors.outline),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.s),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [for (final level in Difficulty.values) _LevelRow(level: level, selected: level == current)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.level, required this.selected});

  final Difficulty level;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = Formats(l10n).difficulty(level);
    final help = switch (level) {
      Difficulty.gentle => l10n.difficultyGentleHelp,
      Difficulty.normal => l10n.difficultyNormalHelp,
      Difficulty.harsh => l10n.difficultyHarshHelp,
    };
    return LabelledButton(
      selected: selected,
      label: l10n.a11yDifficultyRow(name, '$selected', help),
      onTap: () => Navigator.of(context).pop(level),
      builder: (onTap) => Material(
        color: selected ? AppColors.accentFill : AppColors.none,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          side: selected ? const BorderSide(color: AppColors.accent, width: 1.5) : BorderSide.none,
        ),
        child: TapInk(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.difficultyRowHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: AppType.bodyStrong.copyWith(color: AppColors.textPrimary)),
                        Text(help, style: AppType.label.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: AppSpace.s),
                    const GameIconView(GameIcon.check, color: AppColors.accent, size: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
