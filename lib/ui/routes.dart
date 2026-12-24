// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title;
// How to play from Settings and the game's menu.

import 'package:flutter/material.dart';

import '../sim/sim.dart';
import 'screens/best_eras_screen.dart';
import 'screens/game_screen.dart';
import 'screens/genes_screen.dart';
import 'screens/how_to_play_screen.dart';
import 'screens/origin_pick_screen.dart';
import 'screens/placement_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'widgets/centered_page.dart';

abstract final class Routes {
  static Future<void> game(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));

  static Future<void> newRun(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CenteredPage(child: OriginPickScreen())));

  static Future<void> placement(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlacementScreen()));

  /// The run has begun: the game replaces the setup screens, over the Title.
  static Future<void> startGame(BuildContext context) => Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GameScreen()),
        (route) => route.isFirst,
      );

  /// The run summary, replacing the game.
  static Future<void> summary(BuildContext context) =>
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const CenteredPage(child: SummaryScreen())));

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
