import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/play/views/play_screen.dart';
import 'package:mahbousa/ui/features/play/views/quick_match_screen.dart';
import 'package:mahbousa/ui/features/setup/views/theme_picker_screen.dart';
import 'package:mahbousa/ui/features/story/views/story_screen.dart';

import 'helpers/harness.dart';

late TestApp app;

Future<void> _pumpHome(WidgetTester tester,
        {Size size = const Size(2400, 1080), double dpr = 2.5}) =>
    app.pump(tester, const HomeScreen(), size: size, dpr: dpr);

Future<void> _go(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() async {
    app = await TestApp.create();
  });

  testWidgets('home: no story yet -> no continue button; play opens the mode screen',
      (tester) async {
    await _pumpHome(tester);
    expect(find.byKey(const Key('menu_continue_story')), findsNothing);
    expect(find.byKey(const Key('menu_story')), findsNothing);
    await _go(tester, 'menu_play');
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(find.byKey(const Key('play_story')), findsOneWidget);
    expect(find.byKey(const Key('play_friend')), findsOneWidget);
    expect(find.byKey(const Key('play_quick')), findsOneWidget);
  });

  testWidgets('home: story started -> "continue story" with the current room', (tester) async {
    app.story.heroId = 'nimer';
    app.story.record('diwan', won: true, stars: 1);
    await _pumpHome(tester);
    expect(find.byKey(const Key('menu_continue_story')), findsOneWidget);
    expect(find.text('الغولة • المطبخ'), findsOneWidget);
  });

  testWidgets('quick match: robot at the hardest level, match length carried', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_quick');
    expect(find.byType(QuickMatchScreen), findsOneWidget);
    await _go(tester, 'len_7');
    await _go(tester, 'quick_robot');
    final picker = tester.widget<CharacterPickerScreen>(find.byType(CharacterPickerScreen));
    expect(picker.opponent.id, 'robot');
    expect(picker.level, AiLevel.hard);
    expect(picker.target, 7);
    expect(picker.mode, GameMode.vsComputer);
  });

  testWidgets('quick match: villains open after you beat them; the final boss never shows',
      (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_quick');
    expect(find.byKey(const Key('quick_shaitan')), findsNothing);
    if (PlayViewModel.unlockAllForTesting) {
      // temporary: every villain is open for the owner's testing
      expect(find.text('الخيال'), findsOneWidget);
    } else {
      await _go(tester, 'quick_khayal');
      expect(find.byType(CharacterPickerScreen), findsNothing);
      expect(find.text('كمّل القصة لتفتح هالخصم'), findsOneWidget);
      // locked villains stay hidden: no name on the card
      expect(find.text('الخيال'), findsNothing);
    }

    app.story.record('diwan', won: true, stars: 2);
    await tester.pump();
    await _go(tester, 'quick_khayal');
    final picker = tester.widget<CharacterPickerScreen>(find.byType(CharacterPickerScreen));
    expect(picker.opponent.id, 'khayal');
    expect(picker.level, AiLevel.medium);
    expect(picker.theme.name, 'ديوان الخيال');
    expect(picker.chapter?.id, 'diwan'); // his curses come along
  });

  testWidgets('two players: same phone opens the board picker, online is locked', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_friend');
    await _go(tester, 'len_3');
    await _go(tester, 'play_online');
    expect(find.text('الأونلاين جاي قريبًا'), findsOneWidget);
    await _go(tester, 'play_same_phone');
    final picker = tester.widget<ThemePickerScreen>(find.byType(ThemePickerScreen));
    expect(picker.mode, GameMode.twoPlayers);
    expect(picker.target, 3);
  });

  testWidgets('story card: new story goes straight in; a started one asks continue or new',
      (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_story');
    expect(find.byType(StoryScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(StoryScreen))).pop();
    await tester.pump(const Duration(milliseconds: 600));

    app.story.heroId = 'hajji';
    app.story.record('diwan', won: true, stars: 3);
    await _go(tester, 'play_story');
    expect(find.text('وقفت عند: الغولة • المطبخ'), findsOneWidget);
    await _go(tester, 'dialog_قصة جديدة');
    await _go(tester, 'dialog_لا');
    expect(app.story.heroId, 'hajji');

    await _go(tester, 'play_story');
    await _go(tester, 'dialog_قصة جديدة');
    await _go(tester, 'dialog_بلّش من جديد');
    expect(app.story.heroId, isNull);
    expect(app.story.stars('diwan'), 0);
    expect(find.byType(StoryScreen), findsOneWidget);
  });

  testWidgets('menu screens fit a small landscape phone', (tester) async {
    app.story.heroId = 'hajji';
    await _pumpHome(tester, size: const Size(1280, 640), dpr: 2.0);
    expect(tester.takeException(), isNull);
    await _go(tester, 'menu_play');
    expect(tester.takeException(), isNull);
    await _go(tester, 'play_quick');
    expect(tester.takeException(), isNull);
    await _go(tester, 'quick_robot');
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving a game started from the new flow goes back to the home menu',
      (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_quick');
    await _go(tester, 'quick_robot');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsOneWidget);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    expect(find.byType(CharacterPickerScreen), findsNothing);
    expect(find.byType(PlayScreen), findsNothing);
    // جملة ترحيب روبو ومؤقتاتها (بتتجاهل إذا الشاشة انسكّرت).
    await tester.pump(const Duration(seconds: 8));
  });
}
