// Debug builds only: content that fails to parse or validate is shown here
// instead of the Title (app-shell spec, 08 §6.14).

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';

final class ContentErrorApp extends StatelessWidget {
  const ContentErrorApp({super.key, required this.problems});

  final List<String> problems;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.screenMargin),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSize.centeredCardWidth),
                  child: Column(
                    children: [
                      const GameIconView(GameIcon.warning, color: AppColors.warning, size: 32),
                      const SizedBox(height: AppSpace.m),
                      Text('Content errors', style: AppType.title.copyWith(color: AppColors.textPrimary)),
                      const SizedBox(height: AppSpace.s),
                      for (final p in problems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s),
                          child: Text(
                            p,
                            textAlign: TextAlign.center,
                            style: AppType.caption.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
