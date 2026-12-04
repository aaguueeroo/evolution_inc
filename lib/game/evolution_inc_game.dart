import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

/// The Flame side of the app: owns the game loop and the rendered scene.
///
/// Game state that Flutter widgets need to show lives in [ValueNotifier]s,
/// so overlays can rebuild with `ValueListenableBuilder`.
class EvolutionIncGame extends FlameGame {
  static const _palette = [
    Colors.white,
    Colors.tealAccent,
    Colors.amberAccent,
    Colors.pinkAccent,
    Colors.lightBlueAccent,
  ];

  /// How many times the player pressed "Say hello" (read by the HUD).
  final ValueNotifier<int> hellos = ValueNotifier(0);

  final _HelloText _hello = _HelloText();

  @override
  Color backgroundColor() => const Color(0xFF10141F);

  @override
  Future<void> onLoad() async {
    add(_hello);
  }

  /// Called from the Flutter overlay: Flutter -> game.
  void sayHello() {
    hellos.value++;
    _hello.setTextColor(_palette[hellos.value % _palette.length]);
  }
}

/// "Hello world" text that stays centred and pulses, proving the loop runs.
class _HelloText extends TextComponent {
  _HelloText() : super(text: 'Hello world', anchor: Anchor.center) {
    setTextColor(Colors.white);
  }

  @override
  Future<void> onLoad() async {
    add(
      ScaleEffect.by(
        Vector2.all(1.15),
        EffectController(duration: 0.8, alternate: true, infinite: true),
      ),
    );
  }

  void setTextColor(Color color) {
    textRenderer = TextPaint(
      style: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.bold,
        color: color,
      ),
    );
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = size / 2;
  }
}
