// Run summary (08 §6.10): the era as a line that replays, how it ended and
// what it lacked, its score with the three parts, what it left in the
// notebook, one thing to try, and another era in one tap. The same view opens
// read-only from Best eras.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/achievements/achievement_defs.dart';
import '../../app/achievements/notebook_view.dart';
import '../../app/app_limits.dart';
import '../../app/best_eras.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../era_words.dart';
import '../haptics.dart';
import '../names.dart';
import '../notebook/notebook_pick.dart';
import '../notebook/notebook_texts.dart';
import '../routes.dart';
import '../sounds.dart';
import '../widgets/buttons.dart';
import '../widgets/era_record_strip.dart';
import '../widgets/first_line_icon.dart';
import '../widgets/game_frame.dart';
import '../widgets/labelled_button.dart';
import '../widgets/notebook_marks.dart';
import '../widgets/page_strip.dart';
import '../widgets/reading_order.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/tap_ink.dart';

/// The era that just ended (RunStore.lastEra), with its rank once written.
final class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<(EraRecord, int?)?>(
        valueListenable: context.services.runs.lastEra,
        builder: (context, last, _) => last == null
            ? const Scaffold(body: SizedBox.expand())
            : SummaryView(record: last.$1, rank: last.$2, news: context.services.runs.lastEraNews),
      );
}

final class SummaryView extends StatefulWidget {
  const SummaryView({super.key, required this.record, this.rank, this.news, this.readOnly = false});

  final EraRecord record;

  /// Its place in Best eras, for the note; null when it didn't make the list
  /// or isn't known yet.
  final int? rank;

  /// What the era added to the notebook.
  final EraNews? news;

  /// Opened from Best eras: a way back, no replay, no next steps.
  final bool readOnly;

  @override
  State<SummaryView> createState() => _SummaryViewState();
}

