import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';

import 'helpers/harness.dart';

Future<(Size card, Size board)> _layout(WidgetTester tester, Size screen, double dpr) async {
  final app = await TestApp.create();
  await app.pump(
    tester,
    GameScreen(
      mode: GameMode.twoPlayers,
      level: AiLevel.hard,
      target: 5,
      theme: boardThemes.first,
      players: <Character>[characters[0], characters[1]],
    ),
    size: screen,
    dpr: dpr,
  );
  await tester.pump(const Duration(milliseconds: 300));
  final card = tester.getSize(find.byKey(const Key('card_0')));
  final board =
      tester.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter));
  await tester.pump(const Duration(seconds: 3));
  return (card, board);
}

void main() {
  testWidgets('phones get a narrow panel with round portraits', (tester) async {
    final (card, board) = await _layout(tester, const Size(2340, 1080), 2.75);
    expect(card.width, card.height);
    expect(card.width, greaterThan(100));
    expect(board.width / board.height, lessThanOrEqualTo(1.67));
  });

  testWidgets('tablets get bigger character cards and a board that is not too tall',
      (tester) async {
    final (card, board) = await _layout(tester, const Size(2560, 1600), 2.0);
    expect(card.width, greaterThan(150));
    expect(board.width / board.height, greaterThanOrEqualTo(1.3));
  });
}
