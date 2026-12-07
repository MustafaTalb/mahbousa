// لعنة سلاسل الهاوية (شيطان العتمة): كل ما يحبس حجر إلك، بتطلع سلاسل من الخشب وبتربط حجارك اللي
// عالخانتين اللي جنب الحبسة (قبلها وبعدها) لدورك الجاي: ما بتتحرك منها ولا بتنزل عليها.

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/jar.dart';

/// خانات [hero] اللي بتنربط لما الشيطان حبس عالخانة [pinPoint] (اللوح بعد الحبسة).
Set<int> chainedBy(BoardState s, int pinPoint, int hero) => <int>{
      for (final p in <int>[pinPoint - 1, pinPoint + 1])
        if (p >= 0 && p < 24 && s.tc[p] == hero) p,
    };

/// اللوح متل ما بيشوفه [hero] وحجاره المربوطة مسكّرة (متل القمقم، لكل خانة).
BoardState chainView(BoardState s, Set<int> chained, int hero) {
  var v = s;
  for (final p in chained) {
    v = jarView(v, p, hero);
  }
  return v;
}
