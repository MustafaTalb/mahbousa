# Architecture refactor: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the app to Flutter's MVVM + Repository architecture with DI, no behaviour change.
**Architecture:** see spec. **Tech stack:** Flutter, provider, flutter_lints.
**Spec:** `docs/superpowers/specs/2026-12-01-architecture-design.md`

## Global Constraints
- Behaviour/visuals unchanged; every existing test keeps passing (rewired, same assertions).
- Domain (`lib/domain/game/**`) imports no Flutter.
- No static mutable state in lib/ (const data allowed).

## Review Focus
- Audio settings changes still apply instantly to music volume/on-off.
- Saved match still written on every change and cleared at match end.
- Demon laugh still plays once per launch, not per home rebuild.
- Last chosen board/characters still remembered (now persisted).
- App pause/resume still pauses/resumes menu music.

### Task 1: Domain layer + AiPlayer
Files: move `lib/game/engine.dart`, `lib/game/ai.dart` → `lib/domain/game/`; create `ai_player.dart`;
`lib/domain/models/character.dart`, `voice_line.dart` (roster moves out of `characters/characters.dart`).
Produces: `abstract interface class AiPlayer { Future<TurnOption> choose(BoardState s, int p, List<int> dice, AiLevel level, int seed); }`,
`IsolateAiPlayer`, `InlineAiPlayer`. Character colours: `int skin, bg`.
- [ ] tests: `test/ai_player_test.dart` (inline == chooseTurn with same seed); run → fail; implement; all tests pass; commit.

### Task 2: Data layer (services + repositories)
Files: `lib/data/services/{key_value_store,audio_engine}.dart`, `lib/data/repositories/{settings,saved_match,lines,audio}_repository.dart`.
Produces: `SettingsRepository(store)` (ChangeNotifier: `AudioSettings settings`, `update(AudioSettings)`, `int lastTheme`, `List<int> lastPicks`, `Future<void> load()`),
`SavedMatchRepository(store)` (`Map? data`, `ValueListenable<String?> summary`, `save(Map?)`, `clear()`, `load()`),
`LinesRepository(bundle)` (`load()`, `VoiceLine? pick(String character, String event)`),
`AudioRepository(engine, settings)` (`init()`, `play(Sound)`, `voice(String)`, `setInGame(bool)`, `appPaused()`, `appResumed()`).
- [ ] tests `test/repositories_test.dart` first (fail), implement, pass, commit.

### Task 3: Wire DI, remove singletons, GameViewModel
Files: `lib/main.dart`, `lib/app.dart`, every screen; `match_controller.dart` → `ui/features/game/view_models/game_view_model.dart`
(`GameViewModel({required mode, level, target, required SavedMatchRepository savedMatch, required AiPlayer ai, Map? resume, Random? rng})`;
saves through the repository; `onSave` removed). `test/helpers/harness.dart` (`pumpApp(tester, Widget, {fakes})`).
- [ ] rewire tests to the harness (same assertions) → run (fail until wired) → implement → all pass → commit.

### Task 4: Feature folders + split big files + view models
Move UI files into `ui/core` and `ui/features/*` per spec; split game screen and board painter;
add `HomeViewModel`, `PlayViewModel`, `SettingsViewModel`, `ThemePickerViewModel`, `CharacterPickerViewModel`.
- [ ] view-model unit tests first; move + split; all tests pass; commit.

### Task 5: Lints, docs, release
`analysis_options.yaml` (flutter_lints + rules), fix; CLAUDE.md code map + rules; push; CI green.
