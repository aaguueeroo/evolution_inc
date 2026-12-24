// Origin pick (08 §6.2): the four origins side by side, what the chosen one's
// ability does, and the difficulty of the era in the strip.

import 'package:flutter/material.dart';

import '../../app/settings.dart';
import '../../sim/sim.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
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
  /// The last origin played; the first time, the first one.
  late OriginDef _origin = () {
    final s = context.readServices;
    final origins = s.content.origins;
    return origins.where((o) => o.id.value == s.settings.value.lastOrigin).firstOrNull ?? origins.first;
  }();

  void _choose() {
    if (!ModalRoute.of(context)!.isCurrent) return; // a second tap: the placement is already open
    final s = context.readServices;
    s.settings.update((v) => v.copyWith(lastOrigin: _origin.id.value));
    s.controller.newRun(_origin.id, s.settings.value.lastDifficulty);
    Routes.placement(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final frame = GameFrame.of(context);
    final ability = _Ability(_origin.ability);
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
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.only(top: _over, bottom: AppSpace.xs),
                    child: Column(
                      children: [
                        OriginCards(
                          origins: s.content.origins,
                          selected: _origin.id,
                          onSelect: (id) => setState(() => _origin = s.content.originById[id]!),
                          columns: large ? 2 : s.content.origins.length,
                          minHeight: box.maxHeight - _over - AppSpace.xs,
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
            padding: EdgeInsets.fromLTRB(frame.pageMargin, large ? AppSpace.xs : AppSpace.s, frame.pageMargin, AppSpace.s + frame.bottom),
            child: large
                ? SizedBox(width: double.infinity, child: choose)
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _barHeight),
                    child: Row(
                      children: [
                        Expanded(child: ability),
                        const SizedBox(width: AppSpace.l),
                        SizedBox(width: frame.wide ? AppSize.chooseButtonWidthWide : AppSize.chooseButtonWidth, child: choose),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// From the strip's line to the cards.
  static const _over = 5.0;

  /// Three lines: the cards don't resize as the ability's text changes.
  static const _barHeight = 54.0;
}

/// What the chosen origin's ability does.
final class _Ability extends StatelessWidget {
  const _Ability(this.ability);

  final AbilityDef ability;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: context.tr(ability.name),
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            ),
            TextSpan(text: '  ${context.tr(ability.description)}'),
          ],
        ),
        style: AppType.label.copyWith(color: AppColors.textSecondary),
      );
}
