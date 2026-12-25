// GeneMark (08 §6.6, §8): what a gene would do now, on its card and on the
// list of good picks. Decided in lib/app/gene_advice.dart.

import 'package:flutter/material.dart';

import '../../app/gene_advice.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../widgets/text_width.dart';
import 'gene_texts.dart';

/// An icon and a few words, and after them how many populations it hurts too.
/// Whoever shows it says it to the screen reader ([GeneTexts.markSpoken]).
final class GeneMarkView extends StatelessWidget {
  /// Whole, on as many lines as it needs, and with a name for the only region
  /// it opens.
  const GeneMarkView(this.mark, {super.key, required this.texts}) : _fits = false;

  /// On one line, whatever its room: a little smaller, then in fewer words,
  /// then as small as it must. How many it hurts never goes.
  const GeneMarkView.fitted(this.mark, {super.key, required this.texts}) : _fits = true;

  final GeneMark mark;
  final GeneTexts texts;
  final bool _fits;

  static const _icon = 12.0;

  /// How small the words get before there are fewer.
  static const _least = 0.9;

  /// Keeps a sign on the line of what it is about.
  static const _joined = '\u00a0';

  /// Without the spacing Material gives to body text: «Nueva etapa ▼ 2» just
  /// fits on the narrowest card of an iPhone.
  static final _style = AppType.nodeStatus.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0);

  @override
  Widget build(BuildContext context) {
    if (!_fits) return _line(texts.mark(mark, named: true));
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: _line(texts.mark(mark, short: _width(context, texts.mark(mark)) * _least > box.maxWidth), maxLines: 1),
      ),
    );
  }

  /// Its sign, when it is a letter; else [_sign].
  (String, Color)? get _letter => switch (mark.kind) {
        GeneMarkKind.helps => ('▲', AppColors.accent),
        GeneMarkKind.hurts => ('▼', AppColors.danger),
        GeneMarkKind.same => ('●', AppColors.textSecondary),
        _ => null,
      };

  GameIcon get _sign => switch (mark.kind) {
        GeneMarkKind.stage => GameIcon.society,
        GeneMarkKind.soon => iconForId(mark.event!.value) ?? GameIcon.timer,
        _ => GameIcon.world,
      };

  /// Whom it hurts, or helps, besides.
  (String, Color)? get _also => mark.alsoHurts > 0
      ? ('▼$_joined${mark.alsoHurts}', AppColors.danger)
      : (mark.alsoHelps > 0 ? ('▲$_joined${mark.alsoHelps}', AppColors.accent) : null);

  Widget _line(String words, {int? maxLines}) => Text.rich(
        TextSpan(
          children: [
            switch (_letter) {
              (final letter, final color) => TextSpan(text: letter, style: TextStyle(color: color)),
              null => WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: GameIconView(_sign, color: AppColors.accent, size: _icon),
                ),
            },
            TextSpan(text: '$_joined$words'),
            if (_also case (final also, final color)) TextSpan(text: ' $also', style: TextStyle(color: color)),
          ],
        ),
        style: _style.copyWith(color: mark.kind == GeneMarkKind.same ? AppColors.textSecondary : AppColors.textPrimary),
        maxLines: maxLines,
      );

  double _width(BuildContext context, String words) {
    final icon = _letter == null ? MediaQuery.textScalerOf(context).scale(_icon) : 0;
    return icon + textWidth(context, [_letter?.$1, _joined, words, if (_also != null) ' ${_also!.$1}'].nonNulls.join(), _style);
  }
}
