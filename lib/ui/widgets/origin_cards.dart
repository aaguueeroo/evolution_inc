// The origins side by side (OriginCard, 08 §6.2): every card says its name, its
// one strength and its one weakness, and a row starts at the same height in all
// of them, so eyes compare across. The whole card is the button.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/advice_mark.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../play/gene_bits.dart' show directionMark;
import 'first_line_icon.dart';
import 'first_that_fits.dart';
import 'game_frame.dart';
import 'labelled_button.dart';
import 'tap_ink.dart';

/// How a card is laid out: with the [wide] sizes or the narrow ones, and its
/// glyph over the name or [beside] it, where the lines have no icon.
typedef _Look = ({bool wide, bool beside});

/// From the roomiest.
const _looks = <_Look>[
  (wide: true, beside: false),
  (wide: false, beside: false),
  (wide: true, beside: true),
  (wide: false, beside: true),
];

final class OriginCards extends StatelessWidget {
  const OriginCards({
    super.key,
    required this.origins,
    required this.selected,
    required this.onSelect,
    required this.columns,
    required this.height,
    this.advised,
  });

  final List<OriginDef> origins;
  final OriginId selected;
  final ValueChanged<OriginId> onSelect;
  final int columns;

  /// The good one for a first era, marked; null when nothing is.
  final OriginId? advised;

  /// The room there is: the cards fill it. One row of them takes the roomiest
  /// look that fits in it; more than one may go on, and scroll.
  final double height;

  static const _gap = AppSpace.s;

