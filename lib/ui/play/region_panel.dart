// Region panel (05 §5.5, 08 §6.5): one region's conditions, who lives there
// and why their numbers move, beside the map.

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../sim/sim.dart';
import '../../theme/dial_chip.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/food_bar.dart';
import '../widgets/labelled_button.dart';
import '../widgets/side_panel.dart';
import '../widgets/species_bits.dart';
import '../widgets/tap_ink.dart';

final class RegionPanel extends StatelessWidget {
  const RegionPanel({super.key, required this.snapshot, required this.region, required this.onRegion, required this.onClose});

  final Snapshot snapshot;
  final RegionId region;

  /// A route's other end was tapped.
  final ValueChanged<RegionId> onRegion;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final view = snapshot.regions.firstWhere((r) => r.id == region);
    final def = services.content.regionById[region]!;
    final d = view.dials;
    // What is about to happen first, then what is happening.
    final all = [for (final e in snapshot.events) if (e.target.hits(region) || e.target.isWorld) e];
    final active = all.where((e) => e.phase == EventPhase.active);
    final here = [...all.where((e) => e.phase == EventPhase.warned), ...active];
    String? causeOf(Dial dial) {
      for (final e in active) {
        for (final x in services.content.eventById[e.event]!.effects) {
          if ((dial == Dial.temperature && x is GlobalClimateEffect) || (x is DialDeltaEffect && x.dial == dial)) {
            return names.eventInSentence(e.event);
          }
        }
      }
      return null;
    }

    final tempMoved = (d.temperature - d.normalTemperature).sign;
    final mine = view.populations.where((p) => p.species == SpeciesId.player).firstOrNull;
    final lost = mine == null ? _justLost(snapshot) : null;
    final rows = [
      ...view.populations.where((p) => p.species == SpeciesId.player),
      ...view.populations.where((p) => p.species != SpeciesId.player),
    ];
    final conditions = [
      if (tempMoved != 0)
        _ConditionRow(
          icon: GameIcon.temperature,
          now: f.temperature(d.temperature),
          normal: f.temperature(d.normalTemperature),
          cause: causeOf(Dial.temperature),
        ),
      if (d.terrain != def.terrain)
        _ConditionRow(icon: GameIcon.terrain, now: f.terrain(d.terrain), normal: f.terrain(def.terrain)),
      if (d.food != d.normalFood)
        _ConditionRow(
          icon: GameIcon.food,
          now: l10n.foodN('${d.food}'),
          normal: l10n.foodN('${d.normalFood}'),
          cause: causeOf(Dial.food),
        ),
    ];
    return SidePanel.titled(
      title: names.region(region),
      onClose: onClose,
      child: ListView(
        padding: SidePanel.contentPadding(context),
        children: [
          for (final e in here)
            _EventLine(
              icon: iconForId(e.event.value),
              text: e.phase == EventPhase.warned
                  ? l10n.regionWarnedBanner(names.event(e.event))
                  : l10n.regionActiveEvent(names.event(e.event), f.epochs(_left(e.endEpoch))),
            ),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              DialChip(icon: GameIcon.temperature, text: f.temperature(d.temperature), moved: tempMoved, large: true),
              DialChip(icon: GameIcon.terrain, text: f.terrain(d.terrain), moved: (d.terrain - def.terrain).sign, large: true),
              DialChip(icon: GameIcon.food, text: l10n.foodN('${d.food}'), moved: (d.food - d.normalFood).sign, large: true),
            ],
          ),
          const SizedBox(height: AppSpace.m),
          PanelFoodBar(share: view.capacity <= 0 ? 0 : view.stock / view.capacity),
          if (mine == null) ...[
            const SizedBox(height: AppSpace.m),
            if (lost != null) ...[
              Text(l10n.regionLost(names.region(region)), style: AppType.bodyStrong.copyWith(color: AppColors.warning)),
              CauseList(causes: lost.causes),
            ] else
              Text(l10n.regionEmpty, style: AppType.body.copyWith(color: AppColors.textSecondary)),
          ],
          if (rows.isNotEmpty) ...[
            PanelHeading(l10n.regionWhoLives),
            for (final p in rows) _PopulationCard(key: ValueKey(p.species), population: p, names: names),
          ],
          if (conditions.isNotEmpty) ...[PanelHeading(l10n.regionConditions), ...conditions],
          PanelHeading(l10n.regionRoutes),
          for (final r in snapshot.routes.where((r) => r.a == region || r.b == region))
            _RouteRow(route: r, from: region, snapshot: snapshot, services: services, names: names, onRegion: onRegion),
        ],
      ),
    );
  }

  /// Epochs until [endEpoch]'s boundary, from this tick (never shown as 0:
  /// an event ending at the next tick reads 0.1).
  double _left(int endEpoch) {
    final ticks = endEpoch * snapshot.ticksPerEpoch - snapshot.tick;
    return (ticks / snapshot.ticksPerEpoch).clamp(0.1, double.infinity);
  }

  /// The player's population here was lost during the last epoch.
  RegionLost? _justLost(Snapshot s) {
    for (final entry in s.log.reversed) {
      if (s.tick - entry.tick > s.ticksPerEpoch) break;
      final e = entry.event;
      if (e is RegionLost && e.region == region && e.species == SpeciesId.player) return e;
    }
    return null;
  }
}

/// A warned or active event here.
final class _EventLine extends StatelessWidget {
  const _EventLine({required this.text, this.icon});

