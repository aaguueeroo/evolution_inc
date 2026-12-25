// A thing worth doing with the genes, and the way to it: the rows of «What can
// help» and of the good picks (08 §6.6, §6.7).

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../sounds.dart';
import '../widgets/labelled_button.dart';
import '../widgets/tap_ink.dart';

final class HelpRow extends StatelessWidget {
  const HelpRow({super.key, required this.icon, required this.text, this.note, required this.label, required this.onTap});

  final GameIcon icon;
  final String text;

  /// Under [text], which is then a name.
  final Widget? note;

  /// All of it, as a screen reader says it.
  final String label;
  final VoidCallback onTap;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => LabelledButton(
        label: label,
        sound: SoundCue.open,
        onTap: onTap,
        builder: (onTap) => Material(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.cell),
          child: TapInk(
            borderRadius: BorderRadius.circular(AppRadius.cell),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gap, vertical: AppSpace.xs),
                child: Row(
                  children: [
                    GameIconView(icon, color: AppColors.accent, size: 20),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [Text(text, style: note == null ? AppType.body : AppType.bodyStrong), ?note],
                      ),
                    ),
                    const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
