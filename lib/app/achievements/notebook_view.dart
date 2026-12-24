// What the widgets read of the notebook (docs/design/10-achievements.md §7):
// plain data, with nothing in it that the player hasn't seen yet (NOTE-2).

import '../../sim/sim.dart';
import 'achievement_defs.dart';
import 'notebook.dart';

/// How far an achievement over the notebook is: «3 of 4 origins».
final class NotebookProgress {
  const NotebookProgress({required this.page, required this.have, required this.need, this.origins = const {}});

  factory NotebookProgress.of(NotebookCondition condition, Notebook book, ContentCatalog content) {
    switch (condition.page) {
      case NotebookPage.genes:
        return NotebookProgress(
          page: condition.page,
          have: content.genes.where((g) => book.gene(g.id)?.developed != null).length,
          need: condition.count ?? content.genes.length,
        );
      case NotebookPage.origins:
        bool reached(OriginDef o) => book
            .origin(o.id)
            .entries
            .any((e) => e.key.index >= condition.minDifficulty.index && e.value.stage.index >= condition.stage!.index);
        final origins = {for (final o in content.origins.where(reached)) o.id};
        return NotebookProgress(
          page: condition.page,
          origins: origins,
          have: origins.length,
          need: condition.count ?? content.origins.length,
        );
    }
  }

  final NotebookPage page;
  final int have;

  /// The origins it has, for one about origins.
  final Set<OriginId> origins;
  final int need;

  bool get done => have >= need;
}

/// Written of total (NOTE-3).
typedef PageCount = ({int written, int total});

/// An achievement on its page. [def] is null for a hidden one not yet earned:
/// the widget has nothing to give away.
final class AchievementView {
  const AchievementView({required this.def, this.earned, this.isNew = false, this.progress});

  final AchievementDef? def;
  final EarnedAchievement? earned;
  final bool isNew;

  /// Of one over the notebook, while it isn't earned.
  final NotebookProgress? progress;
}

enum GeneKnowledge { developed, seen, unknown }

/// A gene the notebook may show; those with no parent seen aren't listed.
final class GeneNoteView {
  GeneNoteView.known(GeneDef this.gene, this.state, {this.entry, this.isNew = false})
    : place = gene.id,
      combination = gene.combination,
      seenParents = const [],
      hasUnseenParent = false;

  const GeneNoteView.unknown({required this.place, required this.combination, required this.seenParents, required this.hasUnseenParent})
    : state = GeneKnowledge.unknown,
      gene = null,
      entry = null,
      isNew = false;

  final GeneKnowledge state;

  /// Where it goes in the tree. Of an unknown gene, for the layout only: never
  /// shown or read aloud.
  final GeneId place;

  /// Grows from two genes.
  final bool combination;

  /// Null while unknown.
  final GeneDef? gene;

  /// First time seen and developed; null for a root gene never met.
  final GeneEntry? entry;
  final bool isNew;

  /// While unknown, what it grows from: «Grows from {seenParents}», «… and
  /// another gene» with [hasUnseenParent].
  final List<GeneDef> seenParents;
  final bool hasUnseenParent;
}

final class GeneTreeNotes {
  const GeneTreeNotes({required this.tree, required this.genes, required this.count});

  final GeneTreeDef tree;
  final List<GeneNoteView> genes;

  /// Developed, of all the tree has, listed or not.
  final PageCount count;
}

/// An origin, always named: origin pick shows all of them.
final class OriginNoteView {
  const OriginNoteView({required this.origin, required this.reached, required this.since, required this.isNew});

  final OriginDef origin;

  /// The highest stage at each level played to Complex life; empty: not yet.
  final Map<Difficulty, Stage> reached;
  final DateTime? since;
  final bool isNew;
}

/// A rival; [def] is null until one arrived in an era of the player's.
final class RivalNoteView {
  const RivalNoteView({this.def, this.first, this.isNew = false});

  final RivalDef? def;
  final FirstMet? first;
  final bool isNew;
}

/// An event; [def] is null until it struck, and only [category] shows.
final class EventNoteView {
  const EventNoteView({required this.category, this.def, this.first, this.isNew = false});

  final String category;
  final EventDef? def;
  final FirstMet? first;
  final bool isNew;
}

/// The notebook screen, as it was before the player opened it.
final class NotebookView {
  const NotebookView({
    required this.recovered,
    required this.lastNudge,
    required this.achievements,
    required this.achievementCount,
    required this.trees,
    required this.geneCount,
    required this.origins,
    required this.originCount,
    required this.rivals,
    required this.rivalCount,
    required this.events,
    required this.eventCount,
  });

