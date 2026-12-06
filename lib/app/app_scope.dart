// The app's composition root (architecture §13.1): everything wired once,
// handed down with an InheritedWidget, injected by constructor.

import 'package:flutter/widgets.dart';

import '../sim/sim.dart';
import 'game_controller.dart';
import 'persistence/repositories.dart';
import 'services.dart';
import 'settings.dart';

/// The selected region on the map (architecture §13.4): set by the map,
/// read by sheets. Lives in the app layer so the map and the screens never
/// import each other.
final class SelectionController extends ValueNotifier<RegionId?> {
  SelectionController() : super(null);
}

final class AppServices {
  AppServices({
    required this.content,
    required this.controller,
    required this.settings,
    required this.saves,
    required this.leaderboard,
    required this.clock,
    this.mapBuilder,
  });

  final ContentCatalog content;
  final GameController controller;
  final SettingsController settings;
  final SaveRepository saves;
  final LeaderboardRepository leaderboard;
  final Clock clock;
  final SelectionController selection = SelectionController();

  /// Builds the world map (lib/game), injected by main.dart so lib/ui never
  /// imports lib/game.
  final WidgetBuilder? mapBuilder;
}

final class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'no AppScope above this widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => !identical(services, oldWidget.services);
}
