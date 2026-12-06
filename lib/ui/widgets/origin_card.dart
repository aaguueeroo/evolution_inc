// OriginCard (06 §8): glyph, name, flavor, bias, ability, shines / struggles,
// start regions.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';

final class OriginCard extends StatelessWidget {
  const OriginCard({super.key, required this.origin});

  final OriginDef origin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final content = context.services.content;
    final (shines, struggles) = originLines(l10n, origin.id);
    final starts = [
      for (final r in content.regions)
        if (r.matches(origin.startRule)) context.tr(r.name),
    ];
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpace.l, bottom: AppSpace.xs),
          child: Text(text, style: AppType.label.copyWith(color: AppColors.textSecondary)),
        );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: AppColors.outline),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.l + AppSpace.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: GameIconView(iconForId(origin.id.value)!, color: AppColors.accent, size: 64)),
            const SizedBox(height: AppSpace.m),
            Center(child: Semantics(header: true, child: Text(context.tr(origin.name), style: AppType.title))),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.tr(origin.flavor),
              textAlign: TextAlign.center,
              style: AppType.caption.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: AppSpace.m),
            Center(
              child: _Chip(
                icon: iconForId(origin.traitBias.value),
                text: l10n.originStartsWith(context.tr(content.traitById[origin.traitBias]!.name)),
              ),
            ),
            label(l10n.originAbility),
            Text(context.tr(origin.ability.name), style: AppType.bodyStrong),
            Text(context.tr(origin.ability.description), style: AppType.body.copyWith(color: AppColors.textPrimary)),
            label(l10n.originShines),
            Text(shines, style: AppType.body),
            label(l10n.originStruggles),
            Text(struggles, style: AppType.body),
            label(l10n.originStartRegions),
            Wrap(
              spacing: AppSpace.s,
              runSpacing: AppSpace.s,
              children: [for (final name in starts) _Chip(text: name)],
            ),
          ],
        ),
      ),
    );
  }
}

/// The «shines when / struggles when» lines of an origin (07 §3: UI copy for
/// now, by origin id).
(String, String) originLines(AppLocalizations l10n, OriginId id) => switch (id.value) {
      'air' => (l10n.originAirShines, l10n.originAirStruggles),
      'fire' => (l10n.originFireShines, l10n.originFireStruggles),
      'earth' => (l10n.originEarthShines, l10n.originEarthStruggles),
      _ => (l10n.originWaterShines, l10n.originWaterStruggles),
    };

final class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.icon});

  final String text;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.xs + 2),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.chip)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              GameIconView(icon!, color: AppColors.accent, size: 16),
              const SizedBox(width: AppSpace.s - 2),
            ],
            Flexible(child: Text(text, style: AppType.label.copyWith(color: AppColors.textPrimary))),
          ],
        ),
      );
}