  factory NotebookView.of(Notebook book, AchievementList achievements, ContentCatalog content) {
    final trees = [for (final t in content.trees) _tree(t, book, content)];
    final rivals = [
      for (final r in content.rivals)
        if (book.rival(r.id) case final first?)
          RivalNoteView(def: r, first: first, isNew: book.isNew(first.at))
        else
          const RivalNoteView(),
    ];
    final events = [
      for (final e in content.events)
        if (book.event(e.id) case final first?)
          EventNoteView(category: e.category, def: e, first: first, isNew: book.isNew(first.at))
        else
          EventNoteView(category: e.category),
    ];
    final origins = [
      for (final o in content.origins)
        OriginNoteView(
          origin: o,
          reached: {for (final e in book.origin(o.id).entries) e.key: e.value.stage},
          since: book.originSince(o.id),
          isNew: switch (book.originSince(o.id)) {
            final at? => book.isNew(at),
            null => false,
          },
        ),
    ];
    return NotebookView(
      recovered: book.recovered,
      lastNudge: book.lastNudge,
      achievements: [for (final a in achievements.all) _achievement(a, book, content)],
      achievementCount: (
        written: achievements.all.where((a) => book.isEarned(a.id)).length,
        total: achievements.all.length,
      ),
      trees: trees,
      geneCount: (
        written: trees.fold(0, (sum, t) => sum + t.count.written),
        total: trees.fold(0, (sum, t) => sum + t.count.total),
      ),
      origins: origins,
      originCount: (written: origins.where((o) => o.reached.isNotEmpty).length, total: origins.length),
      rivals: rivals,
      rivalCount: (written: rivals.where((r) => r.def != null).length, total: rivals.length),
      events: events,
      eventCount: (written: events.where((e) => e.def != null).length, total: events.length),
    );
  }

  /// Of the World page: its three groups.
  PageCount get worldCount => (
    written: originCount.written + rivalCount.written + eventCount.written,
    total: originCount.total + rivalCount.total + eventCount.total,
  );

  /// Nothing written, nor suggested, so far.
  bool get isEmpty =>
      lastNudge == null &&
      [achievementCount, geneCount, worldCount].every((c) => c.written == 0);

  /// «Your notebook couldn't be read. This is what we could recover.»
  final bool recovered;

  /// The id of the achievement last suggested, to open on.
  final String? lastNudge;

  final List<AchievementView> achievements;
  final PageCount achievementCount;
  final List<GeneTreeNotes> trees;
  final PageCount geneCount;
  final List<OriginNoteView> origins;
  final PageCount originCount;
  final List<RivalNoteView> rivals;
  final PageCount rivalCount;
  final List<EventNoteView> events;
  final PageCount eventCount;
}

AchievementView _achievement(AchievementDef a, Notebook book, ContentCatalog content) {
  final earned = book.achievement(a.id);
  if (earned != null) return AchievementView(def: a, earned: earned, isNew: book.isNew(earned.at));
  if (a.hidden) return const AchievementView(def: null);
  final condition = a.notebook;
  return AchievementView(def: a, progress: condition == null ? null : NotebookProgress.of(condition, book, content));
}

GeneTreeNotes _tree(GeneTreeDef tree, Notebook book, ContentCatalog content) {
  bool seen(GeneId id) => book.gene(id) != null || content.geneById[id]!.requires.isEmpty;
  final all = [
    for (final g in content.genes)
      if (g.tree == tree.id) g,
  ];
  final genes = <GeneNoteView>[];
  for (final g in all) {
    final entry = book.gene(g.id);
    if (entry?.developed case final developed?) {
      genes.add(GeneNoteView.known(g, GeneKnowledge.developed, entry: entry, isNew: book.isNew(developed)));
    } else if (seen(g.id)) {
      genes.add(GeneNoteView.known(g, GeneKnowledge.seen, entry: entry));
    } else {
      final parents = [
        for (final p in g.requires)
          if (seen(p)) content.geneById[p]!,
      ];
      if (parents.isNotEmpty) {
        genes.add(
          GeneNoteView.unknown(
            place: g.id,
            combination: g.combination,
            seenParents: parents,
            hasUnseenParent: parents.length < g.requires.length,
          ),
        );
      }
    }
  }
  return GeneTreeNotes(
    tree: tree,
    genes: genes,
    count: (written: all.where((g) => book.gene(g.id)?.developed != null).length, total: all.length),
  );
}

/// One achievement still to do, for the summary.
final class Nudge {
  const Nudge(this.def, this.progress);

  final AchievementDef def;
  final NotebookProgress? progress;
}

/// NUDGE-1: one that lacks a single notebook entry, or the next of the lowest
/// tier with any left after the last one suggested. Null: all earned.
Nudge? nudgeOf(Notebook book, AchievementList achievements, ContentCatalog content) {
  final candidates = [
    for (final (i, a) in achievements.all.indexed)
      if (!a.hidden && !book.isEarned(a.id))
        (
          index: i,
          nudge: Nudge(a, switch (a.notebook) {
            final condition? => NotebookProgress.of(condition, book, content),
            null => null,
          }),
        ),
  ];
  if (candidates.isEmpty) return null;
  for (final c in candidates) {
    if (c.nudge.progress case final p? when p.need - p.have == 1) return c.nudge;
  }
  final tier = candidates.map((c) => c.nudge.def.tier).reduce((a, b) => b.index < a.index ? b : a);
  final lowest = candidates.where((c) => c.nudge.def.tier == tier);
  final last = achievements.all.indexWhere((a) => a.id == book.lastNudge);
  return (lowest.where((c) => c.index > last).firstOrNull ?? lowest.first).nudge;
}

/// What the summary of an era that just ended adds (§7.2).
final class EraNews {
  const EraNews({required this.achievements, required this.newEntries, required this.nudge});

  /// Earned in this era, newest first.
  final List<AchievementDef> achievements;

  /// Genes developed, origins, rivals and events written for the first time.
  final int newEntries;
  final Nudge? nudge;
}
