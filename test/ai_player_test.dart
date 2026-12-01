import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';

void main() {
  test('inline AI player picks the same turn as chooseTurn with the same seed', () async {
    final s = BoardState.initial();
    const dice = <int>[6, 5];
    for (final level in AiLevel.values) {
      final expected = chooseTurn(s, white, dice, level, Random(42));
      final got = await const InlineAiPlayer().choose(s, white, dice, level, 42);
      expect(got.state.key, expected.state.key, reason: level.name);
    }
  });

  test('isolate AI player returns a legal turn', () async {
    final s = BoardState.initial();
    const dice = <int>[3, 1];
    final got = await const IsolateAiPlayer().choose(s, black, dice, AiLevel.medium, 7);
    final legal = allTurnsFromDice(s, black, dice).map((t) => t.state.key).toSet();
    expect(legal, contains(got.state.key));
  });
}
