# Story mode "البيت" Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A story mode of 7 short duels against original villains, each with a curse, and a hero ability per character.

**Architecture:** Pure-Dart rules for curses/abilities in `lib/domain/story/` (AI decisions behind `AiPlayer` so
they run in the isolate), a `StoryRepository` for progress, and `GameViewModel` glue driven by an optional
`StoryContext`. New story screens under `ui/features/story/`.

**Tech Stack:** Flutter, provider, flutter_test (fakeAsync for timers).

**Spec:** `docs/superpowers/specs/2026-12-02-story-mode-design.md`

## Global Constraints

- Curses/abilities only when `GameViewModel.story != null`; existing tests must stay green unchanged.
- `lib/domain` has no Flutter imports. Spacing in menus from `Sp`. UI strings Levantine Arabic.
- `flutter analyze` 0 issues; `flutter test` green; no `pubspec.lock` committed.
- Story duels never write `SavedMatchRepository`.

## Review Focus

- Hunger eating a checker must keep 15 checkers per side and never land on a blocked mother point (test in Task 2).
- Prayer moves chosen on the view board must be legal on the real board (property test over random positions, Task 3).
- Clock timeout after the turn already ended must not play a move on the villain's turn (token check, Task 6).
- Cube drop must end the game with cube-value points and reach match over correctly (Task 7).
- Leaving a story duel mid-game must not touch the saved quick-play match (Task 8 widget test).

---

### Task 1: Chapters, abilities, stars, repository

**Files:** Create `lib/domain/story/chapter.dart`, `ability.dart`, `stars.dart`, `story_context.dart`,
`lib/data/repositories/story_repository.dart`; modify `lib/domain/models/character.dart` (villains, `laugh`
field), `lib/app.dart` + `lib/main.dart` + `test/helpers/harness.dart` (provide `StoryRepository`).
Test: `test/story_progress_test.dart`.

**Interfaces (produces):**
- `enum Curse { hunger, darkness, cursedDice, clock, bet }`
- `class Chapter { String id; Character villain; String room; Set<Curse> curses; AiLevel level; int target; int rerolls; bool tutorial; String intro; String themeName; }`, `const List<Chapter> chapters` (7, spec table).
- `enum Ability { patience, calculation, daring, prayer }`, `Ability abilityOf(String heroId)`, `int baseUses(Ability)`, `String abilityName(Ability)`, `String abilityDesc(Ability)`, `List<(int,int)> calculationOptions(int d1, int d2)` (each = new (d1,d2)).
- `int starsFor({required List<int> score, required bool hadBigWin})` (0 if hero lost).
- `class StoryContext { Chapter chapter; Character hero; Ability ability; int usesPerGame; }`
- `StoryRepository(KeyValueStore)`: `load()`, `String? heroId`, `set heroId`, `int stars(String chapterId)`, `int losses(String)`, `bool unlocked(int index)`, `void record(String chapterId, {required bool won, required int stars})`, `int extraUses(String chapterId)` (1 when losses >= 3).

- [ ] Tests: `starsFor([2,0], hadBigWin:false)==2`, `([2,1],false)==1`, `([2,1],true)==3`, `([1,2],true)==0`; calculationOptions(1,6) == [(2,6),(1,5)] (no 0, no 7) and (3,3) gives [(4,3),(2,3)]; repository: unlocked(0) true, unlocked(1) false until record(ch1, won, 1); stars keep max; 3 losses -> extraUses 1; persists across a new repository on the same store; `abilityOf` for the 4 heroes.
- [ ] Implement, run `flutter test test/story_progress_test.dart`, commit.

### Task 2: Hunger and darkness (pure)

**Files:** `lib/domain/story/hunger.dart`, `darkness.dart`; test `test/story_curses_test.dart`.

**Interfaces:** `class HungerTracker { Map<int,int> counts; int eaten; static const maxEaten = 2, turns = 3; ({BoardState board, List<int> eatenAt}) afterVillainTurn(BoardState s, {int hero = white}); Map<int,int> turnsLeft(); Map<String,dynamic> toJson(); }`.
`Set<int> darkPoints(BoardState s, {int hero = white, int radius = 3})` = points whose top is the villain and no hero checker (top or pinned) within `radius`.

- [ ] Tests: pinned hero checker eaten on the 3rd villain turn, goes to 23, totals 15/15, pin cleared; counter dropped if pin released; mother point blocked by villain -> not eaten, still counted (eaten next time it is free); at most 2 per tracker; turnsLeft shows 3-2-1; darkPoints on the initial board == {0} (black on 0, white on 23); a black checker 2 points from a white one is visible.
- [ ] Implement, test, commit.

### Task 3: Prayer, cursed dice, cube, win chance (pure + AiPlayer)

**Files:** `lib/domain/story/prayer.dart`, `cursed_dice.dart`, `cube.dart`; modify `lib/domain/game/resign.dart`
(`double estimateWinChance(BoardState, int toMove, int forPlayer, Random, {int rollouts = 60})`),
`ai_player.dart` (`Future<bool> wantsReroll(BoardState, int player, int d1, int d2, int seed)`,
`Future<double> winChance(BoardState, int toMove, int forPlayer, int seed)`). Test `test/story_ai_test.dart`.

