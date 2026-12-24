import '../tick_context.dart';

/// One step of the tick pipeline (spec §7.1, architecture §6.3).
abstract interface class TickSystem {
  /// The step id of spec §7.1 (`B1`…`B9`, `T1`…`T14`).
  String get step;

  void run(TickContext ctx);
}

/// The canonical order of spec §7.1.
const pipelineSteps = [
  'B1', 'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B9', //
  'T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8', 'T9', 'T10', 'T11', 'T12', 'T12b', 'T13', 'T14',
];
