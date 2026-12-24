// Small reads every screen needs: texts, content texts, settings, motion.

import 'package:flutter/widgets.dart';

import '../app/app_scope.dart';
import '../app/settings.dart';
import '../l10n/app_localizations.dart';
import '../sim/sim.dart';
import '../theme/tokens.dart';

extension UiContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  AppServices get services => AppScope.of(this);

  /// The services without subscribing (initState, callbacks).
  AppServices get readServices => AppScope.read(this);

  /// A content text (names, flavor, good when / bad when) in the app's
  /// language.
  String tr(LocalizedText text) => text.inLanguage(Localizations.localeOf(this).languageCode);

  /// Text so large that a screen lays itself out another way (08 §2).
  bool get largeText => MediaQuery.textScalerOf(this).scale(1) > AppSize.maxTextScaleHud;

  /// Reduce motion: the setting when on or off, else the system's choice.
  bool get reduceMotion =>
      resolveReduceMotion(services.settings.value, system: MediaQuery.maybeDisableAnimationsOf(this) ?? false);
}
