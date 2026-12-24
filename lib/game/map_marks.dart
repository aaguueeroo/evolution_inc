// The layer above the names and chips (08 §4): populations, badges,
// bonuses and the hail, painted by the game on every frame it runs.

import 'package:flutter/widgets.dart';

import 'world_map_game.dart';

final class MapMarks extends StatelessWidget {
  const MapMarks({super.key, required this.game});

  final WorldMapGame game;

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _MarksPainter(game)));
}

final class _MarksPainter extends CustomPainter {
  _MarksPainter(this.game) : super(repaint: game.frames);

  final WorldMapGame game;

  @override
  void paint(Canvas canvas, Size size) => game.renderMarks(canvas);

  @override
  bool shouldRepaint(_MarksPainter old) => old.game != game;
}
