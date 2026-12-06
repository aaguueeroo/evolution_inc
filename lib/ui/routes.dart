// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title.

import 'package:flutter/material.dart';

import 'context_ext.dart';
import 'screens/game_screen.dart';
import 'screens/origin_pick_screen.dart';
import 'screens/pending_screen.dart';
import 'screens/placement_screen.dart';

abstract final class Routes {
  static Future<void> game(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));

  static Future<void> newRun(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OriginPickScreen()));

  static Future<void> placement(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlacementScreen()));

  /// The run has begun: the game replaces the setup screens, over the Title.
  static Future<void> startGame(BuildContext context) => Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GameScreen()),
        (route) => route.isFirst,
      );

  /// The run summary (summary-and-leaderboard), replacing the game.
  static Future<void> summary(BuildContext context) => Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.summaryScore)),
      );

  static Future<void> leaderboard(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.leaderboardTitle)));

  static Future<void> settings(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.settingsTitle)));
}
