// Batch simulator (architecture §18): plays seeds × origins × policies
// headless on the real engine and writes a markdown and CSV report.
//
//   dart run tool/simulate.dart --seeds 200 [--origin water] [--policy competent]
//       [--build auto] [--out build/batch] [--isolates 8]

import 'dart:io';

import 'package:evolution_inc/sim/sim.dart';

import 'batch/report.dart';
import 'batch/runner.dart';

Future<void> main(List<String> args) async {
  final opts = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (!a.startsWith('--') || i + 1 >= args.length) {
      stderr.writeln('usage: dart run tool/simulate.dart --seeds N [--origin o] [--policy p] [--build b] [--out dir] [--isolates k]');
      exit(64);
    }
    opts[a.substring(2)] = args[++i];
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

  final jobs = jobsFor(origins: origins, policies: policies, build: build, seeds: seeds);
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
