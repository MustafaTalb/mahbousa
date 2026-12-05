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
    expect(jarTarget(s, white), isNotNull);
  });
}
