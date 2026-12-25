// How a start land suits the life that would begin there, as an icon (08 §6.3):
// on its tag on the map and in its panel.

import 'package:flutter/widgets.dart';

import '../app/start_advice.dart';
import 'icons.dart';
import 'tokens.dart';

final class StartFitIcon extends StatelessWidget {
  const StartFitIcon(this.fit, {super.key, required this.size});

  final StartFit fit;
  final double size;

  @override
  Widget build(BuildContext context) => switch (fit) {
        StartFit.good => GameIconView(GameIcon.check, color: AppColors.accent, size: size),
        StartFit.hot => GameIconView(GameIcon.heatResistance, color: AppColors.warning, size: size),
        StartFit.cold => GameIconView(GameIcon.coldResistance, color: AppColors.warning, size: size),
      };
}
