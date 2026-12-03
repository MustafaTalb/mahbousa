// لعنة الجوع (الغولة وأبو رجل مسلوخة): الحجر اللي بيضل محبوس عندها 3 أدوار إلها بينأكل
// وبيرجع لخانة بداية صاحبه (إذا فاضية أو إله)، مرتين بالدق بالكتير.

import 'package:mahbousa/domain/game/engine.dart';

class HungerTracker {
  static const int turns = 3;
  static const int maxEaten = 2;

  /// خانة -> كم دور للساكن مرّ والحجر محبوس فيها.
  final Map<int, int> counts = <int, int>{};
  int eaten = 0;

  /// بعد ما يخلص دور الساكن: بيعدّ، وبياكل اللي وصل للـ 3.
  ({BoardState board, List<int> eatenAt}) afterVillainTurn(BoardState s, {int hero = white}) {
    final villain = 1 - hero;
    counts.removeWhere((a, _) => !(s.pin[a] == hero && s.tc[a] == villain));
    var board = s;
    final eatenAt = <int>[];
    for (var a = 0; a < 24; a++) {
      if (s.pin[a] != hero || s.tc[a] != villain) continue;
      final n = (counts[a] ?? 0) + 1;
      counts[a] = n;
      if (n < turns || eaten >= maxEaten) continue;
      final home = motherPoint(hero);
      final top = board.tc[home];
      if (top != none && top != hero) continue; // ناطر لتفضى الخانة
      board = board.copy();
      board.pin[a] = none;
      if (top == none) {
        board.tc[home] = hero;
        board.cnt[home] = 1;
      } else {
        board.cnt[home] += 1;
      }
      counts.remove(a);
      eaten++;
      eatenAt.add(a);
    }
    return (board: board, eatenAt: eatenAt);
  }

  /// للرسم: خانة -> كم دور باقي قبل ما ينأكل.
  Map<int, int> turnsLeft() =>
      eaten >= maxEaten ? <int, int>{} : <int, int>{for (final e in counts.entries) e.key: turns - e.value};

  void reset() {
    counts.clear();
    eaten = 0;
  }
}
