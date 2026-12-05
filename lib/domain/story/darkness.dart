// لعنة العتمة (شيخ الشموع والشيطان): العتمة ممدودة من أبعد حجر للساكن لأقرب حجر إله
// (بطريقه)، وبتلحق حجاره وهني ماشيين. قبل أول نقلة إله ما في عتمة.
// كل حجر للبطل (فوق أو محبوس) بيضوّي خانته والخانة اللي قبلها واللي بعدها. للواجهة بس.

import 'package:mahbousa/domain/game/engine.dart';

/// الخانات الغرقانة: كل الخانات بين أول وآخر حجر للساكن، إلا اللي جنب حجار البطل.
Set<int> darkPoints(BoardState s, {int hero = white, int radius = 1}) {
  final villain = 1 - hero;
  int? lo, hi;
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] != villain && s.pin[a] != villain) continue;
    final r = relOf(villain, a);
    if (lo == null || r < lo) lo = r;
    if (hi == null || r > hi) hi = r;
  }
  if (lo == null || hi == null) return <int>{};
  final lit = <int>[
    for (var a = 0; a < 24; a++)
      if (s.tc[a] == hero || s.pin[a] == hero) a,
  ];
  return <int>{
    for (var r = lo; r <= hi; r++)
      if (!lit.any((b) => (absOf(villain, r) - b).abs() <= radius)) absOf(villain, r),
  };
}
