// Vibration (09 §8): your hand did something, or the game wants you to look
// up. Off when the setting is off, whatever the sounds do.

import 'dart:async';

import 'package:flutter/services.dart';

import 'services.dart';
import 'settings.dart';

/// From the weakest to the strongest.
enum Haptic { light, medium, success, error }

/// Everything asked for in one go (one tap, one publish of the controller) is
/// one vibration: the strongest.
final class HapticsService {
  HapticsService({required this.settings, required this.clock, this.vibrate = _vibrate});

  final SettingsController settings;
  final Clock clock;
  final void Function(Haptic) vibrate;

  /// The shortest time between two vibrations that answer the world; a
  /// stronger one doesn't wait.
  static const worldGap = Duration(seconds: 1);

  Haptic? _hand;
  Haptic? _world;
  bool _scheduled = false;
  (Haptic, DateTime)? _lastWorld;

  /// Answers the player's touch: always felt.
  void hand(Haptic kind) {
    _hand = _stronger(_hand, kind);
    _schedule();
  }

  /// Answers something that happened in the world.
  void world(Haptic kind) {
    _world = _stronger(_world, kind);
    _schedule();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(_play);
  }

  void _play() {
    final hand = _hand;
    var world = _world;
    _scheduled = false;
    _hand = _world = null;
    if (!settings.value.haptics) return;
    if (world != null) {
      final now = clock.now();
      if (_lastWorld case (final last, final at) when within(at, worldGap, now) && world.index <= last.index) {
        world = null;
      } else {
        _lastWorld = (world, now);
      }
    }
    final kind = world == null ? hand : _stronger(hand, world);
    if (kind != null) vibrate(kind);
  }

  static Haptic _stronger(Haptic? a, Haptic b) => a != null && a.index > b.index ? a : b;

  static void _vibrate(Haptic kind) {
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
}
