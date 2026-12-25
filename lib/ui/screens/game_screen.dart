// The main screen (08 §2, §6.4): the map edge to edge, and around it the
// strip, the corner buttons, the news and one side panel at a time. The map
// comes from AppScope (lib/game), so this screen never imports it.
//
// One thing at a time: while a card is up, the coach mark, the stage moment,
// the panel and the news wait behind it.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/achievements/achievement_defs.dart' show AchievementDef;
import '../../app/decline_advice.dart';
import '../../app/decline_watch.dart';
import '../../app/game_controller.dart';
import '../../app/gene_advice.dart';
import '../../app/map_controller.dart';
import '../../app/tutorial.dart';
import '../../app/tutorial_guide.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../play/cards.dart';
import '../play/coach_mark.dart';
import '../play/coach_mark_place.dart';
import '../play/game_menu.dart';
import '../play/game_strip.dart';
import '../play/gene_texts.dart';
import '../play/log_tab.dart';
import '../play/map_chrome.dart';
import '../play/news.dart';
import '../play/region_panel.dart';
import '../play/species_panel.dart';
import '../play/world_panel.dart';
import '../routes.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/map_first.dart';
import '../widgets/notebook_marks.dart';
import '../widgets/reading_order.dart';
import '../widgets/side_panel.dart';

final class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.mapKey});

  /// The map of the placement that began this era: it stays the same one, so
  /// the world doesn't jump (08 §6.3).
  final GlobalKey? mapKey;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

final class _GameScreenState extends State<GameScreen> {
  final NewsQueue _news = NewsQueue();
  StreamSubscription<SimEvent>? _events;
  StreamSubscription<List<AchievementDef>>? _earned;
  LogMark _logMark = LogMark.none;
  bool _ending = false;

  // The panel beside the map: the selected region's, or one of these.
  _Panel? _panel;
  WorldTab _worldTab = WorldTab.stage;

  // The stage moment, and one that waits behind a card.
  (String, String, Stage)? _stageMoment;
  Timer? _stageTimer;

  // EP that arrived in one go, for a moment beside the EP.
  double? _epGain;
  Timer? _epTimer;

  // Cards (05 §5.10): one at a time, offers last.
  final List<_Card> _cards = [];
  bool _showingCards = false;

  /// A card just closed: a second tap on it is not for what was under it.
  Timer? _justClosed;

  /// Genes or the menu, with what opens over it, hides the game.
  bool _behind = false;

  /// A card docked at the right: it covers that part of the map.
  bool _docked = false;

  GameController get _c => context.readServices.controller;
  late final MapController _map;
  late final ValueNotifier<int> _failedAutosaves;

  // Tutorial (08 §6.13).
  final _stageKey = GlobalKey();
  late final TutorialGuide _tutorial;

  /// While an opening beat holds the game: whether time runs when it lets go.
  bool? _runsAfterBeat;

  /// The tick the screen opened at: until time runs from it, the game waits
  /// for the player to begin.
  late final int? _openedAt;

  /// The land lit for the beat on screen.
  RegionId? _litByBeat;

