// The tutorial's beats (08 §6.13, 07 §17.14), in the order they come. Each
// shows once; the settings keep which ones were seen.

enum TutorialBeat {
  species(1, opening: true, onMap: true),
  map(7, opening: true, onMap: true),
  genes(8, opening: true),
  migration(3, onMap: true),
  complexLife(4),
  climate(5),
  society(6);

  const TutorialBeat(this.id, {this.opening = false, this.onMap = false});

  /// How it is saved: never change one, nor give it to another beat.
  final int id;

  /// It greets a first era: the game waits while it shows.
  final bool opening;

  /// It speaks of the map: it waits while a side panel is open over it.
  final bool onMap;

  /// The Genes beat when it always came last of the opening ones: whoever has
  /// it is past them all, the map's too, which came to the tutorial later.
  static const _openingDone = 2;

  /// Whether a player with [seen] is done with it.
  bool seenIn(Set<int> seen) => seen.contains(id) || (opening && seen.contains(_openingDone));

  static final Set<int> all = {for (final b in values) b.id};
}
