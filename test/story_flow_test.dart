import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/scenes.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/play/views/play_screen.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';
import 'package:mahbousa/ui/features/story/views/chapter_intro_screen.dart';
import 'package:mahbousa/ui/features/story/views/cutscene_screen.dart';
import 'package:mahbousa/ui/features/story/views/story_screen.dart';

import 'helpers/harness.dart';

late TestApp app;

Future<void> _go(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
}

Future<StoryRepository> _repo() async {
  final r = StoryRepository(InMemoryKeyValueStore());
  await r.load();
  return r;
}

void main() {
  setUp(() async {
    app = await TestApp.create();
  });

  testWidgets('home -> story -> level -> hero -> prologue -> chapter 1 -> duel, nothing saved',
      (tester) async {
    await app.pump(tester, const HomeScreen());
    await _go(tester, 'menu_play');
    await _go(tester, 'play_story');
    // أول شي المستوى، وبعدين الأبطال
    expect(find.byKey(const Key('hero_hajji')), findsNothing);
    expect(find.text('شيخ الطاولة'), findsOneWidget);
    await _go(tester, 'level_easy');
    expect(app.story.level, AiLevel.easy);
    expect(find.byKey(const Key('hero_hajji')), findsOneWidget);

    await _go(tester, 'hero_nimer');
    expect(app.story.heroId, 'nimer');
    // مافي شاشة غرف قبل ما تخلص القصة: دغري على مشهد البداية.
    expect(find.byType(CutsceneScreen), findsOneWidget);
    expect(find.byKey(const Key('room_diwan')), findsNothing);

    await _go(tester, 'cutscene_skip');
    expect(app.story.seen('prologue'), isTrue);
    expect(find.byType(ChapterIntroScreen), findsOneWidget);

    await _go(tester, 'chapter_start');
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(game.story?.chapter.id, 'diwan');
    expect(game.level, AiLevel.easy, reason: 'every villain plays at the chosen level');
    expect(game.onStoryContinue, isNotNull);
    expect(find.byKey(const Key('ability_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('اللعب واقف'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pause_exit')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    // رجع على شاشة اختيار المود اللي دخل منها.
    expect(find.byType(PlayScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('cutscene: taps finish the line, then go through the pictures to the next screen',
      (tester) async {
    app.story.heroId = 'hajji';
    await app.pump(tester, storyFlowScreen(app.story));
    expect(find.byType(CutsceneScreen), findsOneWidget);
    final n = scenesBefore['diwan']!.panels.length;
    for (var i = 0; i < n * 2; i++) {
      await tester.tapAt(const Offset(400, 300));
      await tester.pump(const Duration(milliseconds: 1200));
    }
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(ChapterIntroScreen), findsOneWidget);
  });

  test('flow: hero, scene before each chapter once, epilogue, then the rooms', () async {
    final r = await _repo();
    expect(storyFlowScreen(r), isA<StoryScreen>());
    r.heroId = 'fahad';
    expect((storyFlowScreen(r) as CutsceneScreen).scene.id, 'prologue');
    r.markSeen('prologue');
    expect((storyFlowScreen(r) as ChapterIntroScreen).story.chapter.id, 'diwan');
    r.record('diwan', won: true, stars: 1);
    expect((storyFlowScreen(r) as CutsceneScreen).scene.id, 'kitchen');
    for (final c in chapters) {
      r.record(c.id, won: true, stars: 2);
    }
    expect(r.finished, isTrue);
    expect((storyFlowScreen(r) as CutsceneScreen).scene.id, 'epilogue');
    r.markSeen('epilogue');
    expect(storyFlowScreen(r), isA<StoryScreen>());
  });

  test('the final boss stays secret until you reach him', () {
    for (final c in chapters.take(chapters.length - 1)) {
      expect(c.intro.ar.contains('شيطان') || c.intro.en.contains('Demon'), isFalse, reason: c.id);
      final scene = scenesBefore[c.id];
      for (final p in scene?.panels ?? const <ScenePanel>[]) {
        expect(p.text.ar.contains('شيطان') || p.text.en.contains('Demon'), isFalse,
            reason: p.image);
      }
    }
    expect(scenesBefore.keys.toSet(), <String>{for (final c in chapters) c.id});
  });

  test('every scene picture has a prompt for the art generator', () {
    final j = jsonDecode(File('tool/story_scenes.json').readAsStringSync()) as Map<String, dynamic>;
    final prompts = (j['panels'] as Map<String, dynamic>).keys.toSet();
    final images = <String>{
      for (final s in allScenes)
        for (final p in s.panels) p.image.split('/').last.replaceAll('.webp', ''),
    };
    expect(images, prompts);
  });

  testWidgets('after the story the rooms are open for replay', (tester) async {
    app.story.heroId = 'hajji';
    for (final c in chapters) {
      app.story.record(c.id, won: true, stars: 1);
    }
    app.story.markSeen('epilogue');
    await app.pump(tester, storyFlowScreen(app.story));
    expect(find.byType(StoryScreen), findsOneWidget);
    await _go(tester, 'room_kitchen');
    final intro = tester.widget<ChapterIntroScreen>(find.byType(ChapterIntroScreen));
    expect(intro.replay, isTrue);
  });
}
