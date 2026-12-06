// Start placement (05 §5.3): the map with the origin's start regions lit;
// tapping one opens a peek sheet with its dials, fit lines and «Place life»;
// tapping another shakes it with a hint.

import 'package:flutter/material.dart';

import '../../app/map_controller.dart';
import '../../l10n/formats.dart';
import '../../sim/sim.dart';
import '../../theme/dial_chip.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/food_bar.dart';

final class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

final class _PlacementScreenState extends State<PlacementScreen> {
  RegionId? _chosen;
  bool _refused = false;

  late final MapController _map;

  Snapshot get _snap => context.readServices.controller.snapshot.value!;

  Set<RegionId> get _starts => {for (final r in _snap.startRegions) r.region};

  @override
  void initState() {
    super.initState();
    _map = context.readServices.map
      ..reset()
      ..highlight.value = MapHighlight(MapHighlightKind.startRegions, _starts);
    _map.taps.addListener(_onTap);
  }

  @override
  void dispose() {
    _map.taps.removeListener(_onTap);
    super.dispose();
  }

  void _onTap() {
    final region = _map.selected.value;
    if (region == null) return;
    if (_starts.contains(region)) {
      setState(() {
        _chosen = region;
        _refused = false;
      });
    } else {
      _map
        ..selected.value = _chosen
        ..shakeRegion(region);
      setState(() => _refused = true);
    }
  }

  void _close() {
    _map.selected.value = null;
    setState(() => _chosen = null);
  }

  void _place() {
    final s = context.readServices;
    s.controller.submit(PlaceLife(_chosen!));
    _map.reset();
    // A first run opens paused for the tutorial's first beats (05 §5.3, §7).
    if (s.settings.value.tutorialSeen.containsAll(const {1, 2})) s.controller.play(1);
    Routes.startGame(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final origin = s.content.originById[s.controller.origin]!;
    final map = s.mapBuilder;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _map.reset();
      },
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  SizedBox(
                    height: AppSize.hudHeight,
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: l10n.a11yBack,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const GameIconView(GameIcon.back, color: AppColors.textPrimary),
                        ),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(l10n.placementTitle, textAlign: TextAlign.center, style: AppType.title),
                          ),
                        ),
                        const SizedBox(width: AppSize.touchTarget),
                      ],
                    ),
                  ),
                  Expanded(child: map == null ? const SizedBox.shrink() : map(context)),
                  SizedBox(
                    height: AppSize.dockHeight,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
                        child: Text(
                          _refused ? l10n.placementNotStart(context.tr(origin.name)) : l10n.placementHint,
                          textAlign: TextAlign.center,
                          style: AppType.body.copyWith(color: _refused ? AppColors.warning : AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // The peek sheet covers the dock band and as little map as it can.
            if (_chosen != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: _PeekSheet(region: _chosen!, onClose: _close, onPlace: _place),
              ),
          ],
        ),
      ),
    );
  }
}

final class _PeekSheet extends StatelessWidget {
  const _PeekSheet({required this.region, required this.onClose, required this.onPlace});

  final RegionId region;
  final VoidCallback onClose;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Formats(l10n);
    final s = context.services;
    final snap = s.controller.snapshot.value!;
    final view = snap.regions.firstWhere((r) => r.id == region);
    final start = snap.startRegions.firstWhere((r) => r.region == region);
    final name = context.tr(s.content.regionById[region]!.name);
    final d = view.dials;
    final fit = [
      if (start.stressCold > 0) l10n.placementFitCold,
      if (start.stressHeat > 0) l10n.placementFitHeat,
      if (start.reach < 1) l10n.placementFitReach(f.percent(start.reach)),
      if (start.stressCold == 0 && start.stressHeat == 0 && start.reach >= 1) l10n.placementFitGood,
    ];
    final good = fit.length == 1 && start.stressCold == 0 && start.stressHeat == 0 && start.reach >= 1;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        boxShadow: AppElevation.shadow,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpace.screenMargin,
        AppSpace.s,
        AppSpace.screenMargin,
        AppSpace.l + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: AppGrabber.width,
              height: AppGrabber.height,
              decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(AppGrabber.height / 2)),
            ),
          ),
          Row(
            children: [
              Expanded(child: Text(name, style: AppType.title)),
              IconButton(
                tooltip: l10n.a11yClose,
                onPressed: onClose,
                icon: const GameIconView(GameIcon.close, color: AppColors.textSecondary),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              DialChip(icon: GameIcon.temperature, text: f.temperature(d.temperature), large: true),
              DialChip(icon: GameIcon.terrain, text: f.terrain(d.terrain), large: true),
              DialChip(icon: GameIcon.food, text: l10n.foodN('${d.food}'), large: true),
            ],
          ),
          const SizedBox(height: AppSpace.m),
          SheetFoodBar(share: view.capacity <= 0 ? 0 : view.stock / view.capacity),
          const SizedBox(height: AppSpace.m),
          for (final line in fit)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.xs),
              child: Text(line, style: AppType.body.copyWith(color: good ? AppColors.accent : AppColors.warning)),
            ),
          const SizedBox(height: AppSpace.s),
          PrimaryButton(label: l10n.placementPlace(name), onPressed: onPlace),
        ],
      ),
    );
  }
}
