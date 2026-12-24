// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title;
// How to play from Settings and the game's menu.

import 'package:flutter/material.dart';

import '../sim/sim.dart';
import 'context_ext.dart';
import 'screens/best_eras_screen.dart';
import 'screens/game_screen.dart';
import 'screens/genes_screen.dart';
import 'screens/how_to_play_screen.dart';
import 'screens/origin_pick_screen.dart';
import 'screens/placement_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'widgets/centered_page.dart';
import 'widgets/touches_when_shown.dart';

abstract final class Routes {
  static Future<void> game(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));

  static Future<void> newRun(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TouchesWhenShown(child: OriginPickScreen())));

  static Future<void> placement(BuildContext context) {
    showStartRegions(context.readServices);
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TouchesWhenShown(child: PlacementScreen())));
  }

  /// The run has begun where it was placed: the origin pick below goes, so
  /// leaving the game leads to the Title.
  static void begun(BuildContext context) => Navigator.of(context).removeRouteBelow(ModalRoute.of(context)!);

  /// The run summary, replacing the game.
  static Future<void> summary(BuildContext context) =>
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const CenteredPage(child: SummaryScreen())));

  /// The field notebook (08 §6.15). Not built yet: while it is null, nothing
  /// leads to it.
  static const Future<void> Function(BuildContext context)? notebook = null;

  static Future<void> leaderboard(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CenteredPage(child: BestErasScreen())));

  /// The gene trees over the game, on [gene] or [tree] if given.
  static Future<void> genes(BuildContext context, {TreeId? tree, GeneId? gene}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => GenesScreen(tree: tree, gene: gene)));

  static Future<void> settings(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  static Future<void> howToPlay(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowToPlayScreen()));
}
