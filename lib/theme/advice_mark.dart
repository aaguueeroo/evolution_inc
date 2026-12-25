// AdviceMark (08 §8, LX-30): the one sign of the game's advice, on the origins,
// the first lands and the genes. A bookmark, never without its words nearby;
// never for something new, chosen or earned.

import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'tokens.dart';

final class AdviceMark extends StatelessWidget {
  /// Beside a text, growing with it. Its box is as wide as its shape, so it
  /// lines up with the text's edge; under other icons, center it in their
  /// column.
  const AdviceMark({super.key, this.size = AppSize.adviceMark}) : _onDisc = false;

  /// On its disc, for the corner of a gene's card.
  const AdviceMark.disc({super.key})
      : size = AppSize.adviceOnDisc,
        _onDisc = true;

  /// The icon's, on its 24-unit grid.
  final double size;
  final bool _onDisc;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: _onDisc
            ? Container(
                width: AppSize.adviceDisc,
                height: AppSize.adviceDisc,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.canvas, spreadRadius: AppSize.adviceDiscRing)],
                ),
                child: _bookmark(size, AppColors.canvas),
              )
            : _bookmark(MediaQuery.textScalerOf(context).scale(size), AppColors.accent),
      );

  static Widget _bookmark(double size, Color color) =>
      CustomPaint(size: _BookmarkPainter.shape.size * (size / 24), painter: _BookmarkPainter(color));
}

final class _BookmarkPainter extends CustomPainter {
  const _BookmarkPainter(this.color);

  final Color color;

  /// What the bookmark takes of the icon's grid.
  static const shape = Rect.fromLTRB(7, 3.5, 17, 20.5);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / shape.width;
    paintGameIcon(canvas, GameIcon.bookmark, -shape.topLeft * unit & const Size.square(24) * unit, color);
  }

  @override
  bool shouldRepaint(_BookmarkPainter old) => old.color != color;
}
