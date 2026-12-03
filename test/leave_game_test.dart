import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';

import 'helpers/harness.dart';

void main() {
  testWidgets('back during a match warns; staying keeps the game, leaving pops it', (tester) async {
    final app = await TestApp.create();
    await app.pump(
      tester,
      Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => GameScreen(
                mode: GameMode.vsComputer,
                level: AiLevel.hard,
                target: 5,
                theme: boardThemes.first,
                players: <Character>[characters[2], robot],
              ),
            )),
            child: const Text('go'),
          ),
        ),
      ),
      size: const Size(1746, 786),
      dpr: 2,
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('بدك تطلع؟'), findsOneWidget);
    expect(find.textContaining('الشوط ما بينحفظ'), findsOneWidget);

    await tester.tap(find.text('ضل والعب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('بدك تطلع؟'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('اطلع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsNothing);
    // greeting timers of the closed screen
    await tester.pump(const Duration(seconds: 8));
  });
}
