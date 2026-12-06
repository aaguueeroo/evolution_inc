// Region sheet (05 §5.5): one region's conditions, who lives there and why
// their numbers move. It follows the selected region.

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../sim/sim.dart';
import '../../theme/dial_chip.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/app_sheet.dart';
import '../widgets/food_bar.dart';
import '../widgets/species_bits.dart';

Future<void> showRegionSheet(BuildContext context) {
  final s = context.readServices;
  return showAppSheet<void>(
    context,
    initial: SheetHeight.peek,
    builder: (context, scroll) => ListenableBuilder(
      listenable: Listenable.merge([s.controller.snapshot, s.map.selected]),
      builder: (context, _) {
        final snap = s.controller.snapshot.value;
        final id = s.map.selected.value;
        if (snap == null || id == null) return const SizedBox.shrink();
        return _RegionSheet(snapshot: snap, region: id, services: s, scroll: scroll);
      },
    ),
  ).whenComplete(() => s.map.selected.value = null);
}

final class _RegionSheet extends StatelessWidget {
  const _RegionSheet({required this.snapshot, required this.region, required this.services, required this.scroll});

  final Snapshot snapshot;
  final RegionId region;
  final AppServices services;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final f = names.formats;
    final view = snapshot.regions.firstWhere((r) => r.id == region);
    final def = services.content.regionById[region]!;
    final d = view.dials;
    final here = [for (final e in snapshot.events) if (e.target.hits(region) || _world(e.target)) e];
    final warned = here.where((e) => e.phase == EventPhase.warned).toList();
    final active = here.where((e) => e.phase == EventPhase.active).toList();
    String? causeOf(Dial dial) {
      for (final e in active) {
        for (final x in services.content.eventById[e.event]!.effects) {
          if ((dial == Dial.temperature && x is GlobalClimateEffect) || (x is DialDeltaEffect && x.dial == dial)) {
            return names.event(e.event);
          }
        }
      }
      return null;
    }

    final tempMoved = (d.temperature - d.normalTemperature).sign;
    final tempCause = causeOf(Dial.temperature);
    final mine = view.populations.where((p) => p.species == SpeciesId.player).firstOrNull;
    final lost = mine == null ? _justLost(snapshot) : null;
    final rows = [
      ...view.populations.where((p) => p.species == SpeciesId.player),
      ...view.populations.where((p) => p.species != SpeciesId.player),
    ];
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: AppSpace.sectionGap, bottom: AppSpace.s),
          child: Semantics(header: true, child: Text(title, style: AppType.headline)),
        );
    return ListView(
      controller: scroll,
      padding: EdgeInsets.zero,
      children: [
        SheetHeader(title: names.region(region)),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, 0, AppSpace.screenMargin, AppSpace.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in warned)
                _WarnedLine(text: l10n.regionWarnedBanner(names.event(e.event)), icon: iconForId(e.event.value)),
              Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.s,
                children: [
                  DialChip(
                    icon: GameIcon.temperature,
                    text: tempCause == null ? f.temperature(d.temperature) : '${f.temperature(d.temperature)} ($tempCause)',
                    moved: tempMoved,
                    large: true,
                  ),
                  DialChip(icon: GameIcon.terrain, text: f.terrain(d.terrain), moved: (d.terrain - def.terrain).sign, large: true),
                  DialChip(icon: GameIcon.food, text: l10n.foodN('${d.food}'), moved: (d.food - d.normalFood).sign, large: true),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              SheetFoodBar(share: view.capacity <= 0 ? 0 : view.stock / view.capacity),
              const SizedBox(height: AppSpace.m),
              if (mine != null)
                _YourLine(population: mine)
              else if (lost != null) ...[
                Text(l10n.regionLost(names.region(region)), style: AppType.bodyStrong.copyWith(color: AppColors.warning)),
                CauseList(causes: lost.causes),
              ] else
                Text(l10n.regionEmpty, style: AppType.body.copyWith(color: AppColors.textSecondary)),
              if (mine?.fedBand == FedBand.atCapacity) const _AtCapacityHelp(),
              if (rows.isNotEmpty) ...[
                section(l10n.regionWhoLives),
                for (final p in rows) _PopulationRow(population: p, names: names),
              ],
              section(l10n.regionConditions),
              _ConditionRow(
                icon: GameIcon.temperature,
                now: f.temperature(d.temperature),
                normal: d.temperature == d.normalTemperature ? null : f.temperature(d.normalTemperature),
                cause: tempCause,
              ),
              _ConditionRow(
                icon: GameIcon.terrain,
                now: f.terrain(d.terrain),
                normal: d.terrain == def.terrain ? null : f.terrain(def.terrain),
              ),
              _ConditionRow(
                icon: GameIcon.food,
                now: l10n.foodN('${d.food}'),
                normal: d.food == d.normalFood ? null : l10n.foodN('${d.normalFood}'),
                cause: causeOf(Dial.food),
              ),
              if (here.isNotEmpty) ...[
                section(l10n.regionEvents),
                for (final e in here)
                  _IconLine(
                    icon: iconForId(e.event.value),
                    text: e.phase == EventPhase.warned
                        ? l10n.regionWarnedBanner(names.event(e.event))
                        : l10n.regionActiveEvent(names.event(e.event), f.epochs(_left(e.endEpoch))),
                    warning: e.phase == EventPhase.warned,
                  ),
              ],
              section(l10n.regionRoutes),
              for (final r in snapshot.routes.where((r) => r.a == region || r.b == region))
                _RouteRow(route: r, from: region, snapshot: snapshot, services: services, names: names),
            ],
          ),
        ),
      ],
    );
  }

  /// Epochs until [endEpoch]'s boundary, from this tick (never shown as 0:
  /// an event ending at the next tick reads 0.1).
  double _left(int endEpoch) {
    final ticks = endEpoch * snapshot.ticksPerEpoch - snapshot.tick;
    return (ticks / snapshot.ticksPerEpoch).clamp(0.1, double.infinity);
  }

  static bool _world(EventTargetRef t) => t.region == null && t.route == null && !t.allRegions;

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

