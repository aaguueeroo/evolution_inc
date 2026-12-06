// Buttons (06 §8): Material widgets themed by the tokens.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

final class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed});

  final String label;

  /// Null disables it; then [label] should be the reason (05 §5.7).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(onPressed: onPressed, child: Text(label, textAlign: TextAlign.center));
}

final class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(onPressed: onPressed, child: Text(label, textAlign: TextAlign.center));
}

final class AppTextButton extends StatelessWidget {
  const AppTextButton({super.key, required this.label, required this.onPressed, this.destructive = false});

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: destructive ? TextButton.styleFrom(foregroundColor: AppColors.danger) : null,
        child: Text(label),
      );
}
