// Debug builds only: content that fails to parse or validate is shown here
// instead of the Title (app-shell spec).

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets/centered_page.dart';

final class ContentErrorApp extends StatelessWidget {
  const ContentErrorApp({super.key, required this.problems});

  final List<String> problems;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: CenteredPage(child: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.screenMargin),
              children: [
                Text('Content errors', style: AppType.title.copyWith(color: AppColors.danger)),
                const SizedBox(height: AppSpace.insideGap),
                for (final p in problems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s),
                    child: Text(p, style: AppType.caption.copyWith(color: AppColors.textPrimary)),
                  ),
              ],
            ),
          ),
        )),
      );
}
