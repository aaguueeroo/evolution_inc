import 'package:evolution_inc/sim/sim.dart';

/// A new run on [content] for tests.
Simulation newRun(ContentCatalog content, {String origin = 'water', int seed = 7, Difficulty difficulty = Difficulty.gentle}) =>
    Simulation.newRun(content, NewRunParams(origin: OriginId(origin), seed: seed, difficulty: difficulty));

/// A player who takes every offer, collects every other pickup and buys the
/// first affordable gene now and then: the same choices from the same
/// snapshot. Adds every event to [out].
void playScript(Simulation sim, int untilTick, [List<SimEvent>? out]) {
  void submit(Command c) => out == null ? sim.submit(c) : out.addAll(sim.submit(c).events);
  while (sim.snapshot.tick < untilTick && sim.snapshot.status == RunStatus.running) {
    final snap = sim.snapshot;
    if (snap.offer case final o? when o.acceptable) submit(const AnswerOffer(accept: true));
    for (final p in snap.pickups.where((p) => p.id.isOdd && p.ticksLeft < 20)) {
      submit(CollectPickup(p.id));
    }
    if (snap.tick % 37 == 0) {
      final g = sim.snapshot.genes.where((g) => g.affordable).firstOrNull;
      if (g != null) submit(BuyGene(g.id));
    }
    final r = sim.step();
    out?.addAll(r.events);
  }
}
