import 'package:flutter/material.dart';

import '../game/evolution_inc_game.dart';

/// A plain Flutter widget drawn on top of the Flame game.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  static const id = 'hud';

  final EvolutionIncGame game;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Evolution Inc',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const Spacer(),
            // Game -> Flutter: rebuilds whenever the game state changes.
            ValueListenableBuilder<int>(
              valueListenable: game.hellos,
              builder: (context, count, child) => Text(
                'Hellos: $count',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: game.sayHello,
              child: const Text('Say hello'),
            ),
          ],
        ),
      ),
    );
  }
}
