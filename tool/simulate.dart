// Batch simulator (architecture §18): plays seeds × origins × policies
// headless on the real engine and writes a markdown and CSV report.
//
//   dart run tool/simulate.dart --seeds 200 [--origin water] [--policy competent]
//       [--build auto] [--difficulty gentle|normal|harsh] [--collect 0..1]
//       [--collect-late] [--out build/batch] [--isolates 8]
//
// --collect overrides every policy's chance of collecting a pickup;
// --collect-late collects at the last moment, as the accessibility setting.

import 'dart:io';

import 'package:evolution_inc/sim/sim.dart';

import 'batch/report.dart';
import 'batch/runner.dart';

Future<void> main(List<String> args) async {
  const flags = {'collect-late'};
  const options = {'seeds', 'origin', 'policy', 'build', 'difficulty', 'collect', 'out', 'isolates'};
  final opts = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final name = args[i].startsWith('--') ? args[i].substring(2) : '';
    if (flags.contains(name)) {
      opts[name] = '';
    } else if (options.contains(name) && i + 1 < args.length) {
      opts[name] = args[++i];
    } else {
      stderr.writeln('usage: dart run tool/simulate.dart --seeds N [--origin o] [--policy p] [--build b] [--difficulty d] '
          '[--collect 0..1] [--collect-late] [--out dir] [--isolates k]');
      exit(64);
    }
  }
  final files = {for (final n in ContentCatalog.fileNames) n: File('assets/data/$n').readAsStringSync()};
  final content = ContentCatalog.fromFiles(files);
  final origins = opts['origin']?.split(',') ?? [for (final o in content.origins) o.id.value];
  final policies = opts['policy']?.split(',') ?? policyNames;
  final build = opts['build'] ?? 'auto';
  final seeds = int.parse(opts['seeds'] ?? '200');
  for (final o in origins) {
    if (!content.originById.containsKey(OriginId(o))) throw ArgumentError('unknown origin $o');
  }
  for (final p in policies) {
    if (!policyNames.contains(p)) throw ArgumentError('unknown policy $p');
  }
  if (!{'auto', 'tall', 'wide', 'strong'}.contains(build)) throw ArgumentError('unknown build $build');
  final difficulty = opts['difficulty'] == null ? Difficulty.gentle : Difficulty.tryFromId(opts['difficulty']);
  if (difficulty == null) throw ArgumentError('unknown difficulty ${opts['difficulty']}');
  final collect = opts['collect'] == null ? null : double.parse(opts['collect']!);
  if (collect != null && !(collect >= 0 && collect <= 1)) throw ArgumentError('--collect goes from 0 to 1');

  final jobs = jobsFor(origins: origins, policies: policies, build: build, seeds: seeds, difficulty: difficulty, collect: collect, collectLate: opts.containsKey('collect-late'));
  final watch = Stopwatch()..start();
  final runs = await runAll(files, jobs, isolates: opts['isolates'] == null ? null : int.parse(opts['isolates']!));
  final command = 'dart run tool/simulate.dart ${args.join(' ')}'.trim();
  final report = markdownReport(runs, content: content, command: command);
  final dir = Directory(opts['out'] ?? 'build/batch')..createSync(recursive: true);
  File('${dir.path}/report.md').writeAsStringSync(report);
  File('${dir.path}/runs.csv').writeAsStringSync(csvReport(runs));
  stdout.write(report);
  stderr.writeln('${runs.length} runs in ${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)} s → ${dir.path}/');
}
