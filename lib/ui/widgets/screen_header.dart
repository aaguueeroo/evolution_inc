// A full screen's top row (05 §3): back, the title centered, a balancing
// space on the right.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';

final class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.stripHeight),
        child: Row(
          children: [
            IconButton(
              tooltip: context.l10n.a11yBack,
              onPressed: context.withSound(() => Navigator.of(context).maybePop()),
              icon: const GameIconView(GameIcon.back, color: AppColors.textPrimary),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, textAlign: TextAlign.center, style: AppType.title),
              ),
            ),
            const SizedBox(width: AppSize.touchTarget),
          ],
        ),
      );
}