  @override
  Widget build(BuildContext context) {
    final rows = (origins.length / columns).ceil(), rowHeight = math.max<double>(0, (height - (rows - 1) * _gap) / rows);
    return Column(
      children: [
        for (var from = 0; from < origins.length; from += columns) ...[
          if (from > 0) const SizedBox(height: _gap),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: rowHeight),
            child: _row(
              context,
              origins.sublist(from, math.min(from + columns, origins.length)),
              height: rows == 1 ? rowHeight : double.infinity,
            ),
          ),
        ],
      ],
    );
  }

  /// The cards behind, and their contents over them, in the first look that is
  /// no higher than [height].
  Widget _row(BuildContext context, List<OriginDef> origins, {required double height}) {
    final wide = GameFrame.of(context).wide;
    // Larger letters need the width of the lines' icons.
    final large = MediaQuery.textScalerOf(context).scale(1) >= AppSize.notebookLargeText;
    return Stack(
      // The contents are as tall as the cards.
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, origin) in origins.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(child: _card(context, origin)),
              ],
            ],
          ),
        ),
        IgnorePointer(
          child: ExcludeSemantics(
            child: FirstThatFits(
              height: height,
              children: [
                for (final look in _looks)
                  if ((wide || !look.wide) && (look.beside || !large)) _contents(context, origins, look),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, OriginDef origin) {
    final l10n = context.l10n, chosen = origin.id == selected, lines = _originCase(l10n, origin.id);
    return _CardButton(
      selected: chosen,
      label: [
        l10n.a11yOriginCard(context.tr(origin.name), '${origins.indexOf(origin) + 1}', '${origins.length}', '$chosen'),
        if (origin.id == advised) l10n.firstStart,
        l10n.a11yOriginPro(lines.pro),
        l10n.a11yOriginCon(lines.con),
      ].join(', '),
      onTap: () => onSelect(origin.id),
    );
  }

  /// One table, so a row starts at the same height in all the cards; and the
  /// mark of the advised one, at the bottom.
  Widget _contents(BuildContext context, List<OriginDef> origins, _Look look) {
    final contents = [for (final origin in origins) _OriginRows(context, origin, look, selected: origin.id == selected)];
    final pad = look.wide ? AppSpace.panel : 10.0;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: pad),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Table(
            columnWidths: {for (var c = 1; c < 2 * contents.length - 1; c += 2) c: const FixedColumnWidth(_gap)},
            children: [
              for (var r = 0; r < contents.first.rows.length; r++)
                TableRow(
                  children: [
                    for (final (i, content) in contents.indexed) ...[
                      if (i > 0) const SizedBox.shrink(),
                      Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: content.rows[r]),
                    ],
                  ],
                ),
            ],
          ),
          if (origins.any((o) => o.id == advised))
            Row(
              children: [
                for (final (i, content) in contents.indexed) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: origins[i].id == advised ? content.advice : null,
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

final class _CardButton extends StatefulWidget {
  const _CardButton({required this.selected, required this.label, required this.onTap});

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  State<_CardButton> createState() => _CardButtonState();
}

final class _CardButtonState extends State<_CardButton> {
  @override
  void initState() {
    super.initState();
    if (widget.selected) WidgetsBinding.instance.addPostFrameCallback((_) => _showWhole());
  }

  /// The card that comes chosen is in sight from the start, clear of the
  /// list's fade.
  void _showWhole() {
    if (!mounted) return;
    final card = context.findRenderObject()! as RenderBox;
    card.showOnScreen(rect: Offset.zero & Size(card.size.width, card.size.height + AppSize.scrollFade));
  }

  @override
  Widget build(BuildContext context) => LabelledButton(
        selected: widget.selected,
        label: widget.label,
        onTap: widget.onTap,
        builder: (onTap) => Material(
          color: widget.selected ? AppColors.accentFill : AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: widget.selected ? const BorderSide(color: AppColors.accent, width: 2) : const BorderSide(color: AppColors.outline),
          ),
          child: TapInk(onTap: onTap),
        ),
      );
}

/// One card's rows, from the top.
final class _OriginRows {
  _OriginRows(BuildContext context, OriginDef origin, this._look, {required this.selected})
      : _name = context.tr(origin.name),
        _origin = origin,
        _l10n = context.l10n,
        _lineStyle = (MediaQuery.sizeOf(context).height >= AppSize.tallScreen ? AppType.body : AppType.label)
            .copyWith(color: AppColors.textPrimary);

  final OriginDef _origin;
  final AppLocalizations _l10n;
  final _Look _look;
  final bool selected;
  final String _name;
  final TextStyle _lineStyle;

  static const _lineIcon = 18.0;

  late final ({GameIcon proIcon, String pro, GameIcon conIcon, String con}) _case = _originCase(_l10n, _origin.id);

  List<Widget> get rows => [
        _look.beside ? _besideName() : _overName(),
        _line(_case.proIcon, _case.pro, good: true),
        _line(_case.conIcon, _case.con, good: false),
      ];

  /// On the card's bottom edge, its mark under the icons of the lines.
  Widget get advice => Padding(
        padding: const EdgeInsets.only(top: AppSpace.s),
        child: Row(
          children: [
            _look.beside ? const AdviceMark() : const SizedBox(width: _lineIcon, child: Center(child: AdviceMark())),
            SizedBox(width: _look.beside ? AppSpace.s - 2 : AppSpace.s),
            Expanded(
              child: Text(
                _l10n.firstStart,
                style: AppType.caption.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  Widget _overName() {
    final glyph = _look.wide ? AppSize.originGlyphWide : AppSize.originGlyph;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // An icon keeps an eighth of its box free: this lines its shape up with the name.
            Transform.translate(offset: Offset(-glyph / 8, 0), child: _glyph(glyph)),
            const Spacer(),
            if (selected) _tick,
          ],
        ),
        const SizedBox(height: AppSpace.s),
        _nameText,
      ],
    );
  }

  Widget _besideName() => Row(
        children: [
          _glyph(AppSize.originGlyphSmall),
          const SizedBox(width: AppSpace.s),
          // Its size is the same with the tick and without it.
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _nameText)),
          SizedBox(width: _tickSize, child: selected ? _tick : null),
        ],
      );

  Widget _glyph(double size) =>
      GameIconView(iconForId(_origin.id.value)!, color: selected ? AppColors.accent : AppColors.textPrimary, size: size);

  Widget get _nameText => Text(_name, style: AppType.headline.copyWith(color: AppColors.textPrimary));

  /// Never the color alone.
  static const _tick = GameIconView(GameIcon.check, color: AppColors.accent, size: _tickSize);
  static const _tickSize = 20.0;

  Widget _line(GameIcon icon, String text, {required bool good}) => Padding(
        padding: EdgeInsets.only(top: _look.wide ? AppSpace.m : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_look.beside) ...[
              FirstLineIcon(icon, style: _lineStyle, color: AppColors.textPrimary, size: _lineIcon),
              const SizedBox(width: AppSpace.s),
            ],
            Expanded(child: Text.rich(TextSpan(children: [directionMark(good: good), TextSpan(text: text)]), style: _lineStyle)),
          ],
        ),
      );
}

/// The one strength and the one weakness of an origin (07 §17.4: UI copy, by
/// origin id).
({GameIcon proIcon, String pro, GameIcon conIcon, String con}) _originCase(AppLocalizations l10n, OriginId id) => switch (id.value) {
      'air' => (proIcon: GameIcon.mobility, pro: l10n.originAirPro, conIcon: GameIcon.food, con: l10n.originAirCon),
      'fire' => (proIcon: GameIcon.heatResistance, pro: l10n.originFirePro, conIcon: GameIcon.longWinter, con: l10n.originFireCon),
      'earth' => (proIcon: GameIcon.terrain, pro: l10n.originEarthPro, conIcon: GameIcon.mobility, con: l10n.originEarthCon),
      _ => (proIcon: GameIcon.temperature, pro: l10n.originWaterPro, conIcon: GameIcon.strength, con: l10n.originWaterCon),
    };
