import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/characters/characters.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpGame(WidgetTester tester, GameMode mode) async {
  tester.view.physicalSize = const Size(1746, 786);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await SavedMatch.load();
  await tester.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: GameScreen(
        mode: mode,
        level: AiLevel.hard,
        target: 5,
        theme: mode == GameMode.vsComputer ? infernalThemes[2] : boardThemes[0],
        players: <Character>[
          characters[0],
          mode == GameMode.vsComputer ? demons[2] : characters[1],
        ],
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('candle flicker over the board only against the demon', (tester) async {
    await _pumpGame(tester, GameMode.vsComputer);
    expect(find.byKey(const Key('candle_flicker')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('no candle flicker in two-player games', (tester) async {
    await _pumpGame(tester, GameMode.twoPlayers);
    expect(find.byKey(const Key('candle_flicker')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('infernal boards paint at phone sizes', (tester) async {
    for (final theme in infernalThemes) {
      for (final size in const <Size>[Size(560, 300), Size(380, 200)]) {
        await tester.pumpWidget(Center(
          child: CustomPaint(size: size, painter: BoardBackgroundPainter(theme)),
        ));
        expect(tester.takeException(), isNull, reason: '${theme.name} $size');
      }
    }
  });
}
