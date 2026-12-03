// لعنة العتمة (شيخ الشموع والشيطان): النص التحتاني من الطاولة (خانات 0..11) غرقان بالعتمة.
// كل حجر للبطل (فوق أو محبوس) بيضوّي خانته والخانة اللي قبلها واللي بعدها. للواجهة بس.

import 'package:mahbousa/domain/game/engine.dart';

/// خانات النص التحتاني اللي بالعتمة (فاضية أو لأ: ما بيبين شو فيها).
Set<int> darkPoints(BoardState s, {int hero = white, int radius = 1, int lastPoint = 11}) {
  final lit = <int>[
    for (var a = 0; a < 24; a++)
      if (s.tc[a] == hero || s.pin[a] == hero) a,
  ];
  return <int>{
    for (var a = 0; a <= lastPoint; a++)
      if (!lit.any((b) => (a - b).abs() <= radius)) a,
  };
}
