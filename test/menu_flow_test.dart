import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';
import 'package:mahbousa/ui/features/demon_pick/views/demon_pick_screen.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/play/views/play_screen.dart';
import 'package:mahbousa/ui/features/setup/views/theme_picker_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpHome(WidgetTester tester, {Size size = const Size(2400, 1080), double dpr = 2.5}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
  ));
  await tester.pump();
}

Future<void> _go(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SavedMatch.load();
  });

  testWidgets('play -> demon -> three demons -> character picker', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(find.byKey(const Key('len_5')), findsOneWidget);

    await _go(tester, 'play_demon');
    expect(find.byType(DemonPickScreen), findsOneWidget);
    expect(find.text('العفريت'), findsOneWidget);
    expect(find.text('المارد'), findsOneWidget);
    expect(find.text('شيطان العتمة'), findsOneWidget);

    await _go(tester, 'demon_hard');
    final picker = tester.widget<CharacterPickerScreen>(find.byType(CharacterPickerScreen));
    expect(picker.level, AiLevel.hard);
    expect(picker.target, 5);
    expect(picker.mode, GameMode.vsComputer);
  });

  testWidgets('match length choice is carried to the game setup', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'len_7');
    await _go(tester, 'play_demon');
    await _go(tester, 'demon_easy');
    final picker = tester.widget<CharacterPickerScreen>(find.byType(CharacterPickerScreen));
    expect(picker.target, 7);
    expect(picker.level, AiLevel.easy);
  });

  testWidgets('play -> friend opens the board picker', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_friend');
    expect(find.byType(ThemePickerScreen), findsOneWidget);
  });

  testWidgets('starting a new match over a saved one asks first', (tester) async {
    SavedMatch.save(<String, dynamic>{
      'v': 1,
      'mode': GameMode.vsComputer.name,
      'level': AiLevel.easy.name,
      'target': 5,
      'score': <int>[3, 1],
      'current': white,
      'lastMoves': <List<int>>[],
      'phase': 'roll',
      'board': BoardState.initial().toJson(),
      'theme': 'عرين العفريت',
      'players': <String>['hajji', 'imp'],
    });
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_demon');
    expect(find.text('عندك شوط ما خلص'), findsOneWidget);
    expect(find.byType(DemonPickScreen), findsNothing);
  });

  testWidgets('play and demon screens fit a small landscape phone', (tester) async {
    await _pumpHome(tester, size: const Size(1280, 640), dpr: 2.0);
    await _go(tester, 'menu_play');
    expect(tester.takeException(), isNull);
    await _go(tester, 'play_demon');
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving a game started from the new flow goes back to the home menu', (tester) async {
    await _pumpHome(tester);
    await _go(tester, 'menu_play');
    await _go(tester, 'play_demon');
    await _go(tester, 'demon_hard');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsOneWidget);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    expect(find.byType(DemonPickScreen), findsNothing);
    expect(find.byType(PlayScreen), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });
}
