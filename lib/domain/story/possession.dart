// لعنة الاستحواذ (شيطان العتمة): مرة بالدق بيلعب دورك عنك، بأسوأ نقلة إلك.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

/// أسوأ دور لـ [p] بهالزهر (نظرة وحدة لقدام). الأدوار اللي بتربّح [p] ما بتنختار إلا إذا ما في غيرها.
TurnOption worstTurn(BoardState s, int p, int d1, int d2) {
  final turns = allTurns(s, p, d1, d2);
  TurnOption? worst;
  var worstScore = double.infinity;
  for (final t in turns) {
    final sc = t.result != null && t.result!.winner == p ? double.maxFinite : evaluate(t.state, p);
    if (sc < worstScore) {
      worst = t;
      worstScore = sc;
    }
  }
  return worst ?? turns.first;
}
