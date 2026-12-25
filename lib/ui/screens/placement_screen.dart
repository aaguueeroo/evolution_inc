// Placement (08 §6.3): the world with the origin's start regions lit, each with
// a tag that tells it apart; tapping one opens its panel beside the map, with
// how the life fits there and «Place life here»; another one shakes, and the
// strip says why. On a first era the best of them is marked.
//
// Placing turns this very route into the game, over the same map: the panel
// leaves and the world stays where it is.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/map_controller.dart';
import '../../app/start_advice.dart';
import '../../sim/sim.dart';
import '../../theme/advice_mark.dart';
import '../../theme/dial_chip.dart';
import '../../theme/icons.dart';
import '../../theme/start_fit_icon.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../sounds.dart';
import '../widgets/buttons.dart';
import '../widgets/first_line_icon.dart';
import '../widgets/game_frame.dart';
import '../widgets/map_first.dart';
import '../widgets/page_strip.dart';
import '../widgets/reading_order.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/side_panel.dart';
import 'game_screen.dart';

Set<RegionId> _startsOf(AppServices s) => {for (final r in s.controller.snapshot.value!.startRegions) r.region};

/// What the game advises for the life about to begin: only on a first era,
/// which ends as soon as life is placed.
StartAdvice? _adviceOf(AppServices s) => s.settings.value.firstEra ? bestStart(s.controller.snapshot.value!) : null;

/// Lights the new era's start regions, before the placement opens over the
/// map: another placement may still be leaving, and listening to it.
void showStartRegions(AppServices s) {
  final starts = _startsOf(s);
  s.map
    ..reset()
    ..highlight.value = MapHighlight.starts(starts, best: _adviceOf(s)?.region)
    // A choice of one is already made.
    ..selected.value = starts.length == 1 ? starts.first : null;
}

/// Opens after [showStartRegions].
final class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

final class _PlacementScreenState extends State<PlacementScreen> {
  final _mapKey = GlobalKey();
  late final MapController _map;
  late final Set<RegionId> _starts;
  late final StartAdvice? _advice;

  /// The strip says for a moment that a tapped region can't be used.
  Timer? _refusal;
  bool get _refused => _refusal?.isActive ?? false;

  bool _placed = false;

  @override
  void initState() {
    super.initState();
    final s = context.readServices;
    _starts = _startsOf(s);
    _advice = _adviceOf(s);
    _map = s.map;
    _map.taps.addListener(_onTap);
    _map.selected.addListener(_onSelected);
  }

  @override
  void dispose() {
    _stopListening();
    _refusal?.cancel();
    super.dispose();
  }

  void _stopListening() {
    _map.taps.removeListener(_onTap);
    _map.selected.removeListener(_onSelected);
  }

  /// The region whose panel is open. (While a tap is being refused, the map
  /// has another one selected.)
  RegionId? get _chosen => _starts.contains(_map.selected.value) ? _map.selected.value : null;

  void _onSelected() {
    // The next placement gets the map ready while this one may still be
    // leaving: that isn't the player's hand here.
    if (ModalRoute.of(context)!.isCurrent) {
      if (_chosen != null) {
        _hear(SoundCue.select);
      } else if (_map.selected.value == null && !_refused) {
        _hear(SoundCue.close);
      }
    }
    setState(() {
      if (_chosen != null) _refusal?.cancel();
    });
  }

  void _hear(SoundCue cue) => context.readServices.sound.ui(cue);

  void _onTap() {
    final region = _map.selected.value;
    if (region == null || _starts.contains(region)) return;
    _hear(SoundCue.refused);
    _refusal?.cancel();
    setState(() => _refusal = Timer(AppMotion.banner, () => setState(() {})));
    _map
      ..selected.value = null
      ..shakeRegion(region);
  }

  void _close() => _map.selected.value = null;

