// لعنة الجوع (الغولة): الحجر اللي بيضل محبوس عندها 5 أدوار إلها بينأكل
// وبيرجع لخانة بداية صاحبه، مرتين بالدق بالكتير.
//
// بس لما الأكل بيفيدها:
// - بتاكل بس الحجار المحبوسة بالنص التحتاني من الطاولة (خانات 0..11، النص التاني من طريق البطل):
//   هونيك رجعة الحجر لأول الطريق بتكلّفه كتير. بالنص الفوقاني (جنب خانة بدايته وببيتها هي)
//   الأكل بيضرّها: بيرجع الحجر خطوات قليلة، وبتخسر حبستها ببيتها.
// - بترجّعه بس إذا في حجار للبطل على خانة بدايته: لو رجع لحاله هونيك كانت حبسته خشب (قوية كتير).

import 'package:mahbousa/domain/game/engine.dart';

class HungerTracker {
  static const int turns = 5;
  static const int maxEaten = 2;

  /// الحبسة لازم تكون بالنص التحتاني من الطاولة (خانات 0..11).
  static const int maxPoint = 11;

  /// خانة -> كم دور للساكن مرّ والحجر محبوس فيها.
  final Map<int, int> counts = <int, int>{};
  int eaten = 0;

  /// خانة فيها حبسة بتنعدّ للجوع.
  static bool countsFor(BoardState s, int a, int hero) =>
      s.pin[a] == hero && s.tc[a] == 1 - hero && a <= maxPoint;

  /// بعد ما يخلص دور الساكن: بيعدّ، وبياكل اللي وصل للـ [turns].
  ({BoardState board, List<int> eatenAt}) afterVillainTurn(BoardState s, {int hero = white}) {
    counts.removeWhere((a, _) => !countsFor(s, a, hero));
    var board = s;
    final eatenAt = <int>[];
    for (var a = 0; a < 24; a++) {
      if (!countsFor(s, a, hero)) continue;
      final n = (counts[a] ?? 0) + 1;
      counts[a] = n;
      if (n < turns || eaten >= maxEaten) continue;
      final home = motherPoint(hero);
      final top = board.tc[home];
      if (top != hero) continue; // بس فوق حجاره؛ غير هيك بتستنى
      board = board.copy();
      board.pin[a] = none;
      board.cnt[home] += 1;
      counts.remove(a);
      eaten++;
      eatenAt.add(a);
    }
    return (board: board, eatenAt: eatenAt);
  }

  /// للرسم: خانة -> كم دور باقي قبل ما ينأكل.
  Map<int, int> turnsLeft() => eaten >= maxEaten
      ? <int, int>{}
      : <int, int>{for (final e in counts.entries) e.key: turns - e.value};

  void reset() {
    counts.clear();
    eaten = 0;
  }
}
