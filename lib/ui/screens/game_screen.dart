// The main screen (08 §2, §6.4): the map edge to edge, and around it the
// strip, the corner buttons, the news and one side panel at a time. The map
// comes from AppScope (lib/game), so this screen never imports it.
//
// One thing at a time: while a card is up, the coach mark, the stage moment,
// the panel and the news wait behind it.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../app/achievements/achievement_defs.dart' show AchievementDef;
import '../../app/game_controller.dart';
import '../../app/map_controller.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../haptics.dart';
import '../names.dart';
import '../play/cards.dart';
import '../play/coach_mark.dart';
import '../play/game_menu.dart';
import '../play/game_strip.dart';
import '../play/gene_texts.dart';
import '../play/how_to_play.dart';
import '../play/log_tab.dart';
import '../play/map_chrome.dart';
import '../play/news.dart';
import '../play/region_panel.dart';
import '../play/species_panel.dart';
import '../play/world_panel.dart';
import '../routes.dart';
import '../widgets/game_frame.dart';
import '../widgets/notebook_marks.dart';
import '../widgets/side_panel.dart';

final class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

final class _GameScreenState extends State<GameScreen> {
  final NewsQueue _news = NewsQueue();
  StreamSubscription<SimEvent>? _events;
  StreamSubscription<List<AchievementDef>>? _earned;
  LogMark _logMark = LogMark.none;

  /// Genes within reach the player has seen (the Genes badge counts new ones).
  Set<GeneId> _genesSeen = {};
  bool _ending = false;

  // The panel beside the map: the selected region's, or one of these.
  _Panel? _panel;
  WorldTab _worldTab = WorldTab.stage;

  /// Where each finger on the map began, and whether two were ever down
  /// together: then it was a pinch, not a tap.
  final Map<int, Offset> _fingers = {};
  bool _pinched = false;

  // The stage moment, and one that waits behind a card.
  (String, String, int)? _stageMoment;
  Timer? _stageTimer;

  // EP that arrived in one go, for a moment beside the EP.
  double? _epGain;
  Timer? _epTimer;

  // Cards (05 §5.10): one at a time, offers last.
  final List<_Card> _cards = [];
  bool _showingCards = false;
  bool _inGenes = false;

  /// A card docked at the right: it covers that part of the map.
  bool _docked = false;

  GameController get _c => context.readServices.controller;
  late final MapController _map;
  late final ValueNotifier<int> _failedAutosaves;

  // Tutorial (05 §7): six beats, each once, one at a time.
  final _stageKey = GlobalKey();
  final _genesKey = GlobalKey();
  final List<int> _beats = [];
  final Map<int, RegionId> _beatRegions = {};
  int? _beat;
  bool _tutorialPaused = false;

