// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title;
// How to play from Settings and the game's menu.

import 'package:flutter/material.dart';

import '../sim/sim.dart';
import '../theme/tokens.dart';
import 'context_ext.dart';
import 'notebook/notebook_pick.dart';
import 'screens/best_eras_screen.dart';
import 'screens/game_screen.dart';
import 'screens/genes_screen.dart';
import 'screens/how_to_play_screen.dart';
import 'screens/notebook_screen.dart';
import 'screens/origin_pick_screen.dart';
import 'screens/placement_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'widgets/touches_when_shown.dart';

/// What the navigator holds: it doesn't tell.
final class RouteStack extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];

  /// All but the first, the Title.
  List<Route<dynamic>> get between => _routes.skip(1).toList();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _routes[_routes.indexOf(oldRoute!)] = newRoute!;
}

abstract final class Routes {
  static Future<void> game(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));

  static Widget _originPick(BuildContext context) => const TouchesWhenShown(child: OriginPickScreen());

  static Future<void> newRun(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: _originPick));

  static Future<void> placement(BuildContext context) {
    showStartRegions(context.readServices);
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TouchesWhenShown(child: PlacementScreen())));
  }

  /// The run has begun where it was placed: all that led there goes (the
  /// origin pick, the last era's summary and its map), so leaving the game
  /// leads to the Title.
  static void begun(BuildContext context) {
    final navigator = Navigator.of(context);
    final game = ModalRoute.of(context);
    for (final route in navigator.widget.observers.whereType<RouteStack>().single.between) {
      if (route != game) navigator.removeRoute(route);
    }
  }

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
    s.settings.update((v) => v.copyWith(lastOrigin: origin.value, lastDifficulty: difficulty));
    s.controller.newRun(origin, difficulty);
    final navigator = Navigator.of(context)
      ..pushAndRemoveUntil(MaterialPageRoute<void>(builder: _originPick), (route) => route.isFirst);
    // From the navigator: the summary is on its way out.
    return placement(navigator.context);
  }

  /// The field notebook (08 §6.15). What is new is new until this visit.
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
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  static Future<void> howToPlay(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowToPlayScreen()));
}
