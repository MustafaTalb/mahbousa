import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/jar.dart';
import 'package:mahbousa/domain/story/seven.dart';

void main() {
  test('seven: pushes a hero checker 3 back onto a free point or its own stack', () {
    final s = BoardState.initial();
    s.cnt[23] = 13;
    s.tc[3] = white;
    s.cnt[3] = 2;
    final m = sevenPush(s, white);
    expect(m, isNotNull);
    expect(relOf(white, m!.to) - relOf(white, m.from), inInclusiveRange(sevenBack, sevenBack + 1));
    final after = pushBack(s, m, white);
    expect(after.total(white), 15);
    expect(after.tc[m.to], white);
  });

  test('seven: 4 back when 3 back is blocked; nothing once the hero bears off', () {
    final s = BoardState.empty();
    s.tc[2] = white;
    s.cnt[2] = 15;
    s.tc[5] = black;
    s.cnt[5] = 15;
    final m = sevenPush(s, white);
    expect(m, isNotNull);
    expect(m!.to, 6);
    s.cnt[2] = 14;
    s.off[white] = 1;
    expect(sevenPush(s, white), isNull);
  });

  test('seven: never lands on the villain', () {
    final s = BoardState.empty();
    s.tc[5] = white;
    s.cnt[5] = 15;
    s.tc[8] = black;
    s.cnt[8] = 14;
    s.tc[9] = black;
    s.cnt[9] = 1;
    expect(sevenPush(s, white), isNull);
  });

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
