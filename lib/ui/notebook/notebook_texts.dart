// What the notebook's pages, its pane and the summary write alike.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../app/achievements/achievement_defs.dart';
import '../../app/achievements/notebook_view.dart';
import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../context_ext.dart';

/// «9/24».
String countText(PageCount c) => '${c.written}/${c.total}';

/// «3 of 4 origins», with no period.
String progressText(BuildContext context, AchievementDef def, NotebookProgress p) {
  final l10n = context.l10n;
  final have = '${p.have}', need = '${p.need}';
  return switch (p.page) {
    NotebookPage.genes => l10n.notebookProgressGenes(have, need),
    NotebookPage.origins when def.notebook!.minDifficulty == Difficulty.harsh => l10n.notebookProgressHarsh(have, need),
    NotebookPage.origins => l10n.notebookProgressOrigins(have, need),
  };
}

String dateText(AppLocalizations l10n, DateTime at) => DateFormat.yMMMd(l10n.localeName).format(at.toLocal());

String categoryText(AppLocalizations l10n, String category) => switch (category) {
      'climate' => l10n.notebookCategoryClimate,
      'food' => l10n.notebookCategoryFood,
      'disaster' => l10n.notebookCategoryDisaster,
      'route' => l10n.notebookCategoryRoute,
      'disease' => l10n.notebookCategoryDisease,
      'cosmic' => l10n.notebookCategoryCosmic,
      _ => category,
    };

/// A name over ten letters breaks into its two most even lines, so neighbors
/// never touch.
String evenLines(String name) {
  final words = name.split(' ');
  if (name.length <= 10 || words.length < 2) return name;
  String line(int from, int to) => words.sublist(from, to).join(' ');
  int longest(int cut) {
    final a = line(0, cut).length, b = line(cut, words.length).length;
    return a > b ? a : b;
  }

  var cut = 1;
  for (var i = 2; i < words.length; i++) {
    if (longest(i) < longest(cut)) cut = i;
  }
  return '${line(0, cut)}\n${line(cut, words.length)}';
}
