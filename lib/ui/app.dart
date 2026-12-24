// The app widget: theme, languages, text scaling, the Title.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../app/app_scope.dart';
import '../app/settings.dart';
import '../l10n/app_localizations.dart';
import 'launch_handover.dart';
import 'routes.dart';
import 'screens/title_screen.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

final class EvolutionIncApp extends StatefulWidget {
  const EvolutionIncApp({super.key, required this.services});

  final AppServices services;

  @override
  State<EvolutionIncApp> createState() => _EvolutionIncAppState();
}

final class _EvolutionIncAppState extends State<EvolutionIncApp> with WidgetsBindingObserver {
  AppServices get services => widget.services;

  final _routes = RouteStack();

  @override
  void initState() {
    super.initState();
    // Autosave on every epoch and when the app leaves the foreground; the
    // Title learns about the slot (architecture §13.2).
    services.runs.start();
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) {
        if (mounted) services.sound.start();
      });
    _followReader();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    services.runs.onLifecycle(state);
    services.sound.onLifecycle(state);
  }

  @override
  void didChangeAccessibilityFeatures() => setState(_followReader);

  void _followReader() => services.sound.screenReader = _reader;

  bool get _reader => WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.accessibleNavigation;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    services.sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        services: services,
        child: ValueListenableBuilder<AppSettings>(
          valueListenable: services.settings,
          builder: (context, settings, _) => MaterialApp(
            title: 'Evolution Inc.',
            debugShowCheckedModeBanner: false,
            navigatorObservers: [_routes],
            theme: resolveReduceMotion(settings, system: MediaQueryData.fromView(View.of(context)).disableAnimations)
                // Reduce motion: screens change in place (05 §6).
                ? buildAppTheme(screenReader: _reader).copyWith(pageTransitionsTheme: const PageTransitionsTheme(builders: _instant))
                : buildAppTheme(screenReader: _reader),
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
            // Text scales up to 200%; the strip and the map cap it lower.
            builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: AppSize.maxTextScale, child: child!),
            home: const LaunchHandover(child: TitleScreen()),
          ),
        ),
      );
}

const _instant = {
  TargetPlatform.iOS: _InstantTransitions(),
  TargetPlatform.android: _InstantTransitions(),
};

final class _InstantTransitions extends PageTransitionsBuilder {
  const _InstantTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}
