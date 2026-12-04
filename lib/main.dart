import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/evolution_inc_game.dart';
import 'ui/hud_overlay.dart';

void main() {
  runApp(const EvolutionIncApp());
}

class EvolutionIncApp extends StatelessWidget {
  const EvolutionIncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Evolution Inc',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      // The Flame game renders the "world"; Flutter widgets are layered on
      // top as overlays. GUI-heavy games live mostly in those overlays.
      home: Scaffold(
        body: GameWidget<EvolutionIncGame>.controlled(
          gameFactory: EvolutionIncGame.new,
          overlayBuilderMap: {
            HudOverlay.id: (context, game) => HudOverlay(game: game),
          },
          initialActiveOverlays: const [HudOverlay.id],
        ),
      ),
    );
  }
}
