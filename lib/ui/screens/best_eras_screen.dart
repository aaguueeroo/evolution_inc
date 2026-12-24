// Best eras (05 §5.15): the local leaderboard, filtered by origin; a row
// opens its summary, read-only.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/best_eras.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/labelled_button.dart';
import '../widgets/screen_header.dart';
import '../widgets/tap_ink.dart';
import 'summary_screen.dart';

final class BestErasScreen extends StatefulWidget {
  const BestErasScreen({super.key});

  @override
  State<BestErasScreen> createState() => _BestErasScreenState();
}

final class _BestErasScreenState extends State<BestErasScreen> {
  late final Future<List<EraRecord>> _eras = context.readServices.bestEras.load(Difficulty.gentle);

  /// Null: all origins.
  OriginId? _origin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: l10n.leaderboardTitle),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
              child: Row(
                children: [
                  _Filter(label: l10n.leaderboardAll, selected: _origin == null, onTap: () => setState(() => _origin = null)),
                  for (final o in context.services.content.origins) ...[
                    const SizedBox(width: AppSpace.s),
                    _Filter(
                      label: names.origin(o.id),
                      icon: iconForId(o.id.value),
                      selected: _origin == o.id,
                      onTap: () => setState(() => _origin = o.id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.m),
            Expanded(
              child: FutureBuilder<List<EraRecord>>(
                future: _eras,
                builder: (context, snap) {
                  final all = snap.data;
                  if (all == null) return const SizedBox.shrink();
                  if (all.isEmpty) return const _Empty();
                  final rows = [
                    for (var i = 0; i < all.length; i++)
                      if (_origin == null || all[i].origin == _origin) (i + 1, all[i]),
                  ];
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.xl),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s),
                    itemBuilder: (context, i) => LeaderboardRow(rank: rows[i].$1, record: rows[i].$2),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Filter extends StatelessWidget {
  const _Filter({required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final GameIcon? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onAccent : AppColors.textPrimary;
    return LabelledButton(
      selected: selected,
      label: label,
      onTap: onTap,
      builder: (onTap) => Material(
        color: selected ? AppColors.accent : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: TapInk(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[GameIconView(icon!, color: fg, size: 16), const SizedBox(width: AppSpace.xs)],
                Text(label, style: AppType.label.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// LeaderboardRow (06 §8): rank · tier icon · score · origin glyph ·
/// «Epoch 24 · peak 812k» · date.
final class LeaderboardRow extends StatelessWidget {
  const LeaderboardRow({super.key, required this.rank, required this.record});

  final int rank;
  final EraRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final r = record;
    // The epoch the era reached (a full era: 24).
    final details = l10n.leaderboardRow(f.whole(r.endEpoch ?? r.epochsSurvived), f.population(r.peakPopulation));
    final date = DateFormat.yMMMd(l10n.localeName).format(r.endedAt.toLocal());
    final tier = tierName(context, r.tier);
    return LabelledButton(
      label: l10n.a11yLeaderboardRow('$rank', tier, f.whole(r.score), names.origin(r.origin), details, date),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SummaryView(record: r, readOnly: true)),
      ),
      builder: (onTap) => Material(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: TapInk(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.m),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text('$rank', style: AppType.numberSmall.copyWith(color: AppColors.textSecondary)),
                ),
                GameIconView(tierIcon(r.tier), color: r.tier == Tier.extinct ? AppColors.danger : AppColors.accent, size: 20),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${f.whole(r.score)} · $tier', style: AppType.bodyStrong),
                      Text(details, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (iconForId(r.origin.value) case final icon?) GameIconView(icon, color: AppColors.accent, size: 20),
                    Text(date, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.screenMargin),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const GameIconView(GameIcon.leaderboard, color: AppColors.textSecondary, size: 40),
          const SizedBox(height: AppSpace.m),
          Text(l10n.leaderboardEmpty, textAlign: TextAlign.center, style: AppType.body.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpace.l),
          PrimaryButton(label: l10n.leaderboardNewRun, onPressed: () => Routes.newRun(context)),
        ],
      ),
    );
  }
}
