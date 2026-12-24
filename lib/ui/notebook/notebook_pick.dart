// Which entry of the notebook is open in the pane, and which one it opens on
// (08 §6.15).

import '../../app/achievements/notebook_view.dart';

enum NotebookSection { achievements, genes, world }

/// A page of the notebook: a section, or one tree of the genes.
typedef NotebookPageKey = ({NotebookSection section, int tree});

NotebookPageKey sectionPage(NotebookSection section, {int tree = 0}) => (section: section, tree: tree);

enum NotebookEntryKind { achievement, gene, origin, rival, event }

/// An entry by its place in the view: an unknown one has no name to go by.
/// [tree] is the gene's, and 0 for the rest.
typedef NotebookPick = ({NotebookEntryKind kind, int tree, int index});

NotebookPick pickOf(NotebookEntryKind kind, int index, {int tree = 0}) => (kind: kind, tree: tree, index: index);

/// What the player tapped to come here.
sealed class NotebookOpening {
  const NotebookOpening();
}

/// The Title: on what is new, or on what to try next.
final class OpenOnNews extends NotebookOpening {
  const OpenOnNews();
}

/// The summary's entries: on the last thing written.
final class OpenOnNewest extends NotebookOpening {
  const OpenOnNewest();
}

/// The summary's nudge.
final class OpenOnAchievement extends NotebookOpening {
  const OpenOnAchievement(this.id);

  final String id;
}

typedef _Dated = ({NotebookPick pick, DateTime at, bool isNew});

extension NotebookPicks on NotebookView {
  /// Everything written, with when.
  Iterable<_Dated> get _written sync* {
    for (final (i, a) in achievements.indexed) {
      if (a.earned case final e?) yield (pick: pickOf(NotebookEntryKind.achievement, i), at: e.at, isNew: a.isNew);
    }
    for (final (t, tree) in trees.indexed) {
      for (final (i, g) in tree.genes.indexed) {
        if (g.entry?.developed case final at?) {
          yield (pick: pickOf(NotebookEntryKind.gene, i, tree: t), at: at, isNew: g.isNew);
        }
      }
    }
    for (final (i, o) in origins.indexed) {
      if (o.since case final at?) yield (pick: pickOf(NotebookEntryKind.origin, i), at: at, isNew: o.isNew);
    }
    for (final (i, r) in rivals.indexed) {
      if (r.first case final f?) yield (pick: pickOf(NotebookEntryKind.rival, i), at: f.at, isNew: r.isNew);
    }
    for (final (i, e) in events.indexed) {
      if (e.first case final f?) yield (pick: pickOf(NotebookEntryKind.event, i), at: f.at, isNew: e.isNew);
    }
  }

  static NotebookPick? _newest(Iterable<_Dated> entries) {
    _Dated? newest;
    for (final e in entries) {
      if (newest == null || e.at.isAfter(newest.at)) newest = e;
    }
    return newest?.pick;
  }

  NotebookPageKey pageOf(NotebookPick p) => switch (p.kind) {
        NotebookEntryKind.achievement => sectionPage(NotebookSection.achievements),
        NotebookEntryKind.gene => sectionPage(NotebookSection.genes, tree: p.tree),
        _ => sectionPage(NotebookSection.world),
      };

  /// Something new there.
  bool hasNew(NotebookSection section, {int? tree}) => _written.any((e) {
        final page = pageOf(e.pick);
        return e.isNew && page.section == section && (tree == null || page.tree == tree);
      });

  int achievementIndex(String id) => achievements.indexWhere((a) => a.def?.id == id);

  /// The entry [opening] leads to; null in an empty notebook.
  NotebookPick? openingPick(NotebookOpening opening) => switch (opening) {
        OpenOnAchievement(:final id) => pickOf(NotebookEntryKind.achievement, achievementIndex(id)),
        OpenOnNewest() => _newest(_written) ?? _next,
        OpenOnNews() => isEmpty ? null : _newest(_written.where((e) => e.isNew)) ?? _next,
      };

  /// The achievement to try: the last one suggested, or the first to do.
  NotebookPick get _next {
    bool todo(AchievementView a) => a.def != null && a.earned == null;
    final nudged = achievements.indexWhere((a) => todo(a) && a.def!.id == lastNudge);
    final first = achievements.indexWhere(todo);
    return pickOf(NotebookEntryKind.achievement, nudged >= 0 ? nudged : (first >= 0 ? first : 0));
  }

  /// The tree of the newest gene since last time, or the first.
  int get newestTree =>
      _newest(_written.where((e) => e.isNew && e.pick.kind == NotebookEntryKind.gene))?.tree ?? 0;

  /// What [page] opens on when the player leafs to it; null in an empty
  /// notebook.
  NotebookPick? firstPick(NotebookPageKey page) {
    if (isEmpty) return null;
    final fresh = _newest(_written.where((e) => e.isNew && pageOf(e.pick) == page));
    return fresh ??
        switch (page.section) {
          NotebookSection.achievements => _next,
          NotebookSection.genes => pickOf(NotebookEntryKind.gene, 0, tree: page.tree),
          NotebookSection.world => pickOf(NotebookEntryKind.origin, 0),
        };
  }
}
