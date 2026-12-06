// Log (05 §3, §5.10): what happened, and where, for players who look away.
// The run's significant events (RunState.log, saved with the run), newest
// first by epoch, each line in the banner wording with its region named
// (OI-33). Population lines carry their main causes.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/app_sheet.dart';

Future<void> showLogSheet(BuildContext context) => showAppSheet<void>(
      context,
      initial: SheetHeight.full,
      builder: (context, scroll) => ValueListenableBuilder<Snapshot?>(
        valueListenable: context.services.controller.snapshot,
        builder: (context, snap, _) => _LogSheet(log: snap == null ? const [] : visibleLog(snap.log), scroll: scroll),
      ),
    );

/// The log lines that have a line in the Log, oldest first. A rival's
/// settling in the region it arrives in is told by the arrival's line;
/// own actions (buying, dropping, answering an offer) and the bookkeeping
/// that other lines already tell (EP bonuses, routes, event-made conditions)
/// have none.
List<LogLine> visibleLog(List<LogLine> log) {
  final arrivals = {
    for (final l in log)
      if (l.event case RivalArrived(:final rival, :final region)) (l.tick, rival.value, region),
  };
  bool shown(LogLine l) => switch (l.event) {
        LifePlaced() ||
        PopulationChanged() ||
        RegionLost() ||
        GeneDropped() ||
        OfferMade() ||
        EventWarned() ||
        EventStarted() ||
        EventEnded() ||
        RivalWarned() ||
        RivalArrived() ||
        RivalEvolved() ||
        StageReached() =>
          true,
        RegionSettled(:final region, :final species) =>
          species == SpeciesId.player || !arrivals.contains((l.tick, species.value, region)),
        GeneDeveloped(:final species) => species == SpeciesId.player,
        OfferResolved(:final result) => result == OfferResult.expired || result == OfferResult.withdrawn,
        ConditionsChanged(:final region, :final cause) => region != null && cause.kind == CauseKind.climateShift,
        SocietyStateChanged(:final to) => to != SocietyStatus.civilized,
        SpeciesExtinct(:final species) => species != SpeciesId.player,
        _ => false,
      };
  return [for (final l in log) if (shown(l)) l];
}

/// A population line takes the warning edge when the population fell to
/// this share of where it was, or lower (a display threshold, not balance).
const double logHalvedShare = 0.5;

/// Where the player stopped reading the Log: the newest line's tick and how
/// many lines had that tick then. Lines only ever arrive at the newest tick,
/// and a region's folded population line moves there, so the lines past the
/// mark are the unseen ones (the Log badge, 05 §5.4).
final class LogMark {
  const LogMark(this.tick, this.atTick);

  /// Nothing read yet.
  static const none = LogMark(-1, 0);

  factory LogMark.of(List<LogLine> visible) {
    if (visible.isEmpty) return none;
    final tick = visible.last.tick;
    return LogMark(tick, visible.where((l) => l.tick == tick).length);
  }

  final int tick;
  final int atTick;

  int unseen(List<LogLine> visible) {
    var after = 0, at = 0;
    for (final l in visible) {
      if (l.tick > tick) {
        after++;
      } else if (l.tick == tick) {
        at++;
      }
    }
    return after + math.max(0, at - atTick);
  }
}

/// One line as the Log shows it.
final class LogItem {
  const LogItem({required this.text, this.icon, this.detail, this.semantics, this.warning = false, this.region});

  final String text;
  final GameIcon? icon;

  /// A second line: a population change's main causes.
  final String? detail;

  /// Read instead of text and detail, when they read badly aloud.
  final String? semantics;
  final bool warning;

  /// Tapping the line opens this region.
  final RegionId? region;
}