  void _place(RegionId region) {
    if (_placed) return;
    final s = context.readServices;
    _stopListening();
    _refusal?.cancel();
    _map
      ..highlight.value = MapHighlight.none
      ..selected.value = null
      ..moveCamera(const ShowWholeWorld());
    s.controller.submit(PlaceLife(region));
    // A first run opens paused for the tutorial's first beats (05 §5.3, §7).
    if (!s.settings.beginEra(s.controller.origin!)) s.controller.play(1);
    setState(() => _placed = true);
    Routes.begun(context);
  }

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    final chosen = _placed ? null : _chosen;
    return Stack(
      children: [
        Positioned.fill(
          child: ReadingOrder(1, child: _placed ? GameScreen(mapKey: _mapKey) : _placing(context, frame, chosen)),
        ),
        Positioned(
          top: frame.stripBottom,
          bottom: 0,
          right: 0,
          child: ReadingOrder(
            2,
            child: MapFirst(
              child: SidePanelSlot(
                panel: chosen == null
                    ? null
                    : _StartPanel(
                        key: ValueKey(chosen),
                        region: chosen,
                        advice: _advice?.region == chosen ? _advice : null,
                        onClose: _close,
                        onPlace: () => _place(chosen),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _placing(BuildContext context, GameFrame frame, RegionId? chosen) {
    final l10n = context.l10n;
    final s = context.services;
    final map = s.mapBuilder;
    // The map listens to its cover, so it hears of it after this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_placed) _map.cover.value = frame.cover(right: chosen == null ? null : frame.panelTotal);
    });
    return PopScope(
      // The phone's back closes the panel first; the strip's arrow leaves.
      canPop: chosen == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: ReadingOrder(
                2,
                child: map == null ? const SizedBox.expand() : KeyedSubtree(key: _mapKey, child: map(context)),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ReadingOrder(
                1,
                child: PageStrip(
                  // With larger text a refusal doesn't fit beside the title.
                  title: _refused && MediaQuery.textScalerOf(context).scale(1) > 1 ? null : l10n.placementTitle,
                  onBack: () => Navigator.of(context).pop(),
                  trailing: _refused
                      ? _Hint(l10n.placementNotStart(Names(context).origin(s.controller.origin!)), refusal: true)
                      : (chosen == null ? _Hint(l10n.placementHint) : null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What to do, or why the last tap did nothing; two lines when it is long.
final class _Hint extends StatelessWidget {
  const _Hint(this.text, {this.refusal = false});

  final String text;
  final bool refusal;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: refusal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (refusal) ...[
              const GameIconView(GameIcon.warning, color: AppColors.warning, size: 18),
              const SizedBox(width: AppSpace.s),
            ],
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.end,
                style: AppType.label.copyWith(color: refusal ? AppColors.warning : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      );
}

/// A start region: its dials, how the life fits there and what the place is
/// like; on the best one of a first era, why it is.
final class _StartPanel extends StatelessWidget {
  const _StartPanel({super.key, required this.region, required this.advice, required this.onClose, required this.onPlace});

  final RegionId region;

  /// Null: the game doesn't advise this region.
  final StartAdvice? advice;
  final VoidCallback onClose;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final names = Names(context), f = names.formats;
    final snap = s.controller.snapshot.value!;
    final dials = snap.regions.firstWhere((r) => r.id == region).dials;
    final start = snap.startRegions.firstWhere((r) => r.region == region), fit = start.startFit;
    final why = switch (advice?.reason) {
      // Beside a chip that says «Hot», there is heat here: it just doesn't hurt this life.
      StartReason.climate => switch (dials.temperature) {
          0 => l10n.placementBestClimate,
          > 0 => l10n.placementBestHeat,
          _ => l10n.placementBestCold,
        },
      StartReason.food => l10n.placementBestFood,
      null => switch (fit) {
          StartFit.good => l10n.placementFitGood,
          StartFit.hot => l10n.placementFitHeat,
          StartFit.cold => l10n.placementFitCold,
        },
    };
    final secondary = AppType.label.copyWith(color: AppColors.textSecondary);
    final conditions = Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.s,
      children: [
        DialChip(icon: GameIcon.temperature, text: f.temperature(dials.temperature), large: true),
        DialChip(icon: GameIcon.terrain, text: f.terrain(dials.terrain), large: true),
        DialChip(icon: GameIcon.food, text: l10n.foodN('${dials.food}'), large: true),
      ],
    );
    final verdict = [
      _MarkedLine(
        mark: StartFitIcon(fit, size: _MarkedLine.markWidth),
        text: why,
        style: AppType.bodyStrong.copyWith(color: fit == StartFit.good ? AppColors.accent : AppColors.warning),
      ),
      if (start.reach < 1)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xs),
          child: Text(l10n.placementFitReach(f.percent(start.reach)), style: secondary),
        ),
    ];
    const gap = SizedBox(height: AppSpace.m);
    // Larger text leaves no room for both without scrolling: what decides goes first.
    final larger = MediaQuery.textScalerOf(context).scale(1) > 1;
    return SidePanel.titled(
      title: names.region(region),
      onClose: onClose,
      footer: PrimaryButton(label: l10n.placementPlace, sound: null, onPressed: onPlace),
      child: ScrollFade(
        child: ListView(
          // The mark goes with the name over it.
          padding: SidePanel.contentPadding(context).copyWith(top: advice == null ? null : 0),
          children: [
            if (advice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.m),
                child: _MarkedLine(
                  mark: const AdviceMark(),
                  text: l10n.firstStart,
                  style: AppType.label.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600),
                ),
              ),
            if (larger) ...[...verdict, gap, conditions] else ...[conditions, gap, ...verdict],
            gap,
            Text(context.tr(s.content.regionById[region]!.description), style: secondary),
          ],
        ),
      ),
    );
  }
}

/// A line of the panel after its mark; the marks are in one column.
final class _MarkedLine extends StatelessWidget {
  const _MarkedLine({required this.mark, required this.text, required this.style});

  final Widget mark;
  final String text;
  final TextStyle style;

  static const markWidth = 18.0;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: markWidth, child: OnFirstLine(style: style, child: mark)),
          const SizedBox(width: AppSpace.s),
          Expanded(child: Text(text, style: style)),
        ],
      );
}
