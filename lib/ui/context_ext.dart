// Small reads every screen needs: texts, content texts, settings, motion.

import 'package:flutter/widgets.dart';

import '../app/app_scope.dart';
import '../app/settings.dart';
import '../l10n/app_localizations.dart';
import '../sim/sim.dart';

extension UiContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  AppServices get services => AppScope.of(this);

  /// A content text (names, flavor, good when / bad when) in the app's
  /// language.
  String tr(LocalizedText text) => text.inLanguage(Localizations.localeOf(this).languageCode);

  /// Reduce motion: the setting when on or off, else the system's choice.
  bool get reduceMotion => switch (services.settings.value.reduceMotion) {
        ReduceMotionSetting.on => true,
        ReduceMotionSetting.off => false,
        ReduceMotionSetting.system => MediaQuery.maybeDisableAnimationsOf(this) ?? false,
      };
}
