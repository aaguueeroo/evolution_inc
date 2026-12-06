// The app widget: theme, languages, text scaling, the Title.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../app/app_scope.dart';
import '../app/settings.dart';
import '../l10n/app_localizations.dart';
import 'screens/title_screen.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

final class EvolutionIncApp extends StatelessWidget {
  const EvolutionIncApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => AppScope(
        services: services,
        child: ValueListenableBuilder<AppSettings>(
          valueListenable: services.settings,
          builder: (context, settings, _) => MaterialApp(
            title: 'Evolution Inc.',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            locale: switch (settings.language) {
              LanguageSetting.system => null,
              LanguageSetting.english => const Locale('en'),
              LanguageSetting.spanish => const Locale('es'),
            },
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            // Phones only, portrait: wider screens get the phone layout,
            // centered at 440 pt (05 §2). Text scales up to 200%.
            builder: (context, child) => ColoredBox(
              color: AppColors.canvas,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSize.maxContentWidth),
                  child: MediaQuery.withClampedTextScaling(maxScaleFactor: AppSize.maxTextScale, child: child!),
                ),
              ),
            ),
            home: const TitleScreen(),
          ),
        ),
      );
}
