import 'content/content_catalog.dart';
import 'content/defs.dart';
import 'ids.dart';
import 'rules/derive.dart';
import 'rules/environment.dart';
import 'sim_events.dart';
import 'state/run_state.dart';

/// Tick-local values of one population (never saved; architecture §6.3
/// "DerivedTable").
final class PopTick {
  PopTick(this.species, this.population, this.sizeAtFreeze);

  final SpeciesState species;
  final Population population;

  /// Start-of-tick size, frozen at T4 (spec §7.2).
  final double sizeAtFreeze;
  late Genome genome;
  late UnitValues unit;
  double need = 0;
  double privateFood = 0;
  double preyFood = 0;
  double claim = 0;
  double gathered = 0;
  double takenByOthers = 0;
  double fed = 1;
  double rate = 0;
  double kills = 0;
  double receivedMigrants = 0;
}

/// Tick-local values of one region (COMP-2, COMP-5) and its food books.
final class RegionTick {
  /// Food books (FOOD): `stock = stockStart − spoiled − removed + regrowth − gathered`.
  double stockStart = 0;
  double spoiled = 0;
  double removed = 0;
  double regrowth = 0;
  double gathered = 0;

  double available = 0;

  /// The water level λ (∞ when every claim was met).
  double level = double.infinity;
  double spare = 0;
  double crowding = 0;
}

/// What a system reads and writes during one tick (architecture §6.3).
final class TickContext {
  TickContext(this.state, this.content);

  final RunState state;
  final ContentCatalog content;
  final List<SimEvent> events = [];
  final Map<Population, PopTick> pops = {};
  final Map<RegionId, RegionTick> regionTicks = {};

  Balance get b => content.balance;
  int get tick => state.tick;
  int get epoch => state.tick ~/ b.ticksPerEpoch;
  bool get boundary => state.tick % b.ticksPerEpoch == 0;

  void emit(SimEvent e) => events.add(e);

  EffectiveDials dials(RegionState r) => effectiveDials(state, r, b);

  RegionTick regionTick(RegionId id) => regionTicks.putIfAbsent(id, RegionTick.new);
}
