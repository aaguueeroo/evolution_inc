// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title.

import 'package:flutter/material.dart';

import '../sim/sim.dart';
import '../theme/tokens.dart';
import 'context_ext.dart';
import 'notebook/notebook_pick.dart';
import 'screens/best_eras_screen.dart';
import 'screens/game_screen.dart';
import 'screens/genes_screen.dart';
import 'screens/notebook_screen.dart';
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

  /// The run summary, replacing the game, which it dims: its background
  /// follows the route's animation, and the rest comes in on its own.
  static Future<void> summary(BuildContext context) => Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const SummaryScreen(),
          transitionDuration: context.reduceMotion ? Duration.zero : AppMotion.slow,
        ),
      );

  /// A new era as the last one, straight to where life begins; back from
  /// there leads to the origin pick.
  static Future<void> again(BuildContext context, OriginId origin, Difficulty difficulty) {
    final s = context.readServices;
    s.settings.update((v) => v.copyWith(lastOrigin: origin.value));
    s.controller.newRun(origin, difficulty);
    final navigator = Navigator.of(context)
      ..pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const CenteredPage(child: OriginPickScreen())),
        (route) => route.isFirst,
      );
    return navigator.push(MaterialPageRoute(builder: (_) => const PlacementScreen()));
  }

  /// The field notebook. What is new is new until this visit.
  static Future<void> notebook(BuildContext context, {NotebookOpening opening = const OpenOnNews()}) {
    final view = context.readServices.notebook.openNotebook();
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => NotebookScreen(view: view, opening: opening)));
  }

  static Future<void> leaderboard(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BestErasScreen()));

  /// The gene trees over the game, on [gene] or [tree] if given.
  static Future<void> genes(BuildContext context, {TreeId? tree, GeneId? gene}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => GenesScreen(tree: tree, gene: gene)));

  static Future<void> settings(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CenteredPage(child: SettingsScreen())));
}
