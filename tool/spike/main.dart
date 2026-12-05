// THROWAWAY SPIKE (phase 1). Run from the repo root:
//
//   dart run tool/spike/main.dart          # every scenario and check
//   dart run tool/spike/main.dart a        # a, b, c, push, rest, stability, reach, checks
//
// Placeholder numbers only. Findings: docs/design/01a-spike-report.md.

import 'scenarios.dart';

void main(List<String> args) {
  final runs = <String, void Function()>{
    'a': runA,
    'b': runB,
    'c': runC,
    'push': runPush,
    'rest': runRest,
    'stability': runOscillation,
    'reach': runReachComparison,
    'checks': runChecks,
  };
  final selected = args.isEmpty ? runs.keys : args;
  for (final name in selected) {
    final run = runs[name];
    if (run == null) {
      throw ArgumentError('Unknown scenario "$name". Use: ${runs.keys}');
    }
    run();
  }
}