/// The Log's line for [e], in the banner wording (07 §10).
LogItem logItem(BuildContext context, SimEvent e) {
  final l10n = context.l10n;
  final names = Names(context);
  final f = names.formats;
  final services = context.services;
  String inPlace(EventTargetRef t) => names.place(t) == null ? '' : ' ${l10n.bannerInRegion(names.place(t)!)}';
  String signed(double units) => '${units > 0 ? '+' : '−'}${f.population(units.abs())}';
  return switch (e) {
    LifePlaced(:final region) => LogItem(text: l10n.logLifePlaced(names.region(region)), icon: _species(context), region: region),
    PopulationChanged(:final region, :final from, :final to, :final causes) => () {
        // The two largest causes in the direction of the change, as the
        // banner of a region left names its largest loss.
        final main = ([for (final c in causes) if (to < from ? c.amount < 0 : c.amount > 0) c]
              ..sort((a, b) => b.amount.abs().compareTo(a.amount.abs())))
            .take(2);
        final text = l10n.logPopulation(names.region(region), f.population(from), f.population(to));
        final detail = main.map((c) => '${names.cause(c)} ${signed(c.amount)}').join(' · ');
        final spoken = main.map((c) => l10n.a11yCause(names.cause(c), c.amount > 0 ? 'plus' : 'minus', f.population(c.amount.abs()))).join('. ');
        return LogItem(
          text: text,
          icon: _species(context),
          detail: detail.isEmpty ? null : detail,
          warning: to <= from * logHalvedShare,
          semantics: l10n.a11yLogPopulation(names.region(region), f.population(from), f.population(to), spoken),
          region: region,
        );
      }(),
    RegionSettled(:final region, :final species, :final firstTimeForPlayer) => species == SpeciesId.player
        ? LogItem(
            text: firstTimeForPlayer
                ? l10n.bannerSettled(names.region(region), f.whole(services.content.balance.epColony))
                : l10n.logBack(names.region(region)),
            icon: _species(context),
            region: region,
          )
        : LogItem(text: l10n.logRivalSpread(names.rival(RivalId(species.value)), names.region(region)), region: region),
    RegionLost(:final region, :final species, :final causes) => species == SpeciesId.player
        ? () {
            final losses = [for (final c in causes) if (c.amount < 0) c]..sort((a, b) => a.amount.compareTo(b.amount));
            return LogItem(
              text: losses.isEmpty ? l10n.regionLost(names.region(region)) : l10n.bannerLost(names.region(region), names.causeInSentence(losses.first)),
              warning: true,
              region: region,
            );
          }()
        : LogItem(text: l10n.logRivalLeft(names.rival(RivalId(species.value)), names.region(region)), region: region),
    GeneDeveloped(:final target) => LogItem(text: l10n.bannerGeneReady(names.gene(GeneId(target))), icon: GameIcon.check),
    GeneDropped(:final gene) => LogItem(text: l10n.bannerGeneDropped(names.gene(gene))),
    OfferMade(:final gene) => LogItem(text: l10n.logOfferMade(names.gene(gene)), icon: GameIcon.spiral),
    OfferResolved(:final result) =>
      LogItem(text: result == OfferResult.expired ? l10n.offerExpired : l10n.offerWithdrawn, icon: GameIcon.spiral),
    EventWarned(:final event, :final target) => LogItem(
        text: names.place(target) == null
            ? l10n.regionWarnedBanner(names.event(event))
            : l10n.bannerEventWarned(names.event(event), names.place(target)!),
        icon: iconForId(event.value),
        warning: true,
        region: target.region,
      ),
    EventStarted(:final event, :final target) => LogItem(
        text: l10n.bannerEventStarted(names.event(event), inPlace(target)),
        icon: iconForId(event.value),
        region: target.region,
      ),
    EventEnded(:final event, :final target) => LogItem(
        text: l10n.bannerEventEnded(names.event(event), inPlace(target)),
        icon: iconForId(event.value),
        region: target.region,
      ),
    ConditionsChanged(:final region, :final dial, :final from, :final to) => LogItem(
        text: switch ((dial, to > from)) {
          (Dial.temperature, true) => l10n.logWarmer(names.region(region!), f.temperature(to)),
          (Dial.temperature, false) => l10n.logColder(names.region(region!), f.temperature(to)),
          (_, true) => l10n.logMoreFood(names.region(region!)),
          (_, false) => l10n.logLessFood(names.region(region!)),
        },
        icon: dial == Dial.temperature ? GameIcon.temperature : GameIcon.food,
        region: region,
      ),
    RivalWarned() => LogItem(text: l10n.warningRival, warning: true),
    RivalArrived(:final rival, :final region) =>
      LogItem(text: l10n.bannerRivalArrived(names.rival(rival), names.region(region)), region: region),
    RivalEvolved(:final rival, :final trait) =>
      LogItem(text: l10n.bannerRivalEvolved(names.rival(rival), names.trait(trait)), icon: iconForId(trait.value)),
    SpeciesExtinct(:final species) => LogItem(text: l10n.bannerRivalExtinct(names.rival(RivalId(species.value)))),
    StageReached(:final stage) => LogItem(text: l10n.logStage(f.stage(stage)), icon: GameIcon.stage),
    SocietyStateChanged(:final to) => LogItem(
        text: l10n.logSociety(switch (to) {
          SocietyStatus.unstable => l10n.societyStatusFalling,
          SocietyStatus.dormant => l10n.societyStatusForming,
          SocietyStatus.active || SocietyStatus.civilized => l10n.societyStatusHolding,
        }),
        icon: GameIcon.society,
        warning: to == SocietyStatus.unstable,
      ),
    _ => LogItem(text: e.type),
  };
}

