import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/domain/story/cube.dart';
import 'package:mahbousa/domain/story/cursed_dice.dart';

void main() {
  test('cursed dice: rerolls a hopeless roll, keeps a winning one', () {
    // الأسود بيقدر يعمل خشب بـ 3: حجر الأبيض الأخير وحيد على 23 والأسود على 20.
    final s = BoardState.empty();
    s.tc[23] = white;
    s.cnt[23] = 1;
    s.tc[5] = white;
    s.cnt[5] = 14;
    s.tc[20] = black;
    s.cnt[20] = 2;
    s.tc[0] = black;
    s.cnt[0] = 13;
    expect(shouldReroll(s, black, 3, 1), isFalse);
    // 6-6: من 0 بيوصل 6، 12، 18 (فاضيين)، من 20 ما بيقدر. ما في خشب: أسوأ بكتير من المعدل.
    expect(shouldReroll(s, black, 6, 6), isTrue);
  });

  test('cube: owner, max 4', () {
    final c = Cube();
    expect(c.canDouble(white), isTrue);
    expect(c.canDouble(black), isTrue);
    c.take(black);
    expect(c.value, 2);
    expect(c.canDouble(white), isFalse);
    expect(c.canDouble(black), isTrue);
    c.take(white);
    expect(c.value, 4);
    expect(c.canDouble(white), isFalse);
    expect(c.canDouble(black), isFalse);
    c.reset();
    expect(c.value, 1);
    expect(c.owner, none);
  });

  test('win chance: a finished race is certain', () {
    final s = BoardState.empty();
    s.tc[23] = black;
    s.cnt[23] = 1;
    s.off[black] = 14;
    s.tc[10] = white;
    s.cnt[10] = 15;
    expect(estimateWinChance(s, black, black, Random(1), rollouts: 20), 1.0);
    expect(estimateWinChance(s, black, white, Random(1), rollouts: 20), 0.0);
  });
}
