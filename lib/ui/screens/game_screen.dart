// The main screen (05 §5.4): HUD, map, banners, dock. The map comes from
// AppScope (lib/game), so this screen never imports it.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/game_controller.dart';
import '../../app/map_controller.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../play/banners.dart';
import '../play/cards.dart';
import '../play/coach_mark.dart';
import '../play/dock.dart';
import '../play/how_to_play.dart';
import '../play/hud.dart';
import '../play/log_sheet.dart';
import '../play/pause_menu.dart';
import '../play/gene_texts.dart';
import '../play/genes_sheet.dart';
import '../play/region_sheet.dart';
import '../play/society_sheet.dart';
import '../play/species_sheet.dart';
import '../play/stage_sheet.dart';
import '../haptics.dart';
import '../names.dart';
import '../routes.dart';

final class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

final class _GameScreenState extends State<GameScreen> {
  final BannerQueue _banners = BannerQueue();
  StreamSubscription<SimEvent>? _events;
  (String, String)? _stageMoment;
  Timer? _stageTimer;
  LogMark _logMark = LogMark.none;

  /// Affordable genes the player has seen (the Genes badge counts new ones).
  Set<GeneId> _genesSeen = {};
  bool _ending = false;

  // Cards (05 §5.10): one at a time, offers last.
  final List<_Card> _cards = [];
  bool _showingCards = false;

  GameController get _c => context.readServices.controller;

  bool _regionOpen = false;
  late final MapController _map;

  // Tutorial (05 §7): six beats, each once, one at a time.
  final _stageKey = GlobalKey();
  final _societyKey = GlobalKey();
  final _genesKey = GlobalKey();
  final List<int> _beats = [];
  final Map<int, RegionId> _beatRegions = {};
  int? _beat;
  bool _tutorialPaused = false;
  final List<Timer> _beatTimers = [];

  /// A tap on the map opens the region sheet at peek; it then follows the
  /// selection (05 §5.5).
  void _onMapTap() {
    if (_regionOpen || !mounted) return;
    _regionOpen = true;
    showRegionSheet(context).whenComplete(() => _regionOpen = false);
  }

