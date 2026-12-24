// The origins side by side (OriginCard, 08 §6.2): every card shows the same
// rows, and a row starts at the same height in all of them, so eyes compare
// across. The whole card is the button.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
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
    this.minHeight = 0,
  });

  final List<OriginDef> origins;
  final OriginId selected;
  final ValueChanged<OriginId> onSelect;
  final int columns;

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

  /// The cards behind, and one table of their contents over them.
  Widget _row(BuildContext context, int from, int to) {
    final contents = [for (var i = from; i < to; i++) _OriginRows(context, origins[i], selected: origins[i].id == selected)];
    final pad = GameFrame.of(context).wide ? AppSpace.panel : 10.0;
    return Stack(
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
            child: Table(
              columnWidths: {for (var c = 1; c < 2 * columns - 1; c += 2) c: const FixedColumnWidth(_gap)},
              children: [
                for (var r = 0; r < contents.first.rows.length; r++)
                  TableRow(
                    children: [
                      for (final (i, content) in contents.indexed) ...[
                        if (i > 0) const SizedBox.shrink(),
                        Padding(
                          padding: EdgeInsets.fromLTRB(pad, r == 0 ? pad : 0, pad, r == contents.first.rows.length - 1 ? pad : 0),
                          child: content.rows[r],
                        ),
                      ],
                    ],
                  ),
              ],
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
  _OriginRows(BuildContext context, OriginDef origin, {required this.selected})
      : name = context.tr(origin.name),
        _origin = origin,
        _l10n = context.l10n,
        _trait = '${Names(context).trait(origin.traitBias)} +1',
        _ability = context.tr(origin.ability.name);

  final OriginDef _origin;
  final AppLocalizations _l10n;
  final bool selected;
  final String name;
  final String _trait;
  final String _ability;

  late final (String, String) _lines = originLines(_l10n, _origin.id);

  /// The rows' texts as they are read after the card's name.
  List<String> get spokenRows => [
        _trait,
        _ability,
        '${_l10n.originShines}: ${_lines.$1}',
        '${_l10n.originStruggles}: ${_lines.$2}',
      ];

  List<Widget> get rows => [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.xs),
          child: Row(
            children: [
              GameIconView(iconForId(_origin.id.value)!, color: selected ? AppColors.accent : AppColors.textPrimary, size: 28),
              const SizedBox(width: AppSpace.s),
              Expanded(child: Text(name, style: AppType.headline.copyWith(color: AppColors.textPrimary))),
              // Never the color alone.
              if (selected) const GameIconView(GameIcon.check, color: AppColors.accent, size: 20),
            ],
          ),
        ),
        _fact(iconForId(_origin.traitBias.value)!, _trait, AppType.label),
        _fact(GameIcon.genes, _ability, AppType.label.copyWith(fontWeight: FontWeight.w600)),
        _case(_l10n.originShines, _lines.$1),
        _case(_l10n.originStruggles, _lines.$2),
      ];

  static Widget _fact(GameIcon icon, String text, TextStyle style) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FirstLineIcon(icon, style: style, color: AppColors.textPrimary, size: 16),
            const SizedBox(width: AppSpace.s - 2),
            Expanded(child: Text(text, style: style.copyWith(color: AppColors.textPrimary))),
          ],
        ),
      );

  static Widget _case(String heading, String text) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: AppType.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            Text(text, style: AppType.caption.copyWith(color: AppColors.textPrimary)),
          ],
        ),
      );
}

/// The «shines when / struggles when» lines of an origin (07 §3: UI copy for
/// now, by origin id).
(String, String) originLines(AppLocalizations l10n, OriginId id) => switch (id.value) {
      'air' => (l10n.originAirShines, l10n.originAirStruggles),
      'fire' => (l10n.originFireShines, l10n.originFireStruggles),
      'earth' => (l10n.originEarthShines, l10n.originEarthStruggles),
      _ => (l10n.originWaterShines, l10n.originWaterStruggles),
    };
