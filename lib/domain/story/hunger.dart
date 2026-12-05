// لعنة الجوع (الغولة): الحجر اللي بيضل محبوس عندها 5 أدوار إلها بينأكل، وبيرجع لورا:
// فوق أبعد حجر للبطل عن بيته، مرتين بالدق بالكتير.
//
// بس لما الأكل بيأخّره فعلًا: لازم يرجع [minSetback] خطوات أو أكتر. غير هيك بتضل حابسته
// (أحسن إلها) وما بينعرض عدّاد. هيك ما في شروط غريبة: إذا الأكل بيفيدها بيصير، وإلا لأ.

import 'package:mahbousa/domain/game/engine.dart';

class HungerTracker {
  static const int turns = 5;
  static const int maxEaten = 2;

  /// أقل رجعة (خطوات) لحتى يستاهل الأكل.
  static const int minSetback = 6;

  /// خانة -> كم دور للساكن مرّ والحجر محبوس فيها (لحد [turns]).
  final Map<int, int> counts = <int, int>{};
  int eaten = 0;

  /// خانة فيها حجر للبطل محبوس تحت حجر للساكن.
  static bool pinnedAt(BoardState s, int a, int hero) => s.pin[a] == hero && s.tc[a] == 1 - hero;

  /// وين بيرجع الحجر المحبوس على [a] إذا انأكل: أبعد خانة عن بيت البطل فيها حجاره فوق،
  /// إذا بترجّعه [minSetback] خطوات أو أكتر؛ وإلا null.
  static int? destination(BoardState s, int a, int hero) {
    int? best;
    for (var b = 0; b < 24; b++) {
      if (s.tc[b] != hero) continue;
      if (best == null || relOf(hero, b) > relOf(hero, best)) best = b;
    }
    if (best == null || relOf(hero, best) - relOf(hero, a) < minSetback) return null;
    return best;
  }

  /// بعد ما يخلص دور الساكن: بيعدّ، وبياكل اللي وصل للـ [turns] إذا الأكل بيأخّره.
  ({BoardState board, List<Move> eaten}) afterVillainTurn(BoardState s, {int hero = white}) {
    counts.removeWhere((a, _) => !pinnedAt(s, a, hero));
    var board = s;
    final done = <Move>[];
    for (var a = 0; a < 24; a++) {
      if (!pinnedAt(s, a, hero)) continue;
      final n = ((counts[a] ?? 0) + 1).clamp(1, turns);
      counts[a] = n;
      if (n < turns || eaten >= maxEaten) continue;
      final to = destination(board, a, hero);
      if (to == null) continue; // بتضل حابسته
      board = board.copy();
      board.pin[a] = none;
      board.cnt[to] += 1;
      counts.remove(a);
      eaten++;
      done.add(Move(a, to, 0));
    }
    return (board: board, eaten: done);
  }

  /// للرسم: خانة -> كم دور باقي قبل ما ينأكل (بس الحبسات اللي أكلها بيأخّر البطل).
  Map<int, int> turnsLeft(BoardState s, {int hero = white}) => eaten >= maxEaten
      ? <int, int>{}
      : <int, int>{
          for (final e in counts.entries)
            if (pinnedAt(s, e.key, hero) && destination(s, e.key, hero) != null)
              e.key: turns - e.value < 1 ? 1 : turns - e.value,
        };

  void reset() {
    counts.clear();
    eaten = 0;
  }
}