  @override
  void initState() {
    super.initState();
    final s = context.readServices;
    _map = s.map
      ..selected.value = null
      ..selected.addListener(_onSelected)
      ..taps.addListener(_onMapTap)
      ..pickup.addListener(_onPickupTap)
      ..playerMoves.addListener(_onMapMoved);
    _tutorial = TutorialGuide(s.settings, s.content);
    _openedAt = s.controller.snapshot.value?.tick;
    _failedAutosaves = s.runs.failedAutosaves..addListener(_onSaveFailed);
    _events = s.controller.events.listen(_onEvent);
    _earned = s.achievements.earned.listen(_onEarned);
    _logMark = LogMark.of(visibleLog(s.controller.snapshot.value?.log ?? const [], s.content));
    // Beat 1 on a first run: the population just placed (the game waits,
    // paused, from placement).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final snap = _c.snapshot.value;
      if (!mounted || snap == null || snap.status != RunStatus.running) return;
      _queuePending(snap);
      final home = snap.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player)).firstOrNull;
      _queueBeat(TutorialBeat.species, region: home?.id);
      _queueBeat(TutorialBeat.map);
      _queueBeat(TutorialBeat.genes);
      // The beat of its stage, if the app closed before the player was done
      // with it.
      if (TutorialBeat.of(snap.stage) case final beat?) _queueBeat(beat);
    });
  }

  /// Continue: the decisions the saved run still waits for show again: the
  /// warnings for the next epoch, and the free mutation on offer.
  void _queuePending(Snapshot s) {
    for (final e in s.events.where((e) => e.phase == EventPhase.warned && e.target.region == null)) {
      _queueCard(_Card.warning(e.event, e.target, comes: e.startEpoch));
    }
    for (final e in s.log.map((l) => l.event).whereType<RivalWarned>().where((e) => e.arrivesAtEpoch > s.epoch)) {
      _queueCard(_Card.rival(e.rival, comes: e.arrivesAtEpoch));
    }
    if (s.offer != null) _queueCard(const _Card.offer());
  }

  void _hear(SoundCue cue) => context.readServices.sound.ui(cue);

  /// News of a land opens its panel, which sounds; open already, it only taps.
  void _tapLand(RegionId region) {
    if (_map.selected.value == region) _hear(SoundCue.tap);
    _map.tap(region);
  }

  /// A land selected: its panel takes the place of any other. None, with no
  /// other panel in its place: the player closed it.
  void _onSelected() {
    if (!mounted) return;
    if (_map.selected.value != null) {
      _hear(SoundCue.select);
    } else if (_panel == null) {
      _hear(SoundCue.close);
    }
    setState(() {
      if (_map.selected.value != null) _setPanel(null);
    });
    if (_map.selected.value != null) _tutorial.end(TutorialBeat.map);
    _followTutorial();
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
    _followTutorial();
  }

  bool get _logOpen => _panel == _Panel.world && _worldTab == WorldTab.log;

  void _markLogRead() => _logMark = LogMark.of(visibleLog(_c.snapshot.value?.log ?? const [], context.readServices.content));

  void _openWorld(WorldTab tab) {
    // What the beat of the new stage asks for: it has nothing more to say.
    if (TutorialBeat.of(_c.snapshot.value!.stage) case final beat? when tab != WorldTab.log) _endBeat(beat);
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
    if (_panel != null) _hear(SoundCue.close);
    setState(() => _setPanel(null));
    _map.selected.value = null;
  }

  /// Where life was placed (the log's first line).
  RegionId? get _homeRegion =>
      _c.snapshot.value?.log.map((l) => l.event).whereType<LifePlaced>().firstOrNull?.region;

  void _queueBeat(TutorialBeat beat, {RegionId? region}) {
    if (!mounted) return;
    _tutorial.add(beat, region: region);
    _followTutorial();
  }

  void _endBeat(TutorialBeat beat) {
    if (_tutorial.seen(beat)) return;
    _tutorial.end(beat);
    _followTutorial();
  }

  /// Whether the beat is on screen: cards, the stage moment and the end of the
  /// era hide it, and an open panel one that speaks of the map.
  bool get _beatShown => _tutorial.beat != null && !_ending && !_showingCards && _stageMoment == null && !_beatCovered;

  bool get _beatCovered => _panelOpen && (_tutorial.beat?.onMap ?? false);

  /// One thing at a time: news waits behind cards, the stage moment, coach
  /// marks, Genes and the menu.
  void _holdNews() => _news.held = _showingCards || _stageMoment != null || _beatShown || _behind;

  /// While [open] hides the game, the news and the stage moment wait: nothing
  /// is lost by it.
  Future<void> _whileBehind(Future<void> Function() open) async {
    _behind = true;
    _holdNews();
    _stageTimer?.cancel(); // a stage moment starts over after it
    await open();
    if (!mounted) return;
    _behind = false;
    _holdNews();
    if (_stageMoment != null && !_showingCards) _timeStageMoment();
  }

  /// After anything that ends, shows or hides a beat. An opening beat holds
  /// the game paused, and a game the player had paused stays so after it; the
  /// rest show while it runs. None starts while a card or a stage moment is up,
  /// and one that was up hides until they are gone.
  /// While it is on screen, and only then, the land it is about is in view and
  /// lit, but not outlined: nothing threatens it.
  void _followTutorial() {
    final snap = _c.snapshot.value;
    if (snap != null && !_showingCards && _stageMoment == null && !_ending) _tutorial.advance(snap, mapCovered: _panelOpen);
    if (_tutorial.holdsGame) {
      _runsAfterBeat ??= !_c.clock.value.paused || snap?.tick == _openedAt;
      _c.pause();
    } else if (_runsAfterBeat case final runs? when snap != null) {
      _runsAfterBeat = null;
      if (runs && _c.clock.value.paused) {
        _tutorial.timeRuns(snap);
        _c.play();
      }
    }
    setState(() {});
    final region = _beatShown ? _tutorial.region : null;
    if (region != _litByBeat) {
      if (region != null && !_livesIn(region)) {
        _tutorial.drop(); // lost while it waited
        return _followTutorial();
      }
      if (_litByBeat != null) _pointAway();
      _litByBeat = region;
      if (region != null) _pointAt({region}, outlined: false);
    }
    _holdNews();
  }

  bool _livesIn(RegionId region) =>
      _c.snapshot.value?.regions.any((r) => r.id == region && r.populations.any((p) => p.species == SpeciesId.player)) ?? false;

  /// Lights [regions], and brings them into the free part of the map until
  /// [_pointAway].
  void _pointAt(Set<RegionId> regions, {required bool outlined, bool framed = true}) {
    _map.highlight.value = MapHighlight(MapHighlightKind.regions, regions, outlined);
    if (framed) _map.moveCamera(FrameRegions(regions, minZoom: _pointingMinZoom, restore: true));
  }

  void _pointAway() {
    _map
      ..highlight.value = MapHighlight.none
      ..moveCamera(const ReleaseFrame());
  }

  /// Play or a speed in the strip: time runs at that speed, whatever beat held
  /// it, and a panel over that beat closes.
  void _play([int? speed]) {
    final covered = _tutorial.holdsGame && _beatCovered;
    _c.play(speed);
    _tutorial.timeRuns(_c.snapshot.value!);
    _followTutorial();
    if (covered) _closePanel();
  }

  /// A player who drags or zooms the map doesn't need to be told how.
  void _onMapMoved() {
    if (mounted) _endBeat(TutorialBeat.map);
  }

  /// The good picks the player can develop now: what the Genes button calls
  /// for.
  Set<GeneId> _readyPicks(Snapshot s) => {
        for (final p in bestPicks(s, context.readServices.content, decline: _c.decline.current))
          if (p.gene.affordable) p.gene.id,
      };

  /// Genes hides the whole map, so the game waits (LX-01) and then goes on
  /// as it was. It opens on [gene], or on the list of good picks.
  Future<void> _openGenes([GeneId? gene]) async {
    final snap = _c.snapshot.value;
    if (snap == null || _behind || _ending) return;
    // Its beat leads here: the game it held goes on after Genes.
    _endBeat(TutorialBeat.genes);
    final wasRunning = !_c.clock.value.paused;
    _c.pause();
    await _whileBehind(() => Routes.genes(context, gene: gene));
    if (!mounted) return;
    _hear(SoundCue.close);
    setState(() => context.readServices.runs.genesSeen = _readyPicks(_c.snapshot.value!));
    if (wasRunning && _c.clock.value.paused) _c.play();
  }

  String _beatText(TutorialBeat beat) {
    final l10n = context.l10n;
    return switch (beat) {
      TutorialBeat.species => l10n.tutorial1,
      TutorialBeat.map => l10n.tutorialMap,
      TutorialBeat.genes => l10n.tutorial2,
      TutorialBeat.migration => _tutorial.bonusWaits(_c.snapshot.value!) ? l10n.tutorial3 : l10n.tutorialMigrationDone,
      TutorialBeat.complexLife => l10n.tutorial4,
      TutorialBeat.climate => throw StateError('its card shows it'),
      TutorialBeat.society => l10n.tutorial6,
    };
  }

  Widget _coachMark(GameFrame frame) {
    final beat = _tutorial.beat!;
    return CoachMarkLayer(
      place: _coachMarkPlace(frame, beat),
      child: CoachMark(
        key: ValueKey(beat),
        text: _beatText(beat),
        onNext: beat == TutorialBeat.genes ? _openGenes : () => _endBeat(beat),
        nextSound: beat == TutorialBeat.genes ? SoundCue.open : SoundCue.tap,
        onSkip: () {
          _tutorial.skipAll();
          _followTutorial();
        },
      ),
    );
  }

  /// Beside what the beat speaks of, off the corner buttons and an open panel.
  /// Its text scrolls when there isn't the height.
  CoachMarkPlace _coachMarkPlace(GameFrame frame, TutorialBeat beat) {
    const gap = AppSpace.s, near = AppSpace.xs;
    final size = frame.size;
    final covered = _panelOpen ? frame.panelTotal : 0.0;
    final left = frame.side, right = size.width - covered - (_panelOpen ? gap : frame.side);
    final top = frame.stripBottom + near;
    final corner = CornerButton.widthOf(context);
    final genes = Rect.fromLTWH(left, size.height - frame.cornerBottom - AppSize.cornerButtonHeight, corner, AppSize.cornerButtonHeight);
    final mapView = Rect.fromLTWH(
      right - AppSize.touchTarget,
      (_panelOpen ? size.height - frame.cornerBottom : genes.top - gap) - AppSize.touchTarget,
      AppSize.touchTarget,
      AppSize.touchTarget,
    );
    // It widens with the text, so its two buttons still share a row.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final width = math.min(AppSize.coachMarkWidth * math.min(scale, 1.5), right - left);

    /// As far down as the buttons in the corners let it go.
    Rect column(double from, double to) => Rect.fromLTRB(
          from,
          top,
          to,
          [
            size.height - frame.cornerBottom,
            if (from < genes.right + gap) genes.top - gap,
            if (to > mapView.left - gap) mapView.top - gap,
            if (!_panelOpen && to > right - corner - gap) genes.top - gap,
          ].reduce(math.min),
        );

    final lives = {
      for (final r in _c.snapshot.value!.regions)
        if (r.populations.isNotEmpty) r.id: ?_map.standsOn?.call(r.id)?.life,
    };

    switch (beat) {
      case TutorialBeat.map:
        // Down to the World button, which is under it.
        CoachMarkPlace wide(double width) => CoachMarkPlace(
              Rect.fromLTRB(math.max(left, mapView.left - near - CoachMarkPointer.depth - width), top, mapView.left - near, genes.top - gap),
              pointer: AxisDirection.right,
              target: mapView.center,
            );
        // Narrower, when that takes it off a population.
        return [wide(width), wide(AppSize.coachMarkMinWidth)]
                .where((p) => !lives.values.any(p.card(CoachMark.heightsAt(context, _beatText(beat), p.room.width).whole).overlaps))
                .firstOrNull ??
            wide(width);
      case TutorialBeat.genes:
        final area = Rect.fromLTRB(left, top, left + width, genes.top - near);
        return CoachMarkPlace(area, pointer: AxisDirection.down, target: genes.center);
      case TutorialBeat.complexLife || TutorialBeat.society:
        final chip = _stageKey.currentContext?.findRenderObject() as RenderBox?;
        return CoachMarkPlace(
          column(left, left + width),
          pointer: AxisDirection.up,
          target: chip == null || !chip.hasSize ? Offset(left, 0) : chip.localToGlobal(chip.size.center(Offset.zero)),
        );
      case TutorialBeat.species || TutorialBeat.migration || TutorialBeat.climate:
        break;
    }

    // Low on the map it is narrower, to stand between the corner buttons, and
    // so it is with large text, rather than over the life it speaks of.
    final region = _tutorial.region;
    final land = _map.layout.value?.$2[region], stands = region == null ? null : _map.standsOn?.call(region);
    if (land != null && stands != null) {
      final place = coachMarkByLand(
        land: land,
        name: stands.name,
        life: stands.life,
        others: [
          for (final MapEntry(:key, :value) in lives.entries)
            if (key != region) value,
          // It says to tap the bonus, which comes a moment after it.
          if (beat == TutorialBeat.migration) stands.bonus,
        ],
        ranges: [(left, right), (genes.right + gap, right - corner - gap)],
        column: column,
        widths: {width, width * AppSize.coachMarkMinWidth / AppSize.coachMarkWidth, math.min(width, AppSize.coachMarkWidth)},
        mayScroll: context.largeText,
        heights: (width) => CoachMark.heightsAt(context, _beatText(beat), width),
      );
      if (place != null) return place;
    }
    // No room beside it: the other half of the map, clear of the buttons at
    // the right, which stand one over the other.
    final farSide = land == null || land.center.dx < (left + right) / 2;
    final from = farSide ? math.max(left, right - corner - gap - width) : left;
    return CoachMarkPlace(column(from, from + width));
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
    _map
      ..selected.removeListener(_onSelected)
      ..taps.removeListener(_onMapTap)
      ..pickup.removeListener(_onPickupTap)
      ..playerMoves.removeListener(_onMapMoved);
    _failedAutosaves.removeListener(_onSaveFailed);
    _events?.cancel();
    _earned?.cancel();
    _stageTimer?.cancel();
    _epTimer?.cancel();
    _justClosed?.cancel();
    if (_litByBeat != null) _map.highlight.value = MapHighlight.none;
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
      rank: NewsRank.quiet,
    ));
  }

  void _onEvent(SimEvent e) {
    if (!mounted) return;
    final names = Names(context);
    final l10n = context.l10n;
    String inRegion(EventTargetRef t) => names.place(t) == null ? '' : ' ${l10n.bannerInRegion(names.place(t)!)}';
    // What begins or ends is news of its epoch: later, it isn't true or it
    // is old.
    final now = _c.snapshot.value?.epoch;
    bool thisEpoch() => _c.snapshot.value?.epoch == now;
    NewsItem? news;
    switch (e) {
      case EpochStarted():
        // An opening beat left for later, after the cards and the stage moment
        // that this same step may bring.
        scheduleMicrotask(() {
          if (mounted) _followTutorial();
        });
        _news.refresh();
        if (_c.decline.current case Decline(news: true, :final cause)) {
          news = NewsItem(
            kind: 'decline',
            icon: GameIcon.warning,
            warning: true,
            rank: NewsRank.urgent,
            // Its tap leads to the help, which goes when the fall ends.
            stands: () => _c.decline.current != null,
            text: cause == null ? l10n.newsDecline : l10n.newsDeclineCause(names.causeBehind(cause)),
            onTap: () {
              _hear(SoundCue.open);
              _openSpecies();
            },
          );
        }
      case EventWarned(:final event, :final target, :final startsAtEpoch) when target.region == null:
        _queueCard(_Card.warning(event, target, comes: startsAtEpoch));
      case RivalWarned(:final rival, :final arrivesAtEpoch):
        _queueCard(_Card.rival(rival, comes: arrivesAtEpoch));
      case OfferMade():
        _queueCard(const _Card.offer());
      case OfferResolved(:final result) when result == OfferResult.expired || result == OfferResult.withdrawn:
        news = NewsItem(
          kind: 'offer',
          icon: GameIcon.spiral,
          text: result == OfferResult.expired ? l10n.offerExpired : l10n.offerWithdrawn,
          stands: thisEpoch,
        );
      case CivilizationReached():
        _queueCard(const _Card.civilization());
      case EventWarned(:final event, :final target, :final startsAtEpoch) when target.region != null:
        news = NewsItem(
          kind: 'warned:${event.value}',
          icon: iconForId(event.value),
          warning: true,
          text: l10n.bannerEventWarned(names.event(event), names.region(target.region!)),
          stands: () => (_c.snapshot.value?.epoch ?? startsAtEpoch) < startsAtEpoch,
          onTap: () => _tapLand(target.region!),
        );
      case EventStarted(:final event, :final target):
        news = NewsItem(
          kind: 'started:${event.value}',
          icon: iconForId(event.value),
          text: names.eventStarted(event, inRegion(target)),
          stands: thisEpoch,
        );
      case EventEnded(:final event, :final target) when !context.readServices.content.eventById[event]!.instant:
        news = NewsItem(
          kind: 'ended:${event.value}',
          icon: iconForId(event.value),
          text: names.eventEnded(event, inRegion(target)),
          stands: thisEpoch,
        );
      case RivalArrived(:final rival, :final region):
        news = NewsItem(kind: 'arrived', text: l10n.bannerRivalArrived(names.rival(rival), names.region(region)));
      case RivalEvolved(:final rival, :final trait):
        news = NewsItem(kind: 'evolved:${rival.value}', icon: iconForId(trait.value), text: l10n.bannerRivalEvolved(names.rival(rival), names.trait(trait)));
      case SpeciesExtinct(:final species) when species != SpeciesId.player:
        news = NewsItem(kind: 'extinct', text: l10n.bannerRivalExtinct(names.rival(RivalId(species.value))));
      // The placed population settling in the land the player chose isn't one.
      case RegionSettled(:final region, :final species, firstTimeForPlayer: true) when species == SpeciesId.player && region != _homeRegion:
        news = NewsItem(kind: 'settled', text: l10n.bannerSettled(names.region(region)), stands: () => _livesIn(region));
        _queueBeat(TutorialBeat.migration, region: region);
      case RegionLost(:final region, :final species, :final causes) when species == SpeciesId.player:
        final losses = [for (final c in causes) if (c.amount < 0) c]..sort((a, b) => a.amount.compareTo(b.amount));
        news = NewsItem(
          kind: 'lost:${region.value}',
          warning: true,
          rank: NewsRank.loss,
          stands: () => !_livesIn(region),
          text: losses.isEmpty ? l10n.regionLost(names.region(region)) : l10n.bannerLost(names.region(region), names.causeInSentence(losses.first)),
          onTap: () => _tapLand(region),
        );
      case GeneDeveloped(:final species, :final target) when species == SpeciesId.player:
        news = NewsItem(kind: 'ready', icon: GameIcon.check, text: l10n.bannerGeneReady(names.gene(GeneId(target))));
      case GeneDropped(:final gene):
        news = NewsItem(kind: 'dropped', text: l10n.bannerGeneDropped(names.gene(gene)));
      case CommandRejected(:final reason, :final ref):
        final text = GeneTexts(context).rejection(reason, ref);
        if (text != null) news = NewsItem(kind: 'rejected', warning: true, text: l10n.bannerRejected(text));
      case StageReached(:final stage) when stage == Stage.complexLife || stage == Stage.society:
        _showStageMoment(stage);
      case EpBonus(:final amount) || PickupCollected(value: final amount):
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
    _justClosed?.cancel();
    setState(() {
      _justClosed = null;
      _showingCards = true;
    });
    _followTutorial();
    _stageTimer?.cancel(); // a stage moment starts over after the cards
    final c = _c;
    final pauseFor = context.readServices.settings.value.pauseForDecisions;
    var paused = false;
    while (_cards.isNotEmpty && mounted && !_ending) {
      final card = _cards.removeAt(0);
      final now = c.snapshot.value;
      if (now == null || !card.stands(now)) continue; // it waited too long
      if ((pauseFor || card.kind == _CardKind.civilization) && !c.clock.value.paused) {
        c.pause();
        paused = true;
      }
      await _showCard(card);
    }
    if (!mounted) return;
    setState(() {
      _showingCards = false;
      _justClosed = Timer(AppMotion.cardHold, () => setState(() => _justClosed = null));
    });
    if (paused && c.snapshot.value?.status == RunStatus.running) c.play();
    _followTutorial();
    if (_stageMoment != null) _timeStageMoment();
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
        final now = _c.snapshot.value!;
        final gene = geneForEvent(card.event!, now);
        // Its beat promises a gene in time: only when there is one.
        final cause = climateCause(def);
        final tip = !_tutorial.seen(TutorialBeat.climate) && cause != null && gene != null && readyForEvent(gene, now)!.before;
        if (tip) _tutorial.end(TutorialBeat.climate);
        final choice = await s.sound.card(
          SoundCue.warning,
          () => _pointingAt(
            regions,
            () => showWarningCard(
              context,
              def,
              stands: card.stands,
              places: [for (final r in regions) names.region(r)],
              tip: tip ? context.l10n.tutorial5(names.causeBehind(cause)) : null,
              genes: gene != null,
            ),
          ),
        );
        if (choice == WarningChoice.genes && mounted) await _openGenes(gene!.id);
      case _CardKind.rival:
        final rival = s.content.rivalById[card.rival!]!;
        final strength = nextGeneOf(Traits.strength, _c.snapshot.value!, s.content);
        final gene = rival.predator && strength != null && withinReach(strength) ? strength : null;
        final choice = await s.sound.card(
          SoundCue.rival,
          () => _pointingAt(const {}, () => showRivalCard(context, rival, stands: card.stands, genes: gene != null)),
        );
        if (choice == WarningChoice.genes && mounted) await _openGenes(gene!.id);
      case _CardKind.offer:
        final offer = s.controller.snapshot.value!.offer!;
        final regions = {if (offer.acceptable) ...?offer.preview?.helpedRegions};
        await s.sound.card(
          SoundCue.offer,
          () => _pointingAt(regions, () => showOfferCard(context, places: [for (final r in regions) names.region(r)]), outlined: false),
        );
      case _CardKind.civilization:
        final regions = {
          for (final r in s.controller.snapshot.value!.regions)
            if (r.populations.any((p) => p.species == SpeciesId.player)) r.id,
        };
        final choice = await s.sound.card(
          SoundCue.civilization,
          () => _pointingAt(
            regions,
            () => showCivilizationCard(context, places: [for (final r in regions) names.region(r)]),
            docked: false,
            outlined: false,
          ),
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
      _pointAt(regions, outlined: outlined, framed: docked);
    }
    final choice = await show();
    if (!mounted) return choice;
    if (regions.isNotEmpty) {
      _pointAway();
    }
    if (docked) {
      setState(() => _docked = false);
      _map.cover.value = _cover();
    }
    return choice;
  }

  /// How far the camera may zoom out for the lands a card or a coach mark
  /// points at (08 §6.8).
  static const _pointingMinZoom = 0.8;

  void _showStageMoment(Stage stage) {
    final l10n = context.l10n;
    setState(() => _stageMoment = stage == Stage.complexLife
        ? (l10n.stageComplexTitle, l10n.stageComplexUnlocks, stage)
        : (l10n.stageSocietyTitle, l10n.stageSocietyUnlocks, stage));
    _followTutorial();
    if (!_showingCards && !_behind) _timeStageMoment();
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
    if (TutorialBeat.of(moment.$3) case final beat?) _tutorial.add(beat);
    _followTutorial();
  }

  /// Extinct: the map fades and the summary opens after 2 s; otherwise a short
  /// moment, then the summary (05 §5.4).
  void _endRun(RunOutcome outcome) {
    if (_ending) return;
    setState(() => _ending = true);
    _followTutorial();
    final wait = outcome == RunOutcome.endedByPlayer ? Duration.zero : AppMotion.runEndPause;
    Timer(wait, () {
      if (!mounted) return;
      // Close whatever is open over the game (a sheet, a card), so the
      // summary replaces the game itself and back can't return to it.
      final game = ModalRoute.of(context);
      Navigator.of(context).popUntil((route) => route == game);
      _map.showEnded();
      Routes.summary(context);
    });
  }

  /// The menu pauses; however it closes, the game goes back to how it was,
  /// and only Resume plays a game the player had paused (LX-02), after the
  /// beat of the tutorial that holds it, if any.
  Future<void> _openMenu() async {
    final snap = _c.snapshot.value;
    if (snap == null || _behind || _ending) return;
    await _whileBehind(() => _inMenu(snap));
  }

  Future<void> _inMenu(Snapshot snap) async {
    final c = _c;
    final wasRunning = !c.clock.value.paused;
    c.pause();
    _hear(SoundCue.open);
    final choice = await showGameMenu(context, snap);
    if (!mounted) return;
    if (choice == null || choice == MenuChoice.resume) _hear(SoundCue.close);
    switch (choice) {
      case MenuChoice.endRun:
        if (await confirmEndRun(context)) {
          c.submit(const EndRun());
          return;
        }
      case MenuChoice.saveQuit:
        if (await _saveAndQuit()) return;
      case MenuChoice.resume:
        if (!_tutorial.holdsGame) {
          c.play();
        } else {
          // Not before that beat is done. It comes back from under the panel,
          // or nothing on screen would say why time doesn't run yet.
          _runsAfterBeat = true;
          if (_beatCovered) _closePanel();
        }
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
  /// the whole map again, a land brings its own panel. Dragging the map or
  /// taking a bonus leaves the panel.
  void _onMapTap() {
    if (!mounted || _panel == null) return;
    _hear(SoundCue.close);
    setState(() => _setPanel(null));
  }

  /// A bonus tapped on the map, paused or not.
  void _onPickupTap() {
    final id = _map.pickup.value?.$1;
    // It may be gone since the map drew it: nothing to refuse aloud.
    if (!mounted || !(_c.snapshot.value?.pickups.any((p) => p.id == id) ?? false)) return;
    _c.submit(CollectPickup(id!));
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
          onTrait: (t) => _openGenes(nextGeneOf(t, snap, context.readServices.content)?.id),
          onRegion: _map.tap,
          onClose: _closePanel,
        ),
      _Panel.species => SpeciesPanel(
          key: const ValueKey(_Panel.species),
          snapshot: snap,
          decline: _c.decline.current,
          onGene: _openGenes,
          onClose: _closePanel,
        ),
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

  int _logUnseen(Snapshot snap) => _logOpen ? 0 : _logMark.unseen(visibleLog(snap.log, context.readServices.content));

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
    final newsRight = right + (panel == null ? corner : AppSize.touchTarget) + AppSpace.s;
    // Beside a panel on a phone, the space between the buttons is too narrow
    // for a long word: the news goes over them.
    final newsAbove = panel != null &&
        MediaQuery.sizeOf(context).width - frame.side - corner - AppSpace.s - newsRight < AppSize.newsMinWidth;
    final unseen = _logUnseen(snap);
    final world = snap.events.where((e) => e.phase == EventPhase.active && e.target.isWorld).firstOrNull;
    final extinct = _ending && snap.outcome?.outcome == RunOutcome.extinct;
    final moment = _showingCards ? null : _stageMoment;
    final paused = clock.paused && snap.status == RunStatus.running && moment == null && !_beatShown;

    // The reader's order (08 §7.3), whatever is painted over what.
    Widget ordered(double order, Widget child) => ReadingOrder(order, child: child);

    // Keys, so that one coming or going leaves the others as they are.
    return Stack(
      children: [
        Positioned.fill(
          key: const ValueKey('map'),
          child: ordered(
            3,
            map == null ? const SizedBox.expand() : KeyedSubtree(key: widget.mapKey, child: map(context)),
          ),
        ),
        // Extinct: the lands lose their color before the summary.
        Positioned.fill(
          key: const ValueKey('shade'),
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: context.reduceMotion ? Duration.zero : AppMotion.runEndPause,
              color: AppColors.canvas.withValues(alpha: extinct ? 0.7 : 0),
            ),
          ),
        ),
        if (!_showingCards) ...[
          if (!_beatShown && world != null)
            Positioned(
              key: const ValueKey('condition'),
              top: frame.stripBottom,
              left: frame.side,
              right: covered,
              child: Align(
                alignment: Alignment.topLeft,
                child: ordered(2, WorldConditionChip(event: world.event, onTap: () => _openWorld(WorldTab.log))),
              ),
            ),
          Positioned(
            key: const ValueKey('genes'),
            left: frame.side,
            bottom: frame.cornerBottom,
            child: ordered(
              5,
              GenesButton(
                snapshot: snap,
                newPicks: _readyPicks(snap).difference(context.services.runs.genesSeen).length,
                onTap: _openGenes,
              ),
            ),
          ),
          if (panel == null)
            Positioned(
              key: const ValueKey('world'),
              right: frame.side,
              bottom: frame.cornerBottom,
              child: ordered(
                6,
                MapFirst(
                  child: CornerButton(
                    icon: GameIcon.world,
                    label: context.l10n.dockWorld,
                    // A dot: only Genes asks to act, so only it has a number.
                    badge: unseen == 0 ? null : '',
                    semantics: context.l10n.a11yWorldBadge(unseen),
                    onTap: () => _openWorld(unseen > 0 ? WorldTab.log : _worldTab),
                  ),
                ),
              ),
            ),
          Positioned(
            key: const ValueKey('map view'),
            right: right,
            bottom: frame.cornerBottom + (panel == null ? AppSize.cornerButtonHeight + AppSpace.s : 0),
            child: ordered(
              7,
              MapFirst(
                child: ValueListenableBuilder<double>(
                  valueListenable: _map.zoom,
                  builder: (context, zoom, _) => MapViewButton(
                    zoomedIn: zoom > 1,
                    onTap: () {
                      _map.moveCamera(zoom > 1 ? const ShowWholeWorld() : const ZoomIn());
                      _onMapMoved();
                    },
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            key: const ValueKey('news'),
            left: newsAbove ? frame.side : frame.side + corner + AppSpace.s,
            right: newsAbove ? right : newsRight,
            bottom: newsAbove ? frame.cornerBottom + AppSize.cornerButtonHeight + AppSpace.xs : frame.bottom + 6,
            child: Center(heightFactor: 1, child: ordered(8, NewsArea(queue: _news, idle: paused ? const PausedChip() : null))),
          ),
        ],
        Positioned(
          key: const ValueKey('panel'),
          top: frame.stripBottom,
          bottom: 0,
          right: 0,
          child: ordered(4, MapFirst(child: SidePanelSlot(panel: panel))),
        ),
        if (moment != null)
          Positioned(
            key: const ValueKey('stage moment'),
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
                      child: MapFirst(
                        bonuses: true,
                        child: StageMoment(
                          title: moment.$1,
                          line: moment.$2,
                          // World first: no beat about the map takes its turn
                          // under it.
                          onTap: () {
                            _openWorld(WorldTab.stage);
                            _endStageMoment();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // It follows the land it points at when the map moves.
        if (_beatShown)
          Positioned.fill(
            key: const ValueKey('coach mark'),
            child: ListenableBuilder(listenable: _map.layout, builder: (context, _) => _coachMark(frame)),
          ),
        // Over all that a card covers; the strip stays free.
        if (_justClosed != null)
          const Positioned.fill(key: ValueKey('just closed'), child: Listener(behavior: HitTestBehavior.opaque)),
        Positioned(
          key: const ValueKey('strip'),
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
                  onPlay: _play,
                  onSpeed: _play,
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
  const _Card.warning(EventId this.event, EventTargetRef this.target, {required int this.comes})
      : kind = _CardKind.warning,
        rival = null;
  const _Card.rival(RivalId this.rival, {required int this.comes})
      : kind = _CardKind.rival,
        event = null,
        target = null;
  const _Card.offer()
      : kind = _CardKind.offer,
        event = null,
        target = null,
        rival = null,
        comes = null;
  const _Card.civilization()
      : kind = _CardKind.civilization,
        event = null,
        target = null,
        rival = null,
        comes = null;

  final _CardKind kind;
  final EventId? event;
  final EventTargetRef? target;
  final RivalId? rival;

  /// The epoch that what it warns of starts at.
  final int? comes;

  /// Whether it still has something to say: a warning until what it warns of
  /// starts, an offer until it ends.
  bool stands(Snapshot s) => switch (kind) {
        _CardKind.warning || _CardKind.rival => s.epoch < comes!,
        _CardKind.offer => s.offer != null,
        _CardKind.civilization => true,
      };
}
