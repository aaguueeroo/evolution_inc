// Buttons (06 §8): Material widgets themed by the tokens. Each sounds at a tap;
// give it no [sound] when what it does sounds by itself.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../sounds.dart';

final class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.detail, this.sound = SoundCue.tap});

  final String label;

  /// A smaller second line, and how a screen reader says it.
  final ({String text, String spoken})? detail;

  /// Null disables it; then [label] should be the reason (05 §5.7).
  final VoidCallback? onPressed;
  final SoundCue? sound;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: context.withSound(onPressed, sound),
        child: detail == null
            ? Text(label, textAlign: TextAlign.center)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, textAlign: TextAlign.center),
                  Text(detail!.text, semanticsLabel: detail!.spoken, textAlign: TextAlign.center, style: AppType.nodeStatus),
                ],
              ),
      );
}

final class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed, this.icon, this.sound = SoundCue.tap});

  final String label;

  /// Before the label.
  final GameIcon? icon;
  final VoidCallback? onPressed;
  final SoundCue? sound;

  @override
  Widget build(BuildContext context) =>
      OutlinedButton(onPressed: context.withSound(onPressed, sound), child: _IconLabel(label, icon));
}

/// Ends or loses something for good.
final class DestructiveButton extends StatelessWidget {
  const DestructiveButton({super.key, required this.label, required this.onPressed, this.sound = SoundCue.tap});

  final String label;
  final VoidCallback? onPressed;
  final SoundCue? sound;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: context.withSound(onPressed, sound),
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
        child: Text(label, textAlign: TextAlign.center),
      );
}

/// Two buttons side by side, as tall as the taller one; the main action at
/// the right, under the thumb (08 §6.8).
final class ButtonPair extends StatelessWidget {
  const ButtonPair({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: AppSpace.s),
            Expanded(child: right),
          ],
        ),
      );
}

final class AppTextButton extends StatelessWidget {
  const AppTextButton({super.key, required this.label, required this.onPressed, this.icon, this.destructive = false, this.sound = SoundCue.tap});

  final String label;

  /// Before the label.
  final GameIcon? icon;
  final VoidCallback? onPressed;
  final SoundCue? sound;
  final bool destructive;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: context.withSound(onPressed, sound),
        style: destructive ? TextButton.styleFrom(foregroundColor: AppColors.danger) : null,
        child: _IconLabel(label, icon),
      );
}

final class _IconLabel extends StatelessWidget {
  const _IconLabel(this.label, this.icon);

  final String label;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    if (icon case final icon?) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameIconView(icon, color: AppColors.textPrimary, size: 20),
          const SizedBox(width: AppSpace.s - 2),
          Flexible(child: text),
        ],
      );
    }
    return text;
  }
}
