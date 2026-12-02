import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/story/views/chapter_intro_screen.dart';
import 'package:mahbousa/ui/features/story/views/story_screen.dart';

import 'helpers/harness.dart';

late TestApp app;

Future<void> _go(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() async {
    app = await TestApp.create();
  });

  testWidgets('home -> story -> hero -> rooms -> intro -> duel with an ability, nothing saved', (tester) async {
    final saved = <String, dynamic>{'keep': 'me'};
    app.savedMatch.save(saved);
    await app.pump(tester, const HomeScreen());
    await _go(tester, 'menu_story');
    expect(find.byType(StoryScreen), findsOneWidget);
    expect(find.byKey(const Key('hero_hajji')), findsOneWidget);

    await _go(tester, 'hero_nimer');
    expect(app.story.heroId, 'nimer');
    expect(find.byKey(const Key('room_diwan')), findsOneWidget);

    // المطبخ مقفول لحتى تربح الديوان.
    await _go(tester, 'room_kitchen');
    expect(find.byType(ChapterIntroScreen), findsNothing);

    await _go(tester, 'room_diwan');
    expect(find.byType(ChapterIntroScreen), findsOneWidget);
    await _go(tester, 'chapter_start');
    expect(find.byType(GameScreen), findsOneWidget);
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(game.story?.chapter.id, 'diwan');
    expect(game.target, 1);
    expect(find.byKey(const Key('ability_button')), findsOneWidget);

    // رجوع من الدق: الشوط المحفوظ (اللعب العادي) ما بيتغيّر.
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(StoryScreen), findsOneWidget);
    expect(app.savedMatch.data, saved);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a won chapter unlocks the next room', (tester) async {
    app.story.heroId = 'hajji';
    app.story.record('diwan', won: true, stars: 2);
    await app.pump(tester, const StoryScreen());
    await _go(tester, 'room_kitchen');
    expect(find.byType(ChapterIntroScreen), findsOneWidget);
    expect(find.textContaining('الجوع'), findsWidgets);
  });
}
