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
import 'game_frame.dart';
import 'labelled_button.dart';
import 'tap_ink.dart';

final class OriginCards extends StatelessWidget {
  const OriginCards({
    super.key,
    required this.origins,
    required this.selected,
    required this.onSelect,
    required this.columns,
    this.advised,
    this.minHeight = 0,
  });

  final List<OriginDef> origins;
  final OriginId selected;
  final ValueChanged<OriginId> onSelect;
  final int columns;

  /// The good one for a first era, marked; null when nothing is.
  final OriginId? advised;

  /// The room there is: the cards fill it.
  final double minHeight;

  static const _gap = AppSpace.s;

  @override
  Widget build(BuildContext context) {
    final rows = (origins.length / columns).ceil();
    return Column(
      children: [
        for (var from = 0; from < origins.length; from += columns) ...[
          if (from > 0) const SizedBox(height: _gap),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, (minHeight - (rows - 1) * _gap) / rows)),
            child: _row(context, from, math.min(from + columns, origins.length)),
          ),
        ],
      ],
    );
  }

  /// The cards behind, and one table of their contents over them; the mark of
  /// the advised one, at the bottom.
  Widget _row(BuildContext context, int from, int to) {
    final contents = [
      for (var i = from; i < to; i++)
        _OriginRows(context, origins[i], selected: origins[i].id == selected, advised: origins[i].id == advised),
    ];
    final pad = GameFrame.of(context).wide ? AppSpace.panel : 10.0;
    return Stack(
      // The contents are as tall as the cards.
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = from; i < to; i++) ...[
                if (i > from) const SizedBox(width: _gap),
                Expanded(
                  child: _CardButton(
                    selected: origins[i].id == selected,
                    label: [
                      context.l10n.a11yOriginCard(
                        contents[i - from].name,
                        '${i + 1}',
                        '${origins.length}',
                        '${origins[i].id == selected}',
                      ),
                      ...contents[i - from].spokenRows,
                    ].join(', '),
                    onTap: () => onSelect(origins[i].id),
                  ),
                ),
              ],
            ],
          ),
        ),
        IgnorePointer(
          child: ExcludeSemantics(
            child: Padding(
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
                  if (contents.any((c) => c.advised))
                    Row(
                      children: [
                        for (final (i, content) in contents.indexed) ...[
                          if (i > 0) const SizedBox(width: _gap),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: pad),
                              child: content.advised ? content.advice : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class _CardButton extends StatelessWidget {
  const _CardButton({required this.selected, required this.label, required this.onTap});

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LabelledButton(
        selected: selected,
        label: label,
        onTap: onTap,
        builder: (onTap) => Material(
          color: selected ? AppColors.accentFill : AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: selected ? const BorderSide(color: AppColors.accent, width: 2) : const BorderSide(color: AppColors.outline),
          ),
          child: TapInk(onTap: onTap),
        ),
      );
}

/// One card's rows, from the top.
final class _OriginRows {
  _OriginRows(BuildContext context, OriginDef origin, {required this.selected, required this.advised})
      : name = context.tr(origin.name),
        _origin = origin,
        _l10n = context.l10n,
        _wide = GameFrame.of(context).wide,
        _large = MediaQuery.textScalerOf(context).scale(1) >= AppSize.notebookLargeText,
        _lineStyle = (MediaQuery.sizeOf(context).height >= AppSize.tallScreen ? AppType.body : AppType.label)
            .copyWith(color: AppColors.textPrimary);

  final OriginDef _origin;
  final AppLocalizations _l10n;
  final bool selected;

  /// The good one for a first era.
  final bool advised;
  final String name;
  final bool _wide;

  /// Text that needs the icons' width.
  final bool _large;
  final TextStyle _lineStyle;

  static const _lineIcon = 18.0;

  late final ({GameIcon proIcon, String pro, GameIcon conIcon, String con}) _case = _originCase(_l10n, _origin.id);

  /// What the card says, as it is read after its name.
  List<String> get spokenRows => [
        if (advised) _l10n.firstStart,
        _l10n.a11yOriginPro(_case.pro),
        _l10n.a11yOriginCon(_case.con),
      ];

  List<Widget> get rows => [
        _large ? _besideName() : _overName(),
        _line(_case.proIcon, _case.pro, good: true),
        _line(_case.conIcon, _case.con, good: false),
      ];

  /// On the card's bottom edge, its mark under the icons of the lines.
  Widget get advice => Padding(
        padding: const EdgeInsets.only(top: AppSpace.s),
        child: Row(
          children: [
            _large ? const AdviceMark() : const SizedBox(width: _lineIcon, child: Center(child: AdviceMark())),
            SizedBox(width: _large ? AppSpace.s - 2 : AppSpace.s),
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
    final glyph = _wide ? AppSize.originGlyphWide : AppSize.originGlyph;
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
        _name,
      ],
    );
  }

  Widget _besideName() => Row(
        children: [
          _glyph(AppSize.originGlyphSmall),
          const SizedBox(width: AppSpace.s),
          // Its size is the same with the tick and without it.
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _name)),
          SizedBox(width: _tickSize, child: selected ? _tick : null),
        ],
      );

  Widget _glyph(double size) =>
      GameIconView(iconForId(_origin.id.value)!, color: selected ? AppColors.accent : AppColors.textPrimary, size: size);

  Widget get _name => Text(name, style: AppType.headline.copyWith(color: AppColors.textPrimary));

  /// Never the color alone.
  static const _tick = GameIconView(GameIcon.check, color: AppColors.accent, size: _tickSize);
  static const _tickSize = 20.0;

  Widget _line(GameIcon icon, String text, {required bool good}) => Padding(
        padding: EdgeInsets.only(top: _wide ? AppSpace.m : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_large) ...[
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
