import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';

import 'helpers/harness.dart';

Map<String, dynamic> _saved() => <String, dynamic>{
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
    };

late TestApp app;

Future<void> _pumpHome(WidgetTester tester,
        {Size size = const Size(2400, 1080), double dpr = 2.5}) =>
    app.pump(tester, const HomeScreen(), size: size, dpr: dpr);

void main() {
  setUp(() async {
    app = await TestApp.create();
  });

  testWidgets('home shows the unfinished match and resumes it', (tester) async {
    app.savedMatch.save(_saved());
    await _pumpHome(tester);
    expect(find.byKey(const Key('menu_resume')), findsOneWidget);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);

    await tester.tap(find.byKey(const Key('menu_resume')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);
    // حفظ قديم ضد العفريت على السهل: بيكمّل مباراة سريعة ضد روبو عالأصعب، عالطاولة الكلاسيك.
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(game.players[1], robot);
    expect(game.level, AiLevel.hard);
    expect(game.theme, boardThemes.first);
    await tester.pump(const Duration(seconds: 1));
    expect(app.savedMatch.data?['score'], <int>[3, 1]);
    expect(app.savedMatch.data?['phase'], 'roll');
  });

  testWidgets('home hides the resume item without a saved match', (tester) async {
    await _pumpHome(tester);
    expect(find.byKey(const Key('menu_resume')), findsNothing);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    expect(find.byKey(const Key('menu_settings')), findsOneWidget);
    expect(find.byKey(const Key('menu_rules')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('home fits a small landscape phone', (tester) async {
    app.savedMatch.save(_saved());
    await _pumpHome(tester, size: const Size(1280, 640), dpr: 2.0); // 640 x 320 dp
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
