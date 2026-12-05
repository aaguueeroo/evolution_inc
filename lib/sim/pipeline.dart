import 'systems/core_systems.dart';
import 'systems/system.dart';
import 'tick_context.dart';

/// The fixed step order of spec §7.1 (architecture §6.3).
final class Pipeline {
  Pipeline(List<TickSystem> systems) : systems = List.unmodifiable(systems) {
    var last = -1;
    for (final s in systems) {
      final i = pipelineSteps.indexOf(s.step);
      if (i <= last) throw StateError('pipeline step ${s.step} is out of order (spec §7.1)');
      last = i;
    }
  }

  /// Every system the engine has, in spec order.
  factory Pipeline.standard() => Pipeline([
        EpochBookkeepingSystem(),
        EndSystem(),
        ReportSystem(),
      ]);

  final List<TickSystem> systems;

  void runTick(TickContext ctx) {
    for (final s in systems) {
      s.run(ctx);
    }
  }
}