GameIcon? _species(BuildContext context) {
  final origin = context.services.controller.origin;
  return origin == null ? null : iconForId(origin.value);
}

final class _LogSheet extends StatelessWidget {
  const _LogSheet({required this.log, required this.scroll});

  /// Oldest first.
  final List<LogLine> log;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final perEpoch = context.services.content.balance.ticksPerEpoch;
    final epochs = context.services.content.balance.epochsPerEra;
    final children = <Widget>[
      SheetHeader(title: l10n.dockLog, leading: const GameIconView(GameIcon.log, color: AppColors.accent)),
    ];
    if (log.isEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.all(AppSpace.screenMargin),
        child: Text(l10n.logEmpty, style: AppType.body.copyWith(color: AppColors.textSecondary)),
      ));
    }
    int? epoch;
    for (final line in log.reversed) {
      final e = math.min(line.tick ~/ perEpoch + 1, epochs);
      if (e != epoch) {
        epoch = e;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, AppSpace.l, AppSpace.screenMargin, AppSpace.s),
          child: Semantics(
            header: true,
            child: Text(l10n.logEpoch('$e'), style: AppType.label.copyWith(color: AppColors.textSecondary)),
          ),
        ));
      }
      children.add(LogTile(item: logItem(context, line.event)));
    }
    children.add(const SizedBox(height: AppSpace.xxl));
    return ListView(controller: scroll, padding: EdgeInsets.zero, children: children);
  }
}

/// A Log line (06 §8, AppBanner's style without its live region): icon,
/// text, an optional second line, a warning edge, and a chevron when it
/// opens a region.
final class LogTile extends StatelessWidget {
  const LogTile({super.key, required this.item});

  final LogItem item;

  @override
  Widget build(BuildContext context) {
    final region = item.region;
    final onTap = region == null
        ? null
        : () {
            final map = context.readServices.map;
            Navigator.of(context).pop();
            map.tap(region);
          };
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.s),
      child: Semantics(
        button: onTap != null,
        label: item.semantics,
        excludeSemantics: item.semantics != null,
        child: Material(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
              decoration: BoxDecoration(
                // Every line has the edge's width, so warnings don't shift their text.
                border: Border(left: BorderSide(color: item.warning ? AppColors.warning : AppColors.none, width: 4)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.m),
              child: Row(
                children: [
                  // Lines without an icon keep its column, so every text
                  // starts at the same edge.
                  SizedBox(
                    width: 20,
                    child: item.icon == null
                        ? null
                        : GameIconView(item.icon!, color: item.warning ? AppColors.warning : AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.text, style: AppType.body.copyWith(color: AppColors.textPrimary)),
                        if (item.detail != null) ...[
                          const SizedBox(height: AppSpace.xs),
                          Text(item.detail!, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                        ],
                      ],
                    ),
                  ),
                  if (onTap != null) const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