  @override
  void initState() {
    super.initState();
    final s = context.readServices;
    _map = s.map
      ..selected.value = null
      ..selected.addListener(_onSelected);
    _failedAutosaves = s.runs.failedAutosaves..addListener(_onSaveFailed);
    _events = s.controller.events.listen(_onEvent);
    _earned = s.achievements.earned.listen(_onEarned);
    _logMark = LogMark.of(visibleLog(s.controller.snapshot.value?.log ?? const []));
    // Beat 1 on a first run: the population just placed (the game waits,
    // paused, from placement).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final snap = _c.snapshot.value;
      if (!mounted || snap == null || snap.status != RunStatus.running) return;
      _queuePending(snap);
      final home = snap.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player)).firstOrNull;
      _queueBeat(1, region: home?.id);
      _queueBeat(2);
    });
  }

  /// Continue: the decisions the saved run still waits for show again: the
  /// warnings for the next epoch, and the free mutation on offer.
  void _queuePending(Snapshot s) {
    for (final e in s.events.where((e) => e.phase == EventPhase.warned && e.target.region == null)) {
      _queueCard(_Card.warning(e.event, e.target));
    }
    for (final e in s.log.map((l) => l.event).whereType<RivalWarned>().where((e) => e.arrivesAtEpoch > s.epoch)) {
      _queueCard(_Card.rival(e.rival));
    }
    if (s.offer != null) _queueCard(const _Card.offer());
  }

  /// A land selected: its panel takes the place of any other.
  void _onSelected() {
    if (!mounted) return;
    setState(() {
      if (_map.selected.value != null) _setPanel(null);
    });
  }

  void _onSaveFailed() {
    if (!mounted) return;
    _news.add(NewsItem(
      kind: 'saveFailed',
      icon: GameIcon.close,
      warning: true,
      text: context.l10n.saveFailed,
      showFor: AppMotion.bannerLong,
    ));
  }

  /// Leaving the Log marks as read what arrived while it was open.
  void _setPanel(_Panel? panel) {
    if (_logOpen) _markLogRead();
    _panel = panel;
  }

  bool get _logOpen => _panel == _Panel.world && _worldTab == WorldTab.log;

  void _markLogRead() => _logMark = LogMark.of(visibleLog(_c.snapshot.value?.log ?? const []));

  void _openWorld(WorldTab tab) {
    setState(() {
      _setPanel(_Panel.world);
      _worldTab = tab;
      if (tab == WorldTab.log) _markLogRead();
    });
    _map.selected.value = null;
  }

  void _openSpecies() {
    setState(() => _setPanel(_Panel.species));
    _map.selected.value = null;
  }

  void _closePanel() {
    setState(() => _setPanel(null));
    _map.selected.value = null;
  }

  Set<int> get _seenBeats => context.readServices.settings.value.tutorialSeen;

  /// Where life was placed (the log's first line).
  RegionId? get _homeRegion =>
      _c.snapshot.value?.log.map((l) => l.event).whereType<LifePlaced>().firstOrNull?.region;

  void _queueBeat(int beat, {RegionId? region}) {
    if (!mounted || _seenBeats.contains(beat) || _beat == beat || _beats.contains(beat)) return;
    _beats.add(beat);
    if (region != null) _beatRegions[beat] = region;
    _nextBeat();
  }

  /// Beats 1 and 2 hold the game paused; the rest show while it runs. None
  /// starts while a card or a stage moment is up, and one that was up hides
  /// until they are gone.
  void _nextBeat() {
    if (_beats.isEmpty || _beat != null || _showingCards || _stageMoment != null) return;
    final beat = _beats.removeAt(0);
    _lightBeat(beat);
    if (beat <= 2) {
      _c.pause();
      _tutorialPaused = true;
    }
    setState(() => _beat = beat);
    _holdNews();
  }

  /// One thing at a time: news waits behind cards, the stage moment, coach
  /// marks and Genes.
  void _holdNews() => _news.held = _showingCards || _stageMoment != null || _beat != null || _inGenes;

  /// The land a beat is about, lit but not outlined: nothing threatens it.
  void _lightBeat(int beat) {
    final region = _beatRegions[beat];
    if (region != null) _map.highlight.value = MapHighlight(MapHighlightKind.regions, {region}, false);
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
    _holdNews();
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

  /// Genes hides the whole map, so the game waits (LX-01) and then goes on
  /// as it was. [forTrait] or [tree] opens it on the first gene that helps.
  Future<void> _openGenes({TraitId? forTrait, TreeId? tree}) async {
    final snap = _c.snapshot.value;
    if (snap == null || _inGenes || _ending) return;
    final content = context.readServices.content;
    final wasRunning = !_c.clock.value.paused;
    _c.pause();
    _inGenes = true;
    _holdNews();
    _stageTimer?.cancel(); // a stage moment starts over after it
    await Routes.genes(
      context,
      tree: forTrait == null ? tree : content.genes.where((g) => g.trait == forTrait).firstOrNull?.tree,
      gene: forTrait == null && tree == null ? null : firstUsefulGene(content, snap, trait: forTrait, tree: tree),
    );
    if (!mounted) return;
    _inGenes = false;
    _holdNews();
    if (_stageMoment != null && !_showingCards) _timeStageMoment();
    setState(() => _genesSeen = GenesButton.withinReach(_c.snapshot.value!));
    if (wasRunning && _c.clock.value.paused) _c.play();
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
        4 || 6 => _stageKey,
        _ => null,
      },
      pointUp: beat != 2,
    );
    final frame = GameFrame.of(context);
    // Between the strip and the corner buttons, beside an open panel; there
    // it takes the height it needs, and scrolls its text past that. At the
    // right there are two buttons, one over the other: large text goes beside
    // them, down to the bottom.
    final region = _beatRegions[beat];
    final layout = _map.layout.value;
    final covered = _panelOpen ? frame.panelTotal : 0.0;
    // A region's beat goes on the other half of the map from the region.
    final rect = region == null ? null : layout?.$2[region];
    final right = region != null && (rect == null || rect.center.dx < (layout!.$1.width - covered) / 2);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final aboveCorner = frame.cornerBottom + AppSize.cornerButtonHeight;
    final overButtons = right && !_panelOpen;
    final beside = overButtons && scale > 1;
    // It widens with the text, so its two buttons still share a row; beside
    // the corner buttons it has the height instead.
    final card = AppSize.coachMarkWidth * (beside ? 1 : math.min(scale, 1.5));
    final width = math.min(card + 2 * AppSpace.screenMargin, frame.size.width - covered - frame.side + 2 * AppSpace.s);
    return Positioned(
      top: frame.stripBottom,
      bottom: beside ? frame.bottom : (overButtons ? aboveCorner + AppSpace.s + AppSize.touchTarget : aboveCorner),
      left: right ? null : frame.side - AppSpace.s,
      right: right ? (_panelOpen ? covered : frame.side + (beside ? CornerButton.widthOf(context) + AppSpace.s : 0)) - AppSpace.s : null,
      width: width,
      child: Align(
        alignment: beat == 2 ? Alignment.bottomLeft : Alignment.topLeft,
        child: mark,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reading time doubles above 130% text (05 §5.4).
    final large = MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    _news.showFor = large ? AppMotion.bannerLong : AppMotion.banner;
  }

  @override
  void dispose() {
    _map.selected.removeListener(_onSelected);
    _failedAutosaves.removeListener(_onSaveFailed);
    _events?.cancel();
    _earned?.cancel();
    _stageTimer?.cancel();
    _epTimer?.cancel();
    if (_beatRegions.isNotEmpty) _map.highlight.value = MapHighlight.none;
    _news.dispose();
    super.dispose();
  }

  /// «Noted: Whole Era and 2 more» (08 §6.16).
  void _onEarned(List<AchievementDef> earned) {
    if (!mounted) return;
    final first = earned.first;
    final name = context.tr(first.name);
    _news.add(NewsItem(
      kind: 'noted:${first.id}',
      mark: AchievementMark(first, earned: true, size: AppSize.markNews),
      text: earned.length == 1 ? context.l10n.newsNoted(name) : context.l10n.newsNotedMore(name, '${earned.length - 1}'),
      strong: name,
      quiet: true,
    ));
  }

  void _onEvent(SimEvent e) {
    if (!mounted) return;
    final names = Names(context);
    final l10n = context.l10n;
    String inRegion(EventTargetRef t) => names.place(t) == null ? '' : ' ${l10n.bannerInRegion(names.place(t)!)}';
    NewsItem? news;
    switch (e) {
      case EventWarned(:final event, :final target) when target.region == null:
        _queueCard(_Card.warning(event, target));
      case RivalWarned(:final rival):
        _queueCard(_Card.rival(rival));
      case OfferMade():
        _queueCard(const _Card.offer());
      case OfferResolved(:final result) when result == OfferResult.expired || result == OfferResult.withdrawn:
        news = NewsItem(
          kind: 'offer',
          icon: GameIcon.spiral,
          text: result == OfferResult.expired ? l10n.offerExpired : l10n.offerWithdrawn,
        );
      case CivilizationReached():
        _queueCard(const _Card.civilization());
      case EventWarned(:final event, :final target) when target.region != null:
        news = NewsItem(
          kind: 'warned:${event.value}',
          icon: iconForId(event.value),
          warning: true,
          text: l10n.bannerEventWarned(names.event(event), names.region(target.region!)),
          onTap: () => context.readServices.map.tap(target.region!),
        );
      case EventStarted(:final event, :final target):
        news = NewsItem(kind: 'started:${event.value}', icon: iconForId(event.value), text: l10n.bannerEventStarted(names.event(event), inRegion(target)));
      case EventEnded(:final event, :final target):
        news = NewsItem(kind: 'ended:${event.value}', icon: iconForId(event.value), text: l10n.bannerEventEnded(names.event(event), inRegion(target)));
      case RivalArrived(:final rival, :final region):
        news = NewsItem(kind: 'arrived', text: l10n.bannerRivalArrived(names.rival(rival), names.region(region)));
      case RivalEvolved(:final rival, :final trait):
        news = NewsItem(kind: 'evolved:${rival.value}', icon: iconForId(trait.value), text: l10n.bannerRivalEvolved(names.rival(rival), names.trait(trait)));
      case SpeciesExtinct(:final species) when species != SpeciesId.player:
        news = NewsItem(kind: 'extinct', text: l10n.bannerRivalExtinct(names.rival(RivalId(species.value))));
      case RegionSettled(:final region, :final species, firstTimeForPlayer: true) when species == SpeciesId.player:
        news = NewsItem(kind: 'settled', text: l10n.bannerSettled(names.region(region)));
        // Beat 3 is about migrating: the placed population settling in its
        // own region is not it.
        if (region != _homeRegion) _queueBeat(3, region: region);
      case RegionLost(:final region, :final species, :final causes) when species == SpeciesId.player:
        final losses = [for (final c in causes) if (c.amount < 0) c]..sort((a, b) => a.amount.compareTo(b.amount));
        news = NewsItem(
          kind: 'lost',
          warning: true,
          text: losses.isEmpty ? l10n.regionLost(names.region(region)) : l10n.bannerLost(names.region(region), names.causeInSentence(losses.first)),
          onTap: () => context.readServices.map.tap(region),
        );
      case GeneDeveloped(:final species, :final target) when species == SpeciesId.player:
        haptic(context, Haptic.light);
        news = NewsItem(kind: 'ready', icon: GameIcon.check, text: l10n.bannerGeneReady(names.gene(GeneId(target))));
      case GeneDropped(:final gene):
        news = NewsItem(kind: 'dropped', text: l10n.bannerGeneDropped(names.gene(gene)));
      case CommandRejected(:final reason, :final ref):
        haptic(context, Haptic.error);
        final text = GeneTexts(context).rejection(reason, ref);
        if (text != null) news = NewsItem(kind: 'rejected', warning: true, text: l10n.bannerRejected(text));
      case StageReached(:final stage) when stage == Stage.complexLife || stage == Stage.society:
        haptic(context, Haptic.medium);
        _showStageMoment(stage);
      case EpBonus(:final amount):
        setState(() => _epGain = (_epGain ?? 0) + amount);
        _epTimer?.cancel();
        _epTimer = Timer(AppMotion.epGain, () => setState(() => _epGain = null));
      case RunEnded(:final outcome):
        _endRun(outcome);
      default:
        break;
    }
    if (news != null) _news.add(news);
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
    setState(() => _showingCards = true);
    _holdNews();
    _stageTimer?.cancel(); // a stage moment starts over after the cards
    final c = _c;
    final pauseFor = context.readServices.settings.value.pauseForDecisions;
    var paused = false;
    while (_cards.isNotEmpty && mounted && !_ending) {
      final card = _cards.removeAt(0);
      if ((pauseFor || card.kind == _CardKind.civilization) && !c.clock.value.paused) {
        c.pause();
        paused = true;
      }
      await _showCard(card);
    }
    if (!mounted) return;
    setState(() => _showingCards = false);
    _holdNews();
    if (paused && c.snapshot.value?.status == RunStatus.running) c.play();
    if (_beat case final beat?) _lightBeat(beat); // it waited behind the cards
    if (_stageMoment != null) {
      _timeStageMoment();
    } else {
      _nextBeat();
    }
  }

  Future<void> _showCard(_Card card) async {
    final s = context.readServices;
    final names = Names(context);
    switch (card.kind) {
      case _CardKind.warning:
        final def = s.content.eventById[card.event!]!;
        final target = card.target!;
        // What reaches the whole world has no lands to point at.
        final regions = target.route != null
            ? {for (final r in s.content.routes) if (r.id == target.route) ...[r.a, r.b]}
            : {...?target.regions};
        haptic(context, Haptic.medium);
        // Beat 5 is about getting ready for a climate change: not for a
        // route opening or closing.
        final beat5 = !_seenBeats.contains(5) && target.route == null;
        if (beat5) s.settings.update((v) => v.copyWith(tutorialSeen: {...v.tutorialSeen, 5}));
        final choice = await _pointingAt(
          regions,
          () => showWarningCard(
            context,
            def,
            places: [for (final r in regions) names.region(r)],
            tip: beat5 ? context.l10n.tutorial5 : null,
          ),
        );
        if (choice == WarningChoice.genes && mounted) {
          final trait = traitFor(def);
          await _openGenes(forTrait: trait, tree: trait == null ? s.content.trees.first.id : null);
        }
      case _CardKind.rival:
        haptic(context, Haptic.medium);
        await _pointingAt(const {}, () => showRivalCard(context, s.content.rivalById[card.rival!]!));
      case _CardKind.offer:
        final offer = s.controller.snapshot.value?.offer;
        if (offer == null) return; // answered or gone meanwhile
        final regions = {if (offer.acceptable) ...?offer.preview?.helpedRegions};
        await _pointingAt(regions, () => showOfferCard(context, places: [for (final r in regions) names.region(r)]), outlined: false);
      case _CardKind.civilization:
        haptic(context, Haptic.success);
        final regions = {
          for (final r in s.controller.snapshot.value!.regions)
            if (r.populations.any((p) => p.species == SpeciesId.player)) r.id,
        };
        final choice = await _pointingAt(
          regions,
          () => showCivilizationCard(context, places: [for (final r in regions) names.region(r)]),
          docked: false,
          outlined: false,
        );
        if (choice == CivChoice.endNow) s.controller.submit(const EndRun());
    }
  }

  /// Shows a card with [regions] lit, [outlined] when they are in danger; a
  /// [docked] one brings them into the map left of it, and gives the view
  /// back when it closes.
  Future<T?> _pointingAt<T>(Set<RegionId> regions, Future<T?> Function() show, {bool docked = true, bool outlined = true}) async {
    if (docked) {
      setState(() => _docked = true);
      _map.cover.value = _cover();
    }
    if (regions.isNotEmpty) {
      _map.highlight.value = MapHighlight(MapHighlightKind.regions, regions, outlined);
      if (docked) _map.moveCamera(FrameRegions(regions, minZoom: _cardMinZoom, restore: true));
    }
    final choice = await show();
    if (!mounted) return choice;
    if (regions.isNotEmpty) {
      _map.highlight.value = MapHighlight.none;
      if (docked) _map.moveCamera(const ReleaseFrame());
    }
    if (docked) {
      setState(() => _docked = false);
      _map.cover.value = _cover();
    }
    return choice;
  }

  /// How far the camera may zoom out for the lands a card points at (08 §6.8).
  static const _cardMinZoom = 0.8;

  void _showStageMoment(Stage stage) {
    final l10n = context.l10n;
    setState(() => _stageMoment = stage == Stage.complexLife
        ? (l10n.stageComplexTitle, l10n.stageComplexUnlocks, 4)
        : (l10n.stageSocietyTitle, l10n.stageSocietyUnlocks, 6));
    _holdNews();
    if (!_showingCards) _timeStageMoment();
  }

  void _timeStageMoment() {
    _stageTimer?.cancel();
    _stageTimer = Timer(AppMotion.stageMoment, _endStageMoment);
  }

  /// Its beat of the tutorial follows it.
  void _endStageMoment() {
    _stageTimer?.cancel();
    final moment = _stageMoment;
    if (!mounted || moment == null) return;
    setState(() => _stageMoment = null);
    _queueBeat(moment.$3);
    _nextBeat();
    _holdNews();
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

  /// The menu pauses; however it closes, the game goes back to how it was,
  /// and only Resume plays a game the player had paused (LX-02).
  Future<void> _openMenu() async {
    final c = _c;
    final snap = c.snapshot.value;
    if (snap == null || _ending) return;
    final wasRunning = !c.clock.value.paused;
    c.pause();
    final choice = await showGameMenu(context, snap);
    if (!mounted) return;
    switch (choice) {
      case MenuChoice.endRun:
        if (await confirmEndRun(context)) {
          c.submit(const EndRun());
          return;
        }
      case MenuChoice.saveQuit:
        if (await _saveAndQuit()) return;
      case MenuChoice.howToPlay:
        await showHowToPlaySheet(context);
      case MenuChoice.settings:
        await Routes.settings(context);
      case MenuChoice.resume:
        c.play();
      case null:
        break;
    }
    if (wasRunning && mounted && c.clock.value.paused) c.play();
  }

  /// False when it couldn't save and the player goes back to the game.
  Future<bool> _saveAndQuit() async {
    final runs = context.readServices.runs;
    while (!await runs.saveAndClose()) {
      if (!mounted) return true;
      final quit = await confirmQuitUnsaved(context);
      if (quit == null) return false;
      if (quit) {
        await runs.closeUnsaved();
        break;
      }
    }
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    return true;
  }

  /// Android's back: the panel, then the menu (a card or the menu closes
  /// itself first).
  void _back() {
    if (_panelOpen) {
      _closePanel();
    } else {
      _openMenu();
    }
  }

  bool get _panelOpen => _panel != null || _map.selected.value != null;

  /// The part of the map the chrome covers now (08 §2, free map area).
  EdgeInsets _cover() {
    final frame = GameFrame.of(context);
    if (_docked) return frame.cover(right: frame.cardWidth + frame.cardMargin);
    return frame.cover(right: _panelOpen && !_showingCards ? frame.panelTotal : null);
  }

  /// A tap on the map with World or Species open closes it: the sea shows
  /// the whole map again, a land brings its own panel. Dragging the map
  /// leaves the panel.
  void _onMapUp(PointerUpEvent e) {
    final down = _fingers.remove(e.pointer);
    if (_panel == null || _pinched || down == null) return;
    if ((e.position - down).distance < kTouchSlop) setState(() => _setPanel(null));
  }

  void _onMapDown(PointerDownEvent e) {
    if (_fingers.isEmpty) _pinched = false;
    _fingers[e.pointer] = e.position;
    if (_fingers.length > 1) _pinched = true;
  }

  Widget? _panelView(Snapshot snap) {
    final region = _map.selected.value;
    return switch (_panel) {
      _Panel.world => WorldPanel(
          key: const ValueKey(_Panel.world),
          snapshot: snap,
          tab: _worldTab,
          logUnseen: _logUnseen(snap) > 0,
          onTab: _openWorld,
          onTrait: (t) => _openGenes(forTrait: t),
          onRegion: _map.tap,
          onClose: _closePanel,
        ),
      _Panel.species => SpeciesPanel(key: const ValueKey(_Panel.species), snapshot: snap, onClose: _closePanel),
      null when region != null => RegionPanel(
          key: ValueKey(region),
          snapshot: snap,
          region: region,
          onRegion: _map.tap,
          onClose: _closePanel,
        ),
      null => null,
    };
  }

  int _logUnseen(Snapshot snap) => _logOpen ? 0 : _logMark.unseen(visibleLog(snap.log));

  @override
  Widget build(BuildContext context) {
    final s = context.services;
    // The map listens to its cover, so it hears of it after this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _map.cover.value = _cover();
    });
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: ListenableBuilder(
          listenable: Listenable.merge([s.controller.snapshot, s.controller.clock]),
          builder: (context, _) {
            final snap = s.controller.snapshot.value;
            return snap == null ? const SizedBox.shrink() : _frame(context, snap, s.controller.clock.value);
          },
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, Snapshot snap, ClockState clock) {
    final s = context.services;
    final map = s.mapBuilder;
    final frame = GameFrame.of(context);
    final corner = CornerButton.widthOf(context);
    final panel = _showingCards ? null : _panelView(snap);
    final covered = panel == null ? 0.0 : frame.panelTotal;
    final right = panel == null ? frame.side : covered + AppSpace.s;
    final unseen = _logUnseen(snap);
    final world = snap.events.where((e) => e.phase == EventPhase.active && e.target.isWorld).firstOrNull;
    final extinct = _ending && snap.outcome?.outcome == RunOutcome.extinct;
    final moment = _showingCards ? null : _stageMoment;

    // The reader's order (08 §7.3), whatever is painted over what.
    Widget ordered(double order, Widget child) =>
        Semantics(container: true, explicitChildNodes: true, sortKey: OrdinalSortKey(order), child: child);

    return Stack(
      children: [
        Positioned.fill(
          child: ordered(
            3,
            Listener(
              onPointerDown: _onMapDown,
              onPointerUp: _onMapUp,
              onPointerCancel: (e) => _fingers.remove(e.pointer),
              child: map == null ? const SizedBox.expand() : map(context),
            ),
          ),
        ),
        // Extinct: the lands lose their color before the summary.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: context.reduceMotion ? Duration.zero : AppMotion.runEndPause,
              color: AppColors.canvas.withValues(alpha: extinct ? 0.7 : 0),
            ),
          ),
        ),
        if (!_showingCards) ...[
          if (_beat == null)
            Positioned(
              top: frame.stripBottom,
              left: 0,
              right: covered,
              child: TopChips(
                side: frame.side,
                condition: world == null
                    ? null
                    : ordered(2, WorldConditionChip(event: world.event, onTap: () => _openWorld(WorldTab.log))),
                paused: clock.paused && snap.status == RunStatus.running && moment == null,
              ),
            ),
          Positioned(
            left: frame.side,
            bottom: frame.cornerBottom,
            child: ordered(
              5,
              GenesButton(
                key: _genesKey,
                snapshot: snap,
                newGenes: GenesButton.withinReach(snap).difference(_genesSeen).length,
                // Tapping Genes during its beat is that beat's Next.
                onTap: () => _beat == 2 ? _beatDone() : _openGenes(),
              ),
            ),
          ),
          if (panel == null)
            Positioned(
              right: frame.side,
              bottom: frame.cornerBottom,
              child: ordered(
                6,
                CornerButton(
                  icon: GameIcon.world,
                  label: context.l10n.dockWorld,
                  badge: unseen == 0 ? null : badgeCount(unseen),
                  semantics: context.l10n.a11yWorldBadge(unseen),
                  onTap: () => _openWorld(unseen > 0 ? WorldTab.log : _worldTab),
                ),
              ),
            ),
          Positioned(
            right: right,
            bottom: frame.cornerBottom + (panel == null ? AppSize.cornerButtonHeight + AppSpace.s : 0),
            child: ordered(
              7,
              ValueListenableBuilder<double>(
                valueListenable: _map.zoom,
                builder: (context, zoom, _) => MapViewButton(
                  zoomedIn: zoom > 1,
                  onTap: () => _map.moveCamera(zoom > 1 ? const ShowWholeWorld() : const ZoomIn()),
                ),
              ),
            ),
          ),
          Positioned(
            left: frame.side + corner + AppSpace.s,
            right: right + (panel == null ? corner : AppSize.touchTarget) + AppSpace.s,
            bottom: frame.bottom + 6,
            child: Center(heightFactor: 1, child: ordered(8, NewsArea(queue: _news))),
          ),
        ],
        Positioned(
          top: frame.stripBottom,
          bottom: 0,
          right: 0,
          child: ordered(4, SidePanelSlot(panel: panel)),
        ),
        if (moment != null)
          Positioned(
            top: frame.stripBottom,
            left: 0,
            right: covered,
            child: ClipRect(
              child: Padding(
                padding: EdgeInsets.fromLTRB(frame.side, AppSpace.s, frame.side, AppSpace.xl),
                child: Center(
                  child: SizedBox(
                    width: frame.wide ? AppSize.stageMomentWidthWide : AppSize.stageMomentWidth,
                    // Slides from the strip; in place with reduce motion.
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: context.reduceMotion ? 0 : -1, end: 0),
                      duration: AppMotion.medium,
                      curve: AppMotion.mediumCurve,
                      builder: (context, t, child) => FractionalTranslation(translation: Offset(0, t), child: child),
                      child: StageMoment(
                        title: moment.$1,
                        line: moment.$2,
                        onTap: () {
                          _endStageMoment();
                          _openWorld(WorldTab.stage);
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_beat != null && !_showingCards && moment == null) _coachMark(),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ordered(
            1,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameStrip(
                  snapshot: snap,
                  clock: clock,
                  epGain: _epGain,
                  stageKey: _stageKey,
                  onStage: () => _openWorld(snap.society == null ? WorldTab.stage : WorldTab.society),
                  onSpecies: _openSpecies,
                  onPause: _c.pause,
                  onPlay: _c.play,
                  onSpeed: _c.play,
                  onMenu: _openMenu,
                ),
                EraBar(snapshot: snap),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The panels a button opens; a region's comes from the map's selection.
enum _Panel { world, species }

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
