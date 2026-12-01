# Architecture refactor: Flutter's recommended MVVM + Repository: design

Approved by the owner in chat on 2026-12-01.

## Why
The owner wants a known, professional architecture (not ad hoc), clean and scalable code.
Today: static singletons (`AppSettings`, `SavedMatch`, `Sfx`, `Music`, `CharacterLines`), a 780-line
controller, a 1065-line game screen and a 1400-line painter, globals for last picks, minimal lints.

## Approach (picked)
Flutter team's official app architecture guide (docs.flutter.dev/app-architecture, Compass sample):
- **UI layer, MVVM**: views (widgets) + view models (`ChangeNotifier`), grouped by feature.
- **Data layer**: services (wrap plugins: shared_preferences, audioplayers, asset bundle) and
  repositories (single source of truth, expose domain models / listenables).
- **Domain layer**: the pure-Dart game (rules, AI) and domain models.
- **DI**: `provider` at the root; view models get repositories through constructors.

Rejected: Clean Architecture + BLoC (heavy boilerplate, full state rewrite), Riverpod (codegen,
different model from the existing ChangeNotifier code), go_router (no deep links needed; navigation
stays on `Navigator`, triggered from views only).

## Goals
- No static mutable singletons. Everything injectable; fakes in tests (in-memory store, silent audio,
  inline AI).
- Files with one responsibility; the big game screen and painter split into focused widgets/painters.
- Stricter lints (`flutter_lints` + extra rules), analyzer clean of warnings.
- Behaviour and visuals unchanged. All existing tests keep passing (updated for the new wiring);
  new unit tests for repositories and view models.

## Non-goals
No feature changes, no new screens, no visual changes, no state-management library swap.

## Structure
```
lib/
  main.dart                 bootstrap: build services + repositories, runApp(providers + app)
  app.dart                  MahbousaApp: MaterialApp, RTL, lifecycle -> AudioRepository
  domain/
    game/engine.dart        rules (unchanged, pure Dart)
    game/ai.dart            evaluation + search (unchanged)
    game/ai_player.dart     AiPlayer interface; IsolateAiPlayer (app), InlineAiPlayer (tests)
    models/character.dart   Character (colours as ARGB ints), Mood, roster (characters, demons, demonFor)
    models/voice_line.dart
  data/
    services/key_value_store.dart      KeyValueStore + SharedPreferencesStore + InMemoryKeyValueStore
    services/audio_engine.dart         AudioEngine + AudioPlayersEngine + SilentAudioEngine
    repositories/settings_repository.dart   AudioSettings model, last board / last picks, persisted
    repositories/saved_match_repository.dart
    repositories/lines_repository.dart      reads assets/data/lines.json via AssetBundle
    repositories/audio_repository.dart      Sound enum; effects, voices, menu music (uses settings)
  ui/
    core/theme/             board_theme.dart, menu_theme.dart, spacing.dart
    core/widgets/           avatar.dart, menu_item.dart, menu_header.dart
    features/home/          views/home_screen.dart, view_models/home_view_model.dart, widgets/menu_scene.dart
    features/play/          views/play_screen.dart, view_models/play_view_model.dart
    features/demon_pick/    views/demon_pick_screen.dart
    features/setup/         theme picker + character picker views and view models
    features/settings/      views + view model
    features/game/          view_models/game_view_model.dart (was MatchController),
                            views/game_screen.dart, widgets/{side_panel, player_card, slap_hand,
                            result_overlay, speech_bubble, candle_flicker}.dart,
                            widgets/board/{board_geometry, board_background_painter, board_painter, dice}.dart
```

## Rules for future code (go into CLAUDE.md)
- Views never touch services/repositories directly except through their view model or `context.read`
  at route construction. View models never import Flutter widgets (only foundation).
- New persistent data = a repository over `KeyValueStore`. New plugin = a service behind an interface.
- Domain stays pure Dart.

## Tests
- Existing suites updated to build screens through a shared test harness with fakes.
- New: SettingsRepository, SavedMatchRepository, LinesRepository, AudioRepository (with a recording
  fake engine), PlayViewModel/HomeViewModel basics.
