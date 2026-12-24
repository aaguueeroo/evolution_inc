// The per-epoch pacing report (docs/design/04d-pacing-audit.md).
//
//   dart run tool/pacing.dart --seeds 200 [--origin water,fire] [--policy competent,idle]
//       [--build auto] [--difficulty gentle|normal|harsh] [--data assets/data] [--set balance.kCiv=1400] [--timeline no]
//       [--out build/pacing] [--isolates 4]
//
// --set may repeat; it overrides one content value for this batch only.

import 'dart:io';

import 'package:evolution_inc/sim/sim.dart';

import 'batch/pacing.dart';
import 'batch/runner.dart';

Future<void> main(List<String> args) async {
  final opts = <String, String>{};
  final overrides = <String>[];
  for (var i = 0; i + 1 < args.length; i += 2) {
    if (args[i] == '--set') {
      overrides.add(args[i + 1]);
    } else {
      opts[args[i].substring(2)] = args[i + 1];
    }
  }
  final dir = opts['data'] ?? 'assets/data';
  final files = withOverrides({for (final n in ContentCatalog.fileNames) n: File('$dir/$n').readAsStringSync()}, overrides);
  final content = ContentCatalog.fromFiles(files);
  for (final i in ContentValidator.validate(content)) {
    if (i.level != IssueLevel.info) stderr.writeln(i);
  }
  final jobs = jobsFor(
    origins: opts['origin']?.split(',') ?? [for (final o in content.origins) o.id.value],
    policies: opts['policy']?.split(',') ?? pacingPolicyNames,
    build: opts['build'] ?? 'auto',
    seeds: int.parse(opts['seeds'] ?? '200'),
    difficulty: Difficulty.tryFromId(opts['difficulty'] ?? 'gentle') ?? (throw ArgumentError('unknown difficulty')),
  );
  final runs = await pacingAll(files, jobs, isolates: opts['isolates'] == null ? null : int.parse(opts['isolates']!));
  final report = pacingReport(runs, content: content, command: 'dart run tool/pacing.dart ${args.join(' ')}', timeline: opts['timeline'] != 'no');
  if (opts['out'] case final o?) {
    Directory(o).createSync(recursive: true);
    File('$o/pacing.md').writeAsStringSync(report);
  }
  stdout.write(report);
}
