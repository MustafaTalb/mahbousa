import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<void> _pumpHome(WidgetTester tester, {Size size = const Size(2400, 1080), double dpr = 2.5}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
  ));
  await tester.pump();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SavedMatch.load();
  });

  testWidgets('home shows the unfinished match and resumes it', (tester) async {
    SavedMatch.save(_saved());
    await _pumpHome(tester);
    expect(find.byKey(const Key('menu_resume')), findsOneWidget);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);

    await tester.tap(find.byKey(const Key('menu_resume')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(SavedMatch.data?['score'], <int>[3, 1]);
    expect(SavedMatch.data?['phase'], 'roll');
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
    SavedMatch.save(_saved());
    await _pumpHome(tester, size: const Size(1280, 640), dpr: 2.0); // 640 x 320 dp
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