  final String text;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppSpace.s),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
        foregroundDecoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.warning, width: 4))),
        child: Row(
          children: [
            if (icon != null) ...[GameIconView(icon!, color: AppColors.warning, size: 20), const SizedBox(width: AppSpace.m)],
            Expanded(child: Text(text, style: AppType.bodyStrong)),
          ],
        ),
      );
}

/// fedBand.atCapacityHelp, once.
final class _AtCapacityHelp extends StatefulWidget {
  const _AtCapacityHelp();

  @override
  State<_AtCapacityHelp> createState() => _AtCapacityHelpState();
}

final class _AtCapacityHelpState extends State<_AtCapacityHelp> {
  static const _key = 'atCapacityHelp';
  late final bool _show = !context.readServices.settings.value.hintsSeen.contains(_key);

  @override
  void initState() {
    super.initState();
    if (_show) {
      final settings = context.readServices.settings;
      WidgetsBinding.instance.addPostFrameCallback((_) => settings.update((s) => s.copyWith(hintsSeen: {...s.hintsSeen, _key})));
    }
  }

  @override
  Widget build(BuildContext context) => _show
      ? Text(context.l10n.fedBandAtCapacityHelp, style: AppType.caption.copyWith(color: AppColors.textSecondary))
      : const SizedBox.shrink();
}

/// One population: the player's opens with its «Why?» showing.
final class _PopulationCard extends StatefulWidget {
  const _PopulationCard({super.key, required this.population, required this.names});

  final PopulationView population;
  final Names names;

  @override
  State<_PopulationCard> createState() => _PopulationCardState();
}

final class _PopulationCardState extends State<_PopulationCard> {
  late bool _open = widget.population.species == SpeciesId.player;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.population;
    final names = widget.names;
    final f = names.formats;
    final reason = p.stressCold > 0
        ? l10n.whyFitReasonCold(p.stressCold)
        : (p.stressHeat > 0 ? l10n.whyFitReasonHeat(p.stressHeat) : '');
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s),
      decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabelledButton(
            expanded: _open,
            label: '${names.species(p.species)}, ${f.population(p.size)}, '
                '${p.fedBand == FedBand.atCapacity ? l10n.a11yFedAtCapacity : f.fedBand(p.fedBand)}, '
                '${_open ? l10n.a11yWhyHide : l10n.a11yWhyShow}',
            onTap: () => setState(() => _open = !_open),
            builder: (onTap) => TapInk(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.m, AppSpace.s),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SpeciesMark(species: p.species, size: 14),
                        const SizedBox(width: AppSpace.s),
                        Expanded(child: Text(names.species(p.species), style: AppType.bodyStrong)),
                        Text(f.population(p.size), style: AppType.numberSmall),
                        const SizedBox(width: AppSpace.xs),
                        TrendArrow(trend: Trend.between(p.sizeLastTick, p.size)),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Row(
                      children: [
                        Expanded(child: FedBandLine(band: p.fedBand)),
                        const SizedBox(width: AppSpace.s),
                        Text(l10n.regionWhy, style: AppType.label.copyWith(color: AppColors.accent)),
                        RotatedBox(
                          quarterTurns: _open ? 1 : 0,
                          child: const GameIconView(GameIcon.chevron, color: AppColors.accent, size: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.m, 0, AppSpace.m, AppSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CauseList(causes: p.lastTick),
                  const Divider(height: AppSpace.l),
                  Text(l10n.whyFit(f.percent(p.fit), reason.isEmpty ? '' : ' $reason'), style: caption),
                  Text(l10n.whyReach(f.percent(p.reach)), style: caption),
                  Text(l10n.whyFood(f.percent(p.fed)), style: caption),
                ],
              ),
            ),
          if (p.species == SpeciesId.player && p.fedBand == FedBand.atCapacity)
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpace.m, 0, AppSpace.m, AppSpace.m),
              child: _AtCapacityHelp(),
            ),
        ],
      ),
    );
  }
}

/// A dial moved from its normal, and what moved it.
final class _ConditionRow extends StatelessWidget {
  const _ConditionRow({required this.icon, required this.now, required this.normal, this.cause});

  final GameIcon icon;
  final String now;
  final String normal;
  final String? cause;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GameIconView(icon, color: AppColors.warning, size: 20),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.regionDialNormal(now, normal), style: AppType.body),
                if (cause != null)
                  Text(l10n.regionDialCause(cause!), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.route, required this.from, required this.snapshot, required this.services, required this.names, required this.onRegion});

  final RouteView route;
  final RegionId from;
  final Snapshot snapshot;
  final AppServices services;
  final Names names;
  final ValueChanged<RegionId> onRegion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final other = route.a == from ? route.b : route.a;
    String state = route.open ? l10n.routeOpen : l10n.routeClosed;
    for (final e in snapshot.events.where((e) => e.phase == EventPhase.warned && e.target.route == route.id)) {
      for (final x in services.content.eventById[e.event]!.effects) {
        if (x is RouteEffect) state = x.open ? l10n.routeOpensNext : l10n.routeClosesNext;
      }
    }
    return LabelledButton(
      label: l10n.a11yRoute(names.region(from), names.region(other), state),
      sound: null, // the land it selects has its own
      onTap: () => onRegion(other),
      builder: (onTap) => TapInk(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
          child: Row(
            children: [
              Expanded(child: Text(names.region(other), style: AppType.body)),
              for (var i = 0; i < route.cost; i++)
                const Padding(
                  padding: EdgeInsets.only(right: 2),
                  child: GameIconView(GameIcon.terrain, color: AppColors.textSecondary, size: 12),
                ),
              const SizedBox(width: AppSpace.s),
              Text(state, style: AppType.caption.copyWith(color: route.open ? AppColors.textSecondary : AppColors.danger)),
              const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
