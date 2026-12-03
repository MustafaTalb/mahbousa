import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background_painter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';

import 'helpers/harness.dart';

Future<void> _pumpGame(WidgetTester tester, GameMode mode, {bool story = false}) async {
  final app = await TestApp.create();
  await app.pump(
    tester,
    GameScreen(
      mode: mode,
      level: AiLevel.hard,
      target: 5,
      theme: mode == GameMode.vsComputer ? infernalThemes.first : boardThemes[0],
      players: <Character>[
        characters[0],
        mode == GameMode.vsComputer ? (story ? shaitan : robot) : characters[1],
      ],
      story: story ? StoryContext(chapter: chapters.last, hero: characters[0]) : null,
    ),
    size: const Size(1746, 786),
    dpr: 2,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('candle flicker over the board only in story duels', (tester) async {
    await _pumpGame(tester, GameMode.vsComputer, story: true);
    expect(find.byKey(const Key('candle_flicker')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('quick match against robo is classic: no candles', (tester) async {
    await _pumpGame(tester, GameMode.vsComputer);
    expect(find.byKey(const Key('candle_flicker')), findsNothing);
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
