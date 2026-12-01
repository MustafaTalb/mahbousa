import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';

void main() {
  for (final size in const <Size>[Size(873, 393), Size(640, 320)]) {
    testWidgets('character picker: 16dp between start button and cards at $size', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CharacterPickerScreen(
            mode: GameMode.vsComputer,
            level: AiLevel.hard,
            target: 5,
            theme: infernalThemes[2],
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final button = tester.getRect(find.byType(ElevatedButton));
      final card = tester.getRect(find.byKey(const Key('picker_demon_card')));
      expect(card.top - button.bottom, greaterThanOrEqualTo(16));
      expect(button.height, greaterThanOrEqualTo(48));
    });
  }
}
