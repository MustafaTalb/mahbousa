// قدرة الدعاء (أم العبد): بدور الخصم، حجار البطل الوحيدة ما بتنحبس.
//
// ما منلمس قوانين اللعبة: الخصم بيختار على "نسخة" من اللوح فيها كل حجر وحيد
// محمي معدود حجرين (يعني مسكّر)، والنقلات اللي بيختارها صحيحة عاللوح الحقيقي.

import 'package:mahbousa/domain/game/engine.dart';

/// حجار [hero] الوحيدة اللي ممكن تنحبس.
Set<int> shieldedPoints(BoardState s, int hero) => <int>{
      for (var a = 0; a < 24; a++)
        if (s.tc[a] == hero && s.cnt[a] == 1 && s.pin[a] == none) a,
    };

/// اللوح متل ما بيشوفه الخصم وقت الدعاء.
BoardState shieldedView(BoardState s, int hero) {
  final v = s.copy();
  for (final a in shieldedPoints(s, hero)) {
    v.cnt[a] = 2;
  }
  return v;
}