**Interfaces:** `BoardState shieldedView(BoardState s, int hero)`, `Set<int> shieldedPoints(BoardState, int hero)`;
`bool shouldReroll(BoardState s, int p, int d1, int d2, {double margin = 25})`;
`class Cube { int value = 1; int owner = none; bool canDouble(int p); void take(int taker); }` (max 4);
`const double cubeDoubleAt = 0.70, cubeTakeAt = 0.25`.

- [ ] Tests: for 200 random positions (random play from initial with seed), every turn from `allTurns(shieldedView(s, white), black, ...)` applied to the real board is legal there and pins no shielded point; shouldReroll true for a position where the roll is clearly bad (black blocked, roll 6-6 with no moves) and false for a winning khashab roll; Cube: centred both can double, after take only taker, never above 4; estimateWinChance ~1 for a position black is about to bear off everything vs white all at start.
- [ ] Implement, test, commit.

### Task 4: GameViewModel story core (names, scoring, recording, tutorial, hunger, darkness)

**Files:** modify `game_view_model.dart`; test `test/story_vm_test.dart`.

**Interfaces:** ctor params `StoryContext? story`, `StoryRepository? storyRepo`; getters `bool get isStory`,
`Set<int> get hiddenPoints` (darkness, empty otherwise), `Map<int,int> get hungerMarks`; `GameEventType.eaten`;
`int? starsEarned` (set at match over); story names in `playerName/matchWinnerText/resultSubtitle` (villain name).
At match over: `storyRepo.record(chapter.id, won:..., stars:...)`.

- [ ] Tests (scripted `AiPlayer` fake + seeded Random): story VM with target 1 reaches matchOver and records stars;
  hunger: VM with a crafted board via test hook `debugSetBoard` eats after 3 villain turns and emits `eaten`;
  vs computer without story unchanged (existing tests).
- [ ] Implement, test, commit.

### Task 5: Abilities in the VM

**Interfaces:** `int abilityLeft`, `bool get canUseAbility`, `void usePatience()`, `List<(int,int)> get calculationChoices`,
`void useCalculation(int d1, int d2)`, `void rollWithDaring(int value)`, `void usePrayer()`, `bool prayerActive`,
`Set<int> get shieldedPoints`. Dice abilities: no auto-play of forced turns while uses left; no-move turn waits 2500 ms.

- [ ] Tests: patience changes dice (seeded) and decrements; unavailable after a move; calculation applies option and
  recomputes allowed; daring forces one die; prayer: during the AI turn the AI receives the shielded view (fake AI
  records the board it was given) and no hero blot is pinned; uses reset next game; extra use after 3 losses.
- [ ] Implement, test, commit.

### Task 6: Cursed dice and clock in the VM

**Interfaces:** `int rerollsLeft`; `int clockSeq`, `int clockMs` (duration of the running countdown, 0 = none).
- [ ] Tests (fakeAsync): fake AI `wantsReroll` true -> dice rolled twice, rerollsLeft decremented, stops at 0;
  clock: no tap for 15.4 s -> one move played automatically; after the turn passes no move is played for the hero.
- [ ] Implement, test, commit.

### Task 7: Bet (cube) in the VM

**Interfaces:** `Cube cube`; `bool get canDouble`; `void offerDouble()` (hero), `int? cubeOffer` (villain offers
value), `void acceptDouble()`, `void dropDouble()`; scoring `score += r.points * cube.value`.
- [ ] Tests: hero doubles, fake winChance 0.1 -> villain drops, hero wins 1 point (cube 1) ; winChance 0.5 -> take,
  cube 2 owned by black, a later normal win gives 2; villain offers when winChance 0.8, hero drops -> villain +cube.
- [ ] Implement, test, commit.

### Task 8: Story UI

**Files:** `ui/features/story/views/story_screen.dart`, `chapter_intro_screen.dart`,
`ui/features/story/view_models/story_view_model.dart`; game widgets `ability_button.dart`, `cube_controls.dart`,
`clock_ring.dart`; modify `game_screen.dart` (story param, hidden/shielded/hunger to painter, ability, cube,
clock, eaten event), `board_painter.dart` (`hidden`, `shielded`, `hungerMarks`), `side_panel.dart`,
`result_overlay.dart` (stars + "رجوع للبيت"/"عيد"), `home_screen.dart` ("القصة").
Test: `test/story_flow_test.dart`.
- [ ] Widget tests: home -> القصة -> hero picker -> rooms; locked room not tappable; room 1 -> intro -> duel shows
  ability button; back from the duel leaves `savedMatch.data` unchanged.
- [ ] Implement, analyze, test, commit.

### Task 9: Villain lines, voices settings, avatars fallback, docs

- [ ] lines.json: 7 villains x (pinned, gloat, khashab_win, khashab_lose, double, win, lose) + `characters` entries
  (edge + gemini voice and style). CLAUDE.md code map + rules note for story mode.
- [ ] Art: `tool/make_boss_art.py` (Cloudflare flux-2-klein, base + 5 expression edits, 4:3) once the token is available
  in this environment; license note (Apache 2.0 weights) in CLAUDE.md.
- [ ] Commit, push branch.

## Follow-up (separate plan, after villain art)

Villain boards as rewards, the optional puzzles between rooms.
