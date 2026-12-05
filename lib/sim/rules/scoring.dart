// END-2 score and END-4 tier.

import 'dart:math' show sqrt;

import '../content/defs.dart';
import '../ids.dart';
import '../run_types.dart';
import '../state/run_state.dart';

int score(RunState s, Balance b) =>
    (b.wEpoch * s.score.epochsSurvived + b.wStage[s.stage]! + b.wPeak * sqrt(s.score.peakPopulation)).floor();

Tier tier(RunState s, {required bool alive}) {
  if (s.score.civilizationReached) return Tier.civilization;
  if (!alive) return Tier.extinct;
  return s.stage >= Stage.society ? Tier.society : Tier.survivor;
}
