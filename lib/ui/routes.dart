// Navigation (05 §3): Title → Origin pick → Start placement → Game → Run
// summary; Best eras and Settings from the Title.

import 'package:flutter/material.dart';

import 'context_ext.dart';
import 'screens/game_screen.dart';
import 'screens/pending_screen.dart';

abstract final class Routes {
  static Future<void> game(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));

  static Future<void> newRun(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.originTitle)));

  static Future<void> leaderboard(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.leaderboardTitle)));

  static Future<void> settings(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (c) => PendingScreen(title: c.l10n.settingsTitle)));
}
