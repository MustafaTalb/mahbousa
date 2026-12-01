import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/characters/characters.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _emoji = RegExp(r'[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}]', unicode: true);

/// White has one checker left on point 0 and must bear it off with the 2.
Map<String, dynamic> _lastMove() {
  final b = BoardState.empty();
  b.tc[0] = white;
  b.cnt[0] = 1;
  b.off[white] = 14;
  b.tc[12] = black;
  b.cnt[12] = 15;
  return <String, dynamic>{
    'v': 1,
    'mode': GameMode.vsComputer.name,
    'level': AiLevel.hard.name,
    'target': 5,
    'score': <int>[0, 0],
    'current': white,
    'lastMoves': <List<int>>[],
    'phase': 'turn',
    'board': b.toJson(),
    'dice': <int>[2, 1],
    'moves': <List<int>>[],
  };
}

Future<void> _pumpGame(WidgetTester tester, {Map<String, dynamic>? resume}) async {
  tester.view.physicalSize = const Size(1746, 786);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await SavedMatch.load();
  await tester.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: GameScreen(
        mode: GameMode.vsComputer,
        level: AiLevel.hard,
        target: 5,
        theme: infernalThemes[2],
        players: <Character>[characters[2], demons[2]],
        resume: resume,
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  test('result titles and match texts have no emoji', () {
    final c = MatchController(mode: GameMode.vsComputer, level: AiLevel.easy, target: 5);
    for (final k in WinKind.values) {
      expect(_emoji.hasMatch(c.resultTitle(GameResult(white, k))), isFalse, reason: '$k');
    }
    c.lastResult = const GameResult(white, WinKind.normal);
    expect(_emoji.hasMatch(c.matchWinnerText()), isFalse);
    c.lastResult = const GameResult(black, WinKind.normal);
    expect(_emoji.hasMatch(c.matchWinnerText()), isFalse);
    c.dispose();
  });

  testWidgets('player cards show only the character', (tester) async {
    await _pumpGame(tester);
    expect(find.byKey(const Key('card_0')), findsOneWidget);
    expect(find.byKey(const Key('card_1')), findsOneWidget);
    expect(find.textContaining('المسافة'), findsNothing);
    expect(find.text('أنت'), findsNothing);
    expect(find.text('نمر'), findsNothing);
    expect(find.textContaining(_emoji), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the winner slaps the loser before the result card', (tester) async {
    await _pumpGame(tester, resume: _lastMove());
    final ctrl = (tester.state(find.byType(GameScreen)) as dynamic).ctrl as MatchController;
    ctrl.onPointTap(0);
    ctrl.onOffTap();
    // ending pause (1 s), then the slap starts
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('slap_hand')), findsOneWidget);
    // result card comes after the slap
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('الدق اللي بعده'), findsOneWidget);
    expect(find.byKey(const Key('slap_hand')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
