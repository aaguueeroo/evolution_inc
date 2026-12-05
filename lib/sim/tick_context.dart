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
  PopTick(this.species, this.population, this.sizeAtFreeze, this.genome, this.unit, this.dials);

  final SpeciesState species;
  final Population population;

  /// Start-of-tick size, frozen at T4 (spec §7.2).
  final double sizeAtFreeze;
  final Genome genome;
  final UnitValues unit;
  final EffectiveDials dials;
  double need = 0;
  double privateFood = 0;
  double preyFood = 0;
  double claim = 0;
  double gathered = 0;
  double takenByOthers = 0;
  double fed = 1;
  double rate = 0;
  double kills = 0;

  /// Weight for COMP-2 (DER-5).
  double get weight => sizeAtFreeze * unit.weightPerUnit;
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
  final Map<SpeciesId, Genome> _genomes = {};

  /// Population books: sizes when the tick began, causes recorded since, and
  /// populations removed this tick.
  final Map<Population, double> popStart = {};
  final Map<Population, List<Cause>> tickCauses = {};
  final List<Population> removed = [];

  /// Arrivals per population this tick (MIG-6 exemption).
  final Map<Population, double> received = {};

  Balance get b => content.balance;
  int get tick => state.tick;
  int get epoch => state.tick ~/ b.ticksPerEpoch;
  bool get boundary => state.tick % b.ticksPerEpoch == 0;

  void emit(SimEvent e) => events.add(e);

  EffectiveDials dials(RegionState r) => effectiveDials(state, r, b);

  RegionTick regionTick(RegionId id) => regionTicks.putIfAbsent(id, RegionTick.new);

  /// The species' genome this tick (GENE-1, GENE-9, DER-1). Cached; a system
  /// that changes genes or modifiers calls [invalidateGenomes].
  Genome genomeOf(SpeciesState sp) => _genomes.putIfAbsent(sp.id, () => Genome.of(sp, content, epoch));

  void invalidateGenomes() => _genomes.clear();

  /// Records a tagged change of [p]'s size; the caller applies the size.
  void record(Population p, CauseKind kind, double amount, [String? ref]) {
    if (amount == 0) return;
    p.addCause(kind, amount, ref);
    (tickCauses[p] ??= []).add(Cause(kind, amount, ref));
  }

  /// Applies one tagged change to [p]'s size and records it.
  void change(Population p, CauseKind kind, double amount, [String? ref]) {
    p.size += amount;
    record(p, kind, amount, ref);
  }
}
