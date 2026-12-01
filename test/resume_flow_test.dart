import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/game/ai.dart';
import 'package:mahbousa/game/engine.dart';
import 'package:mahbousa/game/match_controller.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:mahbousa/ui/game_screen.dart';
import 'package:mahbousa/ui/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('home shows the unfinished match and resumes it', (tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SavedMatch.load();
    expect(SavedMatch.summary.value, isNull);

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

    await tester.pumpWidget(const MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
    ));
    await tester.pump();
    expect(find.text('▶ كمّل الشوط'), findsOneWidget);

    await tester.tap(find.text('▶ كمّل الشوط'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(SavedMatch.data?['score'], <int>[3, 1]);
    expect(SavedMatch.data?['phase'], 'roll');
  });
}
