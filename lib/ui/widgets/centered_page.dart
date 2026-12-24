// The screens that don't have their landscape layout yet (08 §6) keep the
// phone's column, centered. Remove it from each one as it gets its own.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

final class CenteredPage extends StatelessWidget {
  const CenteredPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.canvas,
        child: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: AppSize.maxContentWidth), child: child),
        ),
      );
}
