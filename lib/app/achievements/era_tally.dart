// What the observer remembers of the era in play (ACH-2). It travels inside
// the run's save, so after a kill the run and its tally are of the same tick.

import 'dart:math' show max;

import '../../sim/sim.dart';
import 'achievement_defs.dart';
import 'era_epochs.dart';

final class EraTally {
  EraTally({required this.startedAt});

  /// For a save without a tally: what its log still tells (ACH-7).
  factory EraTally.rebuilt(Snapshot s, ContentCatalog content, {required DateTime startedAt}) {
    final tally = EraTally(startedAt: startedAt)
      ..rebuilt = true
      ..epochs = null
      // A full log has dropped its oldest lines.
      ..complete = s.log.length < logSize
      ..peak = s.playerTotal
      ..knowledge = s.society == null ? 0 : null;
    for (final line in s.log) {
      tally.add(line.event, content);
    }
    return tally;
  }

  /// Throws on anything that isn't a tally.
  factory EraTally.fromJson(Map<String, Object?> j) {
    final tally = EraTally(startedAt: DateTime.parse(j['startedAt']! as String))
      ..complete = j['complete']! as bool
      ..rebuilt = j['rebuilt']! as bool
      ..peak = (j['peak']! as num).toDouble()
      ..low = (j['low'] as num?)?.toDouble()
      ..knowledge = (j['knowledge'] as num?)?.toDouble()
      ..epochs = j['epochs'] == null ? null : EraEpochs.fromJson((j['epochs']! as Map).cast<String, Object?>());
    for (final m in j['moments']! as List) {
      final [what as String, ref as String] = m as List;
      tally.moments.add(Happening(HappeningKind.values.firstWhere((k) => k.id == what), ref));
    }
    return tally;
  }

  /// When life was placed. Identifies the era.
  final DateTime startedAt;

  /// False when [moments] may miss the era's first ones.
  bool complete = true;

  /// Made from the log: the old peak is unknown.
  bool rebuilt = false;

  /// What happened, in order.
  final List<Happening> moments = [];

  /// The highest total population so far.
  double peak = 0;

  /// The lowest since [peak], from Complex life on; null before.
  double? low;

  /// The most knowledge so far, for the summary; null when a save doesn't say.
  double? knowledge = 0;

  /// How it went epoch by epoch, for the summary; null when a save doesn't
  /// say it from the start.
  EraEpochs? epochs = EraEpochs();

  /// Remembers [event] if a condition can ask about it.
  void add(SimEvent event, ContentCatalog content) {
    Happening? ofGene(HappeningKind what, GeneId gene) => switch (content.geneById[gene]?.trait) {
      final trait? => Happening(what, trait.value),
      null => null,
    };
    final happening = switch (event) {
      EventWarned(:final event) => Happening(HappeningKind.eventWarned, event.value),
      EventStarted(:final event) => Happening(HappeningKind.eventStarted, event.value),
      EventEnded(:final event) => Happening(HappeningKind.eventEnded, event.value),
      RivalArrived(:final rival) => Happening(HappeningKind.rivalArrived, rival.value),
      SpeciesExtinct(:final species) when species != SpeciesId.player => Happening(HappeningKind.rivalExtinct, species.value),
      GeneDeveloped(:final species, :final target) when species == SpeciesId.player => ofGene(
        HappeningKind.traitDeveloped,
        GeneId(target),
      ),
      GeneDropped(:final gene) => ofGene(HappeningKind.traitDropped, gene),
      _ => null,
    };
    if (happening != null) moments.add(happening);
  }

  /// Follows the population (ACH-3 step 5) and the knowledge.
  void follow(Snapshot s) {
    if (knowledge case final most?) knowledge = max(most, s.society?.knowledge ?? 0);
    final total = s.playerTotal;
    if (total > peak) {
      peak = total;
      low = null;
    } else if (s.stage != Stage.cells) {
      final before = low;
      low = before == null || total < before ? total : before;
    }
  }

  Map<String, Object?> toJson() => {
    'startedAt': startedAt.toUtc().toIso8601String(),
    'complete': complete,
    'rebuilt': rebuilt,
    'moments': [
      for (final m in moments) [m.what.id, m.ref],
    ],
    'peak': peak,
    'low': low,
    if (knowledge != null) 'knowledge': knowledge,
    if (epochs != null) 'epochs': epochs!.toJson(),
  };
}
