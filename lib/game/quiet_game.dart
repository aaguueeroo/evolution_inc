import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

/// A [game] that never takes the keyboard: Flame would keep every key to
/// itself, and Tab would never reach a button.
final class QuietGame<T extends Game> extends StatelessWidget {
  const QuietGame({super.key, required this.game});

  final T game;

  @override
  Widget build(BuildContext context) => ExcludeFocus(child: GameWidget<T>(game: game, autofocus: false));
}
