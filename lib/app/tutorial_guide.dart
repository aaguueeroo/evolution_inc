// Which beat of the tutorial an era shows, and when (08 §6.13): one at a time,
// each only while it has something new to say. The game screen tells it what
// the player does and draws its beat; it never touches the clock.

import '../sim/sim.dart';
import 'gene_advice.dart';
import 'settings.dart';
import 'tutorial.dart';

final class TutorialGuide {
  TutorialGuide(this._settings, this._content);

  final SettingsController _settings;
  final ContentCatalog _content;

  /// The beats to come, in order, and the land some of them speak of.
  final List<TutorialBeat> _waiting = [];
  final Map<TutorialBeat, RegionId> _regions = {};

  /// The epoch from which an opening beat may stop the game again.
  int _openingFrom = 0;

  /// The beat in turn, on screen or hidden for a while by something else.
  TutorialBeat? get beat => _beat;
  TutorialBeat? _beat;

  /// The land it is about.
  RegionId? get region => _regions[_beat];

  /// An opening beat: the game waits for it.
  bool get holdsGame => _beat?.opening ?? false;

  bool seen(TutorialBeat beat) => beat.seenIn(_settings.value.tutorialSeen);

  /// The moment of [beat] came: it shows when its turn does ([advance]).
  void add(TutorialBeat beat, {RegionId? region}) {
    if (seen(beat) || _beat == beat || _waiting.contains(beat)) return;
    _waiting.add(beat);
    if (region != null) _regions[beat] = region;
  }

  /// The player is done with [beat], even before it shows: for good.
  void end(TutorialBeat beat) {
    if (seen(beat)) return;
    _settings.update((s) => s.copyWith(tutorialSeen: {...s.tutorialSeen, beat.id}));
    _forget(beat);
  }

  void skipAll() {
    _settings.update((s) => s.copyWith(tutorialSeen: TutorialBeat.all));
    _waiting.clear();
    _regions.clear();
    _beat = null;
  }

  /// The land of the beat in turn was lost: not seen, it may come again with
  /// another.
  void drop() {
    if (_beat case final beat?) _forget(beat);
  }

  void _forget(TutorialBeat beat) {
    _waiting.remove(beat);
    _regions.remove(beat);
    if (_beat == beat) _beat = null;
  }

  /// Time runs from [s]: no beat holds it, and the opening ones left wait for
  /// the next epoch.
  void timeRuns(Snapshot s) {
    if (holdsGame) end(_beat!);
    _openingFrom = s.epoch + 1;
  }

  /// Gives the turn to the next beat that is still useful, if none has it.
  /// While a panel covers the map ([mapCovered]), an opening beat about it
  /// waits: the game would stop with nothing to say why.
  void advance(Snapshot s, {required bool mapCovered}) {
    if (_boughtGene(s)) end(TutorialBeat.genes);
    for (final beat in TutorialBeat.values) {
      if (beat.stage case final stage? when s.stage.index > stage.index) end(beat);
    }
    if (_beat != null) return;
    final opening = _waiting.where((b) => b.opening).firstOrNull;
    if (opening != null && s.epoch >= _openingFrom && !(opening.onMap && mapCovered)) {
      if (opening != TutorialBeat.genes || _goodPickNow(s)) return _take(opening);
      _openingFrom = s.epoch + 1;
    }
    final other = _waiting.where((b) => !b.opening).firstOrNull;
    if (other != null) _take(other);
  }

  /// The Genes beat sends the player to develop one: not while the screen it
  /// opens says that nothing helps, or that it is worth saving.
  bool _goodPickNow(Snapshot s) {
    final picks = bestPicks(s, _content);
    return s.genes.any((g) => g.affordable && picks.contains(g.id));
  }

  void _take(TutorialBeat beat) {
    _waiting.remove(beat);
    _beat = beat;
  }

  /// Not a free mutation: it says nothing of what EP are for.
  static bool _boughtGene(Snapshot s) => s.species
      .any((sp) => sp.id == SpeciesId.player && sp.developing.any((d) => !d.drop && d.source == ProgressSource.bought));

  /// Whether the land of the beat still has the bonus of being new.
  bool bonusWaits(Snapshot s) => s.pickups.any((p) => p.kind == PickupKind.newRegion && p.region == region);
}
