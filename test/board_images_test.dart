import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/features/game/widgets/board/checker_sprites.dart';

void main() {
  test('the board image matching the screen is picked (phone wide, tablet tall)', () {
    final shami = boardThemes.first;
    expect(
        shami.imageFor(estimatedBoardSize(const Size(873, 393))), 'assets/boards/shami_wide.webp');
    expect(
        shami.imageFor(estimatedBoardSize(const Size(1280, 800))), 'assets/boards/shami_tall.webp');
  });

  test('every picture board has a backdrop file', () {
    for (final t in allThemes) {
      final b = t.backdrop;
      if (b != null) expect(File(b).existsSync(), isTrue, reason: b);
    }
  });

  testWidgets('precached checker images are there on the first frame (no painted flash)',
      (tester) async {
    final theme = boardThemes.first;
    CheckerSprites? firstFrame;
    var builds = 0;
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    await tester.runAsync(() => precacheBoardImages(ctx, const Size(873, 393)));
    await tester.pumpWidget(MaterialApp(
      home: CheckerSpritesBuilder(
        theme: theme,
        builder: (context, sprites) {
          if (builds++ == 0) firstFrame = sprites;
          return const SizedBox();
        },
      ),
    ));
    expect(firstFrame, isNotNull);
  });
}
