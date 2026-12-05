// RunState → save JSON (architecture §11.1). Loading is in the save-format
// feature; the encoder is used by determinism tests from the start.

import '../content/content_catalog.dart';
import '../state/run_state.dart';

const int saveSchemaVersion = 1;

Map<String, Object?> encodeRun(RunState s, ContentCatalog c, {required String engineVersion}) {
  final revealed = [
    for (final g in c.genes)
      if (s.player.revealed.contains(g.id)) g.id.value,
  ];
  final settled = [
    for (final r in c.regions)
      if (s.player.regionsEverSettled.contains(r.id)) r.id.value,
  ];
  return {
    'format': 'evolution-inc-run',
    'schemaVersion': saveSchemaVersion,
    'engineVersion': engineVersion,
    'contentVersion': c.contentVersion,
    'contentHash': c.contentHash,
    'seed': s.seed,
    'origin': s.origin.id.value,
    'tick': s.tick,
    'ticksPerEpoch': c.balance.ticksPerEpoch,
    'rng': s.rng.toJson(),
    'run': {
      'status': s.status.id,
      'stage': s.stage.id,
      'outcome': s.outcome?.id,
      'tier': s.tier?.id,
      'score': s.finalScore,
      'nextEventInstance': s.nextEventInstance,
    },
    'world': {
      'regions': [for (final r in s.regions) r.toJson()],
      'routes': [for (final r in s.routes) r.toJson()],
    },
    'species': [for (final sp in s.species) sp.toJson()],
    'player': {
      'ep': s.player.ep,
      'revealed': revealed,
      'regionsEverSettled': settled,
      'offer': s.player.offer?.toJson(),
    },
    'society': s.society?.toJson(),
    'events': [for (final e in s.events) e.toJson()],
    'deck': [
      for (final e in c.events)
        if (s.deck[e.id] case final d?) {'event': e.id.value, 'drawn': d.drawn, 'availableFrom': d.availableFrom},
    ],
    'rivals': [for (final r in s.rivals) r.toJson()],
    'score': s.score.toJson(),
    'log': [for (final l in s.log) l.toJson()],
    'commandLog': [for (final l in s.commandLog) l.toJson()],
  };
}
