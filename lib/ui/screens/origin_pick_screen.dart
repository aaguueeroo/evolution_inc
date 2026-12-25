// Origin pick (08 §6.2): the four origins side by side, what the chosen one's
// ability does, and the difficulty of the era in the strip. On a first era the
// good one to begin with comes chosen and marked.

import 'package:flutter/material.dart';

import '../../app/settings.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/difficulty_picker.dart';
import '../widgets/game_frame.dart';
import '../widgets/origin_cards.dart';
import '../widgets/page_strip.dart';
import '../widgets/scroll_fade.dart';

final class OriginPickScreen extends StatefulWidget {
  const OriginPickScreen({super.key});

  @override
  State<OriginPickScreen> createState() => _OriginPickScreenState();
}

final class _OriginPickScreenState extends State<OriginPickScreen> {
  /// The good origin for a first era, if this is one.
  late final OriginDef? _advised = () {
    final s = context.readServices;
    return s.settings.value.firstEra ? s.content.origins.where((o) => o.firstEra).firstOrNull : null;
  }();

  /// The last origin played; the first time, the one to begin with.
  late OriginDef _origin = () {
    final s = context.readServices, origins = s.content.origins;
    return origins.where((o) => o.id.value == s.settings.value.lastOrigin).firstOrNull ?? _advised ?? origins.first;
  }();

  void _choose() {
    if (!ModalRoute.of(context)!.isCurrent) return; // a second tap: the placement is already open
    final s = context.readServices;
    s.controller.newRun(_origin.id, s.settings.value.lastDifficulty);
    Routes.placement(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final frame = GameFrame.of(context);
    final origins = s.content.origins;
    // As tall as the longest of them asks for, so nothing moves when another
    // origin is chosen.
    final ability = IndexedStack(
      alignment: AlignmentDirectional.centerStart,
      index: origins.indexOf(_origin),
      children: [for (final origin in origins) _Ability(origin)],
    );
    // Text this large leaves the cards no room beside a bar with a text in it:
    // two columns, and the ability after them.
    final large = context.largeText;
    final choose = PrimaryButton(label: l10n.originChoose(context.tr(_origin.name)), onPressed: _choose);
    return Scaffold(
      body: Column(
        children: [
          PageStrip(
            title: l10n.originTitle,
            trailing: ValueListenableBuilder<AppSettings>(
              valueListenable: s.settings,
              builder: (context, settings, _) => DifficultyChip(
                level: settings.lastDifficulty,
                onPicked: (level) => s.settings.update((v) => v.copyWith(lastDifficulty: level)),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: frame.pageMargin),
              child: ScrollFade(
                above: true,
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.only(top: _over, bottom: AppSpace.xs),
                    child: Column(
                      children: [
                        OriginCards(
                          origins: origins,
                          selected: _origin.id,
                          onSelect: (id) => setState(() => _origin = s.content.originById[id]!),
                          advised: _advised?.id,
                          columns: large ? 2 : origins.length,
                          height: box.maxHeight - _over - AppSpace.xs,
                        ),
                        if (large) Padding(padding: const EdgeInsets.symmetric(vertical: AppSpace.s), child: ability),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              frame.pageMargin,
              large ? AppSpace.xs : _barPad,
              frame.pageMargin,
              (large ? AppSpace.s : _barPad) + frame.bottom,
            ),
            child: large
                ? SizedBox(width: double.infinity, child: choose)
                : Row(
                    children: [
                      Expanded(child: ability),
                      const SizedBox(width: AppSpace.l),
                      SizedBox(width: frame.wide ? AppSize.chooseButtonWidthWide : AppSize.chooseButtonWidth, child: choose),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// From the strip's line to the cards.
  static const _over = 5.0;

  /// Over and under the bar's text.
  static const _barPad = 7.0;
}

/// The chosen origin's trait, and what its ability does.
final class _Ability extends StatelessWidget {
  const _Ability(this.origin);

  final OriginDef origin;

  static const _icon = 15.0;

  @override
  Widget build(BuildContext context) {
    final ability = origin.ability;
    final head = context.l10n.originBar(Names(context).trait(origin.traitBias), context.tr(ability.name));
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpace.xs),
              child: GameIconView(iconForId(origin.traitBias.value)!, color: AppColors.textPrimary, size: _icon),
            ),
          ),
          TextSpan(
            text: head,
            semanticsLabel: spoken(head),
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          ),
          TextSpan(text: ' ${context.tr(ability.description)}'),
        ],
      ),
      style: AppType.label.copyWith(color: AppColors.textSecondary),
    );
  }
}
