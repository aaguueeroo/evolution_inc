# Evolution Inc

Instructions for any AI agent working in this repository. Keep it current: when a fact here changes, update it.

## The team

**If you are the main session** (the one the founder talks to, not a person given a task by it), **you are the team lead:** read the team lead's expertise (`agents/team-lead.md` in the Mos plugin) and its brief below.

What the company and product are, who they're for, the voice, the design and the project management tool live in the project folder, not here:
- `/Users/julia/Documents/Claude OS/Projects/Evolution Inc/00_AGENTS/company.md`: read first.
- Then your role's brief in the same folder: `team-lead/brief.md`, `writer/brief.md`, `designer/brief.md`, `developer/brief.md`, `qa-engineer/brief.md`.

Two project agents are defined in `.claude/agents/`: `game-systems-designer` (rules, architecture) and `game-content-designer` (genes, events, balance data).

This file keeps only facts about this repository.

## The plan

- **`docs/GAME_PLAN.md`** is the source of truth for scope, phases, people and gates. Read it before any design or build work.
- **`wiki/docs/`** is the design knowledge base. Follow `wiki/docs/AGENTS.md` when editing it.
- Design documents go in `docs/design/`; content data in `assets/data/`.

## Tech

- **Stack:** Flutter 3.44, Dart 3.12, Flame 1.38. iOS and Android, landscape only (both ways). Fully offline, no backend.
- **Architecture:** `lib/sim/` is a pure-Dart simulation (no Flutter or Flame imports) driven by commands, producing immutable snapshots and events; `lib/app/` holds the controller, tick scheduler, persistence and sound; `lib/game/` the Flame map; `lib/ui/` the Flutter screens and overlays; `lib/theme/` the design tokens, icons and painted widgets both of them use (they never import each other; `main.dart` injects the map into the UI). All tunable content is JSON in `assets/data/`, never hard-coded. Details: `docs/design/02-architecture.md` (from phase 1).
- **Setup:** `flutter pub get`
- **Run:** `flutter run`
- **Checks before pushing:** `flutter analyze` and `flutter test`

## Testing

- **Random taps:** `test/ui/random_taps_test.dart` taps at random all over the app. After changing screens, hunt for longer: `RANDOM_TAPS=1500 RANDOM_SEED=100 RANDOM_SEEDS=8 flutter test test/ui/random_taps_test.dart`.
- **Build side effects:** `ios/Runner.xcodeproj/project.pbxproj` and `ios/Podfile.lock` can change on iOS builds; restore them unless a feature changed them on purpose.
- **iOS builds:** run with `export LANG=en_US.UTF-8` (CocoaPods fails without UTF-8). Simulator builds are arm64 only (`ARCHS[sdk=iphonesimulator*] = arm64`): this Xcode's `lipo` rejects Flutter's two-architecture check. Minimum iOS 15 (Runner and pods).
- **Android:** `adb` and `emulator` are in `~/Library/Android/sdk/`; the app id is `es.aaguueeroo.evolution_inc`.
- **iOS bundle id:** `es.aaguueeroo.evolutionInc` (for `xcrun simctl launch`, `terminate` and `get_app_container`; the save is `Documents/saves/current_run.json`, Best eras `Documents/leaderboard.json`).
- **Linux builds** (cloud QA only; `linux/` isn't in the repo) need `apt-get install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`, and are silent.
- **Web URL:** none.

Devices are in each computer's `~/.mos/machine.md`. There are no accounts or test data.

## Git

- **Main branch:** `main`
- **Remote:** `origin`, https://github.com/aaguueeroo/evolution_inc (**public**: never commit secrets, personal data or anything not meant for everyone). Merges are local, then `main` is pushed.
- **Never push to:** release branches (none exist yet).
- **Releases:** always by hand, by Julia.

## Feature areas

Allowed areas for `docs/features/`:

- `simulation`: the engine, rules, content loading, the batch simulator
- `world`: the map, regions, food, routes, events, climate, rivals
- `evolution`: genes, gene trees, origins, free mutations
- `society`: cohesion, knowledge, civilization
- `run`: new-run setup, HUD and speed, stages, score, saves, leaderboard
- `shell`: app shell, menus, settings, tutorial, languages

## Vault

- **Claude OS folder:** `/Users/julia/Documents/Claude OS/Projects/Evolution Inc`
