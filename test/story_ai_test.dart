import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/jar.dart';

void main() {
  test('jar: the locked stack cannot move and nobody lands on it; bear-off stays correct', () {
    final s = BoardState.empty();
    s.tc[2] = white;
    s.cnt[2] = 14;
    s.tc[8] = white;
    s.cnt[8] = 1;
    s.tc[20] = black;
    s.cnt[20] = 15;
    final v = jarView(s, 8, white);
    // الحجر برّا البيت مسجون: ما في شيل، وما في نقلات منه.
    for (final t in allTurns(v, white, 6, 5)) {
      expect(t.moves.every((m) => m.from != 8 && m.to != 8 && m.to != bearOff), isTrue);
    }
    // الكومة الكبيرة (14) ما بتنسجن: بيختار الحجر الوحيد.
    expect(jarTarget(s, white), 8);
  });

  test('jar: never locks a stack of more than $jarMaxStack (the start stack)', () {
    expect(jarTarget(BoardState.initial(), white), isNull);
    final s = BoardState.empty();
    s.tc[23] = white;
    s.cnt[23] = 10;
    s.tc[12] = white;
    s.cnt[12] = jarMaxStack;
    s.tc[0] = black;
    s.cnt[0] = 15;
    expect(jarTarget(s, white), 12);
  });
}