final class _WarnedLine extends StatelessWidget {
  const _WarnedLine({required this.text, this.icon});

  final String text;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppSpace.m),
        padding: const EdgeInsets.all(AppSpace.m),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: const Border(left: BorderSide(color: AppColors.warning, width: 4)),
        ),
        child: Row(
          children: [
            if (icon != null) ...[GameIconView(icon!, color: AppColors.warning, size: 20), const SizedBox(width: AppSpace.m)],
            Expanded(child: Text(text, style: AppType.bodyStrong)),
          ],
        ),
      );
}

final class _YourLine extends StatelessWidget {
  const _YourLine({required this.population});

  final PopulationView population;

  @override
  Widget build(BuildContext context) {
    final names = Names(context);
    final p = population;
    return Row(
      children: [
        const SpeciesMark(species: SpeciesId.player),
        const SizedBox(width: AppSpace.s),
        Text(names.formats.population(p.size), style: AppType.numberSmall),
        const SizedBox(width: AppSpace.xs),
        _Trend(now: p.size, before: p.sizeLastTick),
        const SizedBox(width: AppSpace.m),
        FedBandChip(band: p.fedBand),
      ],
    );
  }
}

final class _Trend extends StatelessWidget {
  const _Trend({required this.now, required this.before});

  final double now;
  final double before;

  @override
  Widget build(BuildContext context) {
    if (before <= 0 || (now - before).abs() / before < 0.001) return const SizedBox.shrink();
    return now > before
        ? Text('▲', style: AppType.caption.copyWith(color: AppColors.accent))
        : Text('▼', style: AppType.caption.copyWith(color: AppColors.danger));
  }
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
      ? Padding(
          padding: const EdgeInsets.only(top: AppSpace.s),
          child: Text(context.l10n.fedBandAtCapacityHelp, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
        )
      : const SizedBox.shrink();
}

final class _PopulationRow extends StatefulWidget {
  const _PopulationRow({required this.population, required this.names});

  final PopulationView population;
  final Names names;

  @override
  State<_PopulationRow> createState() => _PopulationRowState();
}

final class _PopulationRowState extends State<_PopulationRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.population;
    final names = widget.names;
    final f = names.formats;
    final reason = p.stressCold > 0
        ? l10n.whyFitReasonCold('${p.stressCold}')
        : (p.stressHeat > 0 ? l10n.whyFitReasonHeat('${p.stressHeat}') : '');
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s),
      decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _open,
            label: '${names.species(p.species)}, ${f.population(p.size)}, ${_open ? l10n.a11yWhyHide : l10n.a11yWhyShow}',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
                  child: Row(
                    children: [
                      SpeciesMark(species: p.species),
                      const SizedBox(width: AppSpace.s),
                      Expanded(child: Text(names.species(p.species), style: AppType.bodyStrong)),
                      Text(f.population(p.size), style: AppType.numberSmall),
                      _Trend(now: p.size, before: p.sizeLastTick),
                      const SizedBox(width: AppSpace.s),
                      FedBandChip(band: p.fedBand),
                      const SizedBox(width: AppSpace.s),
                      Text(l10n.regionWhy, style: AppType.label.copyWith(color: AppColors.accent)),
                    ],
                  ),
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
                  Text(l10n.whyFit(f.percent(p.fit), reason.isEmpty ? '' : ' $reason'), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                  Text(l10n.whyReach(f.percent(p.reach)), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                  Text(l10n.whyFood(f.percent(p.fed)), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

final class _ConditionRow extends StatelessWidget {
  const _ConditionRow({required this.icon, required this.now, this.normal, this.cause});

  final GameIcon icon;
  final String now;
  final String? normal;
  final String? cause;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GameIconView(icon, color: normal == null ? AppColors.textSecondary : AppColors.warning, size: 20),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(normal == null ? now : l10n.regionDialNormal(now, normal!), style: AppType.body),
                if (normal != null && cause != null)
                  Text(l10n.regionDialCause(cause!), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _IconLine extends StatelessWidget {
  const _IconLine({required this.text, this.icon, this.warning = false});

  final String text;
  final GameIcon? icon;
  final bool warning;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s),
        child: Row(
          children: [
            if (icon != null) GameIconView(icon!, color: warning ? AppColors.warning : AppColors.accent, size: 20),
            const SizedBox(width: AppSpace.m),
            Expanded(child: Text(text, style: AppType.body)),
          ],
        ),
      );
}

final class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.route, required this.from, required this.snapshot, required this.services, required this.names});

  final RouteView route;
  final RegionId from;
  final Snapshot snapshot;
  final AppServices services;
  final Names names;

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
    return Semantics(
      button: true,
      label: l10n.a11yRoute(names.region(from), names.region(other), state),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        onTap: () => services.map.selected.value = other,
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
