import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';

import 'helpers/harness.dart';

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
  final app = await TestApp.create();
  await app.pump(
    tester,
    GameScreen(
      mode: GameMode.vsComputer,
      level: AiLevel.hard,
      target: 5,
      theme: infernalThemes.first,
      players: <Character>[characters[2], shaitan],
      resume: resume,
    ),
    size: const Size(1746, 786),
    dpr: 2,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  test('result titles and match texts have no emoji', () {
    final c = GameViewModel(
        mode: GameMode.vsComputer, level: AiLevel.easy, target: 5, ai: const InlineAiPlayer());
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
    // only one legal turn: it is played automatically (~0.55 s)
    await tester.pump(const Duration(milliseconds: 600));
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

  testWidgets('HUD: dice button in the tray to roll, hint bulb while moving, no status text',
      (tester) async {
    await _pumpGame(tester, resume: <String, dynamic>{
      ..._lastMove(),
      'phase': 'roll',
      'board': BoardState.initial().toJson(),
    });
    expect(find.byKey(const Key('roll_button')), findsOneWidget);
    expect(find.text('ارمِ الزهر'), findsNothing);
    expect(find.text('دورك، ارمِ الزهر'), findsNothing);
    await tester.tap(find.byKey(const Key('roll_button')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('roll_button')), findsNothing);
    final vm = (tester.state(find.byType(GameScreen)) as dynamic).viewModel as GameViewModel;
    if (vm.phase == Phase.moving && vm.hasMoves) {
      expect(find.byKey(const Key('hint_button')), findsOneWidget);
      // off the board: it used to sit on the top-left point and block its checkers
      final board = tester
          .getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter));
      expect(board.overlaps(tester.getRect(find.byKey(const Key('hint_button')))), isFalse);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
