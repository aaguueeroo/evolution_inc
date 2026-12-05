# Evolution Inc

A GUI-heavy strategy sim (think Plague Inc / Democracy 4) built with
Flutter + [Flame](https://flame-engine.org). Weekend side project.

## Stack

- Flutter 3.44 (stable), Dart 3.12
- Flame 1.38 (`flame` from pub.dev)
- Targets: iOS and Android

## Run

```bash
flutter pub get
open -a Simulator        # or start an Android emulator
flutter run
```

To run on a physical iPhone, open `ios/Runner.xcworkspace` in Xcode once and
pick your team under Runner > Signing & Capabilities.

## Structure

- `lib/main.dart` - Flutter app; hosts the `GameWidget` and its overlays
- `lib/game/` - Flame game (game loop, rendered scene, game state)
- `lib/ui/` - Flutter overlays drawn on top of the game (HUD, panels, menus)
- `docs/GAME_PLAN.md` - MVP game plan: concept, parameters, scope, phases and team
- `wiki/` - design knowledge base (vision, confirmed decisions, open questions)
