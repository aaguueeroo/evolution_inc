// The batch report against E3, E5, E6, E7 and E8 (docs/GAME_PLAN.md §4.3).
// Deterministic: no clock, no machine details, results in job order.

import 'package:evolution_inc/sim/sim.dart';

import 'runner.dart';

String pct(int n, int of) => of == 0 ? '–' : '${(100 * n / of).round()}%';

double median(List<num> xs) {
  if (xs.isEmpty) return double.nan;
  final s = [...xs]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m].toDouble() : (s[m - 1] + s[m]) / 2;
}

double quantile(List<num> xs, double q) {
  if (xs.isEmpty) return double.nan;
  final s = [...xs]..sort();
  return s[((s.length - 1) * q).round()].toDouble();
}

/// The levels played, in order; none when every run is Gentle, so its reports
/// read as they did before levels.
List<String> _levels(List<RunRecord> runs) {
  final played = {for (final r in runs) r.job.difficulty};
  return played.every((d) => d == Difficulty.gentle) ? const [] : [for (final d in Difficulty.values) if (played.contains(d)) d.id];
}

String num0(double x) => x.isNaN ? '–' : x.toStringAsFixed(0);

String markdownReport(List<RunRecord> runs, {required ContentCatalog content, required String command}) {
  final b = content.balance;
  final levels = _levels(runs);
  final out = StringBuffer()
    ..writeln('# Batch report')
    ..writeln()
    ..writeln('`$command` · content ${content.contentVersion} (${content.contentHash})${levels.isEmpty ? '' : ' · difficulty ${levels.join(', ')}'} · engine $engineVersion · ${runs.length} runs')
    ..writeln()
    ..writeln('Time at 1× assumes one tick per second (`TICK_SECONDS` ≈ 1 s).')
    ..writeln();

  final policies = [for (final p in policyNames) if (runs.any((r) => r.job.policy == p)) p];
  final origins = [for (final o in content.origins) if (runs.any((r) => r.job.origin == o.id.value)) o.id.value];

  // Outcomes per policy.
  out
    ..writeln('## Outcomes by policy')
    ..writeln()
    ..writeln('| Policy | Runs | Extinct | Survivor | Society | Civilization | Median epochs | Median peak | Median score |')
    ..writeln('|---|---|---|---|---|---|---|---|---|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    int tier(Tier t) => rs.where((r) => r.tier == t).length;
    out.writeln('| $p | ${rs.length} | ${pct(tier(Tier.extinct), rs.length)} | ${pct(tier(Tier.survivor), rs.length)} | '
        '${pct(tier(Tier.society), rs.length)} | ${pct(tier(Tier.civilization), rs.length)} | '
        '${num0(median([for (final r in rs) r.epochs]))} | ${num0(median([for (final r in rs) r.peak]))} | '
        '${num0(median([for (final r in rs) r.score]))} |');
  }
  out.writeln();

  // Stage reached.
  out
    ..writeln('## Highest stage reached')
    ..writeln()
    ..writeln('| Policy | ${Stage.values.map((s) => s.id).join(' | ')} |')
    ..writeln('|---|${List.filled(Stage.values.length, '---').join('|')}|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    out.writeln('| $p | ${[for (final s in Stage.values) pct(rs.where((r) => r.maxStage == s).length, rs.length)].join(' | ')} |');
  }
  out.writeln();

  // E3.
  out
    ..writeln('## E3 · decision rhythm (target: an affordable choice every 30–90 s)')
    ..writeln()
    ..writeln('After each purchase, seconds until a gene is affordable again (median / 90th percentile), by era band; '
        'median gap between purchases; seconds per decision (purchases, drops, offer answers).')
    ..writeln()
    ..writeln('| Policy | Early | Mid | Late | Gap between buys | s per decision |')
    ..writeln('|---|---|---|---|---|---|');
  for (final p in policies.where((p) => p != 'idle')) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    String bandCell(int band) {
      final w = [
        for (final r in rs)
          for (final (bnd, t) in r.waits)
            if (bnd == band) t,
      ];
      return '${num0(median(w))} / ${num0(quantile(w, 0.9))}';
    }

    final decisions = rs.fold(0, (a, r) => a + r.decisions);
    final ticks = rs.fold(0, (a, r) => a + r.ticks);
    out.writeln('| $p | ${bandCell(0)} | ${bandCell(1)} | ${bandCell(2)} | '
        '${num0(median([for (final r in rs) ...r.buyGaps]))} | ${decisions == 0 ? '–' : num0(ticks / decisions)} |');
  }
  out.writeln();

  // EP by source (spec PICK).
  out
    ..writeln('## EP by source')
    ..writeln()
    ..writeln('Mean EP per run, stage bonuses aside; natural-selection pickups that appeared and the share collected.')
    ..writeln()
    ..writeln('| Policy | Passive | New regions | Natural selection | Pickups appeared | Collected |')
    ..writeln('|---|---|---|---|---|---|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    String mean(num Function(EpBooks e) of) => num0(rs.fold(0.0, (a, r) => a + of(r.ep)) / rs.length);
    int count(int Function(EpBooks e) of) => rs.fold(0, (a, r) => a + of(r.ep));
    out.writeln('| $p | ${mean((e) => e.passive)} | ${mean((e) => e.newRegions)} | ${mean((e) => e.naturalSelection)} | '
        '${mean((e) => e.appeared)} | ${pct(count((e) => e.collected), count((e) => e.appeared))} |');
  }
  out.writeln();

  // E5.
  int civ(Iterable<RunRecord> rs) => rs.where((r) => r.civilization).length;
  final competent = runs.where((r) => r.job.policy == 'competent').toList();
  out
    ..writeln('## E5 · skill matters (competent ≥ 50% Civilization, random ≤ 10%)')
    ..writeln()
    ..writeln('| Policy | Civilization | Met |')
    ..writeln('|---|---|---|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    final rate = rs.isEmpty ? 0.0 : civ(rs) / rs.length;
    final met = switch (p) {
      'competent' => rate >= 0.5 ? 'yes' : 'no',
      'random' => rate <= 0.1 ? 'yes' : 'no',
      _ => '–',
    };
    out.writeln('| $p | ${pct(civ(rs), rs.length)} | $met |');
  }
  out.writeln();

  // E6.
  out
    ..writeln('## E6 · no origin stronger (competent Civilization rate within ±10 points of the mean)')
    ..writeln()
    ..writeln('| Origin | Competent runs | Civilization | Off the mean | Extinct (all policies) |')
    ..writeln('|---|---|---|---|---|');
  final mean = competent.isEmpty ? 0.0 : civ(competent) / competent.length;
  for (final o in origins) {
    final rs = competent.where((r) => r.job.origin == o).toList();
    final all = runs.where((r) => r.job.origin == o).toList();
    final rate = rs.isEmpty ? 0.0 : civ(rs) / rs.length;
    final off = ((rate - mean) * 100).round();
    out.writeln('| $o | ${rs.length} | ${pct(civ(rs), rs.length)} | ${off >= 0 ? '+' : ''}$off${off.abs() > 10 ? ' ⚠' : ''} | '
        '${pct(all.where((r) => r.tier == Tier.extinct).length, all.length)} |');
  }
  out.writeln();

  // E7.
  final winners = runs.where((r) => r.civilization).toList();
  final byBuild = <String, int>{};
  for (final r in winners) {
    byBuild[r.build] = (byBuild[r.build] ?? 0) + 1;
  }
  final keys = byBuild.keys.toList()..sort();
  out
    ..writeln('## E7 · no single winning build (≥ 2 builds reach Civilization)')
    ..writeln()
    ..writeln('Build = which gene lines (tall, wide, strong) a Civilization run owned at least two genes of at the end.')
    ..writeln()
    ..writeln('| Build | Civilization runs |')
    ..writeln('|---|---|');
  for (final k in keys) {
    out.writeln('| $k | ${byBuild[k]} |');
  }
  out
    ..writeln()
    ..writeln('Distinct winning builds: ${keys.length} (${keys.length >= 2 ? 'met' : 'not met'}).')
    ..writeln();

  // E8.
  final reports = runs.fold(0, (a, r) => a + r.reports);
  final unexplained = runs.fold(0, (a, r) => a + r.unexplained);
  out
    ..writeln('## E8 · explainable (every change ≥ 10% has causes that add up)')
    ..writeln()
    ..writeln('$reports population reports of a change of 10% or more; $unexplained without causes adding up '
        '(${unexplained == 0 ? 'met' : 'not met'}).')
    ..writeln();

  // Extinction risk.
  out
    ..writeln('## Extinction risk')
    ..writeln()
    ..writeln('| Policy | Extinct | Earliest epoch | Median epoch |')
    ..writeln('|---|---|---|---|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    final dead = rs.where((r) => r.outcome == RunOutcome.extinct).toList();
    out.writeln('| $p | ${pct(dead.length, rs.length)} | ${num0(quantile([for (final r in dead) r.endEpoch], 0))} | ${num0(median([for (final r in dead) r.endEpoch]))} |');
  }
  out
    ..writeln()
    ..writeln('Era: ${b.epochsPerEra} epochs of ${b.ticksPerEpoch} ticks.');
  return out.toString();
}

String csvReport(List<RunRecord> runs) {
  final withLevel = _levels(runs).isNotEmpty;
  return [
    '${RunRecord.csvHeader}${withLevel ? ',difficulty' : ''}',
    for (final r in runs) '${r.csv}${withLevel ? ',${r.job.difficulty.id}' : ''}',
  ].join('\n');
}