  @override
  void initState() {
    super.initState();
    _map = context.readServices.map..taps.addListener(_onMapTap);
    _events = context.readServices.controller.events.listen(_onEvent);
    _logMark = LogMark.of(visibleLog(context.readServices.controller.snapshot.value?.log ?? const []));
    // Beat 1 on a first run: the population just placed (the game waits,
    // paused, from placement).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final snap = _c.snapshot.value;
      if (!mounted || snap == null || snap.status != RunStatus.running) return;
      final home = snap.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player)).firstOrNull;
      _queueBeat(1, region: home?.id);
      _queueBeat(2);
    });
  }

  Set<int> get _seenBeats => context.readServices.settings.value.tutorialSeen;

  /// Where life was placed (the log's first line).
  RegionId? get _homeRegion =>
      _c.snapshot.value?.log.map((l) => l.event).whereType<LifePlaced>().firstOrNull?.region;

  void _queueBeat(int beat, {RegionId? region}) {
    if (!mounted || _seenBeats.contains(beat) || _beat == beat || _beats.contains(beat)) return;
    _beats.add(beat);
    if (region != null) _beatRegions[beat] = region;
    if (_beat == null) _nextBeat();
  }

  /// Beats 1 and 2 hold the game paused; the rest show while it runs.
  void _nextBeat() {
    if (_beats.isEmpty) return;
    final beat = _beats.removeAt(0);
    final region = _beatRegions[beat];
    if (region != null) _map.highlight.value = MapHighlight(MapHighlightKind.regions, {region});
    if (beat <= 2) {
      _c.pause();
      _tutorialPaused = true;
    }
    setState(() => _beat = beat);
  }

  /// Next (or a tap on what the beat points at), or Skip for all of them.
  void _beatDone({bool skip = false}) {
    final beat = _beat;
    if (beat == null) return;
    if (_beatRegions.remove(beat) != null) _map.highlight.value = MapHighlight.none;
    context.readServices.settings.update((s) => s.copyWith(tutorialSeen: skip ? {1, 2, 3, 4, 5, 6} : {...s.tutorialSeen, beat}));
    if (skip) {
      _beats.clear();
      _beatRegions.clear();
    }
    setState(() => _beat = null);
    // The game stays paused only while another paused beat follows.
    final pausedNext = _beats.isNotEmpty && _beats.first <= 2;
    if (_tutorialPaused && !pausedNext) {
      _tutorialPaused = false;
      _c.play(1);
    }
    // The second beat leads into the Genes screen (E1: a first gene within a
    // minute of New era).
    if (beat == 2 && !skip) _openGenes();
    _nextBeat();
  }

  void _openGenes() {
    final snap = _c.snapshot.value;
    if (snap != null) setState(() => _genesSeen = {for (final g in snap.genes) if (g.affordable) g.id});
    showGenesSheet(context);
  }

  Widget _coachMark() {
    final l10n = context.l10n;
    final beat = _beat!;
    final text = switch (beat) {
      1 => l10n.tutorial1,
      2 => l10n.tutorial2,
      3 => l10n.tutorial3,
      4 => l10n.tutorial4,
      5 => l10n.tutorial5,
      _ => l10n.tutorial6,
    };
    final mark = CoachMark(
      key: ValueKey(beat),
      text: text,
      onNext: _beatDone,
      onSkip: () => _beatDone(skip: true),
      target: switch (beat) {
        2 => _genesKey,
        4 => _stageKey,
        6 => _societyKey,
        _ => null,
      },
      pointUp: beat != 2,
    );
    // A region's beat goes on the other half of the map from the region.
    var top = beat != 2;
    final region = _beatRegions[beat];
    final layout = _map.layout.value;
    if (region != null && layout != null) {
      final rect = layout.$2[region];
      if (rect != null) top = rect.center.dy > layout.$1.height / 2;
    }
    return Align(alignment: top ? Alignment.topCenter : Alignment.bottomCenter, child: mark);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reading time doubles above 130% text (05 §5.4).
    final large = MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    _banners.showFor = large ? AppMotion.banner * 2 : AppMotion.banner;
  }

  @override
  void dispose() {
    _map.taps.removeListener(_onMapTap);
    _events?.cancel();
    _stageTimer?.cancel();
    for (final t in _beatTimers) {
      t.cancel();
    }
    if (_beatRegions.isNotEmpty) _map.highlight.value = MapHighlight.none;
    _banners.dispose();
    super.dispose();
  }

  void _onEvent(SimEvent e) {
    if (!mounted) return;
    final names = Names(context);
    final l10n = context.l10n;
    final epColony = context.readServices.content.balance.epColony;
    String inRegion(EventTargetRef t) => names.place(t) == null ? '' : ' ${l10n.bannerInRegion(names.place(t)!)}';
    BannerItem? banner;
    switch (e) {
      case EventWarned(:final event, :final target) when target.region == null:
        _queueCard(_Card.warning(event, target));
      case RivalWarned(:final rival):
        _queueCard(_Card.rival(rival));
      case OfferMade():
        _queueCard(const _Card.offer());
      case OfferResolved(:final result) when result == OfferResult.expired || result == OfferResult.withdrawn:
        banner = BannerItem(
          kind: 'offer',
          icon: GameIcon.spiral,
          text: result == OfferResult.expired ? l10n.offerExpired : l10n.offerWithdrawn,
        );
      case CivilizationReached():
        _queueCard(const _Card.civilization());
      case EventWarned(:final event, :final target) when target.region != null:
        banner = BannerItem(
          kind: 'warned:${event.value}',
          icon: iconForId(event.value),
          warning: true,
          text: l10n.bannerEventWarned(names.event(event), names.region(target.region!)),
          onTap: () => context.readServices.map.tap(target.region!),
        );
      case EventStarted(:final event, :final target):
        banner = BannerItem(kind: 'started:${event.value}', icon: iconForId(event.value), text: l10n.bannerEventStarted(names.event(event), inRegion(target)));
      case EventEnded(:final event, :final target):
        banner = BannerItem(kind: 'ended:${event.value}', icon: iconForId(event.value), text: l10n.bannerEventEnded(names.event(event), inRegion(target)));
      case RivalArrived(:final rival, :final region):
        banner = BannerItem(kind: 'arrived', text: l10n.bannerRivalArrived(names.rival(rival), names.region(region)));
      case RivalEvolved(:final rival, :final trait):
        banner = BannerItem(kind: 'evolved:${rival.value}', icon: iconForId(trait.value), text: l10n.bannerRivalEvolved(names.rival(rival), names.trait(trait)));
      case SpeciesExtinct(:final species) when species != SpeciesId.player:
        banner = BannerItem(kind: 'extinct', text: l10n.bannerRivalExtinct(names.rival(RivalId(species.value))));
      case RegionSettled(:final region, :final species, firstTimeForPlayer: true) when species == SpeciesId.player:
        banner = BannerItem(kind: 'settled', text: l10n.bannerSettled(names.region(region), names.formats.whole(epColony)));
        // Beat 3 is about migrating: the placed population settling in its
        // own region is not it.
        if (region != _homeRegion) _queueBeat(3, region: region);
      case RegionLost(:final region, :final species, :final causes) when species == SpeciesId.player:
        final losses = [for (final c in causes) if (c.amount < 0) c]..sort((a, b) => a.amount.compareTo(b.amount));
        banner = BannerItem(
          kind: 'lost',
          warning: true,
          text: losses.isEmpty ? l10n.regionLost(names.region(region)) : l10n.bannerLost(names.region(region), names.causeInSentence(losses.first)),
          onTap: () => context.readServices.map.tap(region),
        );
      case GeneDeveloped(:final species, :final target) when species == SpeciesId.player:
        haptic(context, Haptic.light);
        banner = BannerItem(kind: 'ready', icon: GameIcon.check, text: l10n.bannerGeneReady(names.gene(GeneId(target))));
      case GeneDropped(:final gene):
        banner = BannerItem(kind: 'dropped', text: l10n.bannerGeneDropped(names.gene(gene)));
      case CommandRejected(:final reason, :final ref):
        haptic(context, Haptic.error);
        final text = GeneTexts(context).rejection(reason, ref);
        if (text != null) banner = BannerItem(kind: 'rejected', warning: true, text: l10n.bannerRejected(text));
      case StageReached(:final stage) when stage == Stage.complexLife || stage == Stage.society:
        haptic(context, Haptic.medium);
        _showStageMoment(stage);
        // Its beat follows the stage moment.
        _beatTimers.add(Timer(AppMotion.stageMoment, () => _queueBeat(stage == Stage.complexLife ? 4 : 6)));
      case RunEnded(:final outcome):
        _endRun(outcome);
      default:
        break;
    }
    if (banner != null) _banners.add(banner);
  }

  void _queueCard(_Card card) {
    if (card.kind == _CardKind.offer) {
      _cards.add(card);
    } else {
      final firstOffer = _cards.indexWhere((c) => c.kind == _CardKind.offer);
      _cards.insert(firstOffer < 0 ? _cards.length : firstOffer, card);
    }
    if (!_showingCards) _drainCards();
  }

  /// Shows the queued cards one after another. With «Pause for offers and
  /// warnings» on (and always for Civilization) the game pauses, then resumes
  /// at the previous speed (05 §6).
  Future<void> _drainCards() async {
    _showingCards = true;
    final c = _c;
    final pauseFor = context.readServices.settings.value.pauseForDecisions;
    final wasRunning = !c.clock.value.paused;
    var paused = false;
    while (_cards.isNotEmpty && mounted && !_ending) {
      final card = _cards.removeAt(0);
      if ((pauseFor || card.kind == _CardKind.civilization) && !c.clock.value.paused) {
        c.pause();
        paused = true;
      }
      await _showCard(card);
    }
    _showingCards = false;
    if (paused && wasRunning && mounted && c.snapshot.value?.status == RunStatus.running) c.play();
  }

  Future<void> _showCard(_Card card) async {
    final s = context.readServices;
    switch (card.kind) {
      case _CardKind.warning:
        final def = s.content.eventById[card.event!]!;
        final target = card.target!;
        final regions = target.route != null
            ? {for (final r in s.content.routes) if (r.id == target.route) ...[r.a, r.b]}
            : {...(target.regions ?? [for (final r in s.content.regions) r.id])};
        s.map.highlight.value = MapHighlight(MapHighlightKind.regions, regions);
        haptic(context, Haptic.medium);
        // Beat 5 is about getting ready for a climate change: not for a
        // route opening or closing.
        final beat5 = !_seenBeats.contains(5) && target.route == null;
        if (beat5) s.settings.update((v) => v.copyWith(tutorialSeen: {...v.tutorialSeen, 5}));
        final choice = await showWarningCard(context, def, tip: beat5 ? context.l10n.tutorial5 : null);
        s.map.highlight.value = MapHighlight.none;
        if (choice == WarningChoice.genes && mounted) {
          final tree = target.route != null ? const TreeId('body') : const TreeId('survival');
          await showGenesSheet(context, tree: s.content.treeById.containsKey(tree) ? tree : null);
        }
      case _CardKind.rival:
        haptic(context, Haptic.medium);
        await showRivalCard(context, s.content.rivalById[card.rival!]!);
      case _CardKind.offer:
        if (s.controller.snapshot.value?.offer == null) return; // answered or gone meanwhile
        await showOfferCard(context);
      case _CardKind.civilization:
        haptic(context, Haptic.success);
        final choice = await showCivilizationCard(context);
        if (choice == CivChoice.endNow) s.controller.submit(const EndRun());
    }
  }

  void _showStageMoment(Stage stage) {
    final l10n = context.l10n;
    setState(() => _stageMoment = stage == Stage.complexLife
        ? (l10n.stageComplexTitle, l10n.stageComplexUnlocks)
        : (l10n.stageSocietyTitle, l10n.stageSocietyUnlocks));
    _stageTimer?.cancel();
    _stageTimer = Timer(AppMotion.stageMoment, () {
      if (mounted) setState(() => _stageMoment = null);
    });
  }

  /// Extinct: the map fades and the summary opens after 2 s; otherwise a short
  /// moment, then the summary (05 §5.4).
  void _endRun(RunOutcome outcome) {
    if (_ending) return;
    setState(() => _ending = true);
    final wait = outcome == RunOutcome.endedByPlayer ? Duration.zero : AppMotion.runEndPause;
    Timer(wait, () {
      if (!mounted) return;
      // Close whatever is open over the game (a sheet, a card), so the
      // summary replaces the game itself and back can't return to it.
      final game = ModalRoute.of(context);
      Navigator.of(context).popUntil((route) => route == game);
      Routes.summary(context);
    });
  }

  Future<void> _openPauseMenu() async {
    final c = _c;
    final wasRunning = !c.clock.value.paused;
    c.pause();
    final choice = await showPauseMenu(context);
    if (!mounted) return;
    switch (choice) {
      case PauseChoice.endRun:
        if (await confirmEndRun(context)) {
          c.submit(const EndRun());
          return;
        }
        if (wasRunning) c.play();
      case PauseChoice.saveQuit:
        await context.readServices.runs.saveAndClose();
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      case PauseChoice.howToPlay:
        await showHowToPlaySheet(context);
      case PauseChoice.settings:
        await Routes.settings(context);
      case PauseChoice.resume:
        c.play();
      case null:
        if (wasRunning) c.play();
    }
  }

  void _setSpeed(int speed) => _c.play(speed);

  @override
  Widget build(BuildContext context) {
    final s = context.services;
    final map = s.mapBuilder;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openPauseMenu();
      },
      child: Scaffold(
        body: ValueListenableBuilder<Snapshot?>(
          valueListenable: s.controller.snapshot,
          builder: (context, snap, _) {
            if (snap == null) return const SizedBox.shrink();
            return ValueListenableBuilder<ClockState>(
              valueListenable: s.controller.clock,
              builder: (context, clock, _) => Stack(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Hud(
                          snapshot: snap,
                          paused: clock.paused,
                          onStage: () => showStageSheet(context),
                          onSpecies: () => showSpeciesSheet(context),
                          onSociety: () => showSocietySheet(context),
                          stageKey: _stageKey,
                          societyKey: _societyKey,
                        ),
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(child: map == null ? const SizedBox.shrink() : map(context)),
                              // Paused: the map dims 10%; extinct: it fades.
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: AnimatedContainer(
                                    duration: AppMotion.slow,
                                    color: AppColors.canvas.withValues(
                                      alpha: _ending && snap.outcome?.outcome == RunOutcome.extinct
                                          ? 0.7
                                          : (clock.paused ? 0.1 : 0),
                                    ),
                                  ),
                                ),
                              ),
                              Align(alignment: Alignment.bottomCenter, child: BannerArea(queue: _banners)),
                              if (_beat != null) _coachMark(),
                            ],
                          ),
                        ),
                        Dock(
                          clock: clock,
                          onPause: _openPauseMenu,
                          onPlay: () => s.controller.play(),
                          onSpeed: _setSpeed,
                          // Tapping Genes during its beat is that beat's Next.
                          onGenes: () => _beat == 2 ? _beatDone() : _openGenes(),
                          genesKey: _genesKey,
                          onLog: () {
                            // Read on opening, and again on closing for what
                            // arrived while it was open.
                            void markRead() {
                              if (!mounted) return;
                              final log = visibleLog(s.controller.snapshot.value?.log ?? const []);
                              setState(() => _logMark = LogMark.of(log));
                            }

                            markRead();
                            showLogSheet(context).whenComplete(markRead);
                          },
                          genesBadge: snap.genes.where((g) => g.affordable && !_genesSeen.contains(g.id)).length,
                          logBadge: _logMark.unseen(visibleLog(snap.log)),
                        ),
                      ],
                    ),
                  ),
                  if (_stageMoment != null)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topCenter,
                        // Slides from the top; in place with reduce motion.
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: context.reduceMotion ? 0 : -1, end: 0),
                          duration: AppMotion.medium,
                          curve: AppMotion.mediumCurve,
                          builder: (context, t, child) => FractionalTranslation(translation: Offset(0, t), child: child),
                          child: StageMoment(title: _stageMoment!.$1, line: _stageMoment!.$2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

enum _CardKind { warning, rival, offer, civilization }

final class _Card {
  const _Card.warning(EventId this.event, EventTargetRef this.target)
      : kind = _CardKind.warning,
        rival = null;
  const _Card.rival(RivalId this.rival)
      : kind = _CardKind.rival,
        event = null,
        target = null;
  const _Card.offer()
      : kind = _CardKind.offer,
        event = null,
        target = null,
        rival = null;
  const _Card.civilization()
      : kind = _CardKind.civilization,
        event = null,
        target = null,
        rival = null;

  final _CardKind kind;
  final EventId? event;
  final EventTargetRef? target;
  final RivalId? rival;
}
