import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/domain/story/cube.dart';
import 'package:mahbousa/domain/story/cursed_dice.dart';
import 'package:mahbousa/domain/story/prayer.dart';

/// أوضاع عشوائية: لعب عشوائي من البداية.
Iterable<BoardState> _positions(int n, int seed) sync* {
  final rng = Random(seed);
  var s = BoardState.initial();
  var p = white;
  var made = 0;
  while (made < n) {
    final turns = allTurns(s, p, rng.nextInt(6) + 1, rng.nextInt(6) + 1);
    final t = turns[rng.nextInt(turns.length)];
    if (t.result != null) {
      s = BoardState.initial();
      p = white;
      continue;
    }
    s = t.state;
    p = 1 - p;
    if (p == black) {
      made++;
      yield s;
    }
  }
}

/// النقلات بالترتيب صحيحة عاللوح الحقيقي خطوة بخطوة.
bool _isLegal(BoardState s, int p, List<Move> moves) {
  var b = s;
  for (final m in moves) {
    if (b.target(p, m.from, m.die) != m.to) return false;
    b = b.applyMove(p, m).state;
  }
  return true;
}

void main() {
  test('prayer: turns chosen on the shielded view are legal and pin no shielded checker', () {
    final rng = Random(7);
    var checked = 0;
    for (final s in _positions(60, 3)) {
      final shielded = shieldedPoints(s, white);
      final view = shieldedView(s, white);
      final d1 = rng.nextInt(6) + 1;
      final d2 = rng.nextInt(6) + 1;
      for (final t in allTurns(view, black, d1, d2)) {
        expect(_isLegal(s, black, t.moves), isTrue);
        for (final m in t.moves) {
          expect(shielded.contains(m.to), isFalse);
        }
        var b = s;
        for (final m in t.moves) {
          b = b.applyMove(black, m).state;
        }
        expect(b.total(white), 15);
        expect(b.total(black), 15);
        checked++;
      }
    }
    expect(checked, greaterThan(50));
  });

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
