import 'books.dart';
import 'systems/core_systems.dart';
import 'systems/ecology_systems.dart';
import 'systems/event_systems.dart';
import 'systems/gene_systems.dart';
import 'systems/pickup_systems.dart';
import 'systems/rival_systems.dart';
import 'systems/society_systems.dart';
import 'systems/system.dart';
import 'systems/world_systems.dart';
import 'tick_context.dart';

/// The fixed step order of spec §7.1 (architecture §6.3). Several systems may
/// share a step; they run in the order given.
final class Pipeline {
  Pipeline(List<TickSystem> systems) : systems = List.unmodifiable(systems) {
    var last = -1;
    for (final s in systems) {
      final i = pipelineSteps.indexOf(s.step);
      if (i < 0 || i < last) throw StateError('pipeline step ${s.step} is out of order (spec §7.1)');
      last = i;
    }
  }

  /// Every system the engine has, in spec order.
  factory Pipeline.standard() => Pipeline([
        EventEndSystem(),
        EventStartSystem(),
        ClimateShiftSystem(),
        RivalArrivalSystem(),
        DeckSystem(),
        WarningSystem(),
        OfferSystem(),
        RivalAiSystem(),
        EpochBookkeepingSystem(),
        GeneSystem(),
        SpoilageSystem(),
        RegrowthSystem(),
        DeriveSystem(),
        PredationAndClaimsSystem(),
        CompetitionSystem(),
        GrowthSystem(),
        MigrationSystem(),
        EpSystem(),
        SocietySystem(),
        StageSystem(),
        OfferExpirySystem(),
        PickupExpirySystem(),
        PickupSystem(),
        EndSystem(),
        ReportSystem(),
      ]);

  final List<TickSystem> systems;

  void runTick(TickContext ctx) {
    openFoodBooks(ctx);
    openPopulationBooks(ctx);
    for (final s in systems) {
      s.run(ctx);
    }
    assert(foodBooksBalance(ctx));
    assert(populationBooksBalance(ctx));
  }
}
