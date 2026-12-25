// Number and label formats shared by the map and the screens (07 §1, 05 §6).

import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../sim/sim.dart';
import 'app_localizations.dart';

final class Formats {
  Formats(this.l10n) : _locale = l10n.localeName;

  final AppLocalizations l10n;
  final String _locale;

  /// Populations: units × 1,000, compact, 3 significant figures (OI-20):
  /// «9.8k», «165k», «1.2M»; «9,8 mil», «165 mil», «1,2 M».
  String population(double units) {
    final f = NumberFormat.compact(locale: _locale)..significantDigits = 3;
    final text = f.format((units * 1000).round());
    return _locale.startsWith('en') ? text.replaceAll('K', 'k') : text;
  }

  /// «88%» / «88 %».
  String percent(double ratio) => NumberFormat.percentPattern(_locale).format(ratio);

  /// Whole numbers (EP, costs, scores).
  String whole(num n) => NumberFormat.decimalPattern(_locale).format(n.round());

  /// The EP the player has: only whole ones buy, and prices are whole.
  String ep(double ep) => whole(ep.floor());

  /// One decimal («1.3», «1,3»).
  String oneDecimal(double x) => NumberFormat('0.0', _locale).format(x);

  /// Two decimals: cohesion («0.56», «0,56»).
  String twoDecimals(double x) => NumberFormat('0.00', _locale).format(x);

  /// «A», «A and B», «A, B and C».
  String list(List<String> items) => items.length < 2
      ? items.join()
      : l10n.listAnd(items.sublist(0, items.length - 1).join(', '), items.last);

  /// Durations in epochs with one decimal; exactly 1 reads «1 epoch», and
  /// what isn't over yet never reads «0.0».
  String epochs(double e) {
    final rounded = e > 0 ? math.max(1, (e * 10).round()) / 10 : 0.0;
    return rounded == 1 ? l10n.unitOneEpoch : l10n.unitEpochs(oneDecimal(rounded));
  }

  /// Temperature bands −3 … +3 (OI-34).
  String temperature(int t) => switch (t.clamp(-3, 3)) {
        -3 => l10n.tempM3,
        -2 => l10n.tempM2,
        -1 => l10n.tempM1,
        0 => l10n.temp0,
        1 => l10n.tempP1,
        2 => l10n.tempP2,
        _ => l10n.tempP3,
      };

  String terrain(int h) => switch (h.clamp(0, 3)) {
        0 => l10n.terrain0,
        1 => l10n.terrain1,
        2 => l10n.terrain2,
        _ => l10n.terrain3,
      };

  String stage(Stage s) => switch (s) {
        Stage.cells => l10n.stageCells,
        Stage.complexLife => l10n.stageComplexLife,
        Stage.society => l10n.stageSociety,
        Stage.civilization => l10n.stageCivilization,
      };

  String difficulty(Difficulty d) => switch (d) {
        Difficulty.gentle => l10n.difficultyGentle,
        Difficulty.normal => l10n.difficultyNormal,
        Difficulty.harsh => l10n.difficultyHarsh,
      };

  String fedBand(FedBand b) => switch (b) {
        FedBand.thriving => l10n.fedThriving,
        FedBand.atCapacity => l10n.fedAtCapacity,
        FedBand.starving => l10n.fedStarving,
      };
}