final class _SummaryViewState extends State<SummaryView> with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: SummaryMotion.whole,
  )..addListener(_buzz);
  bool _started = false;
  bool _buzzed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.readOnly || context.reduceMotion || MediaQuery.accessibleNavigationOf(context)) {
      _buzzed = widget.readOnly;
      _enter.value = 1;
    } else {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  /// With the first new achievement.
  void _buzz() {
    if (_buzzed || _progress(SummaryMotion.card, AppMotion.medium) == 0) return;
    _buzzed = true;
    if (widget.news?.achievements.isNotEmpty ?? false) haptic(context, Haptic.light);
  }

  double _progress(int from, Duration length, [Curve curve = Curves.linear]) =>
      curve.transform(((_enter.value * _enter.duration!.inMilliseconds - from) / length.inMilliseconds).clamp(0.0, 1.0));

  void _toEnd() {
    if (_enter.isAnimating) _enter.value = 1;
  }

  /// [child] fades in [from] that moment; it has its place from the start.
  Widget _fadeIn(int from, Widget child) => AnimatedBuilder(
        animation: _enter,
        builder: (context, child) => Opacity(opacity: _progress(from, AppMotion.medium), child: child),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final f = GameFrame.of(context);
    final large = MediaQuery.textScalerOf(context).scale(1) >= AppSize.maxTextScaleHud;
    final readOnly = widget.readOnly;
    final margin = f.wide ? f.pageMargin : math.max(f.inset, AppSpace.l);
    final nudge = readOnly ? null : widget.news?.nudge;

    final record = ReadingOrder(
      3,
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, f.wide ? AppSpace.m + 2 : AppSpace.s, margin, 0),
        child: AnimatedBuilder(
          animation: _enter,
          builder: (context, _) => EraRecordStrip(record: widget.record, replayed: _replayed),
        ),
      ),
    );
    final missing = _missing(context);
    // Narrow, the left column is for how the era ended, its score and what
    // shaped it.
    final missingAside = !large && !f.wide;
    final story = _story(context, f, missing: missingAside ? null : missing);
    final card = ReadingOrder(2, child: _fadeIn(SummaryMotion.card, _card(context, f, scrolls: !large)));
    final nudgeRow = nudge == null
        ? null
        : ReadingOrder(4, child: _fadeIn(SummaryMotion.nudge, NudgeRow(nudge: nudge)));

    final Widget body;
    if (large) {
      body = SingleChildScrollView(
        padding: EdgeInsets.only(bottom: readOnly ? f.bottom + AppSpace.l : AppSpace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            record,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: AppSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ReadingOrder(1, child: story),
                  const SizedBox(height: AppSpace.l),
                  card,
                  if (nudgeRow != null) ...[const SizedBox(height: AppSpace.s), nudgeRow],
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      body = Column(
        children: [
          record,
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    // Round its scroll: the order counts among siblings.
                    child: ReadingOrder(
                      1,
                      child: LayoutBuilder(
                        builder: (context, box) => ScrollFade(
                          child: SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: box.maxHeight),
                              child: Center(child: story),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: f.wide ? 40 : 20),
                  SizedBox(
                    width: f.wide ? AppSize.summaryCardWidthWide : AppSize.summaryCardWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: f.wide ? AppSpace.l : AppSpace.m - 2),
                        Expanded(child: card),
                        if (missingAside && missing != null)
                          Padding(padding: const EdgeInsets.only(top: AppSpace.s - 2), child: missing),
                        if (nudgeRow != null) ...[const SizedBox(height: AppSpace.xs), nudgeRow],
                        SizedBox(height: readOnly ? math.max(f.bottom, AppSpace.m) : (nudgeRow == null ? AppSpace.xs : 0)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: readOnly ? null : AppColors.none,
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _toEnd(),
        onPointerSignal: (_) => _toEnd(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!readOnly)
              FadeTransition(
                opacity: (ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation)
                    .drive(CurveTween(curve: AppMotion.slowCurve)),
                child: const Stack(
                  fit: StackFit.expand,
                  children: [ColoredBox(color: AppColors.canvas), _EndedWorld(), _Veil()],
                ),
              ),
            Column(
              children: [
                if (readOnly)
                  ReadingOrder(0, child: PageStrip(title: tierName(context, widget.record.tier)))
                else
                  SizedBox(height: f.padding.top),
                Expanded(child: body),
                if (!readOnly) ReadingOrder(5, child: _Bar(record: widget.record, margin: margin, large: large)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  double get _replayed => _progress(SummaryMotion.record, AppMotion.eraReplay, Curves.easeInOut);

  /// What the next stage lacked, if it is known.
  Widget? _missing(BuildContext context) => switch (eraMissing(context, widget.record)) {
        final text? => _fadeIn(
            SummaryMotion.notes,
            Text(text, style: AppType.label.copyWith(color: AppColors.textSecondary)),
          ),
        null => null,
      };

  Widget _story(BuildContext context, GameFrame f, {Widget? missing}) {
    final l10n = context.l10n;
    final r = widget.record;
    final whole = Names(context).formats.whole;
    final label = AppType.label.copyWith(color: AppColors.textSecondary);
    final color = r.tier == Tier.extinct ? AppColors.danger : AppColors.accent;
    final tooShort = !widget.readOnly && !r.counts;
    final note = widget.readOnly
        ? null
        : (tooShort
            ? l10n.summaryTooShort('${minEraEpochs + 1}')
            : switch (widget.rank) {
                null => null,
                1 => l10n.summaryNewBest(Names(context).formats.difficulty(r.difficulty)),
                final rank => l10n.summaryRank('$rank', Names(context).formats.difficulty(r.difficulty)),
              });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _fadeIn(
          0,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Read-only, the strip says it.
              if (!widget.readOnly)
                Row(
                  children: [
                    GameIconView(tierIcon(r.tier), color: color, size: 30),
                    const SizedBox(width: AppSpace.m - 2),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          tierName(context, r.tier),
                          style: (f.wide ? AppType.display : AppType.displaySmall).copyWith(color: color),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpace.xs),
              Text(eraStory(context, r), style: AppType.body),
            ],
          ),
        ),
        if (missing != null) Padding(padding: const EdgeInsets.only(top: AppSpace.s - 2), child: missing),
        SizedBox(height: f.wide ? AppSpace.l + 2 : AppSpace.m - 2),
        Row(
          children: [
            Semantics(
              label: '${l10n.summaryScore}, ${whole(r.score)}',
              excludeSemantics: true,
              child: AnimatedBuilder(
                animation: _enter,
                builder: (context, _) => Text(whole(r.score * _replayed), style: AppType.score),
              ),
            ),
            const SizedBox(width: AppSpace.panel),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Text(l10n.summaryScore, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                  ),
                  if (note != null)
                    _fadeIn(
                      SummaryMotion.notes,
                      Text(
                        note,
                        style: tooShort ? label : label.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (eraShapedBy(context, r) case final lines when lines.isNotEmpty)
          _fadeIn(
            SummaryMotion.notes,
            Padding(
              padding: EdgeInsets.only(top: f.wide ? AppSpace.m : AppSpace.s),
              // Narrow, the heading's room goes to the lines; it is still read.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                header: !f.wide,
                label: f.wide ? null : l10n.summaryShapedTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (f.wide) _CardHeading(l10n.summaryShapedTitle),
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FirstLineIcon(line.icon, style: AppType.label, color: line.good ? AppColors.accent : AppColors.warning, size: 18),
                            const SizedBox(width: AppSpace.s),
                            Expanded(child: Text(line.text, semanticsLabel: spoken(line.text), style: AppType.label)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(BuildContext context, GameFrame f, {required bool scrolls}) {
    final l10n = context.l10n;
    final names = Names(context);
    final formats = names.formats;
    final b = context.services.content.balance;
    final r = widget.record;
    final achievements = widget.readOnly ? const <AchievementDef>[] : widget.news?.achievements ?? const [];
    final entries = widget.readOnly ? 0 : widget.news?.newEntries ?? 0;
    final hasNews = achievements.isNotEmpty || entries > 0;
    final stagePoints = (b.wStage[r.maxStage] ?? 0).round();
    final epochPoints = (b.wEpoch * r.epochsSurvived).round();
    final peakPoints = (r.score - stagePoints - epochPoints).clamp(0, r.score);
    final rowHeight = hasNews ? (f.wide ? 32.0 : 30.0) : (f.wide ? 40.0 : 38.0);
    final origin = names.origin(r.origin), level = formats.difficulty(r.difficulty);
    final facts = r.genes == null
        ? l10n.summaryFactsShort(origin, level, '${r.seed}')
        : l10n.summaryFacts(origin, level, '${r.seed}', r.genes!);
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.panel, vertical: f.wide ? AppSpace.panel : AppSpace.m - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasNews) ...[
            _CardHeading(l10n.summaryNewHere),
            for (final (i, a) in achievements.indexed) _achievement(context, a, i),
            _EntriesRow(entries: entries),
          ],
          _CardHeading(l10n.summaryPartsTitle),
          _ScorePart(
            label: l10n.summaryPartStage,
            detail: formats.stage(r.maxStage),
            points: formats.whole(stagePoints),
            height: rowHeight,
          ),
          _ScorePart(
            label: l10n.summaryPartEpochs,
            detail: formats.whole(r.epochsSurvived),
            points: formats.whole(epochPoints),
            height: rowHeight,
          ),
          _ScorePart(
            label: l10n.summaryPartPeak,
            detail: formats.population(r.peakPopulation),
            points: formats.whole(peakPoints),
            height: rowHeight,
          ),
          const SizedBox(height: AppSpace.s),
          Text(
            facts,
            semanticsLabel: spoken(facts),
            style: AppType.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: scrolls ? ScrollFade(child: SingleChildScrollView(primary: false, child: content)) : content,
    );
  }

  Widget _achievement(BuildContext context, AchievementDef a, int index) {
    final l10n = context.l10n;
    final name = context.tr(a.name), description = context.tr(a.description);
    final from = SummaryMotion.card + index * SummaryMotion.markEvery;
    return Semantics(
      container: true,
      label: '${l10n.a11yAchievement(name, 'true', 'false', '${a.tier == AchievementTier.hard}')}. $description',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedBuilder(
              animation: _enter,
              builder: (context, _) {
                final turned = index >= SummaryMotion.marks ? 1.0 : _progress(from, SummaryMotion.mark);
                return Transform.scale(
                  scale: turned == 0 ? 1 : 1.12 - 0.12 * turned,
                  child: AchievementMark(a, earned: turned > 0, size: AppSize.markSummary),
                );
              },
            ),
            const SizedBox(width: AppSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppType.bodyStrong),
                  Text(description, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The map as the era left it; nothing once another run begins.
final class _EndedWorld extends StatelessWidget {
  const _EndedWorld();

  @override
  Widget build(BuildContext context) {
    final s = context.services;
    return ValueListenableBuilder(
      valueListenable: s.controller.snapshot,
      builder: (context, snapshot, _) => snapshot?.outcome == null
          ? const SizedBox.shrink()
          : ExcludeSemantics(child: IgnorePointer(child: s.mapBuilder?.call(context) ?? const SizedBox.shrink())),
    );
  }
}

/// Over the map: down to 16% of it, and less under the texts.
final class _Veil extends StatelessWidget {
  const _Veil();

  @override
  Widget build(BuildContext context) {
    Color canvas(double alpha) => AppColors.canvas.withValues(alpha: alpha);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(color: canvas(0.84)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [canvas(0.7), canvas(0)], stops: const [0.45, 0.6]),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [canvas(0), canvas(0.92)],
                stops: const [0.6, 0.8],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _CardHeading extends StatelessWidget {
  const _CardHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        container: true,
        child: Text(
          text,
          style: AppType.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
      );
}

/// «5 new entries in your notebook ›».
final class _EntriesRow extends StatelessWidget {
  const _EntriesRow({required this.entries});

  final int entries;

  @override
  Widget build(BuildContext context) => _RowButton(
        onTap: () => Routes.notebook(context, opening: const OpenOnNewest()),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
          child: Row(
            children: [
              const GameIconView(GameIcon.notebook, color: AppColors.accent, size: 20),
              const SizedBox(width: AppSpace.m - 2),
              Expanded(
                child: Text(
                  entries == 0 ? context.l10n.summaryOpenNotebook : context.l10n.summaryNewEntries(entries),
                  style: AppType.label.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
              ),
              const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
            ],
          ),
        ),
      );
}

/// One thing still to do, over the buttons to play again (NUDGE-1).
final class NudgeRow extends StatelessWidget {
  const NudgeRow({super.key, required this.nudge});

  final Nudge nudge;

  @override
  Widget build(BuildContext context) {
    final def = nudge.def;
    final progress = nudge.progress;
    return _RowButton(
      onTap: () => Routes.notebook(context, opening: OpenOnAchievement(def.id)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.nudgeHeight),
        child: Row(
          children: [
            AchievementMark(def, earned: false, size: AppSize.markNudge),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: context.l10n.summaryNudge(context.tr(def.name)),
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                        ),
                        TextSpan(text: ' ${context.tr(def.description)}'),
                      ],
                    ),
                    maxLines: context.largeText ? null : 3,
                    overflow: context.largeText ? null : TextOverflow.ellipsis,
                    style: AppType.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  // A line of its own, never cut. «0 of 4» would count what is
                  // missing.
                  if (progress != null && progress.have > 0)
                    Text(progressText(context, def, progress), style: AppType.caption.copyWith(color: AppColors.textPrimary)),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s),
            const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
          ],
        ),
      ),
    );
  }
}

/// A row that leads somewhere, read as one button.
final class _RowButton extends StatelessWidget {
  const _RowButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            type: MaterialType.transparency,
            child: TapInk(onTap: context.withSound(onTap), borderRadius: BorderRadius.circular(AppRadius.chip), child: child),
          ),
        ),
      );
}

final class _ScorePart extends StatelessWidget {
  const _ScorePart({required this.label, required this.detail, required this.points, required this.height});

  final String label;
  final String detail;
  final String points;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: context.l10n.a11ySummaryPart(label, detail, points),
        excludeSemantics: true,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surfaceRaised))),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: label,
                    style: AppType.label.copyWith(color: AppColors.textPrimary),
                    children: [TextSpan(text: ' · $detail', style: const TextStyle(color: AppColors.textSecondary))],
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.m),
              Text(points, style: AppType.numberSmall.copyWith(color: AppColors.textPrimary)),
            ],
          ),
        ),
      );
}

/// The ways out: quiet at the left, playing again at the right.
final class _Bar extends StatelessWidget {
  const _Bar({required this.record, required this.margin, required this.large});

  final EraRecord record;
  final double margin;
  final bool large;

  static const _minHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = GameFrame.of(context);
    final names = Names(context);
    final origin = names.origin(record.origin);
    void toTitle() => Navigator.of(context).popUntil((route) => route.isFirst);
    void toBestEras() => Routes.leaderboard(context);
    void again() => Routes.again(context, record.origin, record.difficulty);
    Widget iconOnly(GameIcon icon, String label, VoidCallback onPressed) => IconButton(
          tooltip: label,
          onPressed: context.withSound(onPressed),
          constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
          icon: GameIconView(icon, color: AppColors.textPrimary),
        );
    final small = large && !f.wide;
    return ColoredBox(
      // Large text scrolls under it.
      color: large ? AppColors.canvas : AppColors.none,
      child: Container(
        constraints: BoxConstraints(minHeight: _minHeight + f.bottom),
        padding: EdgeInsets.fromLTRB(margin, AppSpace.xs, margin, f.bottom + AppSpace.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (small)
              Row(
                children: [
                  iconOnly(GameIcon.back, l10n.summaryTitle, toTitle),
                  iconOnly(GameIcon.leaderboard, l10n.summaryLeaderboard, toBestEras),
                ],
              )
            else
              Flexible(
                flex: 3,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: AppTextButton(label: l10n.summaryTitle, onPressed: toTitle)),
                    Flexible(
                      child: AppTextButton(
                        icon: GameIcon.leaderboard,
                        label: l10n.summaryLeaderboard,
                        onPressed: toBestEras,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: AppSpace.m),
            Flexible(
              flex: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    flex: 4,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: large ? double.infinity : (f.wide ? 200 : 180)),
                      child: LabelledButton(
                        label: l10n.a11ySummaryAgain(origin, names.formats.difficulty(record.difficulty)),
                        onTap: again,
                        builder: (onTap) => SecondaryButton(
                          icon: iconForId(record.origin.value),
                          label: l10n.summaryAgain(origin),
                          sound: null, // [onTap] has it
                          onPressed: onTap,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.m),
                  Flexible(
                    flex: 3,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: large ? double.infinity : (f.wide ? 190 : 140)),
                      child: PrimaryButton(label: l10n.summaryNewRun, onPressed: () => Routes.newRun(context)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
