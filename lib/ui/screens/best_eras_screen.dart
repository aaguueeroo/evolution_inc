// Best eras (08 §6.11): the local leaderboard, one difficulty at a time,
// filtered by origin; a row opens its summary, read-only.

import 'package:flutter/material.dart';

import '../../app/best_eras.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../era_words.dart';
import '../names.dart';
import '../notebook/notebook_texts.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/game_frame.dart';
import '../widgets/labelled_button.dart';
import '../widgets/page_strip.dart';
import '../widgets/segment_tabs.dart';
import '../widgets/tap_ink.dart';
import 'summary_screen.dart';

final class BestErasScreen extends StatefulWidget {
  const BestErasScreen({super.key});

  @override
  State<BestErasScreen> createState() => _BestErasScreenState();
}

final class _BestErasScreenState extends State<BestErasScreen> {
  /// Every level's, best first; null until read.
  List<EraRecord>? _eras;

  /// The one of the last era played, until the player picks another.
  Difficulty? _level;

  /// Null: all origins.
  OriginId? _origin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.readServices;
    final eras = await s.bestEras.loadAll();
    if (!mounted) return;
    // The one just ended may not be in the list; a saved one replaced after it is.
    final last = [...eras, ?s.runs.lastEra.value?.$1]
        .fold<EraRecord?>(null, (a, e) => a == null || e.endedAt.isAfter(a.endedAt) ? e : a);
    setState(() {
      _eras = eras;
      _level = last?.difficulty ?? s.settings.value.lastDifficulty;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GameFrame.of(context);
    final names = Names(context);
    final eras = _eras, level = _level;
    if (eras == null || level == null) return Scaffold(body: PageStrip(title: l10n.leaderboardTitle));
    final large = context.largeText;
    final filters = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Filter(
          label: l10n.leaderboardAll,
          semanticsLabel: l10n.leaderboardAll,
          selected: _origin == null,
          onTap: () => setState(() => _origin = null),
        ),
        for (final o in context.services.content.origins)
          _Filter(
            label: _origin == o.id && f.wide ? names.origin(o.id) : null,
            icon: iconForId(o.id.value),
            semanticsLabel: l10n.a11yLeaderboardFilter(names.origin(o.id), '${_origin == o.id}'),
            selected: _origin == o.id,
            onTap: () => setState(() => _origin = o.id),
          ),
      ],
    );
    final levels = SegmentTabs<Difficulty>(
      padding: f.wide ? AppSpace.panel : AppSpace.s,
      tabs: [
        for (final d in Difficulty.values)
          SegmentTab(
            d,
            names.formats.difficulty(d),
            semanticsLabel: l10n.a11yLeaderboardLevel(names.formats.difficulty(d), '${d == level}'),
          ),
      ],
      selected: level,
      onTab: (d) => setState(() => _level = d),
    );
    final all = [for (final e in eras) if (e.difficulty == level) e];
    final rows = [
      for (final (i, e) in all.indexed)
        if (_origin == null || e.origin == _origin) (i + 1, e),
    ];
    final margin = f.pageMargin;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageStrip(
            title: l10n.leaderboardTitle,
            // The longest language and an origin's name at once.
            trailing: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!large) ...[filters, SizedBox(width: f.wide ? AppSpace.l : AppSpace.xs)],
                  levels,
                ],
              ),
            ),
          ),
          if (large)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: AppSpace.xs),
              child: filters,
            ),
          Expanded(
            child: rows.isEmpty
                ? _Empty(origin: _origin, level: level)
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(margin, AppSpace.s, margin, f.bottom + AppSpace.l),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s),
                    itemBuilder: (context, i) => Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: AppSize.pageMaxWidth),
                        child: LeaderboardRow(rank: rows[i].$1, record: rows[i].$2),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// An origin's glyph, or a word; 36 high in 48 to the touch.
final class _Filter extends StatelessWidget {
  const _Filter({
    required this.semanticsLabel,
    required this.selected,
    required this.onTap,
    this.label,
    this.icon,
  });

  final String? label;
  final GameIcon? icon;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  static const _height = 36.0;

  @override
  Widget build(BuildContext context) => LabelledButton(
        selected: selected,
        label: semanticsLabel,
        onTap: onTap,
        builder: (onTap) => TapInk(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: GameFrame.of(context).wide ? AppSpace.xs : 3,
              vertical: (AppSize.touchTarget - _height) / 2,
            ),
            child: Container(
              constraints: const BoxConstraints(minWidth: _height, minHeight: _height),
              padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : AppSpace.s),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: selected ? AppColors.accent : AppColors.none, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon case final icon?)
                    GameIconView(icon, color: selected ? AppColors.accent : AppColors.textPrimary, size: 20),
                  if (icon != null && label != null) const SizedBox(width: AppSpace.xs),
                  if (label case final label?)
                    Text(label, style: AppType.label.copyWith(color: AppColors.textPrimary)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// LeaderboardRow: rank · tier · «4,862 · Civilization» over «Epoch 24 · peak
/// 812k» · origin · date.
final class LeaderboardRow extends StatelessWidget {
  const LeaderboardRow({super.key, required this.rank, required this.record});

  final int rank;
  final EraRecord record;

  static const _minHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final r = record;
    // The epoch the era reached (a full era: 24).
    final details = l10n.leaderboardRow(f.whole(r.endEpoch ?? r.epochsSurvived), f.population(r.peakPopulation));
    final date = dateText(l10n, r.endedAt);
    final tier = tierName(context, r.tier);
    final origin = names.origin(r.origin);
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    final where = [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconForId(r.origin.value) case final icon?) ...[
            GameIconView(icon, color: AppColors.accent, size: 20),
            const SizedBox(width: AppSpace.xs),
          ],
          Text(origin, style: AppType.label.copyWith(color: AppColors.textPrimary)),
        ],
      ),
      Text(date, style: caption),
    ];
    return LabelledButton(
      label: l10n.a11yLeaderboardRow('$rank', tier, f.whole(r.score), origin, details, date),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SummaryView(record: r, readOnly: true)),
      ),
      builder: (onTap) => Material(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: TapInk(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: _minHeight),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.panel, vertical: AppSpace.xs),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 24),
                  child: Text('$rank', style: AppType.numberSmall.copyWith(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: AppSpace.s),
                GameIconView(tierIcon(r.tier), color: r.tier == Tier.extinct ? AppColors.danger : AppColors.accent, size: 20),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${f.whole(r.score)} · $tier', style: AppType.bodyStrong),
                      Text(details, style: caption),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.m),
                if (context.largeText)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: where)
                else ...[
                  SizedBox(width: 84, child: where[0]),
                  const SizedBox(width: AppSpace.l),
                  SizedBox(width: 92, child: Align(alignment: Alignment.centerRight, child: where[1])),
                ],
                const SizedBox(width: AppSpace.m),
                const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// No era of [origin] (null: any) at [level] yet.
final class _Empty extends StatelessWidget {
  const _Empty({required this.origin, required this.level});

  final OriginId? origin;
  final Difficulty level;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final difficulty = names.formats.difficulty(level);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.screenMargin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GameIconView(GameIcon.leaderboard, color: AppColors.textSecondary, size: 40),
              const SizedBox(height: AppSpace.m),
              Text(
                origin == null
                    ? l10n.leaderboardEmpty(difficulty)
                    : l10n.leaderboardEmptyOrigin(names.origin(origin!), difficulty),
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpace.l),
              PrimaryButton(label: l10n.leaderboardNewRun, onPressed: () => Routes.newRun(context)),
            ],
          ),
        ),
      ),
    );
  }
}
