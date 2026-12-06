// Haptics (06 §6), off when the setting is off.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'context_ext.dart';

enum Haptic { light, medium, success, error }

void haptic(BuildContext context, Haptic kind) {
  if (!context.readServices.settings.value.haptics) return;
  switch (kind) {
    case Haptic.light:
      HapticFeedback.lightImpact();
    case Haptic.medium:
      HapticFeedback.mediumImpact();
    case Haptic.success:
      HapticFeedback.heavyImpact();
    case Haptic.error:
      HapticFeedback.vibrate();
  }
}
