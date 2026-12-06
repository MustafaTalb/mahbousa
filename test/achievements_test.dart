import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/achievements/tracker.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/difficulty.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/features/achievements/views/achievements_screen.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/settings/view_models/settings_view_model.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';

import 'helpers/harness.dart';

void main() {
  group('tracker', () {
    test('khashab, mars, free, comeback, robot', () {
      final t = AchievementTracker(vsRobot: true)..newMatch();
      // البطل ورا 0:2، بعدين بيربح بخشب.
      expect(t.onGameEnd(const GameResult(black, WinKind.mars), <int>[0, 2], 5), isEmpty);
      t.newGame();
      final b = BoardState.initial();
      b.pin[5] = white; // انحبس حجر للبطل
      t.onBoard(b);
      final got = t.onGameEnd(const GameResult(white, WinKind.khashab), <int>[5, 2], 5);
      expect(got, containsAll(<Achievement>[Achievement.khashab, Achievement.comeback]));
      expect(got, contains(Achievement.robot));
      expect(got, isNot(contains(Achievement.free)));
    });

    test('jailer needs 3 opponent checkers pinned at once', () {
      final t = AchievementTracker()..newMatch();
      final b = BoardState.initial();
      b.pin[3] = black;
      b.pin[4] = black;
      expect(t.onBoard(b), isEmpty);
      b.pin[9] = black;
      expect(t.onBoard(b), <Achievement>{Achievement.jailer});
    });

    test('ghoula and clock: only a clean match counts', () {
      final g = AchievementTracker(villainId: 'ghoula')..newMatch();
      g.onEaten();
      expect(g.onGameEnd(const GameResult(white, WinKind.normal), <int>[2, 0], 2),
          isNot(contains(Achievement.ghoula)));
      g.newMatch();
      expect(g.onGameEnd(const GameResult(white, WinKind.normal), <int>[2, 0], 2),
          contains(Achievement.ghoula));
      final c = AchievementTracker(villainId: 'abulwaqt')..newMatch();
      c.onTimeout();
      expect(c.onGameEnd(const GameResult(white, WinKind.normal), <int>[2, 0], 2),
          isNot(contains(Achievement.clock)));
    });

    test('two players: only friends, at match end', () {
      final t = AchievementTracker(twoPlayers: true)..newMatch();
      expect(t.onGameEnd(const GameResult(black, WinKind.khashab), <int>[0, 5], 7), isEmpty);
      expect(t.onGameEnd(const GameResult(black, WinKind.mars), <int>[0, 7], 7),
          <Achievement>{Achievement.friends});
    });
  });

  test('story achievements', () {
    expect(storyAchievements(<int>[1, 0, 0, 0, 0, 0, 0, 0], allHard: false),
        <Achievement>{Achievement.enteredHouse});
    expect(storyAchievements(<int>[1, 2, 1, 3, 0, 0, 0, 0], allHard: false),
        <Achievement>{Achievement.enteredHouse, Achievement.halfHouse});
    expect(
        storyAchievements(List<int>.filled(8, 3), allHard: true),
        containsAll(<Achievement>[
          Achievement.leftHouse,
          Achievement.sheikh,
          Achievement.allStars,
        ]));
  });

  test('repository: unlock once, carpenter count, persistence', () async {
    final store = InMemoryKeyValueStore();
    final repo = AchievementsRepository(store);
    await repo.load();
    expect(repo.unlock(<Achievement>[Achievement.mars]), <Achievement>[Achievement.mars]);
    expect(repo.unlock(<Achievement>[Achievement.mars]), isEmpty);
    for (var i = 0; i < 4; i++) {
      expect(repo.addKhashabWin(), isEmpty);
    }
    expect(repo.addKhashabWin(), <Achievement>{Achievement.carpenter});
    final again = AchievementsRepository(store);
    await again.load();
    expect(again.has(Achievement.mars), isTrue);
    expect(again.khashabWins, 5);
  });

  test('story repository: hard wins, cleared by a new story', () async {
    final repo = StoryRepository(InMemoryKeyValueStore());
    await repo.load();
    for (final c in chapters) {
      repo.record(c.id, won: true, stars: 1, hard: true);
    }
    expect(repo.allHard, isTrue);
    repo.reset();
    expect(repo.allHard, isFalse);
  });

  group('level change', () {
    test('taunt: mocking down, challenge up, feminine for yasmin', () {
      final rng = Random(1);
      for (var i = 0; i < 20; i++) {
        final down = levelTaunt(AiLevel.hard, AiLevel.medium, female: false, rng: rng);
        final up = levelTaunt(AiLevel.easy, AiLevel.hard, female: false, rng: rng);
        expect(down, isNotEmpty);
        expect(up, isNot(down));
      }
      final rngA = Random(3);
      final rngB = Random(3);
      expect(levelTaunt(AiLevel.hard, AiLevel.easy, female: true, rng: rngA),
          isNot(levelTaunt(AiLevel.hard, AiLevel.easy, female: false, rng: rngB)));
    });

    test('settings view model changes the story level', () async {
      final store = InMemoryKeyValueStore();
      final settings = SettingsRepository(store);
      await settings.load();
      final story = StoryRepository(store);
      await story.load();
      final vm = SettingsViewModel(settings, story, random: Random(1));
      expect(vm.level, AiLevel.medium);
      expect(vm.setLevel(AiLevel.medium), isNull);
      expect(vm.setLevel(AiLevel.easy), isNotNull);
      expect(story.level, AiLevel.easy);
    });

    test('a story game follows the level live, even mid-match', () async {
      final story = StoryRepository(InMemoryKeyValueStore());
      await story.load();
      story.level = AiLevel.hard;
      final vm = GameViewModel(
        mode: GameMode.vsComputer,
        level: AiLevel.hard,
        target: 2,
        ai: const InlineAiPlayer(),
        story: StoryContext(chapter: chapters[1], hero: characterById('hajji')),
        storyRepo: story,
      );
      expect(vm.level, AiLevel.hard);
      story.level = AiLevel.easy;
      expect(vm.level, AiLevel.easy);
      vm.dispose();
    });
  });

  group('screens', () {
    testWidgets('home: achievements instead of rules', (tester) async {
      final app = await TestApp.create();
      app.achievements.unlock(<Achievement>[Achievement.khashab]);
      await app.pump(tester, const HomeScreen());
      expect(find.byKey(const Key('menu_rules')), findsNothing);
      expect(find.text('1 من ${Achievement.values.length}'), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu_achievements')));
      await tester.pumpAndSettle();
      expect(find.byType(AchievementsScreen), findsOneWidget);
      expect(find.text('خشب!'), findsOneWidget);
      // الغولة لسا ما انغلبت: وصف إنجازها مخفي.
      await tester.scrollUntilVisible(find.byKey(const Key('ach_ghoula')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('سر من أسرار البيت.'), findsWidgets);
    });

    testWidgets('settings: level buttons, taunt, rules', (tester) async {
      final app = await TestApp.create();
      await app.pump(tester, SettingsScreen(taunter: villains[1]));
      await tester.tap(find.byKey(const Key('settings_level_easy')));
      await tester.pumpAndSettle();
      expect(app.story.level, AiLevel.easy);
      expect(find.byKey(const Key('level_taunt')), findsOneWidget);
      await tester.tap(find.byKey(const Key('level_taunt_ok')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('level_taunt')), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const Key('settings_rules')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('settings_rules')));
      await tester.pumpAndSettle();
      expect(find.text('القوانين'), findsWidgets);
    });
  });
}
