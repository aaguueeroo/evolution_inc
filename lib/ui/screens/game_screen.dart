// The main screen (05 §5.4): HUD, map, dock. The map comes from AppScope
// (lib/game), so this screen never imports it.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../context_ext.dart';

final class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final map = context.services.mapBuilder;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSize.hudHeight),
            Expanded(child: map == null ? const SizedBox.expand() : map(context)),
            const SizedBox(height: AppSize.dockHeight),
          ],
        ),
      ),
    );
  }
}
