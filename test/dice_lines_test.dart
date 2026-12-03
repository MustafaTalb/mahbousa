import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/dice_names.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/forced_release.dart';

void main() {
  test('roll names: bigger die first, doubles have their own names', () {
    expect(rollName(6, 5), 'شيش بيش');
    expect(rollName(5, 6), 'شيش بيش');
    expect(rollName(4, 1), 'جهار يك');
    expect(rollName(3, 2), 'سي دو');
    expect(<String>[for (var d = 1; d <= 6; d++) rollName(d, d)],
        <String>['هبيك', 'دوبارة', 'دوسة', 'دورجي', 'دبش', 'دوشيش']);
  });

  BoardState pinNearBlackStart() {
    // الأبيض حابس حجر أسود على الخانة 3 (جنب خانة بداية الأسود 0).
    final s = BoardState.empty();
    s.tc[3] = white;
    s.cnt[3] = 1;
    s.pin[3] = black;
    s.tc[10] = white;
    s.cnt[10] = 14;
    s.tc[0] = black;
    s.cnt[0] = 14;
    return s;
  }

  test('forced release: not forced when another turn keeps the pin', () {
    final s = pinNearBlackStart();
    // 6 و 6: حجار الـ 10 بيقدروا يمشوا (10 -> 4)، فما في إجبار إذا قام عن الـ 3.
    final moved = s.applyMove(white, const Move(3, 0, 3)).state;
    expect(forcedReleases(s, moved, white, 3, 3), isEmpty);

  });

  test('forced release: a pin far from the start does not count', () {
    final s = BoardState.empty();
    s.tc[15] = white;
    s.cnt[15] = 1;
    s.pin[15] = black;
    s.tc[20] = white;
    s.cnt[20] = 14;
    s.tc[0] = black;
    s.cnt[0] = 14;
    final moved = s.applyMove(white, const Move(15, 12, 3)).state;
    expect(forcedReleases(s, moved, white, 3, 3), isEmpty);
  });

  test('forced release detected when every legal turn leaves the point', () {
    // الأبيض: حجر حابس عالـ 3 وكل الباقي مشال، ما في غيره يتحرك.
    final s = BoardState.empty();
    s.tc[3] = white;
    s.cnt[3] = 1;
    s.pin[3] = black;
    s.tc[5] = white;
    s.cnt[5] = 1;
    s.off[white] = 13;
    s.tc[0] = black;
    s.cnt[0] = 14;
    // 6 و 6: الحجرين لازم يشيلوا (حجر الـ 5 بيشيل، وحجر الـ 3 كمان).
    final turns = allTurns(s, white, 6, 6);
    final end = turns.first.state;
    expect(end.pin[3], none);
    expect(forcedReleases(s, end, white, 6, 6), <int>[3]);
  });
}
