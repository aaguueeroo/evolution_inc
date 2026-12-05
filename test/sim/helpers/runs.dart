import 'package:evolution_inc/sim/sim.dart';

/// A new run on [content] for tests.
Simulation newRun(ContentCatalog content, {String origin = 'water', int seed = 7}) =>
    Simulation.newRun(content, NewRunParams(origin: OriginId(origin), seed: seed));
